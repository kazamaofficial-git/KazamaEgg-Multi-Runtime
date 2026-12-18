# ──────────────────────────────────────────────────────────────
#  KazamaEgg Multi Runtime — KzHOST (KazamaHOST)
#  NodeJS · Bun · Deno · Python · Go · PHP · Rust  (versi dipilih saat runtime)
#  + toolchain CLI: pm2, yarn, pnpm, cloudflared, bore, ffmpeg, tesseract, yt-dlp, dst.
#  https://github.com/kazamaofficial-git/KazamaEgg-Multi-Runtime
#  Target: linux/amd64
# ──────────────────────────────────────────────────────────────
FROM ubuntu:22.04

LABEL org.opencontainers.image.title="KazamaEgg Multi Runtime" \
      org.opencontainers.image.description="KzHOST (KazamaHOST) multi-runtime image for Pterodactyl" \
      org.opencontainers.image.source="https://github.com/kazamaofficial-git/KazamaEgg-Multi-Runtime" \
      org.opencontainers.image.licenses="MIT"

ARG DEBIAN_FRONTEND=noninteractive

# ── Paket sistem ──────────────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates curl wget git jq unzip zip xz-utils tar gzip bzip2 gnupg \
        build-essential pkg-config cmake make libssl-dev libffi-dev zlib1g-dev libsqlite3-dev \
        python3 openssl openssh-client rsync util-linux \
        iproute2 iputils-ping dnsutils net-tools psmisc procps lsof htop \
        nano vim less tini tzdata locales \
        ffmpeg sox libsox-fmt-all \
        tesseract-ocr tesseract-ocr-eng tesseract-ocr-ind \
        imagemagick webp libvips-tools \
        speedtest-cli \
        fonts-liberation libnss3 libatk1.0-0 libatk-bridge2.0-0 libcups2 libdrm2 libxkbcommon0 \
        libxcomposite1 libxdamage1 libxfixes3 libxrandr2 libgbm1 libasound2 libpango-1.0-0 \
        libcairo2 libx11-xcb1 libxshmfence1 \
    && locale-gen en_US.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

