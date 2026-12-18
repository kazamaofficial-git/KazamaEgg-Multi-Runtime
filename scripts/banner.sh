#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────
#  KzHOST — banner / sysinfo
# ──────────────────────────────────────────────────────────────
# shellcheck source=app.sh
[[ -n ${KZ_VERSION:-} ]] || source "$(dirname "${BASH_SOURCE[0]}")/app.sh"

KZ_LOGO_FILE="${KZ_ROOT}/assets/logo.txt"
[[ -f $KZ_LOGO_FILE ]] || KZ_LOGO_FILE="$(dirname "${BASH_SOURCE[0]}")/../assets/logo.txt"

kz_outbound_ip() {
  local f="$KZ_CACHE/ip" now ip
  now=$(date +%s)
  if [[ -s $f ]] && (( now - $(stat -c %Y "$f" 2>/dev/null || echo 0) < 600 )); then cat "$f"; return; fi
  ip=$(curl -fsS --max-time 3 https://api.ipify.org 2>/dev/null)
  [[ $ip =~ ^[0-9a-fA-F:.]+$ ]] || ip=""
  if [[ -n $ip ]]; then echo "$ip" > "$f"; echo "$ip"; else [[ -s $f ]] && cat "$f" || echo "tidak terdeteksi"; fi
}

kz_os_name() {
  local n; n=$(. /etc/os-release 2>/dev/null && echo "${PRETTY_NAME:-Linux}")
  echo "${n:-Linux} ($KZ_ARCH)"
}

kz_mem_line() {
  local cur max
  if [[ -r /sys/fs/cgroup/memory.current ]]; then
    cur=$(< /sys/fs/cgroup/memory.current); max=$(< /sys/fs/cgroup/memory.max 2>/dev/null)
  elif [[ -r /sys/fs/cgroup/memory/memory.usage_in_bytes ]]; then
    cur=$(< /sys/fs/cgroup/memory/memory.usage_in_bytes); max=$(< /sys/fs/cgroup/memory/memory.limit_in_bytes)
  fi
  [[ $cur =~ ^[0-9]+$ ]] || { echo "-"; return; }
  if [[ -n ${SERVER_MEMORY:-} && ${SERVER_MEMORY} -gt 0 ]] 2>/dev/null; then max=$(( SERVER_MEMORY * 1024 * 1024 )); fi
  if [[ $max =~ ^[0-9]+$ ]] && (( max < 1 << 50 )); then
    echo "$(( cur / 1048576 )) MB / $(( max / 1048576 )) MB"
  else
    echo "$(( cur / 1048576 )) MB"
  fi
}

kz_disk_line() {
  df -h "$KZ_WORKDIR" 2>/dev/null | awk 'NR==2{print $3" / "$2" ("$5")"}'
}

# ── primitif cetak ────────────────────────────────────────────
kz_sec() { printf '\n%s%s%s\n' "$C_BLUE" "$1" "$C_RESET"; }
kz_kv()  { # label value [warna]
  printf '%s●%s %-12s: %s%s%s\n' "$C_GRAY" "$C_RESET" "$1" "${3:-$C_GREEN}" "$2" "$C_RESET"
}

kz_rt_line() {
  local rt="$1" key all lbl note=""
  key=$(kz_active_get "$rt")
  all=$(kz_installed_list "$rt" | tr '\n' ' ' | sed 's/ $//; s/ / · /g')
  lbl=$(kz_label "$rt"); [[ $rt == nodejs ]] && note=" ${C_DIM}(nvm ready)${C_RESET}"
  if [[ -n $key ]]; then
    printf '%s●%s %-12s: %s%s%s %s(aktif)%s%s' "$C_GRAY" "$C_RESET" "$lbl" "$C_GREEN" "$key" "$C_RESET" "$C_GRAY" "$C_RESET" "$note"
    [[ $all == *" · "* ]] && printf '  %s[terpasang: %s]%s' "$C_DIM" "$all" "$C_RESET"
    printf '\n'
  elif [[ $rt == nodejs ]]; then
    printf '%s●%s %-12s: %sbawaan image%s%s  %s→ use node <versi>%s\n' "$C_GRAY" "$C_RESET" "$lbl" "$C_GREEN" "$C_RESET" "$note" "$C_DIM" "$C_RESET"
  elif [[ -n $all ]]; then
    printf '%s●%s %-12s: %s%s%s %s(tidak aktif)%s\n' "$C_GRAY" "$C_RESET" "$lbl" "$C_YELLOW" "$all" "$C_RESET" "$C_GRAY" "$C_RESET"
  else
    printf '%s●%s %-12s: %sdipasang otomatis saat dipakai%s  %s→ use %s <versi>%s\n' "$C_GRAY" "$C_RESET" "$lbl" "$C_GRAY" "$C_RESET" "$C_DIM" "$rt" "$C_RESET"
  fi
}

# ── banner utama ──────────────────────────────────────────────
kz_banner() {
  local ip host port cmd st w=62 rt n
  clear 2>/dev/null || printf '\033c'
  ip=$(kz_outbound_ip)
  host="${KZ_HOSTNAME:-kzhost-srv-01}"
  port="${SERVER_PORT:-}"
  printf '%s╭─%s %scontainer@kzhost%s%s: %s%s' "$C_GRAY" "$C_RESET" "$C_WHITE" "$C_RESET" "$C_GRAY" "$KZ_WORKDIR" "$C_RESET"
  printf '    %s[ ONLINE • READY ]%s\n' "$C_GREEN" "$C_RESET"
  printf '%s╰%s%s\n\n' "$C_GRAY" "$(printf '─%.0s' $(seq 1 $w))" "$C_RESET"
  if [[ -f $KZ_LOGO_FILE ]]; then printf '%s' "$C_CYAN"; cat "$KZ_LOGO_FILE"; printf '%s' "$C_RESET"; fi
  printf '\n%sKazamaHOST (KzHOST) Linux Runtime Environment%s • %sv%s%s\n' "$C_WHITE" "$C_RESET" "$C_GRAY" "$KZ_VERSION" "$C_RESET"
  printf '%sKetik %shelp%s%s untuk daftar perintah • %ssysinfo%s%s untuk muat ulang%s\n' "$C_GRAY" "$C_YELLOW" "$C_RESET" "$C_GRAY" "$C_YELLOW" "$C_RESET" "$C_GRAY" "$C_RESET"

  kz_sec "SYSTEM INFO"
  kz_kv "Server Host" "$host" "$C_WHITE"
  kz_kv "Outbound IP" "$ip ${C_GRAY}(Whitelist IP${HTTP_PROXY:+ via proxy})"
  [[ -n ${SERVER_IP:-} && -n $port ]] && kz_kv "Alokasi" "${SERVER_IP}:${port}" "$C_YELLOW"
  kz_kv "OS & Arch" "$(kz_os_name)" "$C_WHITE"
  kz_kv "Resource" "RAM $(kz_mem_line) • CPU $(nproc 2>/dev/null || echo ?) core • Disk $(kz_disk_line)" "$C_WHITE"
  kz_kv "SSH Access" "Coming Soon" "$C_YELLOW"

  kz_sec "RUNTIMES & ENGINES"
  for rt in $KZ_RUNTIMES; do kz_rt_line "$rt"; done
  command -v pm2 >/dev/null && kz_kv "Tools" "pm2 • yarn • pnpm • uv • composer • gh • ffmpeg • yt-dlp" "$C_GRAY"

  kz_sec "ACTIVE SERVICES"
  if [[ -n ${CF_TUNNEL_TOKEN:-} ]]; then
    kz_cf_running && st="${C_GREEN}tunnel aktif${C_RESET} (domain di dashboard Cloudflare)" || st="${C_YELLOW}tunnel belum jalan${C_RESET}"
    printf '%s●%s %-12s: %s\n' "$C_GRAY" "$C_RESET" "Custom Domain" "$st"
  elif [[ -n ${SUBDOMAIN:-} ]]; then
    kz_cf_running && st="${C_GREEN}https://$(kz_cf_host)${C_RESET} → :${PORT:-3000}" || st="${C_YELLOW}https://$(kz_cf_host)${C_RESET} → :${PORT:-3000} ${C_GRAY}(belum aktif — ketik 'cf')${C_RESET}"
    printf '%s●%s %-12s: %s\n' "$C_GRAY" "$C_RESET" "Subdomain" "$st"
  else
    kz_kv "Subdomain" "belum diatur (isi SUBDOMAIN → *.${KZ_BASE_DOMAIN})" "$C_GRAY"
  fi
  [[ -n $port ]] && kz_kv "Port Panel" "${port}  → http://${ip//tidak terdeteksi/${SERVER_IP:-host}}:${port}" "$C_GREEN"
  if [[ ${ENABLE_UPTIME_KUMA:-0} == 1 || -d $KZ_KUMA_DIR ]]; then
    kz_kuma_running && st="${C_GREEN}Running${C_RESET} (:$(kz_kuma_port))" || { kz_kuma_installed && st="${C_GREEN}Ready${C_RESET} (:$(kz_kuma_port) via kuma start)" || st="${C_GRAY}belum terpasang${C_RESET}"; }
    printf '%s●%s %-12s: %s\n' "$C_GRAY" "$C_RESET" "Uptime Kuma" "$st"
  else
    kz_kv "Uptime Kuma" "Ready (:$(kz_kuma_port) via kuma start)" "$C_GREEN"
  fi
  n=$(pm2 jlist 2>/dev/null | jq 'length' 2>/dev/null); [[ -n $n && $n != 0 ]] && kz_kv "PM2" "$n proses (pm2-list)" "$C_GREEN"
  cmd=$(kz_startup_get 2>/dev/null)
  if kz_app_running; then st="${C_GREEN}BERJALAN${C_RESET} (PID $(kz_app_pid))"; else st="${C_YELLOW}BERHENTI${C_RESET} ${C_GRAY}— ketik 'run startup'${C_RESET}"; fi
  printf '%s●%s %-12s: %s\n' "$C_GRAY" "$C_RESET" "Aplikasi" "$st"
  kz_kv "Startup" "${cmd:-<belum diatur / auto-detect gagal>}" "$C_YELLOW"

  kz_sec "QUICK DEVELOPER TIPS"
  kz_kv "Jalankan" "run startup | restart | cancel | stop (matikan server)" "$C_YELLOW"
  kz_kv "Bot 24/7" "pm2 start index.js --name bot && pm2-save" "$C_YELLOW"
  kz_kv "Runtime" "nvm use 24 | use python 3.13 | use go 1.24 | versions" "$C_YELLOW"
  kz_kv "Tunnel & Env" "tunnel 3000 --bg | killport 3000 | vault lock" "$C_YELLOW"
  printf '\n'
}
