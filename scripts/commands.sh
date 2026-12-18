#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────
#  KzHOST — perintah bawaan (dipakai oleh shell interaktif & CLI `kz`)
#  kz_cmd <perintah> [argumen...]  → return 127 bila bukan perintah KzHOST
# ──────────────────────────────────────────────────────────────
KZ_SCRIPTS_DIR="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=banner.sh
source "$KZ_SCRIPTS_DIR/banner.sh"
# shellcheck source=net.sh
source "$KZ_SCRIPTS_DIR/tools.sh"
source "$KZ_SCRIPTS_DIR/net.sh"

kz_help() {
  local B="$C_BLUE" Y="$C_YELLOW" G="$C_GRAY" R="$C_RESET" W="$C_WHITE"
  case "${1:-}" in
  runtime|runtimes)
    cat <<EOF
${B}RUNTIME & VERSI${R}
  ${Y}use <runtime> [versi]${R}      Pilih & aktifkan (otomatis dipasang bila belum ada)
  ${Y}nvm use|install|ls <v>${R}     Khusus Node.js (kompatibel nvm)
  ${Y}install <runtime> [versi]${R}  Pasang tanpa mengaktifkan
  ${Y}remove <runtime> <versi>${R}   Hapus satu versi
  ${Y}update <runtime> [versi]${R}   Perbarui alias latest/lts/stable ke rilis terbaru
  ${Y}versions [runtime]${R}         Versi terpasang (* = aktif)
  ${Y}available <runtime>${R}        Versi yang bisa dipasang

${W}Runtime${R}: nodejs(node) bun deno python(py) go php rust
${W}Contoh${R}: use node 24 | use node lts | use bun latest | use deno 2 | use python 3.13
        use go 1.24 | use php 8.4 | use rust nightly
${G}Semua runtime terbaru sudah terpasang di image & aktif otomatis. Versi lain: pilih Docker Image di panel atau pakai perintah di atas.${R}
EOF
    ;;
  app|startup)
    cat <<EOF
${B}APLIKASI & STARTUP COMMAND${R}
  ${Y}run startup${R}                Jalankan STARTUP_CMD (background, shell tetap hidup)
  ${Y}run startup -f${R}             Foreground (input console diteruskan ke aplikasi)
  ${Y}restart${R} / ${Y}status${R}            Restart / lihat status aplikasi
  ${Y}cancel${R}                     Hentikan aplikasi saja (shell tetap hidup)
  ${Y}stop${R}                       Matikan server secara tertib
  ${Y}startup${R} / ${Y}startup set <cmd>${R} / ${Y}startup reset${R}
  ${Y}deps${R}                       Pasang dependensi (npm/pip/go mod/composer/cargo)
  ${Y}update${R} (alias ${Y}pull${R})         git pull dari GIT_REPO
  ${G}Placeholder {{PORT}}, {{SERVER_PORT}}, {{SERVER_IP}} didukung seperti egg NodeJS.${R}
EOF
    ;;
  process|proc)
    cat <<EOF
${B}PROSES 24/7${R}
  ${Y}pm2 start index.js --name bot${R}   Jalankan sebagai daemon
  ${Y}pm2-save${R} / ${Y}pm2-list${R}              Simpan daftar proses / lihat tabel
  ${Y}nodemon app.js${R}                  Auto-reload saat file berubah
  ${Y}kazama-lock <nama> <cmd>${R}        Cegah proses ganda
  ${Y}kuma start|stop|status|update|reset-password${R}   Uptime Kuma (PM2)
EOF
    ;;
  network|net)
    cat <<EOF
${B}JARINGAN & DOMAIN${R}
  ${Y}tunnel <port> [--bg]${R}        Cloudflare Quick Tunnel (HTTPS publik)
  ${Y}tunnel tcp|lt <port>${R}        Bore TCP / Localtunnel     ${Y}tunnel list|stop${R}
  ${Y}cf${R} / ${Y}cf-update${R}              Status subdomain *.${KZ_BASE_DOMAIN} / perbarui cloudflared
  ${Y}myip${R}  ${Y}ports${R}  ${Y}nstat${R}  ${Y}speedtest${R}  ${Y}killport <port>${R}
  ${Y}proxy${R}                       Status proxy (PROXY_* dari panel)
  ${G}Tersedia juga: cloudflared, bore, lt, websocat (ws), curl, wget, dig, ping${R}
