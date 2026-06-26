// MoneyFlow API on Cloudflare Workers (Hono) + D1
// 路由 / 请求 / 响应结构与原 Express 版本保持一致，Flutter 客户端与 admin 面板零改动。

import { Hono } from 'hono';
import { cors } from 'hono/cors';
import * as db from './db.js';

const app = new Hono();

// ── CORS（反射 origin，等价于旧 Express 的临时全放行 + credentials）──
app.use('/api/*', cors({
  origin: (origin) => origin || '*',
  credentials: true,
  allowMethods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowHeaders: ['Content-Type', 'Authorization', 'X-Requested-With', 'Accept', 'Origin', 'Cache-Control'],
}));

// ── 工具函数 ──────────────────────────────────────────────
const isNonEmptyString = (v) => typeof v === 'string' && v.trim().length > 0;
const cleanUsername = (u) => (isNonEmptyString(u) ? u.trim() : '');

// ── TOTP / Session 工具 ───────────────────────────────────────

const B32 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

function base32Decode(s) {
  const str = s.toUpperCase().replace(/=+$/, '');
  const bytes = [];
  let buf = 0, bits = 0;
  for (const c of str) {
    const idx = B32.indexOf(c);
    if (idx < 0) continue;
    buf = (buf << 5) | idx;
    bits += 5;
    if (bits >= 8) { bytes.push((buf >> (bits - 8)) & 0xff); bits -= 8; }
  }
  return new Uint8Array(bytes);
}

function base32Encode(bytes) {
  let buf = 0, bits = 0, out = '';
  for (const b of bytes) {
    buf = (buf << 8) | b;
    bits += 8;
    while (bits >= 5) { out += B32[(buf >> (bits - 5)) & 31]; bits -= 5; }
  }
  if (bits > 0) out += B32[(buf << (5 - bits)) & 31];
  return out;
}

async function generateTOTPSecret() {
  const bytes = crypto.getRandomValues(new Uint8Array(20));
  return base32Encode(bytes);
}

/** TOTP 验证，支持前后 1 个 30s 窗口（容忍时钟偏差）*/
async function verifyTOTP(secretB32, token) {
  const clean = token.replace(/\s/g, '');
  if (!/^\d{6}$/.test(clean)) return false;
  const secret = base32Decode(secretB32);
  const key = await crypto.subtle.importKey(
    'raw', secret, { name: 'HMAC', hash: 'SHA-1' }, false, ['sign']
  );
  const t = Math.floor(Date.now() / 1000 / 30);
  for (const dt of [-1, 0, 1]) {
    const counter = BigInt(t + dt);
    const buf = new ArrayBuffer(8);
    const view = new DataView(buf);
    view.setUint32(0, Number((counter >> 32n) & 0xffffffffn), false);
    view.setUint32(4, Number(counter & 0xffffffffn), false);
    const hmac = await crypto.subtle.sign('HMAC', key, buf);
    const h = new Uint8Array(hmac);
    const off = h[19] & 0xf;
    const code = (
      ((h[off] & 0x7f) << 24) | (h[off + 1] << 16) |
      (h[off + 2] << 8) | h[off + 3]
    ) % 1_000_000;
    if (code.toString().padStart(6, '0') === clean) return true;
  }
  return false;
}

/** 生成随机 session secret（hex）*/
async function generateSessionSecret() {
  const bytes = crypto.getRandomValues(new Uint8Array(32));
  return Array.from(bytes).map(b => b.toString(16).padStart(2, '0')).join('');
}

/** 签发 Session Token，有效期 8 小时 */
async function createSessionToken(secret) {
  const expiry = Date.now() + 8 * 3600 * 1000;
  const payload = `mf-admin:${expiry}`;
  const key = await crypto.subtle.importKey(
    'raw', new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']
  );
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(payload));
  const sigHex = Array.from(new Uint8Array(sig)).map(b => b.toString(16).padStart(2, '0')).join('');
  return `${expiry}.${sigHex}`;
}

/** 验证 Session Token */
async function verifySessionToken(token, secret) {
  try {
    const dot = token.indexOf('.');
    if (dot < 0) return false;
    const expiry = parseInt(token.slice(0, dot));
    if (isNaN(expiry) || Date.now() > expiry) return false;
    const payload = `mf-admin:${expiry}`;
    const key = await crypto.subtle.importKey(
      'raw', new TextEncoder().encode(secret),
      { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']
    );
    const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(payload));
    const expected = Array.from(new Uint8Array(sig)).map(b => b.toString(16).padStart(2, '0')).join('');
    return token.slice(dot + 1) === expected;
  } catch { return false; }
}

