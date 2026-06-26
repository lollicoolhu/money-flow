#!/usr/bin/env node
/**
 * restore-json.js
 * 将 dump-sqlite.js 导出的 JSON 文件回导入 SQLite（幂等 UPSERT）。
 *
 * 用法（在 server/ 目录下运行）：
 *   DB_PATH="./data/moneyflow.db" node scripts/restore-json.js ./data/dump-xxx.json
 *
 * 安全：只做 UPSERT，不会删除目标库中已有的多余记录。
 * 若需覆盖整库，先删除 .db 文件再跑。
 */

'use strict';

require('dotenv').config();
const Database = require('better-sqlite3');
const path = require('path');
const fs = require('fs');

const dumpFile = process.argv[2];
if (!dumpFile || !fs.existsSync(dumpFile)) {
  console.error('用法: node scripts/restore-json.js <dump-file.json>');
  process.exit(1);
}

const DB_PATH = process.env.DB_PATH || path.join(__dirname, '..', 'data', 'moneyflow.db');
const dbDir = path.dirname(DB_PATH);
if (!fs.existsSync(dbDir)) fs.mkdirSync(dbDir, { recursive: true });

const dump = JSON.parse(fs.readFileSync(dumpFile, 'utf8'));
const { users = [], vaults = [] } = dump;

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
  VALUES (@username, @chunk_id, @iv, @data, @version, @updated_at, @created_at)
  ON CONFLICT(username, chunk_id) DO UPDATE SET
    iv         = excluded.iv,
    data       = excluded.data,
    version    = excluded.version,
    updated_at = excluded.updated_at
`);

const restore = sqlite.transaction(() => {
  for (const u of users) {
    const { username, salt, createdAt, ...extra } = u;
    upsertUser.run({
      username,
      salt: salt || '',
      data: JSON.stringify(extra),
      created_at: createdAt || new Date().toISOString(),
    });
  }
  for (const v of vaults) {
    upsertVault.run({
      username:   v.username,
      chunk_id:   v.chunkId || 'default',
      iv:         v.iv        || '',
      data:       v.data      || '',
      version:    typeof v.version === 'number' ? v.version : 0,
      updated_at: v.updatedAt || null,
      created_at: v.createdAt || new Date().toISOString(),
    });
  }
});

restore();

const uc = sqlite.prepare('SELECT COUNT(*) AS n FROM users').get().n;
const vc = sqlite.prepare('SELECT COUNT(*) AS n FROM vaults').get().n;
sqlite.close();

console.log(`✅ 回导完成：${uc} 用户 / ${vc} vault → ${DB_PATH}`);
console.log(`   (源文件: ${dumpFile}，导出于 ${dump.exportedAt || '未知'})`);
