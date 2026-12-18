#!/bin/bash
# ──────────────────────────────────────────────────────────────
#  KzHOST — entrypoint container (gaya yolks Pterodactyl)
#  Mengevaluasi variabel STARTUP dari panel; default: kzhost
# ──────────────────────────────────────────────────────────────
cd /home/container || exit 1

# Simpan PATH asli image agar runtime pilihan bisa diprioritaskan
export KZ_BASE_PATH="$PATH"
export HOME=/home/container
export USER=container
export TZ="${TZ:-UTC}"

# Alamat internal container (seperti yolks)
INTERNAL_IP=$(ip route get 1 2>/dev/null | awk '{print $(NF-2);exit}')
export INTERNAL_IP

# Ubah {{VAR}} ala panel menjadi ${VAR}, lalu jalankan
MODIFIED_STARTUP=$(echo -e "${STARTUP:-kzhost}" | sed -e 's/{{/${/g' -e 's/}}/}/g')
printf '\033[1;36m[kzhost]\033[0m %s\n' "booting: ${MODIFIED_STARTUP}"

# shellcheck disable=SC2086
eval ${MODIFIED_STARTUP}
