'use strict';

const Database = require('better-sqlite3');
const path = require('path');
const fs = require('fs');

const dbPath = process.env.DB_PATH || path.join(__dirname, 'data', 'moneyflow.db');

// 确保数据目录存在
const dbDir = path.dirname(dbPath);
if (!fs.existsSync(dbDir)) fs.mkdirSync(dbDir, { recursive: true });

const db = new Database(dbPath);
db.pragma('journal_mode = WAL');   // 并发读写更好
db.pragma('foreign_keys = ON');

db.exec(`
  CREATE TABLE IF NOT EXISTS users (
    username   TEXT PRIMARY KEY,
    salt       TEXT NOT NULL,
    data       TEXT,               -- 其余字段序列化为 JSON（linkedUsers/sharedGroupId/...）
    created_at TEXT
  );

  -- vaults 使用 (username, chunk_id) 复合主键，阶段一全部为 'default'。
  -- 阶段二记录级分片时，chunk_id 承载 record_id，表结构无需再变。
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

// ─────────────────────────────────────────────
// 内部辅助：把 SQLite users 行还原为 API 形状
// ─────────────────────────────────────────────
function _rowToUser(row) {
  if (!row) return null;
  const extra = row.data ? JSON.parse(row.data) : {};
  return {
    username: row.username,
    salt: row.salt,
    createdAt: row.created_at,
    ...extra,
  };
}

// 把 API 形状的 user 对象拆成 (username, salt, data, created_at)
function _userToRow(userObj) {
  const { username, salt, createdAt, ...extra } = userObj;
  return {
    username,
    salt,
    data: JSON.stringify(extra),
    created_at: createdAt || new Date().toISOString(),
  };
}

// ─────────────────────────────────────────────
// 内部辅助：把 SQLite vaults 行还原为 API 形状
// ─────────────────────────────────────────────
function _rowToVault(row) {
  if (!row) return null;
  return {
    username: row.username,
    iv: row.iv,
    data: row.data,
    version: row.version,
    updatedAt: row.updated_at,
    createdAt: row.created_at,
  };
}

// ─────────────────────────────────────────────
// Users API
// ─────────────────────────────────────────────

const _stmtGetUser = db.prepare('SELECT * FROM users WHERE username = ?');
function getUser(username) {
  return _rowToUser(_stmtGetUser.get(username));
}

const _stmtInsertUser = db.prepare(`
  INSERT INTO users (username, salt, data, created_at)
  VALUES (@username, @salt, @data, @created_at)
`);
function insertUser(userObj) {
  const row = _userToRow(userObj);
  _stmtInsertUser.run(row);
}

const _stmtDeleteUser   = db.prepare('DELETE FROM users  WHERE username = ?');
const _stmtDeleteVaults = db.prepare('DELETE FROM vaults WHERE username = ?');
function deleteUser(username) {
  _stmtDeleteVaults.run(username);
  const info = _stmtDeleteUser.run(username);
  return { deletedCount: info.changes };
}

const _stmtAllUsers = db.prepare('SELECT * FROM users');
function allUsers() {
  return _stmtAllUsers.all().map(_rowToUser);
}

// ─────────────────────────────────────────────
// Vaults API
// ─────────────────────────────────────────────

const _stmtGetVault = db.prepare(
  "SELECT * FROM vaults WHERE username = ? AND chunk_id = 'default'"
);
function getVault(username) {
  return _rowToVault(_stmtGetVault.get(username));
}

// 整个 saveVault 在一个 SQLite 事务里跑，确保 CAS 原子性。
// 返回 { success: true, version, updatedAt } 或 { conflict: true, currentVersion, updatedAt }
const _saveVaultTx = db.transaction(({ username, iv, data, expectedVersion }) => {
  const now = new Date().toISOString();

  const existing = db.prepare(
    "SELECT version, updated_at FROM vaults WHERE username = ? AND chunk_id = 'default'"
  ).get(username);

  const currentVersion = existing ? existing.version : 0;

  // 乐观锁检查：有旧记录且 expectedVersion 对不上 → 冲突
  if (existing && expectedVersion !== undefined && expectedVersion !== currentVersion) {
    return { conflict: true, currentVersion, updatedAt: existing.updated_at };
  }

  const nextVersion = currentVersion + 1;

  db.prepare(`
    INSERT INTO vaults (username, chunk_id, iv, data, version, updated_at, created_at)
    VALUES (?, 'default', ?, ?, ?, ?, ?)
    ON CONFLICT(username, chunk_id) DO UPDATE SET
      iv         = excluded.iv,
      data       = excluded.data,
      version    = excluded.version,
      updated_at = excluded.updated_at
  `).run(username, iv, data, nextVersion, now, now);

  return { success: true, version: nextVersion, updatedAt: now };
});

function saveVault({ username, iv, data, expectedVersion }) {
  return _saveVaultTx({ username, iv, data, expectedVersion });
}

const _stmtAllVaults = db.prepare('SELECT * FROM vaults');
function allVaults() {
  return _stmtAllVaults.all().map(_rowToVault);
}

// ─────────────────────────────────────────────
// 重复用户清理（等价于旧 /api/admin/cleanup-duplicates，但 SQLite 有主键约束不会重复）
// 保留此函数供迁移脚本外部调用。
// ─────────────────────────────────────────────
function cleanupDuplicates() {
  // SQLite PRIMARY KEY 天然唯一，此处仅作 noop 兼容接口
  return { deletedCount: 0, message: 'SQLite 主键约束，无重复记录' };
}

module.exports = {
  getUser,
  insertUser,
  deleteUser,
  allUsers,
  getVault,
  saveVault,
  allVaults,
  cleanupDuplicates,
  // 暴露原始 db 对象，供迁移/导出脚本直接使用
  _db: db,
};
