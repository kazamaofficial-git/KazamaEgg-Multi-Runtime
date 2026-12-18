<div align="center">

<!-- HEADER BANNER -->
<img width="100%" src="https://capsule-render.vercel.app/api?type=waving&color=gradient&customColorList=12,20,35&height=220&section=header&text=KazamaEgg%20Multi%20Runtime&fontSize=52&fontColor=ffffff&animation=twinkling&fontAlignY=38&desc=KzHOST%20%7C%20KazamaHOST%20%E2%80%A2%20One%20Egg%2C%20Seven%20Runtimes&descAlignY=58&descSize=19"/>

<!-- TYPING ANIMATION -->
<a href="https://github.com/kazamaofficial-git/KazamaEgg-Multi-Runtime">
  <img src="https://readme-typing-svg.demolab.com?font=Fira+Code&weight=600&size=22&pause=1000&color=61DAFB&center=true&vCenter=true&random=false&width=700&height=50&lines=Welcome+to+KazamaEgg+Multi+Runtime+%F0%9F%9A%80;NodeJS+%7C+Bun+%7C+Deno+%7C+Python+%7C+Go+%7C+PHP+%7C+Rust+%E2%9A%A1;Pilih+Versi+%E2%80%A2+Ketik+%27run+startup%27+%F0%9F%94%A5;container%40kzhost+%E2%80%A2+Powered+by+Kazama+Tech+%F0%9F%92%AB" alt="Typing SVG" />
</a>

<br/><br/>

<!-- BADGES -->
<p align="center">
  <img src="https://img.shields.io/badge/Pterodactyl-Egg_PTDL__v2-2CA5E0?style=for-the-badge" alt="Pterodactyl"/>
  <img src="https://img.shields.io/badge/Ubuntu-22.04-E95420?style=for-the-badge&logo=ubuntu&logoColor=white" alt="Ubuntu"/>
  <img src="https://img.shields.io/badge/arch-amd64_%7C_arm64-6DA55F?style=for-the-badge" alt="Arch"/>
  <img src="https://img.shields.io/badge/license-MIT-4285F4?style=for-the-badge" alt="MIT"/>
</p>

<p align="center">
  <a href="https://www.kazamasite.biz.id" target="_blank">
    <img src="https://img.shields.io/badge/🌐_Website-4285F4?style=for-the-badge&logoColor=white" alt="Website"/>
  </a>
  <a href="https://www.instagram.com/kazamaofficial.ig" target="_blank">
    <img src="https://img.shields.io/badge/Instagram-E4405F?style=for-the-badge&logo=instagram&logoColor=white" alt="Instagram"/>
  </a>
  <a href="https://t.me/DhilzzKZ" target="_blank">
    <img src="https://img.shields.io/badge/Telegram-2CA5E0?style=for-the-badge&logo=telegram&logoColor=white" alt="Telegram"/>
  </a>
  <a href="https://t.me/kazamachannel" target="_blank">
    <img src="https://img.shields.io/badge/Channel-Updates-2CA5E0?style=for-the-badge&logo=telegram&logoColor=white" alt="Channel"/>
  </a>
</p>

</div>

---

# 💫 Tentang KazamaEgg Multi Runtime

**KazamaEgg Multi Runtime** adalah egg Pterodactyl "semua dalam satu" dari **KazamaHOST** (disingkat **KzHOST**). Satu egg, satu image Docker, tujuh runtime — versinya dipilih langsung dari panel.

- 🧩 **Multi runtime**: NodeJS, Bun, Deno, Python, Go, PHP, dan Rust
- 🧰 **60+ CLI bawaan**: pm2, nvm, yarn/pnpm, uv, composer, tunnel, vault, ffmpeg, tesseract, yt-dlp, chromium, dst
- 🌐 **Subdomain gratis** `*.kazamahost.web.id` + Cloudflare Tunnel untuk domain sendiri
- 🔔 Notifikasi Discord/Telegram, proxy keluar, Uptime Kuma, SSH *(Coming Soon)*
- 🎯 **Pilih versi**: `lts`, `latest`, `22`, `3.12`, `1.24`, `8.3`, `nightly`, atau versi persis — dipasang otomatis saat pertama dipakai
- ⚙️ **Startup command ala egg NodeJS**: variabel `STARTUP_CMD`, git clone/pull otomatis, install dependensi otomatis, placeholder `{{SERVER_PORT}}`
- 💻 **Shell interaktif** dengan prompt `container@kzhost` + banner sambutan
- ▶️ **`run startup`** untuk menjalankan aplikasi, **`help`** untuk daftar perintah
- 🔁 **Ganti runtime kapan saja** dari console tanpa rebuild: `use node 24`, `use python 3.13`, ...