EOF
    ;;
  tools|system|sistem)
    cat <<EOF
${B}TOOLS & DIAGNOSTIK${R}
  ${Y}sysinfo${R} / ${Y}refresh${R} / ${Y}ff${R}      Banner / ringkasan OS (fastfetch)
  ${Y}ntop${R}  ${Y}bench${R}  ${Y}syscheck${R}       Proses & resource / uji performa / cek kesehatan
  ${Y}clean-cache${R}                Bersihkan cache npm, yarn, pnpm, pip, uv, composer, cargo, .tmp
  ${Y}protect-env${R}                chmod 600 file .env & kredensial
  ${Y}vault lock|unlock|view|set|run${R}   .env ⇄ .env.vault terenkripsi
  ${Y}test-notify${R}                Tes Discord Webhook & Telegram
  ${Y}env set K V | env unset K | env list${R}   Variabel permanen
  ${Y}mem${R}  ${Y}disk${R}  ${Y}clear${R}/${Y}cls${R}  ${Y}ll${R}  ${Y}la${R}
  ${G}Multimedia: ffmpeg, ffprobe, sox, tesseract (ind+eng), convert, cwebp, gif2webp, vips, chromium-browser, yt-dlp${R}
  ${G}Git & shell: gh, git, nano, vim, jq, zip, unzip, tar${R}
EOF
    ;;
  *)
    cat <<EOF
${B}KazamaHOST (KzHOST) v${KZ_VERSION}${R}  ${G}— help <topik>: runtime · app · process · network · tools${R}

${B}● CEPAT${R}
  ${Y}run startup${R}                Jalankan startup command
  ${Y}restart${R} | ${Y}cancel${R} | ${Y}status${R}    Kendalikan aplikasi        ${Y}stop${R}  matikan server
  ${Y}use <rt> [versi]${R} | ${Y}nvm use 24${R}   Pilih runtime & versi (node bun deno python go php rust)

${B}● RUNTIMES${R}      node/nodejs · nvm · bun/bunx · deno · python/python3 · go/gofmt · php · rustc/cargo/rustup · gcc/g++/cmake
${B}● PACKAGE MGR${R}   npm/npx · npm-update · yarn · pnpm/pn/pnx · pip/pip3 · uv/uvx · composer
${B}● CORE TOOLS${R}    ntop/nstat · kazama-lock · killport/free-port · vault
${B}● MONITORING${R}    kuma / uptime-kuma
${B}● PROCESS${R}       pm2 · pm2-save · pm2-list · nodemon · stop/cancel
${B}● NETWORK${R}       tunnel · cf/cf-update · myip · ports · speedtest · cloudflared/bore/lt · websocat/ws · curl wget dig ping
${B}● DIAGNOSTICS${R}   bench/syscheck · sysinfo/refresh · ff/fastfetch · clean-cache · protect-env · test-notify
${B}● MULTIMEDIA${R}    ffmpeg/ffprobe · sox · tesseract · convert/cwebp/gif2webp · vips · chromium-browser · yt-dlp
${B}● GIT & SHELL${R}   gh/git · nano/vim · jq · zip/unzip/tar · ll/la/cls
${B}● SSH${R}           ${Y}Coming Soon${R}

${G}Perintah Linux biasa tetap berjalan. CLI yang sama: ${Y}kz <perintah>${G}.${R}
EOF
    ;;
  esac
}

# ── versions / available ──────────────────────────────────────
kz_versions() {
  local rts rt act v any
  if [[ -n ${1:-} ]]; then rts=$(kz_norm "$1") || { kz_err "Runtime tidak dikenal: $1"; return 1; }; else rts="$KZ_RUNTIMES"; fi
  for rt in $rts; do
    act=$(kz_active_get "$rt"); any=0
    printf '%s%s%s\n' "$C_BLUE" "$(kz_label "$rt")" "$C_RESET"
    for v in $(kz_installed_list "$rt"); do
      any=1
      if [[ $v == "$act" ]]; then printf '  %s* %s%s\n' "$C_GREEN" "$v" "$C_RESET"; else printf '    %s\n' "$v"; fi
    done
    (( any )) || printf '  %s(belum ada)%s\n' "$C_GRAY" "$C_RESET"
  done
}

