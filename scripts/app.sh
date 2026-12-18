#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────
#  KzHOST — manajemen aplikasi: startup command, git, deps, proses
# ──────────────────────────────────────────────────────────────
# shellcheck source=runtimes.sh
[[ -n ${KZ_VERSION:-} ]] || source "$(dirname "${BASH_SOURCE[0]}")/runtimes.sh"

KZ_PIDFILE="$KZ_RUN/app.pid"
KZ_ENVFILE="$KZ_HOME/env"
KZ_STARTFILE="$KZ_HOME/startup"
KZ_APP_RC=""

# ── env kustom (kz env set KEY VALUE) ─────────────────────────
kz_env_load() {
  local e kv
  if [[ -s $KZ_ENVFILE ]]; then set -a; source "$KZ_ENVFILE"; set +a; fi
  if [[ -n ${CUSTOM_ENVIRONMENT_VARIABLES:-} ]]; then
    IFS=';' read -ra kv <<<"$CUSTOM_ENVIRONMENT_VARIABLES"
    for e in "${kv[@]}"; do [[ $e == [A-Za-z_]*=* ]] && export "$e"; done
  fi
  return 0
}

kz_env_set() {
  local k="$1" v="$2" t
  [[ $k =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || { kz_err "Nama variabel tidak valid: $k"; return 1; }
  touch "$KZ_ENVFILE"
  t=$(grep -vE "^$k=" "$KZ_ENVFILE")
  { [[ -n $t ]] && echo "$t"; printf '%s=%q\n' "$k" "$v"; } > "$KZ_ENVFILE"
  export "$k=$v"
  kz_ok "$k disimpan"
}

kz_env_unset() {
  local t
  [[ -f $KZ_ENVFILE ]] || return 0
  t=$(grep -vE "^$1=" "$KZ_ENVFILE")
  if [[ -n $t ]]; then echo "$t" > "$KZ_ENVFILE"; else : > "$KZ_ENVFILE"; fi
  unset "$1"; kz_ok "$1 dihapus"
}

# ── startup command ───────────────────────────────────────────
# Runtime proyek: dari perintah startup eksplisit, atau dari file proyek
kz_detect_rt() {
  cd "$KZ_WORKDIR" 2>/dev/null || { echo nodejs; return; }
  if   [[ -f bun.lock || -f bun.lockb ]]; then echo bun
  elif [[ -f deno.json || -f deno.jsonc ]]; then echo deno
  elif [[ -f package.json ]]; then echo nodejs
  elif [[ -f requirements.txt || -f pyproject.toml || -f main.py || -f app.py || -f bot.py ]]; then echo python
  elif [[ -f go.mod || -f main.go ]]; then echo go
  elif [[ -f composer.json || -f artisan || -f index.php ]]; then echo php
  elif [[ -f Cargo.toml ]]; then echo rust
  else echo nodejs; fi
}

kz_primary() {
  local cmd w rt
  if [[ -s $KZ_STARTFILE ]]; then cmd=$(<"$KZ_STARTFILE"); else cmd="${STARTUP_CMD:-}"; fi
  w="${cmd%% *}"; w="${w##*/}"
  case "$w" in
    node|npm|npx|yarn|pnpm|pm2|nodemon) echo nodejs; return ;;
  esac
  rt=$(kz_cmd_runtime "$w")
  case "$w" in uv|uvx) rt=python ;; esac
  [[ -n $rt ]] && { echo "$rt"; return; }
  kz_detect_rt
}

