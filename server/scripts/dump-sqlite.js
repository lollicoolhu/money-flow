#!/usr/bin/env node
/**
 * dump-sqlite.js
 * 将 SQLite 数据库导出为 JSON 文件（二级可读备份）。
 *
 * 用法（在 server/ 目录下运行）：
 *   DB_PATH="./data/moneyflow.db" node scripts/dump-sqlite.js [输出文件路径]
 *
 * 输出文件默认为 ./data/dump-<timestamp>.json
 * 导出内容：users + vaults（vault data 字段为密文原样，不解密）
 */

'use strict';

require('dotenv').config();
const Database = require('better-sqlite3');
const path = require('path');
const fs = require('fs');

const DB_PATH  = process.env.DB_PATH || path.join(__dirname, '..', 'data', 'moneyflow.db');
const outFile  = process.argv[2] || path.join(
  path.dirname(DB_PATH),
  `dump-${new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19)}.json`
);

if (!fs.existsSync(DB_PATH)) {
  console.error(`❌ 数据库文件不存在: ${DB_PATH}`);
  process.exit(1);
}

const sqlite = new Database(DB_PATH, { readonly: true });

const users  = sqlite.prepare('SELECT * FROM users').all().map(row => {
  const extra = row.data ? JSON.parse(row.data) : {};
  return { username: row.username, salt: row.salt, createdAt: row.created_at, ...extra };
});

const vaults = sqlite.prepare('SELECT * FROM vaults').all().map(row => ({
  username:  row.username,
  chunkId:   row.chunk_id,
  iv:        row.iv,
  data:      row.data,
  version:   row.version,
  updatedAt: row.updated_at,
  createdAt: row.created_at,
}));

sqlite.close();

const dump = {
  exportedAt: new Date().toISOString(),
  dbPath:     DB_PATH,
  stats:      { users: users.length, vaults: vaults.length },
  users,
  vaults,
};

fs.writeFileSync(outFile, JSON.stringify(dump, null, 2), 'utf8');
console.log(`✅ 导出完成：${users.length} 用户 / ${vaults.length} vault → ${outFile}`);