---

# 🖥️ Tampilan Console

```text
╭─ container@kzhost: /home/container    [ ONLINE • READY ]
╰──────────────────────────────────────────────────────────────

 _  __      _   _   ___   ____   _____
| |/ / ____| | | | / _ \ / ___| |_   _|
| ' / |_  /| |_| || | | |\___ \   | |
| . \  / / |  _  || |_| | ___) |  | |
|_|\_\/___||_| |_| \___/ |____/   |_|

KazamaHOST (KzHOST) Linux Runtime Environment • v1.0.0
Ketik help untuk daftar perintah • sysinfo untuk muat ulang

SYSTEM INFO
● Server Host  : kzhost-srv-01
● Outbound IP  : 103.x.x.x
● OS & Arch    : Ubuntu 22.04 LTS (x86_64)
● Resource     : RAM 212 MB / 1024 MB • CPU 2 core • Disk 310M / 10G (4%)

RUNTIMES & ENGINES
● NodeJS       : 22.12.0 (aktif)  [terpasang: 22.12.0 · 24.1.0]
● Bun          : belum terpasang  → use bun <versi>
● Python       : 3.12 (aktif)
● Go           : 1.24.5 (aktif)
...

ACTIVE SERVICES
● Port         : 25120  → http://103.x.x.x:25120
● Aplikasi     : BERHENTI — ketik 'run startup'
● Startup      : node index.js

QUICK DEVELOPER TIPS
● Jalankan     : run startup  |  stop  |  restart  |  status
● Runtime      : use node 22  |  use python 3.13  |  use go 1.24  |  versions
● Utilitas     : startup set <cmd>  |  env set K V  |  killport 3000  |  update

container@kzhost:~$ run startup
```

---

# 🚀 Instalasi

### 1. Image Docker
Image dibangun otomatis oleh GitHub Actions ke GHCR:

```text
ghcr.io/kazamaofficial-git/kazamaegg-multi-runtime:latest
```

Platform: `linux/amd64`. Build sendiri (opsional):

```bash
git clone https://github.com/kazamaofficial-git/KazamaEgg-Multi-Runtime
cd KazamaEgg-Multi-Runtime
docker build -t ghcr.io/kazamaofficial-git/kazamaegg-multi-runtime:latest .
```

### 2. Import Egg
1. Unduh [`egg-kazama-multi-runtime.json`](./egg-kazama-multi-runtime.json)
2. Panel Admin → **Nests** → pilih nest → **Import Egg** → pilih file → **Import**
3. Buat server dengan egg **KazamaEgg Multi Runtime**, atur variabel, lalu nyalakan.

> Kalau repository/package GHCR kamu privat, ubah visibilitas package menjadi **Public** agar Wings bisa menarik image-nya.

---

# 🐳 Pilih Versi lewat Docker Image

Di panel (Startup → **Docker Image**) pilih salah satu:

| Image | Isi |
|---|---|
| `:latest` — *Semua Runtime Terbaru (rekomendasi)* | Node, Bun, Deno, Python, Go, PHP, Rust versi terbaru |
| `:node22` · `:node24` | Terbaru + Node.js 22 / 24 sebagai default |
| `:python3.12` · `:python3.13` | Terbaru + Python 3.12 / 3.13 sebagai default |
| `:go1.26` | Terbaru + Go 1.26 sebagai default |
| `:php8.2` · `:php8.3` · `:php8.4` | Terbaru + PHP 8.2 / 8.3 / 8.4 sebagai default |

Varian **menambah** satu versi di atas image dasar (versi terbaru tetap ada), jadi `nvm ls` / `versions` menampilkan keduanya dan bisa ditukar kapan saja dengan `nvm use` / `use`. CI membangun ulang tiap Senin agar `latest` selalu segar. Menambah varian baru: tambahkan satu baris di `matrix` pada `.github/workflows/docker.yml` dan satu entri `docker_images` di egg.