kz_available() {
  local rt n="${2:-10}"
  rt=$(kz_norm "${1:-}") || { kz_err "Pakai: available <nodejs|bun|deno|python|go|php|rust>"; return 1; }
  kz_info "Versi $(kz_label "$rt") yang tersedia (terbaru per seri):"
  case "$rt" in
    nodejs) curl -fsSL https://nodejs.org/dist/index.json | jq -r '.[] | "\(.version | ltrimstr("v"))\(if .lts != false then " (LTS " + .lts + ")" else "" end)"' | awk -F. '!s[$1]++' | head -n "$n" ;;
    bun)    kz_gh "https://api.github.com/repos/oven-sh/bun/releases?per_page=100" | jq -r '.[] | select(.prerelease==false) | .tag_name | ltrimstr("bun-v")' | awk -F. '!s[$1"."$2]++' | head -n "$n" ;;
    deno)   kz_gh "https://api.github.com/repos/denoland/deno/releases?per_page=100" | jq -r '.[] | select(.prerelease==false) | .tag_name | ltrimstr("v")' | awk -F. '!s[$1"."$2]++' | head -n "$n" ;;
    python) ( cd "$KZ_CACHE" && uv python list --only-downloads 2>/dev/null | grep -oE 'cpython-[0-9]+\.[0-9]+\.[0-9]+' | cut -d- -f2 | sort -uV | awk -F. '{l[$1"."$2]=$0} END{for(k in l)print l[k]}' | sort -rV | head -n "$n" ) ;;
    go)     curl -fsSL "https://go.dev/dl/?mode=json&include=all" | jq -r '.[] | select(.stable==true) | .version | ltrimstr("go")' | awk -F. '!s[$1"."$2]++' | head -n "$n" ;;
    php)    curl -fsSL "https://dl.static-php.dev/static-php-cli/common/?format=json" | grep -oE "php-[0-9]+\.[0-9]+\.[0-9]+-cli-linux-$KZ_ARCH\.tar\.gz" | sed -E 's/^php-([0-9.]+)-cli.*/\1/' | sort -ruV | awk -F. '!s[$1"."$2]++' | head -n "$n" ;;
    rust)   printf 'stable\nbeta\nnightly\n1.xx  (mis. 1.80 atau 1.80.1)\n' ;;
  esac
}

# ── jaringan ──────────────────────────────────────────────────
kz_killport() {
  local port="${1:-}" pids p n=0
  [[ $port =~ ^[0-9]+$ ]] || { kz_err "Pakai: killport <port>"; return 1; }
  pids=$(ss -ltnpH "sport = :$port" 2>/dev/null | grep -oE 'pid=[0-9]+' | cut -d= -f2 | sort -u)
  if [[ -z $pids ]] && command -v fuser >/dev/null; then pids=$(fuser "$port/tcp" 2>/dev/null | tr -s ' '); fi
  for p in $pids; do
    [[ $p == "$$" || $p == 1 ]] && continue
    kill -9 "$p" 2>/dev/null && { kz_ok "Proses $p (port $port) dimatikan"; n=$((n + 1)); }
  done
  (( n )) || kz_warn "Tidak ada proses yang listen di port $port"
}

kz_repl_only() { kz_in_repl || { kz_warn "Perintah ini hanya tersedia di console KzHOST (bukan lewat 'kz')."; return 1; }; }

