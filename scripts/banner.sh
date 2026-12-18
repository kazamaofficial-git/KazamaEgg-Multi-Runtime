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
KZ_KVW=12
kz_sec() { printf '\n%s%s%s\n' "$C_BLUE" "$1" "$C_RESET"; }
kz_kv()  { # label value [warna]
  printf '%s●%s %-*s: %s%s%s\n' "$C_GRAY" "$C_RESET" "$KZ_KVW" "$1" "${3:-$C_GREEN}" "$2" "$C_RESET"
}
kz_kvr() { printf '%s●%s %-*s: %s\n' "$C_GRAY" "$C_RESET" "$KZ_KVW" "$1" "$2"; }   # value sudah berwarna

# daftar versi terpasang satu runtime, versi aktif ditebalkan.  kz_vers <rt> [prefix-versi] [label]
kz_vers() {
  local rt="$1" pre="${2:-}" lbl="${3:-}" act v out="" sep=""
  act=$(kz_active_get "$rt")
  for v in $(kz_installed_list "$rt" | sort -rV); do
    if [[ $v == "$act" ]]; then out+="$sep${C_GREEN}${lbl}${pre}${v}${C_RESET}"; else out+="$sep${C_DIM}${C_GREEN}${lbl}${pre}${v}${C_RESET}"; fi
    sep="${C_GRAY} / ${C_RESET}"
  done
  if [[ -z $out ]]; then
    [[ $rt == nodejs ]] && out="${C_GREEN}bawaan image${C_RESET}" || out="${C_GRAY}otomatis saat dipakai${C_RESET}"
  fi
  printf '%s' "$out"
}

