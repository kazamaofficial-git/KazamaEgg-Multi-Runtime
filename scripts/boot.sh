#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────
#  KzHOST — boot & shell interaktif (prompt: container@kzhost)
#  Dipanggil lewat perintah `kzhost` (startup egg)
# ──────────────────────────────────────────────────────────────
# `kzhost` adalah symlink → resolusikan ke lokasi asli skrip
KZ_SCRIPTS="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=commands.sh
if ! source "$KZ_SCRIPTS/commands.sh"; then
  echo "[kzhost] FATAL: gagal memuat $KZ_SCRIPTS/commands.sh" >&2
  exit 1
fi

export TERM="${TERM:-xterm-256color}"
export PORT="${PORT:-3000}"
KZ_STOPPING=0
KZ_ACTIVE_MTIME=0

shopt -s expand_aliases
alias ll='ls -lah --color=auto' la='ls -A --color=auto' ls='ls --color=auto' grep='grep --color=auto'

# ── aktifkan runtime: variabel *_VERSION > pilihan user (use) > default image (terbaru) ──
kz_boot_runtimes() {
  local pair rt var ver key
  kz_link_baked
  for pair in nodejs:NODE_VERSION bun:BUN_VERSION deno:DENO_VERSION python:PYTHON_VERSION go:GO_VERSION php:PHP_VERSION rust:RUST_VERSION; do
    rt="${pair%%:*}"; var="${pair##*:}"; ver="${!var:-}"
    if [[ -n $ver && ${ver,,} != none && ${ver,,} != auto ]]; then          # versi dipilih lewat panel
      kz_use "$rt" "$ver" || kz_warn "$(kz_label "$rt") $ver gagal dipasang — coba: use $rt <versi>"
    elif [[ -z $(kz_active_get "$rt") ]] || kz_auto_is "$rt"; then           # otomatis: default image / terbaru
      key=$(kz_baked_default "$rt")
      [[ -n $key ]] && kz_local_match "$rt" "$key" >/dev/null || key=$(kz_local_match "$rt" "$(kz_req "$rt" latest)" 2>/dev/null)
      [[ -n $key ]] && kz_use_auto "$rt" "$key" >/dev/null
    fi
  done
  [[ -n $(kz_active_get php) ]] && kz_composer_ensure
  [[ ${AUTO_UPDATE_PIP:-0} == 1 && -n $(kz_active_get python) ]] && { kz_info "Memperbarui pip ..."; python -m pip install -q --upgrade pip && kz_ok "pip $(pip --version | cut -d' ' -f2)"; }
  kz_load_env
}

# ── sinyal: Stop dari panel = hentikan app lalu keluar ────────
kz_on_signal() {
  KZ_STOPPING=1
  printf '\n'; kz_info "Sinyal berhenti diterima, mematikan server ..."
  kz_app_running && kz_app_stop
  command -v pm2 >/dev/null && pm2 kill >/dev/null 2>&1
  kz_bg_stop "$KZ_RUN/cloudflared.pid"
  if kz_notify_enabled; then
    kz_notify_telegram "🔴 $(kz_server_label): server berhenti"; kz_notify_discord "🔴 $(kz_server_label): server berhenti"
  fi
  rm -f "$KZ_RUN/repl.pid"
  exit 0
}

kz_shutdown() { kz_on_signal; }

kz_reload_if_changed() {
  local m; m=$(stat -c %Y "$KZ_HOME/active" 2>/dev/null || echo 0)
  if [[ $m != "$KZ_ACTIVE_MTIME" ]]; then KZ_ACTIVE_MTIME=$m; kz_load_env; fi
}