```bash
docker build -t kzhost:latest .                                                   # image dasar (semua terbaru)
docker build -f Dockerfile.variant --build-arg BASE_IMAGE=kzhost:latest \
             --build-arg RT=nodejs --build-arg VER=22 -t kzhost:node22 .          # varian
```

---

# 🧩 Variabel Egg (Tab Startup)

| Kategori | Variabel | Default | Fungsi |
|---|---|---|---|
| System | `STARTUP_CMD` | *(kosong)* | Perintah untuk `run startup`. Kosong = deteksi otomatis |
| Runtime | `NODE_VERSION` | *(kosong)* | Kosong = ikut Docker image. Opsional: `22` `24` `26` `lts` atau versi persis |
| Runtime | `PYTHON_VERSION` | *(kosong)* | `3.12` `3.13` `latest` |
| Runtime | `GO_VERSION` | *(kosong)* | `1.24` `latest` |
| Runtime | `PHP_VERSION` | *(kosong)* | `8.2` `8.3` `8.4` `latest` |
| Runtime | `DENO_VERSION` | *(kosong)* | `2` `2.1` `latest` |
| Runtime | `BUN_VERSION` | *(kosong)* | `latest` `1` `1.2` |
| Runtime | `COMPOSER_VERSION` | `latest` | `latest` `2` `lts` `2.7.9` |
| Runtime | `RUST_VERSION` | *(kosong)* | `stable` `beta` `nightly` `1.80` |
| Networking | `SUBDOMAIN` | *(kosong)* | `mybot` → `https://mybot.kazamahost.web.id` |
| Networking | `PORT` | `3000` | Port aplikasi yang dituju subdomain (juga `$PORT`) |
| Networking | `CF_TUNNEL_TOKEN` | *(kosong)* | Cloudflare Tunnel untuk **domain sendiri** |
| Proxy | `PROXY_TYPE` `PROXY_HOST` `PROXY_PORT` `PROXY_USER` `PROXY_PASS` | `http` | Proxy keluar untuk shell, installer, dan aplikasi |
| Automation | `GIT_REPO` `GIT_BRANCH` `GIT_ACCESS_TOKEN` `GIT_USERNAME` `GIT_EMAIL` | – | Clone otomatis + identitas git |
| Notification | `DISCORD_WEBHOOK_URL` `TELEGRAM_BOT_TOKEN` `TELEGRAM_CHAT_ID` | – | Notifikasi server online/berhenti & app crash |
| Monitoring | `ENABLE_UPTIME_KUMA` `UPTIME_KUMA_PORT` `AUTO_UPDATE_UPTIME_KUMA` | `0` `3001` `0` | Uptime Kuma via PM2 |
| Runtime | `AUTO_UPDATE_PIP` | `0` | Perbarui pip tiap boot |
| *KzHOST* | `AUTO_START` | `0` | `1` = jalankan startup otomatis (seperti egg NodeJS) |
| *KzHOST* | `EXIT_WITH_APP` | `0` | `1` = server ikut berhenti bila app berhenti/crash |
| *KzHOST* | `AUTO_UPDATE` | `1` | `git pull` tiap `run startup` |
| *KzHOST* | `INSTALL_DEPS` `PACKAGES` | `1` | Pasang dependensi / paket tambahan otomatis |
| *KzHOST* | `CUSTOM_ENVIRONMENT_VARIABLES` | – | `KEY=VALUE;KEY2=VALUE2` |
| *Admin* | `KZ_BASE_DOMAIN` `KZ_DOMAIN_API` `KZ_DOMAIN_KEY` | `kazamahost.web.id` | Tersembunyi dari user — lihat [provisioner](./provisioner/README.md) |

> **Semua runtime versi terbaru sudah terpasang di image dan aktif otomatis** — tidak perlu `use`. Versi lain dipilih lewat **Docker Image** (lihat bawah). Variabel `*_VERSION` hanya opsional untuk versi di luar image; versi tambahan dipasang otomatis sekali ke `/home/container/.kzhost/rt/`.

### 🌐 Subdomain `*.kazamahost.web.id` & Domain Sendiri

