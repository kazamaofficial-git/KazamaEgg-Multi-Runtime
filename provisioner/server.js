#!/usr/bin/env node
// KzHOST subdomain provisioner — untuk ADMIN (jalankan di server/VPS milikmu, bukan di container user).
// Membuat Cloudflare Tunnel + DNS CNAME untuk <subdomain>.<BASE_DOMAIN> dan mengembalikan token tunnel.
// Tanpa dependensi (Node >= 18).
'use strict';
const http = require('http');
const fs = require('fs');

const CFG = {
  token: process.env.CF_API_TOKEN,          // API Token: Account>Cloudflare Tunnel:Edit, Zone>DNS:Edit
  account: process.env.CF_ACCOUNT_ID,
  zone: process.env.CF_ZONE_ID,             // zona kazamahost.web.id
  base: process.env.BASE_DOMAIN || 'kazamahost.web.id',
  key: process.env.PROVISION_KEY,           // sama dengan KZ_DOMAIN_KEY di egg
  port: +(process.env.LISTEN_PORT || 8787),
  data: process.env.DATA_FILE || './provisioner-data.json',
  api: process.env.CF_API_BASE || 'https://api.cloudflare.com/client/v4',
};
for (const k of ['token', 'account', 'zone', 'key']) {
  if (!CFG[k]) { console.error(`Env wajib belum diisi: ${{ token: 'CF_API_TOKEN', account: 'CF_ACCOUNT_ID', zone: 'CF_ZONE_ID', key: 'PROVISION_KEY' }[k]}`); process.exit(1); }
}
const RESERVED = new Set(['www', 'api', 'panel', 'mail', 'smtp', 'ftp', 'admin', 'ns1', 'ns2', 'root', 'support', 'status', 'cdn', 'dashboard', 'billing', 'kazamahost', 'kazama']);
const RX = /^[a-z0-9]([a-z0-9-]{1,30})[a-z0-9]$/;

let db = { servers: {}, subdomains: {} };
try { db = JSON.parse(fs.readFileSync(CFG.data, 'utf8')); } catch {}
const save = () => fs.writeFileSync(CFG.data, JSON.stringify(db, null, 2));

async function cf(method, path, body) {
  const r = await fetch(CFG.api + path, {
    method, headers: { Authorization: `Bearer ${CFG.token}`, 'Content-Type': 'application/json' },
    body: body ? JSON.stringify(body) : undefined,
  });
  const j = await r.json().catch(() => ({}));
  if (!j.success) throw new Error(`Cloudflare ${method} ${path}: ${JSON.stringify(j.errors || r.status)}`);
  return j.result;
}

async function upsertDns(host, tunnelId) {
  const content = `${tunnelId}.cfargotunnel.com`;
  const found = await cf('GET', `/zones/${CFG.zone}/dns_records?type=CNAME&name=${encodeURIComponent(host)}`);
  const rec = { type: 'CNAME', name: host, content, proxied: true, comment: 'KzHOST provisioner' };
  if (found.length) await cf('PUT', `/zones/${CFG.zone}/dns_records/${found[0].id}`, rec);
  else await cf('POST', `/zones/${CFG.zone}/dns_records`, rec);
}
async function deleteDns(host) {
  const found = await cf('GET', `/zones/${CFG.zone}/dns_records?type=CNAME&name=${encodeURIComponent(host)}`);
  for (const r of found) await cf('DELETE', `/zones/${CFG.zone}/dns_records/${r.id}`);
}

async function claim({ subdomain, port, server_id }) {
  subdomain = String(subdomain || '').toLowerCase();
  if (!RX.test(subdomain) || RESERVED.has(subdomain)) return [400, { error: 'subdomain tidak valid atau dicadangkan' }];
  port = +port; if (!(port >= 1 && port <= 65535)) return [400, { error: 'port tidak valid' }];
  if (!server_id || String(server_id).length > 80) return [400, { error: 'server_id wajib' }];
  const owner = db.subdomains[subdomain];
  if (owner && owner !== server_id) return [409, { error: 'subdomain sudah dipakai server lain' }];

  let srv = db.servers[server_id];
  if (!srv) {
    const t = await cf('POST', `/accounts/${CFG.account}/cfd_tunnel`, { name: `kz-${server_id}`.slice(0, 60), config_src: 'cloudflare' });
    srv = db.servers[server_id] = { tunnel_id: t.id, subdomain: null, port };
  }
  const host = `${subdomain}.${CFG.base}`;
  await cf('PUT', `/accounts/${CFG.account}/cfd_tunnel/${srv.tunnel_id}/configurations`, {
    config: { ingress: [{ hostname: host, service: `http://localhost:${port}` }, { service: 'http_status:404' }] },
  });
  await upsertDns(host, srv.tunnel_id);
  if (srv.subdomain && srv.subdomain !== subdomain) {           // ganti subdomain → lepas yang lama
    await deleteDns(`${srv.subdomain}.${CFG.base}`).catch(() => {});
    delete db.subdomains[srv.subdomain];
  }
  srv.subdomain = subdomain; srv.port = port; db.subdomains[subdomain] = server_id; save();
  const token = await cf('GET', `/accounts/${CFG.account}/cfd_tunnel/${srv.tunnel_id}/token`);
  return [200, { hostname: host, token }];
}

async function release({ server_id }) {
  const srv = db.servers[server_id];
  if (!srv) return [404, { error: 'server tidak dikenal' }];
  if (srv.subdomain) { await deleteDns(`${srv.subdomain}.${CFG.base}`).catch(() => {}); delete db.subdomains[srv.subdomain]; srv.subdomain = null; save(); }
  return [200, { ok: true }];
}

http.createServer(async (req, res) => {
  const send = (c, o) => { res.writeHead(c, { 'Content-Type': 'application/json' }); res.end(JSON.stringify(o)); };
  try {
    if (req.method === 'GET' && req.url === '/health') return send(200, { ok: true });
    if (req.method !== 'POST' || !['/v1/claim', '/v1/release'].includes(req.url)) return send(404, { error: 'not found' });
    if (req.headers.authorization !== `Bearer ${CFG.key}`) return send(401, { error: 'unauthorized' });
    let raw = ''; for await (const c of req) { raw += c; if (raw.length > 4096) return send(413, { error: 'too large' }); }
    const body = JSON.parse(raw || '{}');
    const [code, out] = await (req.url === '/v1/claim' ? claim(body) : release(body));
    send(code, out);
  } catch (e) { console.error(e.message); send(500, { error: 'internal error' }); }
}).listen(CFG.port, () => console.log(`KzHOST provisioner :${CFG.port} → *.${CFG.base}`));
