#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────
#  KzHOST — jaringan & layanan: tunnel, subdomain kazamahost.web.id,
#  custom domain (Cloudflare Tunnel token), Uptime Kuma, nvm
# ──────────────────────────────────────────────────────────────
# shellcheck source=tools.sh
[[ -n ${KZ_VERSION:-} ]] || source "$(dirname "${BASH_SOURCE[0]}")/tools.sh"

KZ_BASE_DOMAIN="${KZ_BASE_DOMAIN:-kazamahost.web.id}"
KZ_CF_DIR="$KZ_HOME/cf"

# ── util proses background (pidfile) ──────────────────────────
kz_pid_alive() { [[ -f $1 ]] && kill -0 "$(<"$1")" 2>/dev/null; }
kz_bg_start() { # <pidfile> <logfile> cmd...
  local pf="$1" lf="$2"; shift 2
  mkdir -p "$(dirname "$pf")" "$(dirname "$lf")"
  setsid "$@" >>"$lf" 2>&1 </dev/null &
  echo $! > "$pf"
}
kz_bg_stop() { kz_pid_alive "$1" && { kill -TERM -- "-$(<"$1")" 2>/dev/null || kill -TERM "$(<"$1")" 2>/dev/null; }; rm -f "$1"; }

# ── tunnel ────────────────────────────────────────────────────
kz_tunnel_url() { # <logfile> <regex>
  local i u
  for ((i = 0; i < 40; i++)); do
    u=$(grep -oE -m1 "$2" "$1" 2>/dev/null | head -1)
    [[ -n $u ]] && { echo "$u"; return 0; }
    sleep 0.5
  done
  return 1
}

kz_tunnel() {
  local a="${1:-}" port bg=0 kind=http arg
  case "$a" in
    ""|-h|--help|help)
      cat <<EOF
tunnel <port> [--bg]       Cloudflare Quick Tunnel → https://xxxx.trycloudflare.com
tunnel tcp <port> [--bg]   Bore TCP  → bore.pub:PORT
tunnel lt <port> [--bg]    Localtunnel → https://xxxx.loca.lt
tunnel list | stop [port|all]
  ${C_GRAY}Di console panel pakai --bg agar console tetap bisa dipakai.${C_RESET}
EOF
      return 0 ;;
    list|ls)
      local f any=0; for f in "$KZ_RUN"/tunnel-*.pid; do
        [[ -e $f ]] || continue
        if kz_pid_alive "$f"; then any=1; echo "● ${f##*/tunnel-} → PID $(<"$f")  $(cat "${f%.pid}.url" 2>/dev/null)"; fi
      done; (( any )) || kz_info "Tidak ada tunnel background"; return 0 ;;
    stop|kill)
      local f n=0 t="${2:-all}"
      for f in "$KZ_RUN"/tunnel-*.pid; do
        [[ -e $f ]] || continue
        [[ $t == all || $f == *"-$t.pid" ]] && { kz_bg_stop "$f"; rm -f "${f%.pid}.url"; n=$((n + 1)); }
      done
      (( n )) && kz_ok "$n tunnel dihentikan" || kz_info "Tidak ada tunnel yang cocok"; return 0 ;;
    tcp|bore) kind=tcp; shift ;;
    lt|localtunnel) kind=lt; shift ;;
  esac
  port="${1:-}"; shift
  [[ $port =~ ^[0-9]+$ ]] || { kz_err "Pakai: tunnel [tcp|lt] <port> [--bg]"; return 1; }
  for arg in "$@"; do [[ $arg == --bg || $arg == -b ]] && bg=1; done

  local cmd=() rx log="$KZ_LOG/tunnel-$kind-$port.log" pf="$KZ_RUN/tunnel-$kind-$port.pid"
  case "$kind" in
    http) command -v cloudflared >/dev/null || { kz_err "cloudflared tidak ditemukan"; return 1; }
          cmd=(cloudflared tunnel --no-autoupdate --url "http://localhost:$port"); rx='https://[a-z0-9-]+\.trycloudflare\.com' ;;
    tcp)  command -v bore >/dev/null || { kz_err "bore tidak ditemukan"; return 1; }
          cmd=(bore local "$port" --to bore.pub); rx='bore\.pub:[0-9]+' ;;
    lt)   command -v lt >/dev/null || { kz_err "localtunnel (lt) tidak ditemukan"; return 1; }
          cmd=(lt --port "$port"); rx='https://[a-z0-9-]+\.loca\.lt' ;;
  esac
  if (( bg )); then
    kz_pid_alive "$pf" && { kz_warn "Tunnel $kind:$port sudah berjalan: $(cat "${pf%.pid}.url" 2>/dev/null)"; return 0; }
    : > "$log"
    kz_bg_start "$pf" "$log" "${cmd[@]}"
    kz_info "Membuka tunnel $kind untuk port $port ..."
    local u; if u=$(kz_tunnel_url "$log" "$rx"); then echo "$u" > "${pf%.pid}.url"; kz_ok "Publik: ${C_YELLOW}$u${C_RESET}"
    else kz_err "Gagal mendapat URL (lihat $log)"; kz_bg_stop "$pf"; return 1; fi
  else
    kz_info "Tunnel $kind port $port (foreground). Tutup dengan menghentikan server / pakai --bg."
    "${cmd[@]}"
  fi
}