| Mode | Cara | Catatan |
|---|---|---|
| **Subdomain gratis** | Isi `SUBDOMAIN` + `PORT` | Butuh [provisioner](./provisioner/README.md) milik admin (`KZ_DOMAIN_API`/`KZ_DOMAIN_KEY`). Cek dengan perintah `cf` |
| **Domain sendiri** | Isi `CF_TUNNEL_TOKEN` | Buat tunnel di Cloudflare Zero Trust, arahkan hostname → `http://localhost:<PORT>` |
| **Sementara** | `tunnel 3000 --bg` | URL `trycloudflare.com` acak (tanpa akun) |

---

# 🧰 Master Direktori CLI & Utilitas Bawaan

| Perintah | Kategori | Fungsi |
|---|---|---|
| `ssh` | Runtimes | Akses SSH — **Coming Soon** |
| `node` / `nodejs` | Runtimes | Node.js 22 (LTS) / 24 / 26 — pilih lewat `NODE_VERSION` |
| `nvm` | Runtimes | `nvm use 24`, `nvm install`, `nvm ls`, `nvm ls-remote` |
| `bun` / `bunx` | Runtimes | Runtime & package manager JS/TS ultra cepat |
| `deno` | Runtimes | Runtime modern JS/TS |
| `python3` / `python` | Runtimes | Python 3.12 / 3.13 / dst (via uv) |
| `go` / `gofmt` | Runtimes | Compiler Go |
| `php` | Runtimes | PHP 8.2 – 8.4 CLI (static, ekstensi umum) |
| `rustc` / `cargo` / `rustup` | Runtimes | Rust + rustfmt + clippy |
| `gcc` / `g++` / `cmake` | Runtimes | Compiler & build tools untuk modul native |
| `npm` / `npx` | Package Managers | Package manager Node standar |
| `npm-update` / `update-npm` | Package Managers | Perbarui npm ke rilis terbaru |
| `yarn` | Package Managers | Yarn |
| `pnpm` / `pn` / `pnx` | Package Managers | pnpm + alias singkat (`pnx` = `pnpm dlx`) |
| `pip` / `pip3` | Package Managers | Package installer Python |
| `uv` / `uvx` | Package Managers | Astral UV |
| `composer` | Package Managers | Composer (versi `COMPOSER_VERSION`) |
| `ntop` / `nstat` | Core Tools | Proses & CPU/RAM · statistik jaringan |
| `kazama-lock` (`kz-lock`) | Core Tools | `kazama-lock bot node index.js` — cegah proses ganda |
| `killport` / `free-port` | Core Tools | Bebaskan port yang nyangkut (fix `EADDRINUSE`) |
| `vault` (`kz-vault`) | Core Tools | `.env` ⇄ `.env.vault`: `lock` `unlock` `view` `set` `edit` `run` |
| `headroom` | AI & Gateway | *Tidak disertakan* — lihat catatan di bawah |
| `kuma` / `uptime-kuma` | Monitoring | Uptime Kuma: `install` `start` `stop` `restart` `status` `update` `reset-password` |
| `pm2` · `pm2-save` · `pm2-list` | Process | Daemon 24/7 untuk Node/Bun/Python/PHP/Go/Rust |
| `nodemon` | Process | Auto-reload saat file berubah |
| `stop` / `cancel` | Process | `stop` = matikan server tertib · `cancel` = hentikan aplikasi saja |
| `tunnel` | Network | `tunnel 3000`, `--bg`, `tunnel tcp 25565` (Bore), `tunnel lt 3000` |
| `cf` / `cf-update` | Network | Status rute `*.kazamahost.web.id` / perbarui `cloudflared` |
| `myip` | Network | IP keluar untuk daftar Whitelist API (Midtrans, Xendit, Digiflazz) |
| `ports` | Network | Port TCP/UDP yang listening |
| `speedtest` | Network | Uji kecepatan & latensi |
| `cloudflared` · `bore` · `lt` | Network | Engine tunnel |
| `websocat` / `ws` | Network | Uji endpoint WebSocket `ws://` `wss://` |
| `curl` `wget` `dig` `ping` | Network | HTTP client, DNS, ping |
| `bench` / `syscheck` | Diagnostics | Uji disk/CPU/latensi · cek kesehatan sistem |
| `sysinfo` / `refresh` | Diagnostics | Tampilkan ulang banner |
| `ff` / `fastfetch` | Diagnostics | Ringkasan OS visual |
| `clean-cache` | Diagnostics | Bersihkan cache npm, yarn, pnpm, pip, uv, composer, cargo, `.tmp` |
| `protect-env` | Diagnostics | `chmod 600` file `.env` & kredensial |
| `test-notify` | Diagnostics | Tes Discord Webhook & Telegram Bot |
| `ffmpeg` / `ffprobe` | Multimedia | Konversi video/audio, voice note Opus, stiker animasi |
| `sox` | Multimedia | Pengolah audio |
| `tesseract` | Multimedia | OCR bahasa Indonesia (`ind`) & Inggris (`eng`) |
| `convert` / `cwebp` / `gif2webp` | Multimedia | ImageMagick & WebP toolkit |
| `vips` / `vipsheader` | Multimedia | libvips (siap untuk `sharp`) |
| `chromium-browser` | Multimedia | Chrome headless untuk Puppeteer/Playwright |
| `yt-dlp` | Multimedia | Downloader audio/video |
| `gh` / `git` | Git & Shell | GitHub CLI & Git |
| `nano` / `vim` | Git & Shell | Editor terminal |
| `jq` · `zip` / `unzip` / `tar` | Git & Shell | JSON processor, arsip |
| `ll` / `la` / `cls` | Git & Shell | Shortcut `ls -lah`, `ls -A`, `clear` |