kz_autodetect() {
  local rt f; rt=$(kz_detect_rt)
  cd "$KZ_WORKDIR" 2>/dev/null || return 1
  case "$rt" in
    nodejs)
      if [[ -f package.json ]] && jq -e '.scripts.start' package.json >/dev/null 2>&1; then echo "npm start"; return; fi
      for f in index.js app.js main.js server.js bot.js index.mjs index.cjs; do [[ -f $f ]] && { echo "node $f"; return; }; done ;;
    bun)
      if [[ -f package.json ]] && jq -e '.scripts.start' package.json >/dev/null 2>&1; then echo "bun run start"; return; fi
      for f in index.ts index.js src/index.ts main.ts app.ts server.ts; do [[ -f $f ]] && { echo "bun run $f"; return; }; done ;;
    deno)
      for f in deno.json deno.jsonc; do
        [[ -f $f ]] && grep -q '"start"' "$f" && { echo "deno task start"; return; }
      done
      for f in main.ts index.ts mod.ts main.js index.js; do [[ -f $f ]] && { echo "deno run -A $f"; return; }; done ;;
    python)
      for f in main.py app.py bot.py index.py run.py server.py; do [[ -f $f ]] && { echo "python $f"; return; }; done ;;
    go)   [[ -f go.mod ]] && { echo "go run ."; return; }
          [[ -f main.go ]] && { echo "go run main.go"; return; } ;;
    php)  [[ -f artisan ]] && { echo "php artisan serve --host=0.0.0.0 --port={{PORT}}"; return; }
          [[ -f index.php || -d public ]] && { echo "php -S 0.0.0.0:{{PORT}}$([[ -d public ]] && echo ' -t public')"; return; } ;;
    rust) [[ -f Cargo.toml ]] && { echo "cargo run --release"; return; } ;;
  esac
  return 1
}

kz_startup_get() {
  if [[ -s $KZ_STARTFILE ]]; then cat "$KZ_STARTFILE"
  elif [[ -n ${STARTUP_CMD:-} ]]; then printf '%s\n' "$STARTUP_CMD"
  else kz_autodetect; fi
}

kz_startup_set() { printf '%s\n' "$*" > "$KZ_STARTFILE"; kz_ok "Startup command disimpan: $*"; }
kz_startup_reset() { rm -f "$KZ_STARTFILE"; kz_ok "Startup command kembali ke default egg / auto-detect"; }

# Pterodactyl-style: {{VAR}} → ${VAR}
kz_expand() { sed -e 's/{{/${/g' -e 's/}}/}/g' <<<"$1"; }

# ── git ───────────────────────────────────────────────────────
kz_git_identity() {
  command -v git >/dev/null || return 0
  [[ -n ${GIT_USERNAME:-} ]] && git config --global user.name "$GIT_USERNAME"
  [[ -n ${GIT_EMAIL:-} ]]    && git config --global user.email "$GIT_EMAIL"
  return 0
}