/** 取 Bearer token 并验证，失败返回 null */
async function extractSession(c, DB) {
  const auth = c.req.header('Authorization') ?? '';
  if (!auth.startsWith('Bearer ')) return null;
  const token = auth.slice(7);
  const secret = await db.getAdminConfig(DB, 'session_secret');
  if (!secret) return null;
  return (await verifySessionToken(token, secret)) ? token : null;
}

/** Admin Auth 中间件 */
async function requireAdminAuth(c, next) {
  const session = await extractSession(c, c.env.DB);
  if (!session) return c.json({ success: false, message: '未授权，请先登录' }, 401);
  return next();
}

// 注销/管理口令 9527+HHMM，按配置时区偏移计算（Workers 运行在 UTC）
function expectedPwd(offsetMinutes, deltaMinutes = 0) {
  const d = new Date(Date.now() + (offsetMinutes + deltaMinutes) * 60000);
  const hh = String(d.getUTCHours()).padStart(2, '0');
  const mm = String(d.getUTCMinutes()).padStart(2, '0');
  return `9527${hh}${mm}`;
}
function pwdMatches(pwd, env) {
  const offset = Number(env.ADMIN_TZ_OFFSET_MINUTES ?? 480);
  // ±1 分钟容差，吸收时钟漂移与分钟翻转
  return [expectedPwd(offset, -1), expectedPwd(offset, 0), expectedPwd(offset, 1)].includes(pwd);
}

// 把语句数组按 size 分批，避免 D1 单次 batch 上限
function chunk(arr, size) {
  const out = [];
  for (let i = 0; i < arr.length; i += size) out.push(arr.slice(i, i + size));
  return out;
}

// ── 健康检查 ──────────────────────────────────────────────
app.get('/api/health', (c) =>
  c.json({ service: 'MoneyFlow API (Workers+D1)', status: 'healthy', timestamp: new Date().toISOString() }));
app.get('/health', (c) =>
  c.json({ service: 'MoneyFlow API (Workers+D1)', status: 'healthy', timestamp: new Date().toISOString() }));

// ── 认证 API ──────────────────────────────────────────────
app.get('/api/auth/user', async (c) => {
  const username = cleanUsername(c.req.query('username'));
  if (!username) return c.json({ success: false, message: 'username is required' }, 400);
  return c.json(await db.getUser(c.env.DB, username));
});

app.post('/api/auth/register', async (c) => {
  const body = await c.req.json();
  const username = cleanUsername(body.username);
  const salt = body.salt;
  if (!username) return c.json({ success: false, message: 'username is required' }, 400);
  if (!isNonEmptyString(salt)) return c.json({ success: false, message: 'salt is required' }, 400);

  if (await db.getUser(c.env.DB, username)) {
    return c.json({ success: false, message: '用户名已存在' }, 400);
  }
  await db.insertUser(c.env.DB, {
    ...body,
    username,
    linkedUsers: Array.isArray(body.linkedUsers) ? body.linkedUsers : [],
    createdAt: new Date().toISOString(),
  });
  return c.json({ success: true });
});

app.post('/api/auth/delete', async (c) => {
  const body = await c.req.json();
  const username = cleanUsername(body.username);
  const pwd = body.pwd;
  if (!username || !pwd) return c.json({ success: false, message: 'Invalid arguments' }, 400);
  if (!pwdMatches(pwd, c.env)) return c.json({ success: false, message: 'Invalid password' }, 401);

  const result = await db.deleteUser(c.env.DB, username);
  if (result.deletedCount > 0) return c.json({ success: true });
  return c.json({ success: false, message: 'User not found' }, 404);
});

// ── Vault API ─────────────────────────────────────────────
app.get('/api/vault', async (c) => {
  const username = cleanUsername(c.req.query('username'));
  if (!username) return c.json({ success: false, message: 'username is required' }, 400);
  return c.json(await db.getVault(c.env.DB, username));
});

app.post('/api/vault/save', async (c) => {
  const body = await c.req.json();
  const username = cleanUsername(body.username);
  const { expectedVersion, iv, data } = body;

  if (!username) return c.json({ success: false, message: 'username is required' }, 400);
  if (!isNonEmptyString(iv)) return c.json({ success: false, message: 'iv is required' }, 400);
  if (!isNonEmptyString(data)) return c.json({ success: false, message: 'data is required' }, 400);
  if (expectedVersion !== undefined && !Number.isInteger(expectedVersion)) {
    return c.json({ success: false, message: 'expectedVersion must be an integer' }, 400);
  }

  const result = await db.saveVault(c.env.DB, { username, iv, data, expectedVersion });
  if (result.conflict) {
    return c.json({
      success: false,
      message: 'Vault has changed on the server',
      currentVersion: result.currentVersion,
      updatedAt: result.updatedAt,
    }, 409);
  }
  return c.json({ success: true, version: result.version, updatedAt: result.updatedAt });
});

