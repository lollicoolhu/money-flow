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

// ── 管理员 API ────────────────────────────────────────────
app.get('/api/admin/users', async (c) => c.json(await db.allUsers(c.env.DB)));
app.get('/api/admin/vaults', async (c) => c.json(await db.allVaults(c.env.DB)));

app.post('/api/admin/cleanup-duplicates', (c) =>
  c.json({ success: true, deletedCount: 0, message: 'D1 主键约束，无重复记录' }));

// ── 数据库管理 API ────────────────────────────────────────
app.get('/api/admin/db/info', async (c) => {
  const { users, vaults } = await db.counts(c.env.DB);
  // D1 不暴露文件路径/大小
  return c.json({ dbPath: 'Cloudflare D1 (moneyflow)', users, vaults, dbSize: null });
});

app.get('/api/admin/db/dump', async (c) => {
  const users = await db.allUsers(c.env.DB);
  const vaults = await db.allVaults(c.env.DB);
  const dump = { exportedAt: new Date().toISOString(), stats: { users: users.length, vaults: vaults.length }, users, vaults };
  c.header('Content-Disposition', `attachment; filename="moneyflow-dump-${new Date().toISOString().slice(0, 10)}.json"`);
  return c.json(dump);
});

app.post('/api/admin/db/restore', async (c) => {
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

// Workers 无法直连 MongoDB —— 引导用户走「本地迁移 SQLite → 导出 JSON → 这里 restore」
app.post('/api/admin/db/migrate-mongo', (c) =>
  c.json({
    success: false,
    message: 'Cloudflare Workers 无法直连 MongoDB。请在本地用 server/scripts/migrate-from-mongo.js 迁移到 SQLite，再「导出 JSON」并用「从备份恢复」导入 D1。',
  }, 501));

// 其余路径交给静态资源（admin 面板）；到这里说明既非 /api 也无对应资源
app.all('/api/*', (c) => c.json({ success: false, message: 'Not found' }, 404));

export default app;