# ── Cloudflare: custom domain (token) & subdomain gratis ──────
kz_cf_host() { echo "${SUBDOMAIN}.${KZ_BASE_DOMAIN}"; }
kz_cf_running() { kz_pid_alive "$KZ_RUN/cloudflared.pid"; }

kz_cf_run() { # <token>
  command -v cloudflared >/dev/null || { kz_err "cloudflared tidak ditemukan"; return 1; }
  kz_cf_running && return 0
  mkdir -p "$KZ_CF_DIR"
  TUNNEL_TOKEN="$1" kz_bg_start "$KZ_RUN/cloudflared.pid" "$KZ_LOG/cloudflared.log" cloudflared tunnel --no-autoupdate run
  sleep 2
  kz_cf_running && kz_ok "Cloudflared berjalan (PID $(<"$KZ_RUN/cloudflared.pid"))" || { kz_err "Cloudflared gagal start — lihat: $KZ_LOG/cloudflared.log"; return 1; }
}

kz_cf_claim() { # klaim <SUBDOMAIN>.kazamahost.web.id ke provisioner
  local sub="${SUBDOMAIN,,}" port="${PORT:-3000}" resp tok
  [[ $sub =~ ^[a-z0-9]([a-z0-9-]{1,30})[a-z0-9]$ ]] || { kz_err "SUBDOMAIN tidak valid (3–32 huruf kecil/angka/-)"; return 1; }
  if [[ -z ${KZ_DOMAIN_API:-} ]]; then
    kz_warn "Subdomain gratis belum aktif: KZ_DOMAIN_API (provisioner admin) belum diisi."
    kz_info "Admin: lihat provisioner/README.md. Alternatif: isi CF_TUNNEL_TOKEN untuk domain sendiri."
    return 1
  fi
  resp=$(jq -n --arg s "$sub" --argjson p "$port" --arg id "${P_SERVER_UUID:-$(hostname)}" '{subdomain:$s,port:$p,server_id:$id}' \
    | curl -sS -m 40 -X POST "${KZ_DOMAIN_API%/}/v1/claim" -H "Authorization: Bearer ${KZ_DOMAIN_KEY:-}" \
        -H 'Content-Type: application/json' -d @- 2>&1) || { kz_err "Provisioner tidak terjangkau: $resp"; return 1; }
  tok=$(jq -r '.token // empty' <<<"$resp" 2>/dev/null)
  if [[ -z $tok ]]; then kz_err "Klaim ditolak: $(jq -r '.error // .' <<<"$resp" 2>/dev/null | head -c 200)"; return 1; fi
  mkdir -p "$KZ_CF_DIR"; ( umask 077; printf '%s' "$tok" > "$KZ_CF_DIR/token" )
  kz_ok "Subdomain aktif: https://$(kz_cf_host)  →  :$port"
}

kz_net_boot() {
  [[ -n ${CF_TUNNEL_TOKEN:-} ]] && { kz_cf_run "$CF_TUNNEL_TOKEN"; return; }
  [[ -n ${SUBDOMAIN:-} ]] || return 0
  kz_cf_claim && kz_cf_run "$(<"$KZ_CF_DIR/token")"
}