// ── Admin TOTP 认证接口 ───────────────────────────────────────

/** 查询 TOTP 配置状态（无需认证） */
app.get('/api/admin/totp/status', async (c) => {
  const secret    = await db.getAdminConfig(c.env.DB, 'totp_secret');
  const confirmed = await db.getAdminConfig(c.env.DB, 'totp_confirmed');
  return c.json({ configured: secret !== null && confirmed === '1' });
});

/** 初始化 TOTP：生成密钥并返回 otpauth URL（仅未确认时可调用）*/
app.post('/api/admin/totp/init', async (c) => {
  const confirmed = await db.getAdminConfig(c.env.DB, 'totp_confirmed');
  if (confirmed === '1') return c.json({ success: false, message: 'TOTP 已配置，请直接登录' }, 400);

  const secret = await generateTOTPSecret();
  await db.setAdminConfig(c.env.DB, 'totp_secret', secret);
  await db.setAdminConfig(c.env.DB, 'totp_confirmed', '0');

  let sessionSecret = await db.getAdminConfig(c.env.DB, 'session_secret');
  if (!sessionSecret) {
    sessionSecret = await generateSessionSecret();
    await db.setAdminConfig(c.env.DB, 'session_secret', sessionSecret);
  }

  const issuer  = encodeURIComponent('MoneyFlow Admin');
  const account = encodeURIComponent('admin');
  const otpauth = `otpauth://totp/${issuer}:${account}?secret=${secret}&issuer=${issuer}&algorithm=SHA1&digits=6&period=30`;
  return c.json({ success: true, secret, otpauth });
});

/** 首次确认：验证第一个 TOTP 码，标记为已配置 */
app.post('/api/admin/totp/confirm', async (c) => {
  const confirmed = await db.getAdminConfig(c.env.DB, 'totp_confirmed');
  if (confirmed === '1') return c.json({ success: false, message: 'TOTP 已配置' }, 400);

  const { code } = await c.req.json();
  const secret = await db.getAdminConfig(c.env.DB, 'totp_secret');
  if (!secret) return c.json({ success: false, message: '请先调用 /init' }, 400);

  if (!(await verifyTOTP(secret, code ?? '')))
    return c.json({ success: false, message: '验证码错误，请重试' }, 401);

  await db.setAdminConfig(c.env.DB, 'totp_confirmed', '1');
  return c.json({ success: true, message: 'TOTP 配置完成' });
});

/** 登录：验证 TOTP 码，签发 Session Token（8h）*/
app.post('/api/admin/login', async (c) => {
  const { code } = await c.req.json();
  const secret    = await db.getAdminConfig(c.env.DB, 'totp_secret');
  const confirmed = await db.getAdminConfig(c.env.DB, 'totp_confirmed');

  if (!secret || confirmed !== '1')
    return c.json({ success: false, message: 'TOTP 尚未配置' }, 400);

  if (!(await verifyTOTP(secret, code ?? '')))
    return c.json({ success: false, message: '验证码错误' }, 401);

  let sessionSecret = await db.getAdminConfig(c.env.DB, 'session_secret');
  if (!sessionSecret) {
    sessionSecret = await generateSessionSecret();
    await db.setAdminConfig(c.env.DB, 'session_secret', sessionSecret);
  }

  const token = await createSessionToken(sessionSecret);
  return c.json({ success: true, token, expiresIn: 28800 });
});

/** 重置 TOTP（已登录才可调用）*/
app.post('/api/admin/totp/reset', async (c) => {
  if (!(await extractSession(c, c.env.DB)))
    return c.json({ success: false, message: '未授权' }, 401);
  await db.setAdminConfig(c.env.DB, 'totp_confirmed', '0');
  return c.json({ success: true, message: 'TOTP 已重置，请重新扫码初始化' });
});