# Perintah KzHOST yang ditangani di dalam shell ini (bukan binary Linux biasa)
kz_is_cmd() {
  case "$1" in
    help|banner|sysinfo|refresh|neofetch|version|run|start|restart|cancel|status|startup|deps|pull|update|use|switch|nvm|\
    versions|available|remote|npm-update|update-npm|myip|ports|killport|free-port|tunnel|cf|cf-update|kuma|uptime-kuma|proxy|\
    nstat|ntop|bench|syscheck|mem|disk|clean-cache|protect-env|test-notify|vault|kz-vault|kazama-vault|kazama-lock|kz-lock|\
    pm2-save|pm2-list|cls|reload) return 0 ;;
    install|remove|uninstall) kz_norm "${2:-}" >/dev/null 2>&1 ;;
    clean) [[ ${2:-} == cache ]] ;;
    env)   [[ ${2:-} =~ ^(set|unset|list)$ ]] ;;
    ip)    [[ -z ${2:-} ]] ;;
    *)     return 1 ;;
  esac
}

kz_exec() {
  local line="$1" first rest
  first="${line%%[[:space:]]*}"
  rest="${line#"$first"}"; rest="${rest#"${rest%%[![:space:]]*}"}"
  case "$first" in
    exit|quit|logout|shutdown|poweroff|stop) kz_shutdown ;;
    reload) kz_load_env; kz_ok "Environment dimuat ulang"; return ;;
    ssh) [[ -z $rest ]] && { kz_info "Akses SSH: ${C_YELLOW}Coming Soon${C_RESET}"; return; } ;;
  esac
  if kz_is_cmd "$first" ${rest%% *}; then
    eval "kz_cmd $line"
  else
    kz_ensure_line "$line" || return 1     # pasang python/go/php/rust/bun/deno bila dipakai pertama kali
    eval "$line"
  fi
}

kz_prompt() {
  local d="$PWD"; [[ $d == "$KZ_WORKDIR" ]] && d="~"; [[ $d == "$KZ_WORKDIR"/* ]] && d="~${d#"$KZ_WORKDIR"}"
  printf '%scontainer@kzhost%s:%s%s%s$ ' "$C_GREEN" "$C_RESET" "$C_BLUE" "$d" "$C_RESET"
}

kz_repl() {
  local line shown=0 rc
  while true; do
    (( shown )) || { kz_prompt; shown=1; }
    if IFS= read -r -t 1 line; then
      shown=0
      [[ -n ${line//[[:space:]]/} ]] || continue
      kz_exec "$line"
      kz_reload_if_changed
    else
      rc=$?
      if (( rc > 128 )); then                       # timeout 1 detik → cek aplikasi
        if kz_app_poll; then
          printf '\n'; kz_info "Aplikasi berhenti (exit code ${KZ_APP_RC:-0})"
          if [[ ${KZ_APP_RC:-0} != 0 ]]; then kz_notify_bg "⛔ $(kz_server_label): aplikasi crash/berhenti (exit ${KZ_APP_RC})"
          else kz_notify_bg "⏹️ $(kz_server_label): aplikasi berhenti (exit 0)"; fi
          if [[ ${EXIT_WITH_APP:-0} == 1 ]]; then rm -f "$KZ_RUN/repl.pid"; exit "${KZ_APP_RC:-0}"; fi
          shown=0
        fi
      else                                          # EOF: stdin ditutup
        while kz_app_running; do sleep 1; done
        exit 0
      fi
    fi
  done
}

kz_main() {
  trap kz_on_signal TERM INT HUP
  cd "$KZ_WORKDIR" 2>/dev/null || cd /
  echo $$ > "$KZ_RUN/repl.pid"
  kz_proxy_apply
  kz_env_load
  kz_git_identity
  kz_git_sync clone-only
  kz_boot_runtimes
  kz_net_boot
  kz_kuma_boot
  command -v pm2 >/dev/null && [[ -s $HOME/.pm2/dump.pm2 ]] && pm2 resurrect >/dev/null 2>&1
  kz_banner
  kz_notify_bg "🟢 $(kz_server_label): server online"
  if [[ ${AUTO_START:-0} == 1 ]]; then kz_app_start bg; fi
  kz_reload_if_changed
  kz_repl
}

kz_main "$@"
