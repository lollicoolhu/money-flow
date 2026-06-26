#!/usr/bin/env node
/**
 * migrate-from-mongo.js
 * 一次性将 MongoDB Atlas 数据迁移到本地 SQLite。
 *
 * 用法（在 server/ 目录下运行）：
 *   MONGODB_URI="mongodb+srv://..." DB_PATH="./data/moneyflow.db" node scripts/migrate-from-mongo.js
 *
 * 特性：
 *   - 幂等：可重复跑，已存在的记录按 username UPSERT（不会重复插入）
 *   - 迁移期间 .env 里 MONGODB_URI 和 DB_PATH 可以同时存在
 *   - 结束时输出校验报告（数量对比 + 每条 vault version 抽查）
 *   - 自动去重：同一 username 多条 MongoDB 记录保留最早一条
 */

'use strict';

require('dotenv').config();
const { MongoClient } = require('mongodb');
const Database = require('better-sqlite3');
const path = require('path');
const fs = require('fs');

// ─── 参数检查 ───────────────────────────────────────────
const MONGO_URI = process.env.MONGODB_URI;
const DB_NAME   = process.env.MONGODB_DB_NAME || 'moneyflow_db';
const DB_PATH   = process.env.DB_PATH || path.join(__dirname, '..', 'data', 'moneyflow.db');

if (!MONGO_URI) {
  console.error('❌  MONGODB_URI 未设置，请通过环境变量或 .env 提供。');
  process.exit(1);
}

// ─── 初始化 SQLite（复用 db.js 的建表逻辑） ────────────
const dbDir = path.dirname(DB_PATH);
if (!fs.existsSync(dbDir)) fs.mkdirSync(dbDir, { recursive: true });

const sqlite = new Database(DB_PATH);
sqlite.pragma('journal_mode = WAL');
sqlite.pragma('foreign_keys = ON');

sqlite.exec(`
  CREATE TABLE IF NOT EXISTS users (
    username   TEXT PRIMARY KEY,
    salt       TEXT NOT NULL,
    data       TEXT,
    created_at TEXT
  );
  CREATE TABLE IF NOT EXISTS vaults (
    username   TEXT NOT NULL,
    chunk_id   TEXT NOT NULL DEFAULT 'default',
    iv         TEXT NOT NULL,
    data       TEXT NOT NULL,
    version    INTEGER NOT NULL DEFAULT 0,
    updated_at TEXT,
    created_at TEXT,
    PRIMARY KEY (username, chunk_id)
  );
`);

// ─── 辅助 ───────────────────────────────────────────────
function toIso(v) {
  if (!v) return null;
  if (v instanceof Date) return v.toISOString();
  return String(v);
}

// 把 Mongo user 文档转为 SQLite 行
function mongoUserToRow(doc) {
  const { username, salt, createdAt, _id, ...extra } = doc;
  return {
    username,
    salt: salt || '',
    data: JSON.stringify(extra),
    created_at: toIso(createdAt) || new Date().toISOString(),
  };
}

// Mongo 重复 username 时保留最早一条
function dedupeByUsername(docs) {
  const map = new Map();
  for (const doc of docs) {
    const t = doc.createdAt ? new Date(doc.createdAt).getTime() : 0;
    const existing = map.get(doc.username);
    if (!existing || (t > 0 && t < new Date(existing.createdAt || 0).getTime())) {
      map.set(doc.username, doc);
    }
  }
  return [...map.values()];
}

// ─── 批量 UPSERT 语句 ───────────────────────────────────
const upsertUser = sqlite.prepare(`
  INSERT INTO users (username, salt, data, created_at)
  VALUES (@username, @salt, @data, @created_at)
  ON CONFLICT(username) DO UPDATE SET
    salt       = excluded.salt,
    data       = excluded.data,
    created_at = COALESCE(users.created_at, excluded.created_at)
`);

const upsertVault = sqlite.prepare(`
  INSERT INTO vaults (username, chunk_id, iv, data, version, updated_at, created_at)
  VALUES (@username, 'default', @iv, @data, @version, @updated_at, @created_at)
  ON CONFLICT(username, chunk_id) DO UPDATE SET
    iv         = excluded.iv,
    data       = excluded.data,
    version    = excluded.version,
    updated_at = excluded.updated_at
`);

const batchUpsertUsers  = sqlite.transaction(rows => { for (const r of rows) upsertUser.run(r); });
const batchUpsertVaults = sqlite.transaction(rows => { for (const r of rows) upsertVault.run(r); });

