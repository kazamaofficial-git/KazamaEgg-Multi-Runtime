#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────
#  KzHOST — tools bawaan: proxy, notifikasi, vault, lock, protect-env,
#  clean-cache, ntop, nstat, bench, syscheck
# ──────────────────────────────────────────────────────────────
# shellcheck source=app.sh
[[ -n ${KZ_VERSION:-} ]] || source "$(dirname "${BASH_SOURCE[0]}")/app.sh"

kz_urlenc() { jq -rn --arg v "$1" '$v|@uri'; }

# ── proxy (PROXY_TYPE/HOST/PORT/USER/PASS) ────────────────────
kz_proxy_apply() {
  [[ -n ${PROXY_HOST:-} && -n ${PROXY_PORT:-} ]] || return 0
  local t="${PROXY_TYPE:-http}" auth="" url
  case "${t,,}" in
    socks5|socks5h|socks) t=socks5h ;;
    socks4|socks4a)       t=socks4a ;;
    *)                    t=http ;;     # http / https → proxy CONNECT biasa
  esac
  [[ -n ${PROXY_USER:-} ]] && auth="$(kz_urlenc "$PROXY_USER"):$(kz_urlenc "${PROXY_PASS:-}")@"
  url="$t://$auth$PROXY_HOST:$PROXY_PORT"
  export HTTP_PROXY="$url" HTTPS_PROXY="$url" ALL_PROXY="$url"
  export http_proxy="$url" https_proxy="$url" all_proxy="$url"
  export NO_PROXY="localhost,127.0.0.1,::1" no_proxy="localhost,127.0.0.1,::1"
  export NODE_USE_ENV_PROXY=1
}

kz_proxy_status() {
  if [[ -n ${HTTP_PROXY:-} ]]; then kz_ok "Proxy aktif: ${PROXY_TYPE:-http}://${PROXY_HOST}:${PROXY_PORT}"
  else kz_info "Proxy tidak diatur (PROXY_HOST / PROXY_PORT kosong)"; fi
}

# ── notifikasi Discord & Telegram ─────────────────────────────
kz_notify_discord() {
  [[ -n ${DISCORD_WEBHOOK_URL:-} ]] || return 2
  jq -n --arg c "$1" '{content:$c}' | curl -fsS -m 10 -H 'Content-Type: application/json' -d @- "$DISCORD_WEBHOOK_URL" >/dev/null 2>&1
}
kz_notify_telegram() {
  [[ -n ${TELEGRAM_BOT_TOKEN:-} && -n ${TELEGRAM_CHAT_ID:-} ]] || return 2
  curl -fsS -m 10 --data-urlencode "chat_id=$TELEGRAM_CHAT_ID" --data-urlencode "text=$1" \
    "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" >/dev/null 2>&1
}
kz_notify_enabled() { [[ -n ${DISCORD_WEBHOOK_URL:-} || ( -n ${TELEGRAM_BOT_TOKEN:-} && -n ${TELEGRAM_CHAT_ID:-} ) ]]; }
kz_server_label() { echo "KzHOST ${P_SERVER_UUID:+${P_SERVER_UUID:0:8}}"; }
kz_notify_bg() { # kirim di background, tidak pernah mengganggu console
  kz_notify_enabled || return 0
  ( { kz_notify_discord "$1"; kz_notify_telegram "$1"; } >/dev/null 2>&1 & )
}
kz_test_notify() {
  local msg="🔔 Tes notifikasi dari $(kz_server_label) — $(date '+%F %T %Z')" rc any=0
  kz_notify_discord "$msg"; rc=$?
  case $rc in 0) kz_ok "Discord: terkirim"; any=1 ;; 2) kz_info "Discord: belum diatur (DISCORD_WEBHOOK_URL)" ;; *) kz_err "Discord: gagal (cek URL webhook)"; any=1 ;; esac
  kz_notify_telegram "$msg"; rc=$?
  case $rc in 0) kz_ok "Telegram: terkirim"; any=1 ;; 2) kz_info "Telegram: belum diatur (TELEGRAM_BOT_TOKEN / TELEGRAM_CHAT_ID)" ;; *) kz_err "Telegram: gagal (cek token & chat id)"; any=1 ;; esac
  (( any )) || kz_warn "Tidak ada kanal notifikasi yang diatur."
}

