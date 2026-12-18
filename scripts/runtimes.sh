#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────
#  KzHOST — installer & aktivasi runtime
#  NodeJS · Bun · Deno · Python · Go · PHP · Rust
# ──────────────────────────────────────────────────────────────
# shellcheck source=lib.sh
[[ -n ${KZ_VERSION:-} ]] || source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

: "${HOME:=$KZ_WORKDIR}"
export HOME

# ── state: runtime aktif ──────────────────────────────────────
kz_active_get() { grep -E "^$1=" "$KZ_HOME/active" 2>/dev/null | tail -1 | cut -d= -f2-; }
kz_active_set() {
  local f="$KZ_HOME/active" t
  touch "$f"
  t=$(grep -vE "^$1=" "$f")
  { [[ -n $t ]] && echo "$t"; echo "$1=$2"; } > "$f"
}
kz_active_unset() {
  local f="$KZ_HOME/active" t
  [[ -f $f ]] || return 0
  t=$(grep -vE "^$1=" "$f")
  if [[ -n $t ]]; then echo "$t" > "$f"; else : > "$f"; fi
}

# ── installer per runtime (set KZ_KEY saat sukses) ────────────
kz_install_nodejs() {
  local req="$1" idx ver
  idx=$(curl -fsSL --retry 3 https://nodejs.org/dist/index.json) || return 1
  case "$req" in
    latest) ver=$(jq -r '.[0].version' <<<"$idx") ;;
    lts)    ver=$(jq -r '[.[] | select(.lts != false)][0].version' <<<"$idx") ;;
    [a-z]*) ver=$(jq -r --arg c "$req" '[.[] | select((.lts|tostring|ascii_downcase) == $c)][0].version // empty' <<<"$idx") ;;
    *)      ver=$(jq -r --arg p "v$req" '[.[] | select((.version + ".") | startswith($p + "."))][0].version // empty' <<<"$idx") ;;
  esac
  [[ -n $ver ]] || { kz_err "Versi NodeJS '$req' tidak ditemukan"; return 1; }
  ver="${ver#v}"
  kz_extract_tar "https://nodejs.org/dist/v$ver/node-v$ver-linux-$KZ_ARCH_NODE.tar.xz" "$KZ_RT/nodejs/$ver" J || return 1
  kz_finish nodejs "$ver" "$req"; KZ_KEY="$ver"
}

kz_install_bun() {
  local req="$1" ver asset
  ver=$(kz_gh_resolve oven-sh/bun "bun-v" "$req") && [[ -n $ver ]] || { kz_err "Versi Bun '$req' tidak ditemukan"; return 1; }
  asset="bun-linux-$KZ_ARCH_BUN"
  [[ ${KZ_BUN_BASELINE:-0} == 1 ]] && asset+="-baseline"   # CPU tanpa AVX2
  kz_extract_zip "https://github.com/oven-sh/bun/releases/download/bun-v$ver/$asset.zip" "$KZ_RT/bun/$ver" || return 1
  printf '#!/bin/sh\nexec "$(dirname "$0")/bun" x "$@"\n' > "$KZ_RT/bun/$ver/bin/bunx"; chmod +x "$KZ_RT/bun/$ver/bin/bunx"
  kz_finish bun "$ver" "$req"; KZ_KEY="$ver"
}

kz_install_deno() {
  local req="$1" ver
  ver=$(kz_gh_resolve denoland/deno "v" "$req") && [[ -n $ver ]] || { kz_err "Versi Deno '$req' tidak ditemukan"; return 1; }
  kz_extract_zip "https://github.com/denoland/deno/releases/download/v$ver/deno-$KZ_ARCH-unknown-linux-gnu.zip" "$KZ_RT/deno/$ver" || return 1
  kz_finish deno "$ver" "$req"; KZ_KEY="$ver"
}