> **Tidak disertakan:** semua tool & variabel database (`db`, `db-web`, `mysql`, `redis-cli`, `sqlite3`, `psql`, `REDIS_*`, `MYSQL_*`) dan **9Router** (`9router`, `9pass`, `9update`, `ENABLE_9ROUTER`, `ROUTER9_PORT`, `INITIAL_PASSWORD`, `AUTO_UPDATE_9ROUTER`), sesuai permintaan. `headroom` juga ditunda sampai paketnya dipastikan.

Ketik **`help`** di console untuk daftar interaktif (`help runtime` · `app` · `process` · `network` · `tools`). CLI yang sama tersedia sebagai `kz <perintah>`.

### Perintah inti

| Perintah | Fungsi |
|---|---|
| `run startup` | Jalankan startup command (background, console tetap bisa dipakai) |
| `run startup -f` | Foreground (input console diteruskan ke aplikasi) |
| `restart` · `status` · `cancel` · `stop` | Kendalikan aplikasi / server |
| `startup` · `startup set <cmd>` · `startup reset` | Lihat / ganti startup command |
| `use <runtime> [versi]` | `use python 3.13`, `use rust nightly`, `use go 1.24` ... |
| `versions` · `available <rt>` · `install` · `remove` · `update <rt>` | Kelola versi runtime |
| `deps` · `update` (`pull`) | Pasang dependensi / `git pull` |
| `env set K V` · `env unset K` · `env list` | Variabel environment permanen |

```bash
nvm use 24                         # Node 24
use python 3.13                    # Python 3.13 (Node tetap aktif)
vault lock                         # .env → .env.vault (terenkripsi)
pm2 start index.js --name bot && pm2-save    # bot 24/7, otomatis pulih saat boot
tunnel 3000 --bg                   # URL publik sementara
run startup
```

Placeholder gaya panel didukung di startup command: `php -S 0.0.0.0:{{PORT}}`.

### 🔎 Deteksi Otomatis (bila `STARTUP_CMD` kosong)

| Proyek | Urutan |
|---|---|
| Node | `npm start` (jika ada script `start`) → `index.js` `app.js` `main.js` `server.js` `bot.js` |
| Bun / Deno | `bun run start` / `deno task start` → `index.ts` `main.ts` ... |
| Python | `main.py` `app.py` `bot.py` `index.py` `run.py` `server.py` |
| Go | `go run .` |
| PHP | `php artisan serve` (Laravel) → `php -S 0.0.0.0:{{PORT}}` |
| Rust | `cargo run --release` |

---

# 📁 Struktur Project

