#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────
#  KzHOST (KazamaHOST) — shared library
#  https://github.com/kazamaofficial-git/KazamaEgg-Multi-Runtime
# ──────────────────────────────────────────────────────────────
# shellcheck disable=SC2034

KZ_VERSION="1.0.0"
KZ_ROOT="${KZ_ROOT:-/opt/kzhost}"
KZ_WORKDIR="${KZ_WORKDIR:-/home/container}"
KZ_HOME="${KZ_HOME:-$KZ_WORKDIR/.kzhost}"
KZ_RT="$KZ_HOME/rt"
KZ_LOG="$KZ_HOME/logs"
KZ_RUN="$KZ_HOME/run"
KZ_CACHE="$KZ_HOME/cache"
mkdir -p "$KZ_RT" "$KZ_LOG" "$KZ_RUN" "$KZ_CACHE" 2>/dev/null

KZ_BASE_PATH="${KZ_BASE_PATH:-$PATH}"
export KZ_BASE_PATH KZ_HOME

KZ_RUNTIMES="nodejs bun deno python go php rust"
# runtime yang sudah dipasang di dalam image (read-only), di-link ke volume saat boot
KZ_BAKED_HOME="${KZ_BAKED_HOME:-/opt/kzhost/baked}"
KZ_BAKED_RT="$KZ_BAKED_HOME/rt"

# true bila dipanggil dari proses shell interaktif KzHOST (boot.sh)
kz_in_repl() { [[ -f "$KZ_RUN/repl.pid" && "$(<"$KZ_RUN/repl.pid")" == "$$" ]]; }

# ── colors ────────────────────────────────────────────────────
if [[ -z "${NO_COLOR:-}" ]]; then
  C_RESET=$'\e[0m'; C_BOLD=$'\e[1m'; C_DIM=$'\e[2m'
  C_RED=$'\e[1;31m'; C_GREEN=$'\e[1;32m'; C_YELLOW=$'\e[1;33m'
  C_BLUE=$'\e[1;34m'; C_CYAN=$'\e[1;36m'; C_WHITE=$'\e[1;37m'; C_GRAY=$'\e[0;90m'
else
  C_RESET=; C_BOLD=; C_DIM=; C_RED=; C_GREEN=; C_YELLOW=; C_BLUE=; C_CYAN=; C_WHITE=; C_GRAY=
fi

kz_info() { printf '%s[kzhost]%s %s\n' "$C_CYAN" "$C_RESET" "$*"; }
kz_ok()   { printf '%s[kzhost]%s %s✔%s %s\n' "$C_CYAN" "$C_RESET" "$C_GREEN" "$C_RESET" "$*"; }
kz_warn() { printf '%s[kzhost]%s %s!%s %s\n' "$C_CYAN" "$C_RESET" "$C_YELLOW" "$C_RESET" "$*"; }
kz_err()  { printf '%s[kzhost]%s %s✘%s %s\n' "$C_CYAN" "$C_RESET" "$C_RED" "$C_RESET" "$*" >&2; }

# ── arsitektur ────────────────────────────────────────────────
case "$(uname -m)" in
  x86_64|amd64)  KZ_ARCH=x86_64;  KZ_ARCH_NODE=x64;   KZ_ARCH_GO=amd64; KZ_ARCH_BUN=x64 ;;
  aarch64|arm64) KZ_ARCH=aarch64; KZ_ARCH_NODE=arm64; KZ_ARCH_GO=arm64; KZ_ARCH_BUN=aarch64 ;;
  *)             KZ_ARCH=$(uname -m); KZ_ARCH_NODE=$KZ_ARCH; KZ_ARCH_GO=$KZ_ARCH; KZ_ARCH_BUN=$KZ_ARCH ;;
esac

# ── nama & alias runtime ──────────────────────────────────────
kz_norm() {
  case "${1,,}" in
    node|nodejs|node.js|js) echo nodejs ;;
    bun|bunjs)              echo bun ;;
    deno)                   echo deno ;;
    py|py3|python|python3)  echo python ;;
    go|golang)              echo go ;;
    php)                    echo php ;;
    rust|rs|cargo|rustc)    echo rust ;;
    *) return 1 ;;
  esac
}

kz_label() {
  case "$1" in
    nodejs) echo NodeJS ;; bun) echo Bun ;; deno) echo Deno ;;
    python) echo Python ;; go) echo Go ;; php) echo PHP ;; rust) echo Rust ;;
  esac
}

kz_default_ver() {
  case "$1" in nodejs) echo lts ;; rust) echo stable ;; *) echo latest ;; esac
}