# ── GitHub CLI (gh) ───────────────────────────────────────────
RUN mkdir -p -m 755 /etc/apt/keyrings \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/*

# ── Google Chrome stable → perintah `chromium-browser` (headless / Puppeteer / Playwright) ──
RUN curl -fsSL -o /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb \
    && apt-get update && apt-get install -y --no-install-recommends /tmp/chrome.deb \
    && rm -f /tmp/chrome.deb && rm -rf /var/lib/apt/lists/* \
    && printf '#!/bin/sh\nexec /usr/bin/google-chrome-stable --no-sandbox --disable-dev-shm-usage --disable-gpu "$@"\n' > /usr/local/bin/chromium-browser \
    && chmod +x /usr/local/bin/chromium-browser

# ── Binary tunggal: cloudflared, bore, websocat, yt-dlp, fastfetch ──
RUN set -eux; \
    curl -fsSL -o /usr/local/bin/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64; \
    tag=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/ekzhang/bore/releases/latest); tag="${tag##*/}"; \
    curl -fsSL "https://github.com/ekzhang/bore/releases/download/${tag}/bore-${tag}-x86_64-unknown-linux-musl.tar.gz" | tar -xz -C /usr/local/bin bore; \
    curl -fsSL -o /usr/local/bin/websocat https://github.com/vi/websocat/releases/latest/download/websocat.x86_64-unknown-linux-musl; \
    curl -fsSL -o /usr/local/bin/yt-dlp https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp_linux; \
    curl -fsSL -o /tmp/fastfetch.deb https://github.com/fastfetch-cli/fastfetch/releases/latest/download/fastfetch-linux-amd64.deb; \
    apt-get update && apt-get install -y --no-install-recommends /tmp/fastfetch.deb && rm -f /tmp/fastfetch.deb && rm -rf /var/lib/apt/lists/*; \
    chmod +x /usr/local/bin/cloudflared /usr/local/bin/bore /usr/local/bin/websocat /usr/local/bin/yt-dlp; \
    ln -s /usr/local/bin/websocat /usr/local/bin/ws; \
    ln -s /usr/bin/fastfetch /usr/local/bin/ff; \
    ln -s /usr/bin/speedtest-cli /usr/local/bin/speedtest

# ── Node.js LTS bawaan + tool global (pm2, nodemon, yarn, pnpm, localtunnel) ──
RUN set -eux; \
    ver=$(curl -fsSL https://nodejs.org/dist/index.json | jq -r '[.[] | select(.lts != false)][0].version'); \
    mkdir -p /opt/node; \
    curl -fsSL "https://nodejs.org/dist/${ver}/node-${ver}-linux-x64.tar.xz" | tar -xJ --strip-components=1 -C /opt/node; \
    export PATH=/opt/node/bin:$PATH; \
    npm install -g --no-audit --no-fund pm2 nodemon yarn pnpm localtunnel; \
    ln -s /opt/node/bin/node /usr/local/bin/nodejs; \
    printf '#!/bin/sh\nexec pnpm "$@"\n' > /usr/local/bin/pn; \
    printf '#!/bin/sh\nexec pnpm dlx "$@"\n' > /usr/local/bin/pnx; \
    chmod +x /usr/local/bin/pn /usr/local/bin/pnx; \
    for b in node npm npx pm2 nodemon yarn pnpm lt; do ln -sf /opt/node/bin/$b /usr/local/bin/$b; done

# ── Astral uv (+ uvx) — pemasang banyak versi Python ──────────
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/

ENV LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 \
    PUPPETEER_EXECUTABLE_PATH=/usr/bin/google-chrome-stable \
    CHROME_PATH=/usr/bin/google-chrome-stable

# ── Skrip KzHOST + perintah bawaan ────────────────────────────
COPY scripts/ /opt/kzhost/scripts/
COPY assets/  /opt/kzhost/assets/
COPY scripts/entrypoint.sh /entrypoint.sh
RUN set -eux; chmod +x /opt/kzhost/scripts/* /entrypoint.sh; \
    ln -s /opt/kzhost/scripts/kz /usr/local/bin/kz; \
    ln -s /opt/kzhost/scripts/boot.sh /usr/local/bin/kzhost; \
    for c in nvm ntop nstat kazama-lock kz-lock killport free-port vault kz-vault kazama-vault tunnel cf cf-update myip \
             bench syscheck refresh clean-cache protect-env test-notify kuma uptime-kuma npm-update update-npm \
             pm2-save pm2-list cancel stop; do \
        ln -sf /opt/kzhost/scripts/kz-tool /usr/local/bin/$c; \
    done; \
    printf 'export KZ_ROOT=/opt/kzhost\nalias ll="ls -lah --color=auto"\nalias la="ls -A --color=auto"\nalias cls=clear\n' > /etc/profile.d/kzhost.sh; \
    printf '. /etc/profile.d/kzhost.sh\n' >> /etc/bash.bashrc

# ── Semua runtime TERBARU sudah terpasang di image (otomatis aktif saat boot) ──
# Versi lain dipilih lewat varian image (Dockerfile.variant) atau variabel *_VERSION di panel.
RUN set -eux; \
    for rt in nodejs bun deno python go php rust; do /opt/kzhost/scripts/kz-bake "$rt" latest; done; \
    rm -rf /opt/kzhost/baked/cache /opt/kzhost/baked/logs /opt/kzhost/baked/run; \
    chmod -R a+rX /opt/kzhost/baked; cat /opt/kzhost/baked/defaults

# Pengguna non-root seperti yolks Pterodactyl
RUN useradd -m -d /home/container -s /bin/bash container

USER container
ENV USER=container HOME=/home/container KZ_ROOT=/opt/kzhost KZ_BAKED_HOME=/opt/kzhost/baked
WORKDIR /home/container

STOPSIGNAL SIGINT
ENTRYPOINT ["/usr/bin/tini", "-g", "--"]
CMD ["/bin/bash", "/entrypoint.sh"]
