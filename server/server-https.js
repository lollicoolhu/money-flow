'use strict';

const express = require('express');
const https = require('https');
const http = require('http');
const fs = require('fs');
const cors = require('cors');
require('dotenv').config();

const db = require('./db');

const app = express();

const corsOptions = {
  origin: function (origin, callback) {
    const allowedOrigins = [
      'http://localhost:3000',
      'http://localhost:8080',
      'https://localhost:3000',
      'https://localhost:8080',
      'https://moneyflow-web.pages.dev',
      'https://wallet.2010100.xyz',
      'https://bwhpass.2010100.xyz',
      'https://moneyflow-cors-proxy.workers.dev',
      /\.pages\.dev$/,
      /\.workers\.dev$/,
      /\.2010100\.xyz$/,
    ];
    if (!origin) return callback(null, true);
    const isAllowed = allowedOrigins.some(o =>
      typeof o === 'string' ? origin === o : o.test(origin)
    );
    if (!isAllowed) console.log(`CORS blocked origin: ${origin}`);
    callback(null, true);
  },
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'X-Requested-With', 'Accept', 'Origin', 'Cache-Control'],
  optionsSuccessStatus: 200,
};

app.use(cors(corsOptions));
app.options('*', (req, res) => {
  res.header('Access-Control-Allow-Origin', req.headers.origin || '*');
  res.header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
  res.header('Access-Control-Allow-Headers', 'Content-Type, Authorization, X-Requested-With, Accept, Origin, Cache-Control');
  res.header('Access-Control-Allow-Credentials', 'true');
  res.sendStatus(200);
});

app.use(express.json({ limit: '50mb' }));

app.use((_req, res, next) => {
  res.header('X-Content-Type-Options', 'nosniff');
  res.header('X-Frame-Options', 'DENY');
  res.header('X-XSS-Protection', '1; mode=block');
  next();
});

app.get('/api/health', (req, res) => {
  res.json({
    service: 'MoneyFlow API Server',
    version: '2.0.0',
    status: 'healthy',
    timestamp: new Date().toISOString(),
    protocol: req.secure ? 'HTTPS' : 'HTTP',
  });
});

// ─── 工具函数 ────────────────────────────────────────────
function isNonEmptyString(v) { return typeof v === 'string' && v.trim().length > 0; }
function cleanUsername(u) { return isNonEmptyString(u) ? u.trim() : ''; }
function badRequest(res, msg) { return res.status(400).json({ success: false, message: msg }); }

// ─── 认证 API ────────────────────────────────────────────

app.get('/api/auth/user', (req, res) => {
  try {
    const username = cleanUsername(req.query.username);
    if (!username) return badRequest(res, 'username is required');
    res.json(db.getUser(username));
  } catch (e) {
    res.status(500).json({ success: false, message: e.message });
  }
});

app.post('/api/auth/register', (req, res) => {
  try {
    const username = cleanUsername(req.body.username);
    const salt = req.body.salt;
    if (!username) return badRequest(res, 'username is required');
    if (!isNonEmptyString(salt)) return badRequest(res, 'salt is required');

    if (db.getUser(username)) {
      return res.status(400).json({ success: false, message: '用户名已存在' });
    }
    db.insertUser({
      ...req.body,
      username,
      linkedUsers: Array.isArray(req.body.linkedUsers) ? req.body.linkedUsers : [],
      createdAt: new Date().toISOString(),
    });
    res.json({ success: true });
  } catch (e) {
    res.status(500).json({ success: false, message: e.message });
  }
});

app.post('/api/auth/delete', (req, res) => {
  try {
    const username = cleanUsername(req.body.username);
    const { pwd } = req.body;
    if (!username || !pwd) return badRequest(res, 'Invalid arguments');

    const now = new Date();
    const expected = `9527${now.getHours().toString().padStart(2,'0')}${now.getMinutes().toString().padStart(2,'0')}`;
    if (pwd !== expected) return res.status(401).json({ success: false, message: 'Invalid password' });

    const result = db.deleteUser(username);
    if (result.deletedCount > 0) {
      res.json({ success: true });
    } else {
      res.status(404).json({ success: false, message: 'User not found' });
    }
  } catch (e) {
    res.status(500).json({ success: false, message: e.message });
  }
});

// ─── Vault API ───────────────────────────────────────────

app.get('/api/vault', (req, res) => {
  try {
    const username = cleanUsername(req.query.username);
    if (!username) return badRequest(res, 'username is required');
    res.json(db.getVault(username));
  } catch (e) {
    res.status(500).json({ success: false, message: e.message });
  }
});