# ── banner utama (gaya NekoHost) ──────────────────────────────
kz_banner() {
  local ip host port cmd st w=46 n
  clear 2>/dev/null || printf '\033c'
  ip=$(kz_outbound_ip)
  host="${KZ_HOSTNAME:-kzhost-srv-01}"
  port="${SERVER_PORT:-}"

  printf '%s●%s %s●%s %s●%s  %scontainer@kzhost%s%s:~%s   %s[ ONLINE • READY ]%s\n' \
    "$C_RED" "$C_RESET" "$C_YELLOW" "$C_RESET" "$C_GREEN" "$C_RESET" "$C_WHITE" "$C_RESET" "$C_GRAY" "$C_RESET" "$C_GREEN" "$C_RESET"
  printf '%s%s%s\n\n' "$C_GRAY" "$(printf '─%.0s' $(seq 1 $w))" "$C_RESET"
  if [[ -f $KZ_LOGO_FILE ]]; then printf '%s' "$C_CYAN"; cat "$KZ_LOGO_FILE"; printf '%s' "$C_RESET"; fi
  printf '\n%sKazamaHOST (KzHOST) Linux Runtime Environment%s\n' "$C_WHITE" "$C_RESET"
  printf '%sKetik %s%shelp%s%s untuk bantuan • %s%ssysinfo%s%s untuk muat ulang%s\n' "$C_GRAY" "$C_RESET" "$C_YELLOW" "$C_RESET" "$C_GRAY" "$C_RESET" "$C_YELLOW" "$C_RESET" "$C_GRAY" "$C_RESET"

  KZ_KVW=12
  kz_sec "SYSTEM INFO"
  kz_kv "Server Host" "$host" "$C_WHITE"
  kz_kvr "Outbound IP" "${C_GREEN}${ip}${C_RESET} ${C_GRAY}(Whitelist IP${HTTP_PROXY:+ via proxy})${C_RESET}"
  [[ -n ${SERVER_IP:-} && -n $port ]] && kz_kv "Alokasi" "${SERVER_IP}:${port}" "$C_YELLOW"
  kz_kv "OS & Arch" "$(kz_os_name)" "$C_WHITE"
  kz_kv "Resource" "RAM $(kz_mem_line) • CPU $(nproc 2>/dev/null || echo ?) core • Disk $(kz_disk_line)" "$C_WHITE"
  kz_kv "SSH Access" "Coming Soon" "$C_YELLOW"

  KZ_KVW=15
  kz_sec "RUNTIMES & ENGINES"
  kz_kvr "NodeJS" "$(kz_vers nodejs v) ${C_GRAY}(NVM Ready)${C_RESET}"
  kz_kvr "Bun & Deno" "$(kz_vers bun '' 'Bun ') ${C_GRAY}/${C_RESET} $(kz_vers deno '' 'Deno ')"
  kz_kvr "Python" "$(kz_vers python) ${C_CYAN}[Astral UV Ready]${C_RESET}"
  kz_kvr "Go, PHP & Rust" "$(kz_vers go '' 'Go ') ${C_GRAY}/${C_RESET} $(kz_vers php '' 'PHP ') ${C_GRAY}/${C_RESET} $(kz_vers rust '' 'Rust ')"

  KZ_KVW=12
  kz_sec "ACTIVE SERVICES"
  if [[ -n ${CF_TUNNEL_TOKEN:-} ]]; then
    kz_cf_running && st="${C_GREEN}tunnel aktif${C_RESET} ${C_GRAY}(domain di dashboard Cloudflare)${C_RESET}" || st="${C_YELLOW}tunnel belum jalan${C_RESET}"
    kz_kvr "Custom Domain" "$st"
  elif [[ -n ${SUBDOMAIN:-} ]]; then
    kz_cf_running && st="${C_GREEN}https://$(kz_cf_host)${C_RESET} ${C_GRAY}→ :${PORT:-3000}${C_RESET}" || st="${C_YELLOW}https://$(kz_cf_host)${C_RESET} ${C_GRAY}→ :${PORT:-3000} (belum aktif, ketik 'cf')${C_RESET}"
    kz_kvr "Subdomain" "$st"
  else
    kz_kv "Subdomain" "belum diatur — isi SUBDOMAIN (*.${KZ_BASE_DOMAIN})" "$C_GRAY"
  fi
  [[ -n $port ]] && kz_kv "Port Panel" "${port}  → http://${ip//tidak terdeteksi/${SERVER_IP:-host}}:${port}" "$C_GREEN"
  if kz_kuma_running; then st="${C_GREEN}Running${C_RESET} ${C_GRAY}(:$(kz_kuma_port))${C_RESET}"
  elif kz_kuma_installed; then st="${C_GREEN}Ready${C_RESET} ${C_GRAY}(:$(kz_kuma_port) via kuma start)${C_RESET}"
  else st="${C_GREEN}Ready${C_RESET} ${C_GRAY}(:$(kz_kuma_port) via kuma start)${C_RESET}"; fi
  kz_kvr "Uptime Kuma" "$st"
  n=$(pm2 jlist 2>/dev/null | jq 'length' 2>/dev/null); [[ -n $n && $n != 0 ]] && kz_kv "PM2" "$n proses (pm2-list)" "$C_GREEN"
  cmd=$(kz_startup_get 2>/dev/null)
  if kz_app_running; then st="${C_GREEN}BERJALAN${C_RESET} ${C_GRAY}(PID $(kz_app_pid))${C_RESET}"; else st="${C_YELLOW}BERHENTI${C_RESET} ${C_GRAY}— ketik 'run startup'${C_RESET}"; fi
  kz_kvr "Aplikasi" "$st"
  kz_kv "Startup" "${cmd:-<belum diatur / auto-detect gagal>}" "$C_YELLOW"

  kz_sec "QUICK DEVELOPER TIPS"
  kz_kv "Jalankan" "run startup | restart | cancel | stop" "$C_YELLOW"
  kz_kv "Bot 24/7" "pm2 start index.js --name bot && pm2-save" "$C_YELLOW"
  kz_kv "Versi" "nvm use 24 | use python 3.13 | versions" "$C_YELLOW"
  kz_kv "Tunnel & Env" "tunnel 3000 --bg | killport 3000 | vault lock" "$C_YELLOW"
  printf '\n'
}
