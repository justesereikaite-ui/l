'use strict';
const http = require('http');
const http2 = require('http2');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const env = process.env;
const cfg = {
  port: Number(env.PORT) || 8080,
  adminKey: env.ADMIN_KEY || '',
  appKey: env.APP_KEY || '',
  teamId: env.APNS_TEAM_ID || '',
  keyId: env.APNS_KEY_ID || '',
  keyFile: env.APNS_KEY_FILE || '',
  topic: env.APNS_BUNDLE_ID || '',
  sandbox: env.APNS_SANDBOX !== '0',
  critical: env.APNS_CRITICAL === '1',
  repeatMs: Number(env.REPEAT_MS) || 30000,
  maxRepeats: Number(env.MAX_REPEATS) || 20,
  dataFile: env.DATA_FILE || path.join(__dirname, 'data.json'),
};

const missing = ['adminKey', 'appKey', 'teamId', 'keyId', 'keyFile', 'topic'].filter((k) => !cfg[k]);
if (missing.length) {
  console.error('Missing config (see .env.example): ' + missing.join(', '));
  process.exit(1);
}
if (cfg.adminKey.length < 6 || cfg.appKey.length < 12) {
  console.error('ADMIN_KEY must be at least 6 characters and APP_KEY at least 12.');
  process.exit(1);
}
const privateKey = crypto.createPrivateKey(fs.readFileSync(cfg.keyFile));

// ---- state -----------------------------------------------------------------
let state = { devices: [], active: null, history: [] };
try {
  state = Object.assign(state, JSON.parse(fs.readFileSync(cfg.dataFile, 'utf8')));
} catch (_) { /* first run */ }
const save = () => fs.writeFileSync(cfg.dataFile, JSON.stringify(state));

// ---- APNs ------------------------------------------------------------------
const b64u = (b) => Buffer.from(b).toString('base64url');
let jwt = { value: '', at: 0 };
function apnsJwt() {
  const now = Math.floor(Date.now() / 1000);
  if (jwt.value && now - jwt.at < 40 * 60) return jwt.value;
  const head = b64u(JSON.stringify({ alg: 'ES256', kid: cfg.keyId }));
  const body = b64u(JSON.stringify({ iss: cfg.teamId, iat: now }));
  const sig = crypto.sign('sha256', Buffer.from(`${head}.${body}`), { key: privateKey, dsaEncoding: 'ieee-p1363' });
  jwt = { value: `${head}.${body}.${b64u(sig)}`, at: now };
  return jwt.value;
}

const TITLES = { 1: 'Reminder', 2: 'Warning', 3: 'FINAL WARNING' };

function payload(w) {
  const aps = {
    alert: { title: TITLES[w.level], body: w.message },
    'thread-id': 'callwarning',
  };
  if (w.level === 1) {
    aps.sound = 'default';
    aps['interruption-level'] = 'active';
  } else if (cfg.critical) {
    aps.sound = { critical: 1, name: 'default', volume: 1.0 };
    aps['interruption-level'] = 'critical';
  } else {
    aps.sound = 'default';
    aps['interruption-level'] = 'time-sensitive';
  }
  return JSON.stringify({ aps, id: w.id, level: w.level });
}

function pushOne(token, w) {
  return new Promise((resolve) => {
    const host = cfg.sandbox ? 'https://api.sandbox.push.apple.com' : 'https://api.push.apple.com';
    const client = http2.connect(host);
    let status = 0;
    let body = '';
    const done = (r) => { try { client.close(); } catch (_) {} resolve(r); };
    client.on('error', (e) => done({ token, status: 0, reason: String(e.message) }));
    const req = client.request({
      ':method': 'POST',
      ':path': `/3/device/${token}`,
      authorization: `bearer ${apnsJwt()}`,
      'apns-topic': cfg.topic,
      'apns-push-type': 'alert',
      'apns-priority': '10',
    });
    req.setTimeout(10000, () => { req.close(); });
    req.on('response', (h) => { status = h[':status']; });
    req.on('data', (c) => { body += c; });
    req.on('error', (e) => done({ token, status: 0, reason: String(e.message) }));
    req.on('end', () => {
      let reason = '';
      try { reason = JSON.parse(body).reason || ''; } catch (_) {}
      done({ token, status, reason });
    });
    req.end(payload(w));
  });
}

async function pushAll(w) {
  const results = await Promise.all(state.devices.map((d) => pushOne(d.token, w)));
  const dead = results.filter((r) => r.status === 410 || r.reason === 'BadDeviceToken' || r.reason === 'Unregistered');
  if (dead.length) {
    state.devices = state.devices.filter((d) => !dead.some((x) => x.token === d.token));
    save();
  }
  w.lastSentAt = Date.now();
  w.lastResults = results.map((r) => `${r.status}${r.reason ? ' ' + r.reason : ''}`);
  return results;
}