# kz_git_sync [clone-only]
kz_git_sync() {
  [[ -n ${GIT_REPO:-} ]] || return 0
  command -v git >/dev/null || { kz_warn "git tidak tersedia"; return 0; }
  local url="$GIT_REPO" br="${GIT_BRANCH:-}" auth=""
  [[ $url == *.git || $url != http* ]] || url+=".git"
  if [[ -n ${GIT_ACCESS_TOKEN:-} && $url == https://* ]]; then
    auth="${GIT_USERNAME:+$GIT_USERNAME:}$GIT_ACCESS_TOKEN@"
    url="https://$auth${url#https://}"
  fi
  cd "$KZ_WORKDIR" || return 1
  if [[ -d .git ]]; then
    if [[ ${1:-} != clone-only && ${AUTO_UPDATE:-1} == 1 ]]; then
      kz_info "git pull ..."
      git remote set-url origin "$url" 2>/dev/null
      git pull --ff-only 2>&1 | sed -E 's#(https://)[^@/]+@#\1***@#g' || kz_warn "git pull gagal (ada perubahan lokal?)"
    fi
  else
    kz_info "Mengkloning repository ..."
    git init -q . && git remote add origin "$url" || return 1
    mkdir -p .git/info; echo ".kzhost/" >> .git/info/exclude
    if [[ -z $br ]]; then
      br=$(git ls-remote --symref origin HEAD 2>/dev/null | awk '/^ref:/{sub("refs/heads/","",$2); print $2; exit}')
      br="${br:-main}"
    fi
    if git fetch -q --depth=1 origin "$br" && git checkout -q -f -B "$br" "origin/$br" 2>/dev/null \
       || git checkout -q -f -B "$br" FETCH_HEAD; then
      git branch -q --set-upstream-to="origin/$br" "$br" 2>/dev/null
      kz_ok "Repository siap (branch $br)"
    else
      kz_err "Gagal kloning. Periksa GIT_REPO / GIT_ACCESS_TOKEN / GIT_BRANCH."
      rm -rf .git; return 1
    fi
  fi
  return 0
}

# ── dependensi ────────────────────────────────────────────────
kz_install_deps() {
  local rt; rt=$(kz_primary)
  cd "$KZ_WORKDIR" || return 1
  case "$rt" in
    nodejs)
      [[ -n ${PACKAGES:-} ]] && { kz_info "npm install $PACKAGES"; npm install --no-audit $PACKAGES; }
      [[ -f package.json ]] && { kz_info "npm install"; npm install --no-audit; } ;;
    bun)
      [[ -n ${PACKAGES:-} ]] && { kz_info "bun add $PACKAGES"; bun add $PACKAGES; }
      [[ -f package.json ]] && { kz_info "bun install"; bun install; } ;;
    deno)
      [[ -f deno.json || -f deno.jsonc ]] && command -v deno >/dev/null && deno install 2>/dev/null ;;
    python)
      [[ -n ${PACKAGES:-} ]] && { kz_info "pip install $PACKAGES"; pip install -q $PACKAGES; }
      [[ -f requirements.txt ]] && { kz_info "pip install -r requirements.txt"; pip install -q -r requirements.txt; } ;;
    go)
      [[ -n ${PACKAGES:-} ]] && { kz_info "go get $PACKAGES"; go get $PACKAGES; }
      [[ -f go.mod ]] && { kz_info "go mod download"; go mod download; } ;;
    php)
      [[ -n ${PACKAGES:-} ]] && { kz_info "composer require $PACKAGES"; composer require --no-interaction $PACKAGES; }
      [[ -f composer.json ]] && { kz_info "composer install"; composer install --no-interaction --no-dev; } ;;
    rust)
      [[ -n ${PACKAGES:-} ]] && { kz_info "cargo install $PACKAGES"; cargo install $PACKAGES; }
      [[ -f Cargo.toml ]] && { kz_info "cargo fetch"; cargo fetch; } ;;
  esac
  return 0
}

kz_prepare() {
  kz_git_sync
  kz_env_load
  kz_vault_load
  kz_ensure_line "$(kz_primary_cmd)"
  [[ ${INSTALL_DEPS:-1} == 1 ]] && kz_install_deps
  return 0
}

kz_primary_cmd() { # kata pertama perintah deps = runtime proyek
  case "$(kz_primary)" in nodejs) echo node ;; bun) echo bun ;; deno) echo deno ;; python) echo python ;; go) echo go ;; php) echo php ;; rust) echo cargo ;; esac
}

# ── proses aplikasi ───────────────────────────────────────────
kz_app_pid() { [[ -f $KZ_PIDFILE ]] && cat "$KZ_PIDFILE"; }

kz_app_state() { # R / Z / kosong
  local pid; pid=$(kz_app_pid) || return 0
  [[ -n $pid ]] || return 0
  sed -E 's/^.*\) (.).*$/\1/' "/proc/$pid/stat" 2>/dev/null
}

kz_app_running() { local s; s=$(kz_app_state); [[ -n $s && $s != Z ]]; }

# Panggil berkala: deteksi aplikasi yang sudah berhenti. return 0 = baru saja berhenti.
kz_app_poll() {
  local pid s
  [[ -f $KZ_PIDFILE ]] || return 1
  pid=$(<"$KZ_PIDFILE"); s=$(kz_app_state)
  if [[ -z $s || $s == Z ]]; then
    wait "$pid" 2>/dev/null; KZ_APP_RC=$?
    [[ $KZ_APP_RC == 127 ]] && KZ_APP_RC=0
    rm -f "$KZ_PIDFILE"
    return 0
  fi
  return 1
}

