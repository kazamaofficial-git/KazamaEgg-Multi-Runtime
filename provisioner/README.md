# KzHOST Subdomain Provisioner

Layanan kecil **untuk admin** yang membuat subdomain gratis `*.kazamahost.web.id` bagi setiap server.
Container user memanggilnya saat boot (`SUBDOMAIN` diisi) lalu menjalankan `cloudflared` dengan token yang diterima.

```
user isi SUBDOMAIN=mybot  →  POST /v1/claim  →  buat Tunnel + DNS CNAME mybot.kazamahost.web.id
                          ←  { hostname, token }  →  cloudflared tunnel run  →  localhost:PORT
```

## Pasang (di VPS/server milikmu, bukan di container user)
1. Cloudflare → **My Profile → API Tokens → Create Token** dengan izin:
   `Account · Cloudflare Tunnel · Edit` dan `Zone · DNS · Edit` (zona `kazamahost.web.id`).
2. Jalankan (Node ≥ 18, tanpa dependensi):
   ```bash
   export CF_API_TOKEN=...  CF_ACCOUNT_ID=...  CF_ZONE_ID=...
   export PROVISION_KEY=$(openssl rand -hex 24)
   node server.js          # atau: pm2 start server.js --name kz-provisioner
   ```
3. Taruh di belakang HTTPS (mis. Cloudflare Tunnel / Nginx) → `https://prov.domainmu.com`.
4. Di panel Pterodactyl, edit egg → variabel **admin**:
   `KZ_DOMAIN_API = https://prov.domainmu.com` dan `KZ_DOMAIN_KEY = <PROVISION_KEY>`.

## API
| Endpoint | Body | Hasil |
|---|---|---|
| `POST /v1/claim` | `{subdomain, port, server_id}` | `{hostname, token}` |
| `POST /v1/release` | `{server_id}` | `{ok:true}` |
| `GET /health` | – | `{ok:true}` |

Header wajib: `Authorization: Bearer <PROVISION_KEY>`.
Satu server = satu tunnel; subdomain pertama yang diklaim dimiliki `server_id` (UUID server) itu.
Nama dicadangkan (`www`, `api`, `panel`, `mail`, ...) ditolak. Status disimpan di `provisioner-data.json`.

> Catatan keamanan: `KZ_DOMAIN_KEY` ikut menjadi environment container, jadi user dengan akses shell bisa membacanya.
> Itu cukup untuk membatasi klaim ke host milikmu, tetapi jangan pakai kunci yang sama untuk hal lain.