# ── dispatcher ────────────────────────────────────────────────
kz_cmd() {
  local c="${1:-}"; shift 2>/dev/null
  case "$c" in
    help|\?|-h|--help|menu) kz_help "$@" ;;
    banner|sysinfo|refresh|neofetch) kz_banner ;;
    version|-v|--version) echo "KazamaHOST (KzHOST) v$KZ_VERSION" ;;
    clear|cls) clear 2>/dev/null || printf '\033c' ;;

    run)
      case "${1:-}" in
        startup|start)
          kz_repl_only || return 1
          case "${2:-}" in -f|--fg|fg|foreground) kz_app_start fg ;; *) kz_app_start bg ;; esac ;;
        "") kz_err "Pakai: run startup   (atau: run <perintah>)" ;;
        *)  eval "$*" ;;
      esac ;;
    start)   kz_repl_only && kz_app_start bg ;;
    restart|reboot-app) kz_repl_only && kz_app_restart bg ;;
    cancel)  kz_app_stop ;;
    stop)    kz_info "Mematikan server ..."; kill -TERM 1 2>/dev/null ;;
    status|ps-app) kz_app_status ;;
    startup)
      case "${1:-show}" in
        show|"") kz_app_status ;;
        set)  shift; [[ -n $* ]] && kz_startup_set "$*" || kz_err "Pakai: startup set <perintah>" ;;
        reset) kz_startup_reset ;;
        detect) kz_autodetect || kz_warn "Tidak ada file yang dikenali" ;;
        *) kz_err "Pakai: startup [show|set <cmd>|reset|detect]" ;;
      esac ;;
    deps|install-deps) kz_install_deps ;;
    pull|update)
      if [[ -z ${1:-} ]]; then
        if [[ -d $KZ_WORKDIR/.git ]]; then ( cd "$KZ_WORKDIR" && git pull ); else kz_warn "Bukan repository git. (Untuk runtime: update <runtime>)"; fi
      else kz_update "$@"; fi ;;

    use|switch)
      [[ -n ${1:-} ]] || { kz_err "Pakai: use <runtime> [versi]   contoh: use node 22"; return 1; }
      kz_use "$1" "${2:-}" && kz_ok "Aktif: $(kz_label "$(kz_norm "$1")") $(kz_active_get "$(kz_norm "$1")")" ;;
    nvm) kz_nvm "$@" ;;
    install|add)
      local rt; rt=$(kz_norm "${1:-}") || { kz_err "Pakai: install <runtime> [versi]"; return 1; }
      kz_install "$rt" "${2:-}" ;;
    remove|uninstall|rm-runtime)
      local rt; rt=$(kz_norm "${1:-}") && [[ -n ${2:-} ]] || { kz_err "Pakai: remove <runtime> <versi>"; return 1; }
      kz_remove "$rt" "$2" ;;
    versions|ls-runtime|list) kz_versions "$@" ;;
    available|remote) kz_available "$@" ;;
    npm-update|update-npm) kz_npm_update ;;

    ip|myip) echo "IP keluar (daftar Whitelist API): $(kz_outbound_ip)" ;;
    ports) ss -lntup 2>/dev/null || netstat -lntup 2>/dev/null ;;
    killport|free-port) kz_killport "$@" ;;
    tunnel) kz_tunnel "$@" ;;
    cf) kz_cf_status ;;
    cf-update) kz_cf_update ;;
    kuma|uptime-kuma) kz_kuma "$@" ;;
    proxy) kz_proxy_status ;;
    nstat) kz_nstat ;;
    ntop) kz_ntop "$@" ;;
    bench) kz_bench ;;
    syscheck) kz_syscheck ;;
    mem) echo "RAM  : $(kz_mem_line)" ;;
    disk) echo "Disk : $(kz_disk_line)"; du -sh "$KZ_WORKDIR" 2>/dev/null | awk '{print "Dipakai: "$1}' ;;
    clean-cache) kz_clean_cache ;;
    clean) case "${1:-}" in cache) kz_clean_cache ;; *) kz_err "Pakai: clean-cache" ;; esac ;;
    protect-env) kz_protect_env ;;
    test-notify) kz_test_notify ;;
    vault|kz-vault|kazama-vault) kz_vault "$@" ;;
    kazama-lock|kz-lock) kz_lock "$@" ;;
    pm2-save) pm2 save "$@" ;;
    pm2-list) pm2 list "$@" ;;
    ssh-info) kz_info "Akses SSH: Coming Soon" ;;
    env)
      case "${1:-list}" in
        list|"") [[ -s $KZ_ENVFILE ]] && sed -E 's/=.*/=****/' "$KZ_ENVFILE" || echo "(belum ada variabel kustom)" ;;
        set)   [[ -n ${2:-} ]] && kz_env_set "$2" "${*:3}" || kz_err "Pakai: env set <KEY> <VALUE>" ;;
        unset) [[ -n ${2:-} ]] && kz_env_unset "$2" || kz_err "Pakai: env unset <KEY>" ;;
        *) kz_err "Pakai: env [list|set K V|unset K]" ;;
      esac ;;
    *) return 127 ;;
  esac
}