```text
KazamaEgg-Multi-Runtime/
├── egg-kazama-multi-runtime.json   # Egg Pterodactyl (PTDL_v2)
├── Dockerfile                      # Ubuntu 22.04 + 60+ CLI + semua runtime terbaru ter-bake
├── Dockerfile.variant              # Varian: tambah 1 versi runtime sebagai default
├── scripts/
│   ├── entrypoint.sh               # Entrypoint ala yolks (eval STARTUP)
│   ├── boot.sh                     # Boot + shell container@kzhost
│   ├── commands.sh                 # help & dispatcher perintah
│   ├── tools.sh                    # vault, lock, notify, proxy, ntop, bench, ...
│   ├── net.sh                      # tunnel, subdomain/cloudflared, Uptime Kuma, nvm
│   ├── banner.sh · app.sh · runtimes.sh · lib.sh
│   ├── kz · kz-tool · kz-bake      # CLI `kz`, multiplexer perintah, pemasang runtime saat build
├── provisioner/                    # Server subdomain *.kazamahost.web.id (admin)
├── assets/logo.txt                 # Logo ASCII KZHOST
├── .github/workflows/docker.yml    # Build & push image ke GHCR (amd64)
├── Kazama.md · LICENSE · README.md
```

---

# ❓ FAQ

**Server hidup tapi aplikasi tidak jalan?**
Itu disengaja (`AUTO_START=0`). Ketik `run startup`, atau set `AUTO_START=1` agar langsung jalan seperti egg NodeJS. Untuk perilaku server "mati bila app mati", aktifkan juga `EXIT_WITH_APP=1`.

**Tombol Stop di panel?**
Mengirim `SIGINT`: aplikasi dihentikan dengan `SIGTERM` (batas 15 detik, lalu `SIGKILL`), kemudian server berhenti.

**Pemasangan runtime gagal?**
Node tidak bisa mengunduh dari `nodejs.org`, `github.com`, `go.dev`, `dl.static-php.dev`, `static.rust-lang.org`, atau `pypi/astral` bila jaringan node diblokir firewall. Pastikan Wings punya akses keluar ke host tersebut. Untuk menghindari limit API GitHub saat memilih versi parsial Bun/Deno, pakai versi persis (mis. `1.2.3`) atau `latest`.

**CPU lama tanpa AVX2 (Bun crash)?**
Atur environment `KZ_BUN_BASELINE=1` lewat `CUSTOM_ENVIRONMENT_VARIABLES`, lalu `use bun latest`.

---

# 💳 Support & Payments (QRIS)

<div align="center">
  <p>Dukung project open source & layanan Kazama Tech melalui QRIS All Payment di bawah ini:</p>
  <br/>
  <img src="https://www.kazamasite.biz.id/images/qris.jpg" alt="Kazama Tech QRIS Payment" width="300px" style="border-radius: 12px; box-shadow: 0px 4px 12px rgba(0,0,0,0.3);"/>
  <br/><br/>
  <p><i>Scan menggunakan GoPay, OVO, Dana, ShopeePay, LinkAja, atau Mobile Banking pilihan Anda.</i></p>
</div>

---

# 🚀 Repository Lain

<p align="center">
  <a href="https://github.com/kazamaofficial-git/KazamaDownloader">
    <img src="https://github-readme-stats.shion.dev/api/pin/?username=kazamaofficial-git&repo=KazamaDownloader&theme=tokyonight&hide_border=false" alt="Kazama Downloader" />
  </a>
  &nbsp;&nbsp;
  <a href="https://github.com/kazamaofficial-git/railway-ubuntu-ssh">
    <img src="https://github-readme-stats.shion.dev/api/pin/?username=kazamaofficial-git&repo=railway-ubuntu-ssh&theme=tokyonight&hide_border=false" alt="Kazama Ubuntu SSH" />
  </a>
</p>

Profil lengkap Kazama Tech: [`Kazama.md`](./Kazama.md)

---

<div align="center">

[![Profile Views](https://komarev.com/ghpvc/?username=kazamaofficial-git&icon=0&color=0077B5&style=for-the-badge)](https://github.com/kazamaofficial-git)

<br/>

<sub><i>KazamaHOST (KzHOST) — Proudly crafted with passion & code — <b>Kazama Tech</b> ⚡</i></sub>

</div>