# ── vault: .env ⇄ .env.vault (AES-256-CBC + PBKDF2) ───────────
kz_vault_pass() {
  if [[ -n ${VAULT_PASSWORD:-} ]]; then printf '%s' "$VAULT_PASSWORD"; return; fi
  local kf="$KZ_HOME/vault.key"
  [[ -s $kf ]] || ( umask 077; openssl rand -base64 48 > "$kf" )
  cat "$kf"
}
kz_vault_enc() { KZ_VK=$(kz_vault_pass) openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -salt -pass env:KZ_VK -in "$1" -out "$2" 2>/dev/null; }
kz_vault_dec() { KZ_VK=$(kz_vault_pass) openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass env:KZ_VK -in "$1" 2>/dev/null; }

kz_vault_load() { # export semua variabel dari .env.vault ke environment saat ini
  local f="$KZ_WORKDIR/.env.vault" line k v
  [[ -s $f ]] || return 0
  while IFS= read -r line; do
    [[ $line =~ ^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]] || continue
    k="${BASH_REMATCH[2]}"; v="${BASH_REMATCH[3]}"
    v="${v%\"}"; v="${v#\"}"; v="${v%\'}"; v="${v#\'}"
    export "$k=$v"
  done < <(kz_vault_dec "$f")
}

kz_vault() {
  local sub="${1:-status}" env="$KZ_WORKDIR/.env" vf="$KZ_WORKDIR/.env.vault" tmp
  shift 2>/dev/null
  umask 077
  case "$sub" in
    lock)
      [[ -f $env ]] || { kz_err "File .env tidak ditemukan di $KZ_WORKDIR"; return 1; }
      kz_vault_enc "$env" "$vf" || { kz_err "Enkripsi gagal"; return 1; }
      if cmp -s <(kz_vault_dec "$vf") "$env"; then
        chmod 600 "$vf"; rm -f "$env"
        kz_ok ".env dienkripsi → .env.vault (file .env asli dihapus)"
        kz_info "Aplikasi tetap membaca variabelnya: 'run startup' memuat vault otomatis."
      else
        kz_err "Verifikasi gagal, .env tidak dihapus"; rm -f "$vf"; return 1
      fi ;;
    unlock)
      [[ -s $vf ]] || { kz_err ".env.vault tidak ada"; return 1; }
      [[ -e $env ]] && { kz_err ".env sudah ada (hapus/pindahkan dulu)"; return 1; }
      kz_vault_dec "$vf" > "$env" && chmod 600 "$env" && kz_ok ".env dipulihkan (.env.vault dipertahankan)" ;;
    view|cat)
      [[ -s $vf ]] || { kz_err ".env.vault tidak ada"; return 1; }
      kz_vault_dec "$vf" ;;
    list|ls)
      [[ -s $vf ]] || { kz_err ".env.vault tidak ada"; return 1; }
      kz_vault_dec "$vf" | sed -E 's/^([^=#]+)=.*/\1=********/' ;;
    set)
      [[ -n ${1:-} ]] || { kz_err "Pakai: vault set <KEY> <VALUE>"; return 1; }
      [[ $1 =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || { kz_err "Nama variabel tidak valid"; return 1; }
      [[ -f $env && ! -s $vf ]] && { kz_err "Ada .env biasa — jalankan 'vault lock' dulu"; return 1; }
      tmp=$(mktemp "$KZ_RUN/vault.XXXXXX")
      { [[ -s $vf ]] && kz_vault_dec "$vf" | grep -vE "^(export[[:space:]]+)?$1="; printf '%s=%s\n' "$1" "${*:2}"; } > "$tmp"
      kz_vault_enc "$tmp" "$vf" && kz_ok "$1 disimpan di vault"; rm -f "$tmp" ;;
    unset|rm)
      [[ -s $vf && -n ${1:-} ]] || { kz_err "Pakai: vault unset <KEY>"; return 1; }
      tmp=$(mktemp "$KZ_RUN/vault.XXXXXX")
      kz_vault_dec "$vf" | grep -vE "^(export[[:space:]]+)?$1=" > "$tmp"
      kz_vault_enc "$tmp" "$vf" && kz_ok "$1 dihapus dari vault"; rm -f "$tmp" ;;
    edit)
      tmp=$(mktemp "$KZ_RUN/vault.XXXXXX")
      [[ -s $vf ]] && kz_vault_dec "$vf" > "$tmp"
      "${EDITOR:-nano}" "$tmp" && kz_vault_enc "$tmp" "$vf" && kz_ok "Vault diperbarui"
      rm -f "$tmp" ;;
    run)
      [[ -n ${1:-} ]] || { kz_err "Pakai: vault run <perintah>"; return 1; }
      ( kz_vault_load; eval "$*" ) ;;
    status|"")
      if [[ -s $vf ]]; then kz_ok "Vault aktif: .env.vault ($(kz_vault_dec "$vf" | grep -cE '^[[:space:]]*(export[[:space:]]+)?[A-Za-z_][A-Za-z0-9_]*=') variabel)"
      elif [[ -f $env ]]; then kz_warn ".env masih terbuka — ketik 'vault lock' untuk mengamankan"
      else kz_info "Belum ada .env / .env.vault"; fi ;;
    *) cat <<EOF