kz_cf_status() {
  local host code
  if [[ -n ${CF_TUNNEL_TOKEN:-} ]]; then
    kz_kv "Mode" "Custom domain (CF_TUNNEL_TOKEN)" "$C_YELLOW"
    kz_info "Hostname & port tujuan diatur di dashboard Cloudflare Zero Trust → Tunnels."
  elif [[ -n ${SUBDOMAIN:-} ]]; then
    host=$(kz_cf_host)
    kz_kv "Subdomain" "https://$host → :${PORT:-3000}" "$C_YELLOW"
    printf '  DNS: %s\n' "$(getent hosts "$host" 2>/dev/null | awk '{print $1; exit}' || true)"
    code=$(curl -sS -m 8 -o /dev/null -w '%{http_code}' "https://$host" 2>/dev/null)
    printf '  HTTP: %s\n' "${code:-tidak terjangkau}"
  else
    kz_info "Tidak ada SUBDOMAIN / CF_TUNNEL_TOKEN yang diatur."
  fi
  kz_cf_running && kz_kv "Cloudflared" "berjalan (PID $(<"$KZ_RUN/cloudflared.pid"))" "$C_GREEN" || kz_kv "Cloudflared" "tidak berjalan" "$C_YELLOW"
  command -v cloudflared >/dev/null && cloudflared --version 2>/dev/null | head -1
}

kz_cf_update() {
  local arch=amd64 dest="$KZ_HOME/bin/cloudflared"
  [[ $KZ_ARCH == aarch64 ]] && arch=arm64
  mkdir -p "$KZ_HOME/bin"
  kz_info "Mengunduh cloudflared terbaru ..."
  curl -fsSL --retry 3 -o "$dest.new" "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-$arch" \
    && chmod +x "$dest.new" && mv "$dest.new" "$dest" \
    && kz_ok "$("$dest" --version | head -1)" || { rm -f "$dest.new"; kz_err "Gagal memperbarui cloudflared"; return 1; }
  if kz_cf_running; then kz_bg_stop "$KZ_RUN/cloudflared.pid"; sleep 1; kz_net_boot; fi
}

# ── Uptime Kuma (PM2) ─────────────────────────────────────────
KZ_KUMA_DIR="$KZ_HOME/apps/uptime-kuma"
kz_kuma_port() { echo "${UPTIME_KUMA_PORT:-3001}"; }
kz_kuma_installed() { [[ -f $KZ_KUMA_DIR/server/server.js && -d $KZ_KUMA_DIR/dist ]]; }
kz_kuma_running() { command -v pm2 >/dev/null && pm2 jlist 2>/dev/null | jq -e '.[] | select(.name=="uptime-kuma" and .pm2_env.status=="online")' >/dev/null 2>&1; }
kz_kuma_latest() { local u; u=$(curl -fsSLI --retry 3 -o /dev/null -w '%{url_effective}' https://github.com/louislam/uptime-kuma/releases/latest) && echo "${u##*/}"; }
kz_kuma_current() { git -C "$KZ_KUMA_DIR" describe --tags --exact-match 2>/dev/null; }

kz_kuma_install() {
  local tag; tag=$(kz_kuma_latest) && [[ -n $tag ]] || { kz_err "Gagal mendapat versi Uptime Kuma terbaru"; return 1; }
  command -v node >/dev/null || { kz_err "Node.js dibutuhkan"; return 1; }
  kz_info "Memasang Uptime Kuma $tag (beberapa menit) ..."
  mkdir -p "$KZ_HOME/apps"
  if [[ ! -d $KZ_KUMA_DIR/.git ]]; then
    git clone -q --depth 1 --branch "$tag" https://github.com/louislam/uptime-kuma.git "$KZ_KUMA_DIR" || return 1
  fi
  ( cd "$KZ_KUMA_DIR" && npm ci --omit dev --no-audit --no-fund && npm run download-dist ) || { kz_err "Instalasi Uptime Kuma gagal"; return 1; }
  kz_ok "Uptime Kuma $tag terpasang"
}

kz_kuma_update() {
  kz_kuma_installed || { kz_kuma_install; return; }
  local tag cur; tag=$(kz_kuma_latest); cur=$(kz_kuma_current)
  [[ -n $tag ]] || { kz_err "Gagal cek versi terbaru"; return 1; }
  [[ $tag == "$cur" ]] && { kz_ok "Uptime Kuma sudah terbaru ($cur)"; return 0; }
  kz_info "Memperbarui Uptime Kuma ${cur:-?} → $tag ..."
  ( cd "$KZ_KUMA_DIR" && git fetch -q --depth 1 origin "refs/tags/$tag:refs/tags/$tag" && git checkout -q -f "$tag" \
      && npm ci --omit dev --no-audit --no-fund && npm run download-dist ) || { kz_err "Update gagal"; return 1; }
  kz_kuma_running && UPTIME_KUMA_PORT=$(kz_kuma_port) pm2 restart uptime-kuma --update-env >/dev/null
  kz_ok "Uptime Kuma diperbarui ke $tag"
}

kz_kuma_start() {
  command -v pm2 >/dev/null || { kz_err "pm2 tidak ditemukan"; return 1; }
  kz_kuma_installed || kz_kuma_install || return 1
  if kz_kuma_running; then kz_ok "Uptime Kuma sudah berjalan (:$(kz_kuma_port))"; return 0; fi
  UPTIME_KUMA_PORT=$(kz_kuma_port) pm2 start "$KZ_KUMA_DIR/server/server.js" --name uptime-kuma --cwd "$KZ_KUMA_DIR" --time >/dev/null 2>&1 \
    && { pm2 save >/dev/null 2>&1; kz_ok "Uptime Kuma berjalan di :$(kz_kuma_port)"; } || kz_err "Gagal menjalankan Uptime Kuma (pm2 logs uptime-kuma)"
}

kz_kuma() {
  local sub="${1:-status}"; shift 2>/dev/null
  case "$sub" in
    install)  kz_kuma_install ;;
    start)    kz_kuma_start ;;
    stop)     pm2 stop uptime-kuma 2>/dev/null && pm2 save >/dev/null 2>&1 && kz_ok "Uptime Kuma dihentikan" || kz_warn "Tidak berjalan" ;;
    restart)  kz_kuma_running && { UPTIME_KUMA_PORT=$(kz_kuma_port) pm2 restart uptime-kuma --update-env >/dev/null; kz_ok "Di-restart"; } || kz_kuma_start ;;
    status)
      if kz_kuma_installed; then kz_kv "Terpasang" "$(kz_kuma_current)" "$C_GREEN"; else kz_kv "Terpasang" "belum — ketik: kuma start" "$C_YELLOW"; fi
      kz_kuma_running && kz_kv "Status" "online (:$(kz_kuma_port))" "$C_GREEN" || kz_kv "Status" "tidak berjalan" "$C_YELLOW" ;;
    update)   kz_kuma_update ;;
    logs)     pm2 logs uptime-kuma --lines "${1:-50}" --nostream ;;
    reset-password|resetpass)
      kz_kuma_installed || { kz_err "Uptime Kuma belum terpasang"; return 1; }
      ( cd "$KZ_KUMA_DIR" && node extra/reset-password.js ) ;;
    *) echo "kuma install | start | stop | restart | status | update | logs | reset-password" ;;
  esac
}