// ── 管理员 API（需要 Session Token）────────────────────────────
app.get('/api/admin/users',   requireAdminAuth, async (c) => c.json(await db.allUsers(c.env.DB)));
app.get('/api/admin/vaults',  requireAdminAuth, async (c) => c.json(await db.allVaults(c.env.DB)));
app.get('/api/admin/records',           requireAdminAuth, async (c) => c.json(await db.recordStats(c.env.DB)));
app.get('/api/admin/records/:username', requireAdminAuth, async (c) => {
  const username = cleanUsername(c.req.param('username'));
  if (!username) return c.json({ success: false, message: 'username required' }, 400);
  return c.json(await db.recordsForUser(c.env.DB, username));
});

app.post('/api/admin/cleanup-duplicates', requireAdminAuth, (c) =>
  c.json({ success: true, deletedCount: 0, message: 'D1 主键约束，无重复记录' }));

// ── 数据库管理 API ────────────────────────────────────────
app.get('/api/admin/db/info', requireAdminAuth, async (c) => {
  const { users, vaults } = await db.counts(c.env.DB);
  const { records, syncUsers } = await db.recordCounts(c.env.DB);
  return c.json({ dbPath: 'Cloudflare D1 (moneyflow)', users, vaults, records, syncUsers, dbSize: null });
});

app.get('/api/admin/db/dump', requireAdminAuth, async (c) => {
  const users = await db.allUsers(c.env.DB);
  const vaults = await db.allVaults(c.env.DB);
  const dump = { exportedAt: new Date().toISOString(), stats: { users: users.length, vaults: vaults.length }, users, vaults };
  c.header('Content-Disposition', `attachment; filename="moneyflow-dump-${new Date().toISOString().slice(0, 10)}.json"`);
  return c.json(dump);
});

app.post('/api/admin/db/restore', requireAdminAuth, async (c) => {
  const body = await c.req.json();
  const { users = [], vaults = [] } = body;
  if (!Array.isArray(users) || !Array.isArray(vaults)) {
    return c.json({ success: false, message: 'users 和 vaults 必须是数组' }, 400);
  }
  const DB = c.env.DB;
  const uStmt = DB.prepare(`
    INSERT INTO users (username, salt, data, created_at) VALUES (?, ?, ?, ?)
    ON CONFLICT(username) DO UPDATE SET salt=excluded.salt, data=excluded.data,
      created_at=COALESCE(users.created_at, excluded.created_at)`);
  const vStmt = DB.prepare(`
    INSERT INTO vaults (username, chunk_id, iv, data, version, updated_at, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)
    ON CONFLICT(username, chunk_id) DO UPDATE SET iv=excluded.iv, data=excluded.data,
      version=excluded.version, updated_at=excluded.updated_at`);

  const stmts = [];
  for (const u of users) {
    const { username, salt, createdAt, ...extra } = u;
    stmts.push(uStmt.bind(username, salt || '', JSON.stringify(extra), createdAt || new Date().toISOString()));
  }
  for (const v of vaults) {
    stmts.push(vStmt.bind(v.username, v.chunkId || 'default', v.iv || '', v.data || '',
      typeof v.version === 'number' ? v.version : 0, v.updatedAt || null, v.createdAt || new Date().toISOString()));
  }
  for (const part of chunk(stmts, 50)) {
    if (part.length) await DB.batch(part);
  }
  const { users: uc, vaults: vc } = await db.counts(DB);
  return c.json({ success: true, message: `恢复完成：当前 ${uc} 用户 / ${vc} vault`, users: uc, vaults: vc });
});

// ── 同步 API（阶段二：记录级增量同步）────────────────────────

app.post('/api/sync/pull', async (c) => {
  const body = await c.req.json();
  const username = cleanUsername(body.username);
  const since = Number.isInteger(body.since) ? body.since : 0;

  if (!username) return c.json({ success: false, message: 'username is required' }, 400);

  const result = await db.pullRecords(c.env.DB, username, since);
  return c.json({ success: true, ...result });
});

app.post('/api/sync/push', async (c) => {
  const body = await c.req.json();
  const username = cleanUsername(body.username);
  const changes = Array.isArray(body.changes) ? body.changes : [];

  if (!username) return c.json({ success: false, message: 'username is required' }, 400);

  for (const change of changes) {
    if (!isNonEmptyString(change.record_id) || !isNonEmptyString(change.type)) {
      return c.json({ success: false, message: 'Each change must have record_id and type' }, 400);
    }
  }

  const result = await db.pushRecords(c.env.DB, username, changes);
  return c.json({ success: true, ...result });
});

// 其余路径交给静态资源（admin 面板）；到这里说明既非 /api 也无对应资源
app.all('/api/*', (c) => c.json({ success: false, message: 'Not found' }, 404));

export default app;