kz_install_python() {
  local req="$1" d="$KZ_RT/python" pybin ver key f
  command -v uv >/dev/null || { kz_err "uv (Astral) tidak ditemukan di image"; return 1; }
  mkdir -p "$d"
  export UV_PYTHON_INSTALL_DIR="$d/_uv" UV_PYTHON_BIN_DIR="$KZ_CACHE/uvbin" UV_PYTHON_PREFERENCE=only-managed
  if [[ $req == latest ]]; then
    ( cd "$KZ_CACHE" && uv python install ) || return 1
    pybin=$(cd "$KZ_CACHE" && uv python find) || return 1
  else
    ( cd "$KZ_CACHE" && uv python install "$req" ) || return 1
    pybin=$(cd "$KZ_CACHE" && uv python find "$req") || return 1
  fi
  [[ -x $pybin ]] || { kz_err "Python '$req' tidak ditemukan setelah instalasi"; return 1; }
  ver=$("$pybin" -c 'import platform; print(platform.python_version())') || return 1
  if [[ $req == latest ]]; then key="$ver"; else key="$req"; fi
  rm -rf "$d/$key"; mkdir -p "$d/$key/bin"
  for f in "$(dirname "$pybin")"/*; do ln -sf "$f" "$d/$key/bin/$(basename "$f")"; done
  kz_finish python "$key" "$req"; KZ_KEY="$key"
}

kz_install_go() {
  local req="$1" idx ver
  idx=$(curl -fsSL --retry 3 "https://go.dev/dl/?mode=json&include=all") || return 1
  if [[ $req == latest ]]; then
    ver=$(jq -r '[.[] | select(.stable == true)][0].version' <<<"$idx")
  else
    ver=$(jq -r --arg p "$req" '[.[] | select(.stable == true) | select(.version | test("^go" + ($p | gsub("\\."; "\\.")) + "(\\.|$)"))][0].version // empty' <<<"$idx")
  fi
  [[ -n $ver ]] || { kz_err "Versi Go '$req' tidak ditemukan"; return 1; }
  kz_extract_tar "https://go.dev/dl/$ver.linux-$KZ_ARCH_GO.tar.gz" "$KZ_RT/go/${ver#go}" z || return 1
  kz_finish go "${ver#go}" "$req"; KZ_KEY="${ver#go}"
}

kz_install_php() {
  local req="$1" base="https://dl.static-php.dev/static-php-cli/common" list vers ver d
  list=$(curl -fsSL --retry 3 "$base/?format=json") || return 1
  vers=$(grep -oE "php-[0-9]+\.[0-9]+\.[0-9]+-cli-linux-$KZ_ARCH\.tar\.gz" <<<"$list" | sed -E 's/^php-([0-9.]+)-cli.*/\1/' | sort -uV)
  if [[ $req == latest ]]; then ver=$(tail -1 <<<"$vers")
  else ver=$(grep -E "^${req//./\\.}(\.|$)" <<<"$vers" | tail -1); fi
  [[ -n $ver ]] || { kz_err "Versi PHP '$req' tidak ditemukan"; return 1; }
  d="$KZ_RT/php/$ver"
  kz_extract_tar "$base/php-$ver-cli-linux-$KZ_ARCH.tar.gz" "$d" z 0 || return 1
  mkdir -p "$d/bin"; mv "$d/php" "$d/bin/php"; chmod +x "$d/bin/php"
  kz_finish php "$ver" "$req"; KZ_KEY="$ver"
}

kz_install_rust() {
  local req="$1" d="$KZ_RT/rust" ri
  export RUSTUP_HOME="$d/_rustup" CARGO_HOME="$d/_cargo"
  mkdir -p "$d"
  if [[ ! -x $CARGO_HOME/bin/rustup ]]; then
    ri="$KZ_CACHE/rustup-init"
    curl -fsSL --retry 3 -o "$ri" "https://static.rust-lang.org/rustup/dist/$KZ_ARCH-unknown-linux-gnu/rustup-init" || return 1
    chmod +x "$ri"
    "$ri" -y --no-modify-path --profile minimal --default-toolchain none || return 1
    rm -f "$ri"
  fi
  "$CARGO_HOME/bin/rustup" toolchain install "$req" --profile minimal -c rustfmt -c clippy --no-self-update \
    || "$CARGO_HOME/bin/rustup" toolchain install "$req" --profile minimal --no-self-update || return 1
  kz_finish rust "$req" "$req"; KZ_KEY="$req"
  rm -f "$d/$req/.baked"       # versi ini sekarang terpasang di volume (bukan dari image)
}

# ── kz_install <runtime> [versi] [force] ──────────────────────
kz_install() {
  local rt="$1" req force="${3:-0}"
  req=$(kz_req "$rt" "${2:-}")
  KZ_KEY=
  if [[ $force != 1 ]] && KZ_KEY=$(kz_local_match "$rt" "$req"); then return 0; fi
  KZ_KEY=
  command -v curl >/dev/null || { kz_err "curl tidak ditemukan"; return 1; }
  kz_info "Memasang $(kz_label "$rt") $req ..."
  if "kz_install_$rt" "$req" && [[ -n $KZ_KEY ]]; then
    kz_ok "$(kz_label "$rt") $KZ_KEY terpasang"
    return 0
  fi
  kz_err "Gagal memasang $(kz_label "$rt") $req"
  KZ_KEY=; return 1
}