kz_kuma_boot() {
  [[ ${ENABLE_UPTIME_KUMA:-0} == 1 ]] || return 0
  [[ ${AUTO_UPDATE_UPTIME_KUMA:-0} == 1 ]] && kz_kuma_installed && kz_kuma_update
  kz_kuma_start
}

# ── nvm (kompatibel perintah dasar) ───────────────────────────
kz_nvm() {
  local sub="${1:-help}"; shift 2>/dev/null
  case "$sub" in
    use|alias-default) kz_use nodejs "${1:-lts}" && kz_ok "Node $(kz_active_get nodejs) aktif" ;;
    install|i)         kz_install nodejs "${1:-lts}" ;;
    ls|list)           kz_versions nodejs ;;
    ls-remote|list-remote) kz_available nodejs "${1:-15}" ;;
    current)           echo "v$(kz_active_get nodejs)" ;;
    uninstall|rm)      kz_remove nodejs "${1:-}" ;;
    alias)             [[ ${1:-} == default && -n ${2:-} ]] && kz_use nodejs "$2" || kz_err "Pakai: nvm alias default <versi>" ;;
    -v|--version|version) echo "nvm (KzHOST) $KZ_VERSION" ;;
    *) cat <<EOF
nvm use <versi> | install <versi> | ls | ls-remote | current | uninstall <versi> | alias default <versi>
  versi: lts, latest, 22, 24, 26, 24.1.0 ...
EOF
    ;;
  esac
}

# ── npm-update & pm2 helper ───────────────────────────────────
kz_npm_update() {
  command -v npm >/dev/null || { kz_err "npm tidak ditemukan"; return 1; }
  local cur new; cur=$(npm -v)
  kz_info "npm saat ini: $cur — memeriksa versi terbaru ..."
  npm install -g npm@latest --no-audit --no-fund >/dev/null 2>&1 || { kz_err "Gagal memperbarui npm"; return 1; }
  new=$(npm -v); [[ $new == "$cur" ]] && kz_ok "npm sudah terbaru ($new)" || kz_ok "npm $cur → $new"
}