# kz_req <runtime> <versi-yang-diminta> → versi permintaan yang sudah dinormalisasi
kz_req() {
  local rt="$1" r="${2,,}"
  r="${r#v}"
  case "$r" in
    ""|default)     r=$(kz_default_ver "$rt") ;;
    current|newest) r=latest ;;
    stable)         [[ $rt == rust ]] || r=latest ;;
    lts)            [[ $rt == nodejs ]] || r=latest ;;
  esac
  [[ $rt == rust && $r == latest ]] && r=stable
  echo "$r"
}

# ── daftar & pencocokan versi terinstall (tanpa internet) ─────
kz_installed_list() {
  local d="$KZ_RT/$1" x
  [[ -d $d ]] || return 0
  for x in "$d"/*/; do
    [[ -f "${x}.kz-installed" ]] || continue
    x="${x%/}"; echo "${x##*/}"
  done | sort -V
}

kz_local_match() {
  local rt="$1" req="$2" d="$KZ_RT/$1" v
  case "$req" in
    latest|lts)
      if [[ -f $d/.alias-$req ]]; then
        v=$(<"$d/.alias-$req")
        [[ -f $d/$v/.kz-installed ]] && { echo "$v"; return 0; }
      fi
      return 1 ;;
  esac
  [[ -f $d/$req/.kz-installed ]] && { echo "$req"; return 0; }
  v=$(kz_installed_list "$rt" | grep -E "^${req//./\\.}(\.|$)" | tail -1)
  [[ -n $v ]] && { echo "$v"; return 0; }
  return 1
}

kz_finish() { # <rt> <key> <req>
  mkdir -p "$KZ_RT/$1/$2"
  touch "$KZ_RT/$1/$2/.kz-installed"
  case "$3" in latest|lts) echo "$2" > "$KZ_RT/$1/.alias-$3" ;; esac
}

# ── downloader ────────────────────────────────────────────────
kz_extract_tar() { # <url> <dest> <flag: J|z> [strip]
  local url="$1" dest="$2" flag="$3" strip="${4:-1}"
  mkdir -p "$(dirname "$dest")"
  rm -rf "$dest.partial"; mkdir -p "$dest.partial"
  if ! (set -o pipefail; curl -fsSL --retry 3 "$url" | tar "-x$flag" --strip-components="$strip" -C "$dest.partial"); then
    rm -rf "$dest.partial"; return 1
  fi
  rm -rf "$dest"; mv "$dest.partial" "$dest"
}

kz_extract_zip() { # <url> <dest>  (semua file zip → dest/bin, tanpa subfolder)
  local url="$1" dest="$2" tmp
  mkdir -p "$(dirname "$dest")" "$KZ_CACHE"
  tmp=$(mktemp -d "$KZ_CACHE/dl.XXXXXX")
  if ! curl -fsSL --retry 3 -o "$tmp/a.zip" "$url"; then rm -rf "$tmp"; return 1; fi
  rm -rf "$dest.partial"; mkdir -p "$dest.partial/bin"
  if ! unzip -q -j -o "$tmp/a.zip" -d "$dest.partial/bin"; then rm -rf "$tmp" "$dest.partial"; return 1; fi
  chmod +x "$dest.partial"/bin/* 2>/dev/null
  rm -rf "$tmp" "$dest"; mv "$dest.partial" "$dest"
}

kz_gh() { # GET GitHub API (opsional GITHUB_TOKEN)
  local args=(-fsSL --retry 3 -H "Accept: application/vnd.github+json")
  [[ -n ${GITHUB_TOKEN:-} ]] && args+=(-H "Authorization: Bearer $GITHUB_TOKEN")
  curl "${args[@]}" "$1"
}

kz_gh_resolve() { # <owner/repo> <tag-prefix> <req> → versi lengkap tanpa prefix
  local repo="$1" tp="$2" req="$3" json
  if [[ $req == latest ]]; then
    # lewat redirect (tanpa API, bebas rate-limit)
    local u
    u=$(curl -fsSLI --retry 3 -o /dev/null -w '%{url_effective}' "https://github.com/$repo/releases/latest") || return 1
    u="${u##*/tag/}"; u="${u#"$tp"}"; echo "$u"
    return
  fi
  if [[ $req =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then echo "$req"; return; fi
  json=$(kz_gh "https://api.github.com/repos/$repo/releases?per_page=100") || return 1
  jq -r --arg tp "$tp" --arg p "$req." \
    '[.[] | select(.prerelease==false and .draft==false) | .tag_name | ltrimstr($tp) | select(startswith($p))][0] // empty' <<<"$json"
}