# ── hapus versi ───────────────────────────────────────────────
kz_remove() {
  local rt="$1" req="$2" key
  key=$(kz_local_match "$rt" "$(kz_req "$rt" "$req")") || { kz_err "$(kz_label "$rt") $req tidak terpasang"; return 1; }
  if [[ $rt == rust ]]; then
    RUSTUP_HOME="$KZ_RT/rust/_rustup" CARGO_HOME="$KZ_RT/rust/_cargo" "$KZ_RT/rust/_cargo/bin/rustup" toolchain uninstall "$key" 2>/dev/null
  fi
  rm -rf "${KZ_RT:?}/$rt/$key"
  rm -f "$KZ_RT/$rt"/.alias-* 2>/dev/null
  [[ $(kz_active_get "$rt") == "$key" ]] && kz_active_unset "$rt"
  kz_ok "$(kz_label "$rt") $key dihapus"
}

# ── muat environment (PATH + variabel) dari runtime aktif ─────
kz_load_env() {
  local rt key d p=""
  export NPM_CONFIG_PREFIX="$KZ_HOME/npm-global"
  for rt in $KZ_RUNTIMES; do
    key=$(kz_active_get "$rt")
    [[ -n $key && -f $KZ_RT/$rt/$key/.kz-installed ]] || continue
    d="$KZ_RT/$rt/$key"
    case "$rt" in
      nodejs) p+="$d/bin:"
              export NPM_CONFIG_UPDATE_NOTIFIER=false NPM_CONFIG_FUND=false ;;
      bun)    export BUN_INSTALL="$KZ_HOME/bun"
              p+="$d/bin:$BUN_INSTALL/bin:" ;;
      deno)   export DENO_DIR="$KZ_HOME/deno/cache" DENO_INSTALL_ROOT="$KZ_HOME/deno"
              p+="$d/bin:$DENO_INSTALL_ROOT/bin:" ;;
      python) export PIP_BREAK_SYSTEM_PACKAGES=1 PYTHONUNBUFFERED=1 PIP_DISABLE_PIP_VERSION_CHECK=1
              p+="$d/bin:" ;;
      go)     export GOROOT="$d" GOPATH="$KZ_HOME/go"
              p+="$d/bin:$GOPATH/bin:" ;;
      php)    export PHPRC="$KZ_HOME/php" COMPOSER_HOME="$KZ_HOME/composer"
              mkdir -p "$PHPRC"
              [[ -f $PHPRC/php.ini ]] || printf 'memory_limit=512M\ndisplay_errors=On\nerror_reporting=E_ALL\ndate.timezone=%s\n' "${TZ:-UTC}" > "$PHPRC/php.ini"
              p+="$d/bin:$COMPOSER_HOME/vendor/bin:" ;;
      rust)   export CARGO_HOME="$KZ_RT/rust/_cargo" RUSTUP_TOOLCHAIN="$key"
              if [[ -f $d/.baked ]]; then        # toolchain dari image: RUSTUP_HOME read-only, cargo cache di volume
                export RUSTUP_HOME="$KZ_BAKED_RT/rust/_rustup"
                p+="$KZ_BAKED_RT/rust/_cargo/bin:$CARGO_HOME/bin:"
              else
                export RUSTUP_HOME="$KZ_RT/rust/_rustup"
                p+="$CARGO_HOME/bin:"
              fi ;;
    esac
  done
  export PATH="${p}$KZ_HOME/npm-global/bin:$KZ_HOME/bin:$HOME/.local/bin:$KZ_BASE_PATH"
}

# ── kz_use <runtime> [versi] [force] — pasang bila perlu & aktifkan ──
kz_use() {
  local rt
  rt=$(kz_norm "${1:-}") || { kz_err "Runtime tidak dikenal: '${1:-}' (nodejs bun deno python go php rust)"; return 1; }
  kz_install "$rt" "${2:-}" "${3:-0}" || return 1
  kz_active_set "$rt" "$KZ_KEY"
  kz_auto_unmark "$rt"
  kz_load_env
  [[ $rt == php ]] && kz_composer_ensure
  return 0
}

# pilihan otomatis (default image) vs pilihan manual user
kz_auto_is()     { grep -qx "$1" "$KZ_HOME/active.auto" 2>/dev/null; }
kz_auto_mark()   { kz_auto_is "$1" || echo "$1" >> "$KZ_HOME/active.auto"; }
kz_auto_unmark() { [[ -f $KZ_HOME/active.auto ]] && sed -i "/^$1\$/d" "$KZ_HOME/active.auto"; return 0; }
kz_use_auto()    { kz_use "$@" && kz_auto_mark "$(kz_norm "$1")"; }

# ── runtime ter-bake di image ─────────────────────────────────
kz_baked_default() { grep -E "^$1=" "$KZ_BAKED_HOME/defaults" 2>/dev/null | tail -1 | cut -d= -f2-; }