// ─── 主流程 ─────────────────────────────────────────────
async function main() {
  console.log('🔌 连接 MongoDB Atlas …');
  const client = new MongoClient(MONGO_URI);
  await client.connect();
  const mdb = client.db(DB_NAME);

  try {
    // ── 1. 迁移 users ──────────────────────────────────
    console.log('\n📥 读取 users …');
    const mongoDocs = await mdb.collection('users').find({}).toArray();
    console.log(`   Mongo users: ${mongoDocs.length} 条`);

    const deduped = dedupeByUsername(mongoDocs);
    const dupCount = mongoDocs.length - deduped.length;
    if (dupCount > 0) console.log(`   ⚠️  去重 ${dupCount} 条重复 username，保留最早一条`);

    const userRows = deduped.map(mongoUserToRow);
    batchUpsertUsers(userRows);
    const sqliteUserCount = sqlite.prepare('SELECT COUNT(*) AS n FROM users').get().n;
    console.log(`   ✅ SQLite users: ${sqliteUserCount} 条`);

    // ── 2. 迁移 vaults ─────────────────────────────────
    console.log('\n📥 读取 vaults …');
    const mongoVaults = await mdb.collection('vaults').find({}).toArray();
    console.log(`   Mongo vaults: ${mongoVaults.length} 条`);

    const vaultRows = mongoVaults.map(v => ({
      username:   v.username,
      iv:         v.iv        || '',
      data:       v.data      || '',
      version:    typeof v.version === 'number' ? v.version : 0,
      updated_at: toIso(v.updatedAt),
      created_at: toIso(v.createdAt) || new Date().toISOString(),
    }));
    batchUpsertVaults(vaultRows);
    const sqliteVaultCount = sqlite.prepare('SELECT COUNT(*) AS n FROM vaults').get().n;
    console.log(`   ✅ SQLite vaults: ${sqliteVaultCount} 条`);

    // ── 3. 校验报告 ────────────────────────────────────
    console.log('\n🔍 校验 …');
    let errCount = 0;

    // 校验 user 数量
    if (sqliteUserCount !== deduped.length) {
      console.error(`   ❌ user 数量不符：Mongo(去重后) ${deduped.length} vs SQLite ${sqliteUserCount}`);
      errCount++;
    } else {
      console.log(`   ✅ user 数量一致 (${sqliteUserCount})`);
    }

    // 校验 vault 数量（Mongo 可能存在孤立 vault，允许 SQLite <= Mongo）
    if (sqliteVaultCount > mongoVaults.length) {
      console.error(`   ❌ vault 数量异常：SQLite ${sqliteVaultCount} > Mongo ${mongoVaults.length}`);
      errCount++;
    } else {
      console.log(`   ✅ vault 数量正常 (Mongo ${mongoVaults.length} → SQLite ${sqliteVaultCount})`);
    }

    // 抽查每条 vault 的 version 和 data 长度
    const vaultCheck = sqlite.prepare('SELECT username, version, length(data) AS dlen FROM vaults WHERE chunk_id=\'default\'').all();
    const mongoVaultMap = new Map(mongoVaults.map(v => [v.username, v]));
    for (const row of vaultCheck) {
      const mv = mongoVaultMap.get(row.username);
      if (!mv) { console.warn(`   ⚠️  SQLite 中有 Mongo 不存在的 vault: ${row.username}`); continue; }
      const mvVersion = typeof mv.version === 'number' ? mv.version : 0;
      if (row.version !== mvVersion) {
        console.error(`   ❌ vault version 不符 [${row.username}]: Mongo ${mvVersion} vs SQLite ${row.version}`);
        errCount++;
      }
      const mvDataLen = (mv.data || '').length;
      if (row.dlen !== mvDataLen) {
        console.error(`   ❌ vault data 长度不符 [${row.username}]: Mongo ${mvDataLen} vs SQLite ${row.dlen}`);
        errCount++;
      }
    }
    if (errCount === 0) console.log('   ✅ 所有 vault version 与 data 长度一致');

    // ── 4. 汇总 ────────────────────────────────────────
    console.log(`\n${'─'.repeat(50)}`);
    if (errCount === 0) {
      console.log(`✅ 迁移成功：${sqliteUserCount} 用户 / ${sqliteVaultCount} vault → ${DB_PATH}`);
    } else {
      console.error(`⚠️  迁移完成，但发现 ${errCount} 处差异，请人工核查。`);
      process.exitCode = 1;
    }
  } finally {
    await client.close();
    sqlite.close();
  }
}

main().catch(err => {
  console.error('❌ 迁移失败:', err.message);
  process.exit(1);
});