// level 3 keeps re-sending until acknowledged
setInterval(async () => {
  const w = state.active;
  if (!w || w.level !== 3 || w.ackedAt || w.repeats >= cfg.maxRepeats) return;
  if (Date.now() - (w.lastSentAt || 0) < cfg.repeatMs) return;
  w.repeats += 1;
  await pushAll(w);
  save();
}, 5000);

// ---- http ------------------------------------------------------------------
const safeEq = (a, b) => {
  const x = Buffer.from(String(a)); const y = Buffer.from(String(b));
  return x.length === y.length && crypto.timingSafeEqual(x, y);
};
const json = (res, code, obj) => {
  res.writeHead(code, { 'content-type': 'application/json', 'cache-control': 'no-store' });
  res.end(JSON.stringify(obj));
};
function readJson(req) {
  return new Promise((resolve, reject) => {
    let s = '';
    req.on('data', (c) => { s += c; if (s.length > 10000) { reject(new Error('too large')); req.destroy(); } });
    req.on('end', () => { try { resolve(s ? JSON.parse(s) : {}); } catch (e) { reject(e); } });
    req.on('error', reject);
  });
}
const isAdmin = (req) => safeEq(req.headers['x-admin-key'] || '', cfg.adminKey);
const isApp = (req) => safeEq(req.headers['x-app-key'] || '', cfg.appKey);
const publicView = (w) => w && ({ id: w.id, level: w.level, message: w.message, phrase: w.level === 3 ? w.phrase : '', acked: !!w.ackedAt });

http.createServer(async (req, res) => {
  const url = new URL(req.url, 'http://x');
  try {
    if (req.method === 'GET' && url.pathname === '/') {
      res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
      return res.end(fs.readFileSync(path.join(__dirname, 'public', 'index.html')));
    }
    // --- friend's app
    if (url.pathname === '/api/register' && req.method === 'POST') {
      if (!isApp(req)) return json(res, 401, { error: 'unauthorized' });
      const { token } = await readJson(req);
      if (typeof token !== 'string' || !/^[0-9a-f]{64,200}$/i.test(token)) return json(res, 400, { error: 'bad token' });
      if (!state.devices.some((d) => d.token === token)) {
        state.devices.push({ token, since: Date.now() });
        save();
      }
      return json(res, 200, { ok: true });
    }
    if (url.pathname === '/api/active' && req.method === 'GET') {
      if (!isApp(req)) return json(res, 401, { error: 'unauthorized' });
      return json(res, 200, { active: publicView(state.active) });
    }
    if (url.pathname === '/api/ack' && req.method === 'POST') {
      if (!isApp(req)) return json(res, 401, { error: 'unauthorized' });
      const { id, how } = await readJson(req);
      const w = state.active;
      if (!w || w.id !== id) return json(res, 404, { error: 'no such active warning' });
      if (!w.ackedAt) {
        w.ackedAt = Date.now();
        w.ackHow = ['phrase', 'code', 'button'].includes(how) ? how : 'button';
        save();
      }
      return json(res, 200, { ok: true });
    }
    // --- admin
    if (url.pathname === '/api/send' && req.method === 'POST') {
      if (!isAdmin(req)) return json(res, 401, { error: 'unauthorized' });
      const b = await readJson(req);
      const level = Number(b.level);
      const message = String(b.message || '').trim().slice(0, 300);
      if (![1, 2, 3].includes(level) || !message) return json(res, 400, { error: 'level 1-3 and message required' });
      const phrase = String(b.phrase || 'yes ok i will answer my calls').trim().slice(0, 100);
      if (state.active) {
        state.history.unshift(state.active);
        state.history = state.history.slice(0, 30);
      }
      const w = { id: crypto.randomUUID(), level, message, phrase, createdAt: Date.now(), repeats: 0, ackedAt: 0, ackHow: '' };
      state.active = w;
      const results = await pushAll(w);
      save();
      return json(res, 200, { ok: true, id: w.id, devices: state.devices.length, results: w.lastResults });
    }
    if (url.pathname === '/api/status' && req.method === 'GET') {
      if (!isAdmin(req)) return json(res, 401, { error: 'unauthorized' });
      return json(res, 200, { devices: state.devices.length, active: state.active, history: state.history.slice(0, 10) });
    }
    if (url.pathname === '/api/cancel' && req.method === 'POST') {
      if (!isAdmin(req)) return json(res, 401, { error: 'unauthorized' });
      if (state.active && !state.active.ackedAt) { state.active.ackedAt = Date.now(); state.active.ackHow = 'cancelled'; save(); }
      return json(res, 200, { ok: true });
    }
    json(res, 404, { error: 'not found' });
  } catch (e) {
    json(res, 400, { error: String(e.message) });
  }
}).listen(cfg.port, () => console.log(`CallWarning server on :${cfg.port} (APNs ${cfg.sandbox ? 'sandbox' : 'production'}, critical=${cfg.critical})`));