kz_link_baked() { # symlink semua versi ter-bake ke volume (tanpa menyalin data)
  [[ -d $KZ_BAKED_RT ]] || return 0
  local rt d key v
  for rt in $KZ_RUNTIMES; do
    [[ -d $KZ_BAKED_RT/$rt ]] || continue
    mkdir -p "$KZ_RT/$rt"
    for d in "$KZ_BAKED_RT/$rt"/*/; do
      d="${d%/}"; key="${d##*/}"
      [[ $key == _* || ! -f $d/.kz-installed ]] && continue
      if [[ $rt == rust ]]; then
        mkdir -p "$KZ_RT/rust/$key"; touch "$KZ_RT/rust/$key/.kz-installed"
        [[ -x $KZ_RT/rust/_rustup/toolchains/$key-x86_64-unknown-linux-gnu/bin/rustc ]] || touch "$KZ_RT/rust/$key/.baked"
      elif [[ ! -e $KZ_RT/$rt/$key ]]; then
        ln -s "$d" "$KZ_RT/$rt/$key"
      fi
    done
    for v in "$KZ_BAKED_RT/$rt"/.alias-*; do [[ -f $v ]] && cp -f "$v" "$KZ_RT/$rt/"; done
  done
  # symlink rusak (versi lama sudah dihapus dari image)
  for d in "$KZ_RT"/*/*; do [[ -L $d && ! -e $d ]] && rm -f "$d"; done
  return 0
}

# ── kz_update <runtime> — resolve ulang alias (latest/lts/stable) ──
kz_update() {
  local rt key req
  rt=$(kz_norm "${1:-}") || { kz_err "Runtime tidak dikenal: '${1:-}'"; return 1; }
  key=$(kz_active_get "$rt")
  req="${2:-$(kz_default_ver "$rt")}"
  kz_use "$rt" "$req" 1
}

# ── Composer (versi dari COMPOSER_VERSION) ────────────────────
kz_composer_ensure() {
  local v="${COMPOSER_VERSION:-latest}" stamp="$KZ_HOME/composer.ver" url b="https://getcomposer.org"
  command -v php >/dev/null || return 1
  [[ -x $KZ_HOME/bin/composer && "$(cat "$stamp" 2>/dev/null)" == "$v" ]] && return 0
  case "${v,,}" in
    latest|stable|"") url="$b/download/latest-stable/composer.phar" ;;
    lts)              url="$b/download/latest-2.2.x/composer.phar" ;;
    1|2)              url="$b/download/latest-$v.x/composer.phar" ;;
    snapshot|preview) url="$b/composer.phar" ;;
    *)                url="$b/download/${v#v}/composer.phar" ;;
  esac
  mkdir -p "$KZ_HOME/bin"
  if curl -fsSL --retry 3 -o "$KZ_HOME/bin/composer.phar.new" "$url"; then
    mv "$KZ_HOME/bin/composer.phar.new" "$KZ_HOME/bin/composer.phar"
    printf '#!/bin/sh\nexec php "$(dirname "$0")/composer.phar" "$@"\n' > "$KZ_HOME/bin/composer"
    chmod +x "$KZ_HOME/bin/composer"; echo "$v" > "$stamp"
    kz_ok "Composer $v siap"
  else
    rm -f "$KZ_HOME/bin/composer.phar.new"; kz_warn "Composer $v gagal diunduh (PHP tetap aktif)"; return 1
  fi
}

# ── pasang runtime otomatis saat perintahnya dipakai ──────────
kz_cmd_runtime() {
  case "$1" in
    bun|bunx) echo bun ;;
    deno) echo deno ;;
    python|python3|pip|pip3) echo python ;;
    go|gofmt) echo go ;;
    php|composer) echo php ;;
    cargo|rustc|rustup|rustfmt|cargo-clippy|clippy-driver) echo rust ;;
  esac   # nodejs: sudah tersedia di image
}
kz_rt_var() {
  case "$1" in nodejs) echo NODE_VERSION ;; bun) echo BUN_VERSION ;; deno) echo DENO_VERSION ;; python) echo PYTHON_VERSION ;;
    go) echo GO_VERSION ;; php) echo PHP_VERSION ;; rust) echo RUST_VERSION ;; esac
}
kz_ensure_line() { # kz_ensure_line "<baris perintah>"
  local w prev="" first=1 rt var ver base
  for w in $1; do
    if (( first )) || [[ $prev == "&&" || $prev == "||" || $prev == ";" || $prev == "|" ]]; then
      base="${w##*/}"; rt=$(kz_cmd_runtime "$base")
      if [[ -n $rt && -z $(kz_active_get "$rt") ]]; then
        var=$(kz_rt_var "$rt"); ver="${!var:-}"
        kz_info "$(kz_label "$rt") belum aktif — dipasang otomatis (${ver:-versi terbaru})"
        kz_use "$rt" "$ver" || return 1
      fi
    fi
    first=0; prev="$w"
  done
  return 0
}