app.post('/api/vault/save', (req, res) => {
  try {
    const username = cleanUsername(req.body.username);
    const { expectedVersion, iv, data } = req.body;

    if (!username) return badRequest(res, 'username is required');
    if (!isNonEmptyString(iv)) return badRequest(res, 'iv is required');
    if (!isNonEmptyString(data)) return badRequest(res, 'data is required');
    if (expectedVersion !== undefined && !Number.isInteger(expectedVersion)) {
      return badRequest(res, 'expectedVersion must be an integer');
    }

    const result = db.saveVault({ username, iv, data, expectedVersion });

    if (result.conflict) {
      return res.status(409).json({
        success: false,
        message: 'Vault has changed on the server',
        currentVersion: result.currentVersion,
        updatedAt: result.updatedAt,
      });
    }

    res.json({ success: true, version: result.version, updatedAt: result.updatedAt });
  } catch (e) {
    res.status(500).json({ success: false, message: e.message });
  }
});

// ─── 管理员 API ──────────────────────────────────────────

app.get('/api/admin/users', (_req, res) => {
  try { res.json(db.allUsers()); }
  catch (e) { res.status(500).json({ success: false, message: e.message }); }
});

app.get('/api/admin/vaults', (_req, res) => {
  try { res.json(db.allVaults()); }
  catch (e) { res.status(500).json({ success: false, message: e.message }); }
});

app.post('/api/admin/cleanup-duplicates', (_req, res) => {
  try { res.json({ success: true, ...db.cleanupDuplicates() }); }
  catch (e) { res.status(500).json({ success: false, message: e.message }); }
});

// ─── 数据库管理 API ──────────────────────────────────────

app.get('/api/admin/db/info', (_req, res) => {
  try {
    const users  = db.allUsers();
    const vaults = db.allVaults();
    const dbPath = require('path').resolve(process.env.DB_PATH || './data/moneyflow.db');
    let dbSize = null;
    try { dbSize = require('fs').statSync(dbPath).size; } catch (_) {}
    res.json({ dbPath, users: users.length, vaults: vaults.length, dbSize });
  } catch (e) { res.status(500).json({ success: false, message: e.message }); }
});

app.get('/api/admin/db/dump', (_req, res) => {
  try {
    const users  = db.allUsers();
    const vaults = db.allVaults();
    const dump = { exportedAt: new Date().toISOString(), stats: { users: users.length, vaults: vaults.length }, users, vaults };
    const filename = `moneyflow-dump-${new Date().toISOString().slice(0,10)}.json`;
    res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
    res.setHeader('Content-Type', 'application/json');
    res.json(dump);
  } catch (e) { res.status(500).json({ success: false, message: e.message }); }
});

app.post('/api/admin/db/restore', (req, res) => {
  try {
    const { users = [], vaults = [] } = req.body;
    if (!Array.isArray(users) || !Array.isArray(vaults)) return badRequest(res, 'users 和 vaults 必须是数组');
    const upsertUser = db._db.prepare(`
      INSERT INTO users (username, salt, data, created_at) VALUES (@username, @salt, @data, @created_at)
      ON CONFLICT(username) DO UPDATE SET salt=excluded.salt, data=excluded.data, created_at=COALESCE(users.created_at,excluded.created_at)
    `);
    const upsertVault = db._db.prepare(`
      INSERT INTO vaults (username, chunk_id, iv, data, version, updated_at, created_at)
      VALUES (@username, @chunk_id, @iv, @data, @version, @updated_at, @created_at)
      ON CONFLICT(username, chunk_id) DO UPDATE SET iv=excluded.iv, data=excluded.data, version=excluded.version, updated_at=excluded.updated_at
    `);
    db._db.transaction(() => {
      for (const u of users) {
        const { username, salt, createdAt, ...extra } = u;
        upsertUser.run({ username, salt: salt||'', data: JSON.stringify(extra), created_at: createdAt||new Date().toISOString() });
      }
      for (const v of vaults) {
        upsertVault.run({ username:v.username, chunk_id:v.chunkId||'default', iv:v.iv||'', data:v.data||'', version:typeof v.version==='number'?v.version:0, updated_at:v.updatedAt||null, created_at:v.createdAt||new Date().toISOString() });
      }
    })();
    const uc = db._db.prepare('SELECT COUNT(*) AS n FROM users').get().n;
    const vc = db._db.prepare('SELECT COUNT(*) AS n FROM vaults').get().n;
    res.json({ success: true, message: `恢复完成：当前 ${uc} 用户 / ${vc} vault`, users: uc, vaults: vc });
  } catch (e) { res.status(500).json({ success: false, message: e.message }); }
});