vault lock | unlock | view | list | set K V | unset K | edit | run <cmd> | status
  Kunci disimpan di $KZ_HOME/vault.key (atau pakai VAULT_PASSWORD dari panel).
EOF
    ;;
  esac
}

# ── lock: cegah proses bot yang sama berjalan ganda ───────────
kz_lock() {
  local name="${1:-}"
  case "$name" in
    ""|-h|--help) echo "Pakai: kazama-lock <nama> <perintah...>   |   kazama-lock --list"; return 1 ;;
    --list|-l)
      local f n any=0
      for f in "$KZ_RUN"/locks/*.lock; do
        [[ -e $f ]] || continue; n="${f##*/}"; n="${n%.lock}"
        if ( exec 9>"$f"; flock -n 9 ) 2>/dev/null; then :; else kz_info "terkunci: $n"; any=1; fi
      done
      (( any )) || kz_info "Tidak ada lock aktif"; return 0 ;;
  esac
  shift
  [[ $# -ge 1 ]] || { kz_err "Pakai: kazama-lock <nama> <perintah...>"; return 1; }
  [[ $name =~ ^[A-Za-z0-9_.-]+$ ]] || { kz_err "Nama lock hanya huruf/angka/._-"; return 1; }
  mkdir -p "$KZ_RUN/locks"
  ( exec 9>"$KZ_RUN/locks/$name.lock"
    flock -n 9 || { kz_err "'$name' sudah berjalan — dibatalkan agar tidak ganda."; exit 75; }
    exec "$@" )
}

# ── protect-env: chmod 600 file kredensial ────────────────────
kz_protect_env() {
  local n=0 f
  while IFS= read -r -d '' f; do
    chmod 600 "$f" 2>/dev/null && { n=$((n + 1)); printf '  600  %s\n' "${f#"$KZ_WORKDIR"/}"; }
  done < <(find "$KZ_WORKDIR" -maxdepth 2 \( -name node_modules -o -name .kzhost -o -name .git \) -prune -o -type f \
      \( -name '.env' -o -name '.env.*' -o -name 'credentials.json' -o -name 'creds.json' -o -name 'service-account*.json' \
         -o -name '.npmrc' -o -name '.git-credentials' -o -name '*.pem' -o -name '*.key' -o -name 'id_rsa*' -o -name 'id_ed25519*' \) -print0)
  (( n )) && kz_ok "$n file diamankan (chmod 600)" || kz_info "Tidak ada file kredensial ditemukan"
  [[ -f $KZ_WORKDIR/.gitignore ]] && ! grep -qE '^\.env' "$KZ_WORKDIR/.gitignore" && kz_warn ".env belum ada di .gitignore"
  return 0
}

# ── clean-cache ───────────────────────────────────────────────
kz_clean_dir() { [[ -d $1 ]] && find "$1" -mindepth 1 -delete 2>/dev/null; }
kz_clean_cache() {
  local before after cargo="${CARGO_HOME:-$KZ_RT/rust/_cargo}"
  before=$(du -sm "$KZ_WORKDIR" 2>/dev/null | cut -f1)
  command -v npm      >/dev/null && npm cache clean --force >/dev/null 2>&1 && kz_ok "npm cache"
  command -v yarn     >/dev/null && yarn cache clean        >/dev/null 2>&1 && kz_ok "yarn cache"
  command -v pnpm     >/dev/null && pnpm store prune        >/dev/null 2>&1 && kz_ok "pnpm store"
  command -v pip      >/dev/null && pip cache purge         >/dev/null 2>&1 && kz_ok "pip cache"
  command -v uv       >/dev/null && uv cache clean          >/dev/null 2>&1 && kz_ok "uv cache"
  command -v composer >/dev/null && composer clear-cache    >/dev/null 2>&1 && kz_ok "composer cache"
  if [[ -d $cargo/registry ]]; then kz_clean_dir "$cargo/registry/cache"; kz_clean_dir "$cargo/registry/src"; kz_clean_dir "$cargo/git/db"; kz_ok "cargo cache"; fi
  kz_clean_dir "$KZ_WORKDIR/.tmp"; kz_ok "$KZ_WORKDIR/.tmp"
  kz_clean_dir "$KZ_CACHE"
  after=$(du -sm "$KZ_WORKDIR" 2>/dev/null | cut -f1)
  kz_ok "Selesai: ${before:-?} MB → ${after:-?} MB"
}

# ── ntop: proses & sumber daya (snapshot) ─────────────────────
kz_cpu_pct() {
  local a b idle1 tot1 idle2 tot2
  read -r _ a b c idle _ < <(head -1 /proc/stat) ; idle1=$idle; tot1=$((a + b + c + idle))
  sleep 0.5
  read -r _ a b c idle _ < <(head -1 /proc/stat) ; idle2=$idle; tot2=$((a + b + c + idle))
  (( tot2 > tot1 )) && echo $(( 100 * (tot2 - tot1 - (idle2 - idle1)) / (tot2 - tot1) )) || echo 0
}
kz_ntop() {
  printf '%sCPU%s %s%% (%s core) • %sRAM%s %s • %sLoad%s %s • %sUptime%s %s\n' \
    "$C_BLUE" "$C_RESET" "$(kz_cpu_pct)" "$(nproc)" "$C_BLUE" "$C_RESET" "$(kz_mem_line)" \
    "$C_BLUE" "$C_RESET" "$(cut -d' ' -f1-3 /proc/loadavg)" "$C_BLUE" "$C_RESET" "$(uptime -p 2>/dev/null | sed 's/^up //')"
  printf '%s%-7s %-6s %-6s %-9s %-10s %s%s\n' "$C_GRAY" PID %CPU %MEM RSS WAKTU PERINTAH "$C_RESET"
  ps -eo pid=,pcpu=,pmem=,rss=,etime=,comm= --sort=-pcpu 2>/dev/null | head -"${1:-12}" \
    | awk '{printf "%-7s %-6s %-6s %-9s %-10s %s\n",$1,$2,$3,int($4/1024)"M",$5,$6}'
}

# ── nstat: statistik jaringan ─────────────────────────────────
kz_nstat() {
  local l=0 e=0 iface rx tx
  l=$(ss -ltnH 2>/dev/null | wc -l); e=$(ss -tnH state established 2>/dev/null | wc -l)
  printf '%sTCP%s listen: %s • established: %s\n' "$C_BLUE" "$C_RESET" "$l" "$e"
  while read -r iface rx tx; do
    [[ $iface == lo ]] && continue
    printf '%s%-8s%s ↓ %-10s ↑ %s\n' "$C_BLUE" "$iface" "$C_RESET" "$(numfmt --to=iec --suffix=B "$rx" 2>/dev/null || echo "${rx}B")" "$(numfmt --to=iec --suffix=B "$tx" 2>/dev/null || echo "${tx}B")"
  done < <(awk -F'[: ]+' 'NR>2{print $2, $3, $11}' /proc/net/dev)
  ss -s 2>/dev/null | sed -n '1,4p'
}

# ── bench & syscheck ──────────────────────────────────────────
kz_bench() {
  local t0 t1 out f="$KZ_CACHE/bench.tmp"
  kz_info "CPU (sha256 256 MB) ..."
  t0=$(date +%s.%N); dd if=/dev/zero bs=1M count=256 2>/dev/null | sha256sum >/dev/null; t1=$(date +%s.%N)
  awk -v a="$t0" -v b="$t1" 'BEGIN{printf "  %.2f detik (%.0f MB/s)\n", b-a, 256/(b-a)}'
  kz_info "Disk tulis (256 MB, fdatasync) ..."
  out=$(dd if=/dev/zero of="$f" bs=1M count=256 conv=fdatasync 2>&1 | tail -1)
  echo "  ${out##*, }"
  kz_info "Disk baca ..."
  out=$(dd if="$f" of=/dev/null bs=1M 2>&1 | tail -1); echo "  ${out##*, } (mungkin dari cache)"
  rm -f "$f"
  kz_info "Latensi HTTPS (1.1.1.1) ..."
  out=$(curl -sS -m 8 -o /dev/null -w '%{time_connect} %{time_total}' https://1.1.1.1 2>/dev/null) \
    && awk -v o="$out" 'BEGIN{split(o,a," "); printf "  connect %.0f ms • total %.0f ms\n", a[1]*1000, a[2]*1000}' \
    || echo "  gagal (tidak ada akses keluar?)"
}

kz_syscheck() {
  local du mu ok="${C_GREEN}✔${C_RESET}" bad="${C_RED}✘${C_RESET}" w="${C_YELLOW}!${C_RESET}" pct
  pct=$(df "$KZ_WORKDIR" 2>/dev/null | awk 'NR==2{gsub("%","",$5); print $5}')
  [[ ${pct:-0} -lt 90 ]] && echo "$ok Disk       : ${pct:-?}% terpakai" || echo "$bad Disk       : ${pct}% terpakai (hampir penuh)"
  echo "$ok RAM        : $(kz_mem_line)"
  echo "$ok Load       : $(cut -d' ' -f1-3 /proc/loadavg) ($(nproc) core)"
  getent hosts github.com >/dev/null 2>&1 && echo "$ok DNS        : github.com ter-resolve" || echo "$bad DNS        : gagal resolve github.com"
  curl -sS -m 6 -o /dev/null https://github.com 2>/dev/null && echo "$ok Internet   : HTTPS keluar OK" || echo "$bad Internet   : HTTPS keluar gagal"
  echo "$ok IP keluar  : $(kz_outbound_ip)"
  local rt k any=0; for rt in $KZ_RUNTIMES; do k=$(kz_active_get "$rt"); [[ -n $k ]] && { echo "$ok Runtime    : $(kz_label "$rt") $k"; any=1; }; done
  (( any )) || echo "$w Runtime    : belum ada yang aktif (dipasang otomatis saat dipakai)"
  kz_app_running && echo "$ok Aplikasi   : berjalan (PID $(kz_app_pid))" || echo "$w Aplikasi   : berhenti"
  command -v pm2 >/dev/null && echo "$ok PM2        : $(pm2 jlist 2>/dev/null | jq 'length' 2>/dev/null || echo 0) proses"
  kz_proxy_status
}