# kz_app_start [fg]  — fg: stdin console diteruskan ke aplikasi & menunggu sampai selesai
kz_app_start() {
  local mode="${1:-bg}" cmd exp pid
  if kz_app_running; then kz_warn "Aplikasi sudah berjalan (PID $(kz_app_pid)). Pakai 'restart' atau 'stop'."; return 1; fi
  rm -f "$KZ_PIDFILE"
  kz_prepare || return 1
  cmd=$(kz_startup_get)
  if [[ -z $cmd ]]; then
    kz_err "Startup command kosong dan tidak ada file yang dikenali."
    kz_info "Atur dengan:  startup set <perintah>   contoh:  startup set node index.js"
    return 1
  fi
  exp=$(kz_expand "$cmd")
  kz_ensure_line "$exp" || { kz_err "Runtime untuk perintah ini gagal dipasang"; return 1; }
  kz_info "Menjalankan: ${C_YELLOW}${exp}${C_RESET}"
  if [[ $mode == fg ]]; then
    setsid bash -c 'cd "$1" && eval "$2"' kzapp "$KZ_WORKDIR" "$exp" <&0 &
  else
    setsid bash -c 'cd "$1" && eval "$2"' kzapp "$KZ_WORKDIR" "$exp" </dev/null &
  fi
  pid=$!
  echo "$pid" > "$KZ_PIDFILE"
  if [[ $mode == fg ]]; then
    while kz_app_running; do wait "$pid" 2>/dev/null; done
    kz_app_poll
    kz_info "Aplikasi berhenti (exit code ${KZ_APP_RC:-0})"
  else
    kz_ok "Aplikasi berjalan di background (PID $pid) — ketik 'cancel' / 'restart' / 'status'"
  fi
  kz_notify_bg "▶️ $(kz_server_label): aplikasi dijalankan ($exp)"
}

kz_app_signal() { # <SIG>  — kirim ke seluruh process group aplikasi
  local pid; pid=$(kz_app_pid) || return 1
  kill "-$1" -- "-$pid" 2>/dev/null || kill "-$1" "$pid" 2>/dev/null
}

kz_app_stop() {
  local pid i t="${STOP_TIMEOUT:-15}"
  if ! kz_app_running; then
    if kz_in_repl; then kz_app_poll >/dev/null; rm -f "$KZ_PIDFILE"; fi
    kz_warn "Tidak ada aplikasi yang berjalan."; return 0
  fi
  pid=$(kz_app_pid)
  kz_info "Menghentikan aplikasi (PID $pid) ..."
  kz_app_signal TERM
  for ((i = 0; i < t * 5; i++)); do kz_app_running || break; sleep 0.2; done
  if kz_app_running; then kz_warn "Tidak merespon, memaksa berhenti (SIGKILL)"; kz_app_signal KILL; sleep 0.3; fi
  if kz_in_repl; then kz_app_poll >/dev/null; rm -f "$KZ_PIDFILE"; fi
  kz_ok "Aplikasi dihentikan"
}

kz_app_restart() { kz_app_stop; kz_app_start "${1:-bg}"; }

kz_app_status() {
  local cmd pid
  cmd=$(kz_startup_get)
  if kz_app_running; then
    pid=$(kz_app_pid)
    printf '%s●%s Aplikasi  : %sBERJALAN%s (PID %s, uptime %s)\n' "$C_GREEN" "$C_RESET" "$C_GREEN" "$C_RESET" "$pid" "$(ps -o etime= -p "$pid" 2>/dev/null | tr -d ' ')"
  else
    printf '%s●%s Aplikasi  : %sBERHENTI%s\n' "$C_RED" "$C_RESET" "$C_YELLOW" "$C_RESET"
  fi
  printf '  Startup   : %s\n' "${cmd:-<belum diatur>}"
}