app.post('/api/admin/db/migrate-mongo', async (req, res) => {
  const { mongoUri, mongoDbName = 'moneyflow_db' } = req.body;
  if (!mongoUri) return badRequest(res, 'mongoUri is required');
  let MongoClient;
  try { MongoClient = require('mongodb').MongoClient; }
  catch (_) { return res.status(500).json({ success: false, message: 'mongodb 模块未安装，请运行 npm install mongodb --save-dev' }); }
  const log = [];
  const client = new MongoClient(mongoUri);
  try {
    log.push('连接 MongoDB Atlas …');
    await client.connect();
    const mdb = client.db(mongoDbName);
    const mongoDocs = await mdb.collection('users').find({}).toArray();
    log.push(`读取 users：${mongoDocs.length} 条`);
    const map = new Map();
    for (const d of mongoDocs) {
      const t = d.createdAt ? new Date(d.createdAt).getTime() : 0;
      const ex = map.get(d.username);
      if (!ex || (t > 0 && t < new Date(ex.createdAt||0).getTime())) map.set(d.username, d);
    }
    const deduped = [...map.values()];
    if (deduped.length < mongoDocs.length) log.push(`去重 ${mongoDocs.length - deduped.length} 条`);
    const uU = db._db.prepare(`INSERT INTO users (username,salt,data,created_at) VALUES (@username,@salt,@data,@created_at) ON CONFLICT(username) DO UPDATE SET salt=excluded.salt,data=excluded.data,created_at=COALESCE(users.created_at,excluded.created_at)`);
    const uV = db._db.prepare(`INSERT INTO vaults (username,chunk_id,iv,data,version,updated_at,created_at) VALUES (@username,'default',@iv,@data,@version,@updated_at,@created_at) ON CONFLICT(username,chunk_id) DO UPDATE SET iv=excluded.iv,data=excluded.data,version=excluded.version,updated_at=excluded.updated_at`);
    db._db.transaction(() => { for (const d of deduped) { const {username,salt,createdAt,_id,...extra}=d; uU.run({username,salt:salt||'',data:JSON.stringify(extra),created_at:(createdAt instanceof Date?createdAt.toISOString():createdAt)||new Date().toISOString()}); } })();
    log.push(`✅ users 写入：${db._db.prepare('SELECT COUNT(*) AS n FROM users').get().n} 条`);
    const mongoVaults = await mdb.collection('vaults').find({}).toArray();
    log.push(`读取 vaults：${mongoVaults.length} 条`);
    db._db.transaction(() => { for (const v of mongoVaults) { uV.run({username:v.username,iv:v.iv||'',data:v.data||'',version:typeof v.version==='number'?v.version:0,updated_at:v.updatedAt instanceof Date?v.updatedAt.toISOString():(v.updatedAt||null),created_at:v.createdAt instanceof Date?v.createdAt.toISOString():(v.createdAt||new Date().toISOString())}); } })();
    log.push(`✅ vaults 写入：${db._db.prepare('SELECT COUNT(*) AS n FROM vaults').get().n} 条`);
    log.push('迁移成功！');
    res.json({ success: true, log });
  } catch (e) {
    log.push(`❌ 错误：${e.message}`);
    res.status(500).json({ success: false, log, message: e.message });
  } finally { await client.close().catch(()=>{}); }
});

app.use('/admin', express.static('../admin'));

// ─── HTTPS + HTTP 重定向 ─────────────────────────────────

const requiredEnvVars = ['SSL_KEY_PATH', 'SSL_CERT_PATH', 'HTTPS_PORT'];
const missingVars = requiredEnvVars.filter(v => !process.env[v]);
if (missingVars.length > 0) {
  console.error('❌ Missing required env vars:', missingVars.join(', '));
  process.exit(1);
}

const sslKeyPath  = process.env.SSL_KEY_PATH;
const sslCertPath = process.env.SSL_CERT_PATH;
const HTTPS_PORT  = process.env.HTTPS_PORT;
const HTTP_PORT   = process.env.PORT || 2096;

if (!fs.existsSync(sslKeyPath))  { console.error(`❌ SSL key not found: ${sslKeyPath}`);  process.exit(1); }
if (!fs.existsSync(sslCertPath)) { console.error(`❌ SSL cert not found: ${sslCertPath}`); process.exit(1); }

const sslOptions = {
  key:  fs.readFileSync(sslKeyPath),
  cert: fs.readFileSync(sslCertPath),
};

https.createServer(sslOptions, app).listen(HTTPS_PORT, () => {
  console.log(`✅ MoneyFlow API on HTTPS port ${HTTPS_PORT}`);
  console.log(`DB: ${require('path').resolve(process.env.DB_PATH || './data/moneyflow.db')}`);
});

http.createServer((req, res) => {
  const host = (req.headers['host'] || '').replace(/:\d+$/, '');
  res.writeHead(301, { Location: `https://${host}:${HTTPS_PORT}${req.url}` });
  res.end();
}).listen(HTTP_PORT, () => {
  console.log(`🔄 HTTP port ${HTTP_PORT} → HTTPS ${HTTPS_PORT}`);
});
