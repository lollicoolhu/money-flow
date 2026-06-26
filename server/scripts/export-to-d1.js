#!/usr/bin/env node
/**
 * export-to-d1.js
 * 把本地 SQLite (server/data/moneyflow.db) 导出为 D1 可导入的 SQL 文件。
 *
 * 用法（在 server/ 目录下运行）：
 *   node scripts/export-to-d1.js
 *   SRC_DB=./data/moneyflow.db OUT=../worker/migrations/d1-data.sql node scripts/export-to-d1.js
 *
 * 之后在 worker/ 目录导入 D1：
 *   wrangler d1 execute moneyflow --remote --file=./migrations/d1-data.sql
 *
 * 生成的语句使用 ON CONFLICT UPSERT，幂等可重复导入。
 */

'use strict';

const Database = require('better-sqlite3');
const fs = require('fs');
const path = require('path');

const SRC = process.env.SRC_DB || path.join(__dirname, '..', 'data', 'moneyflow.db');
const OUT = process.env.OUT || path.join(__dirname, '..', '..', 'worker', 'migrations', 'd1-data.sql');

if (!fs.existsSync(SRC)) {
  console.error(`❌ 源数据库不存在: ${SRC}`);
  process.exit(1);
}

// SQL 字面量转义：单引号翻倍，NULL/数字直出
function lit(v) {
  if (v === null || v === undefined) return 'NULL';
  if (typeof v === 'number') return String(v);
  return `'${String(v).replace(/'/g, "''")}'`;
}

const db = new Database(SRC, { readonly: true });
const users = db.prepare('SELECT * FROM users').all();
const vaults = db.prepare('SELECT * FROM vaults').all();
db.close();

const lines = [];
lines.push(`-- MoneyFlow D1 数据导入（由 ${path.basename(SRC)} 生成于 ${new Date().toISOString()}）`);
lines.push(`-- ${users.length} users / ${vaults.length} vaults`);
lines.push('');

for (const u of users) {
  lines.push(
    `INSERT INTO users (username, salt, data, created_at) VALUES (${lit(u.username)}, ${lit(u.salt)}, ${lit(u.data)}, ${lit(u.created_at)}) ` +
    `ON CONFLICT(username) DO UPDATE SET salt=excluded.salt, data=excluded.data, created_at=COALESCE(users.created_at, excluded.created_at);`
  );
}

for (const v of vaults) {
  lines.push(
    `INSERT INTO vaults (username, chunk_id, iv, data, version, updated_at, created_at) VALUES ` +
    `(${lit(v.username)}, ${lit(v.chunk_id)}, ${lit(v.iv)}, ${lit(v.data)}, ${lit(v.version)}, ${lit(v.updated_at)}, ${lit(v.created_at)}) ` +
    `ON CONFLICT(username, chunk_id) DO UPDATE SET iv=excluded.iv, data=excluded.data, version=excluded.version, updated_at=excluded.updated_at;`
  );
}

fs.mkdirSync(path.dirname(OUT), { recursive: true });
fs.writeFileSync(OUT, lines.join('\n') + '\n', 'utf8');
console.log(`✅ 导出完成：${users.length} users / ${vaults.length} vaults → ${OUT}`);
