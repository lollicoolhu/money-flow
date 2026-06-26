// D1 数据访问层（异步）。每个函数第一个参数为 D1 binding（c.env.DB）。
// SQL 与 SQLite 版本完全一致，仅 API 从同步 better-sqlite3 改为异步 D1。

function rowToUser(row) {
  if (!row) return null;
  const extra = row.data ? JSON.parse(row.data) : {};
  return { username: row.username, salt: row.salt, createdAt: row.created_at, ...extra };
}

function rowToVault(row) {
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

// ── Users ────────────────────────────────────────────────
export async function getUser(DB, username) {
  const row = await DB.prepare('SELECT * FROM users WHERE username = ?').bind(username).first();
  return rowToUser(row);
}

export async function insertUser(DB, userObj) {
  const { username, salt, createdAt, ...extra } = userObj;
  await DB.prepare('INSERT INTO users (username, salt, data, created_at) VALUES (?, ?, ?, ?)')
    .bind(username, salt || '', JSON.stringify(extra), createdAt || new Date().toISOString())
    .run();
}

export async function deleteUser(DB, username) {
  await DB.prepare('DELETE FROM vaults WHERE username = ?').bind(username).run();
  const info = await DB.prepare('DELETE FROM users WHERE username = ?').bind(username).run();
  return { deletedCount: info.meta.changes };
}

export async function allUsers(DB) {
  const { results } = await DB.prepare('SELECT * FROM users').all();
  return results.map(rowToUser);
}

// ── Vaults ───────────────────────────────────────────────
export async function getVault(DB, username) {
  const row = await DB.prepare("SELECT * FROM vaults WHERE username = ? AND chunk_id = 'default'")
    .bind(username).first();
  return rowToVault(row);
}

// 乐观锁 CAS：先读后条件写，语义等价于旧 Mongo / SQLite 版本。
// D1 无交互式事务，read-then-write 之间有极小竞争窗口，对个人/低并发场景可接受；
// 真正消除竞争留待阶段二记录级同步。
export async function saveVault(DB, { username, iv, data, expectedVersion }) {
  const now = new Date().toISOString();

  const existing = await DB.prepare(
    "SELECT version, updated_at FROM vaults WHERE username = ? AND chunk_id = 'default'"
  ).bind(username).first();

  const currentVersion = existing ? existing.version : 0;

  if (existing && expectedVersion !== undefined && expectedVersion !== currentVersion) {
    return { conflict: true, currentVersion, updatedAt: existing.updated_at };
  }

  const nextVersion = currentVersion + 1;

  await DB.prepare(`
    INSERT INTO vaults (username, chunk_id, iv, data, version, updated_at, created_at)
    VALUES (?, 'default', ?, ?, ?, ?, ?)
    ON CONFLICT(username, chunk_id) DO UPDATE SET
      iv = excluded.iv, data = excluded.data,
      version = excluded.version, updated_at = excluded.updated_at
  `).bind(username, iv, data, nextVersion, now, now).run();

  return { success: true, version: nextVersion, updatedAt: now };
}

export async function allVaults(DB) {
  const { results } = await DB.prepare('SELECT * FROM vaults').all();
  return results.map(rowToVault);
}

export async function counts(DB) {
  const u = await DB.prepare('SELECT COUNT(*) AS n FROM users').first();
  const v = await DB.prepare('SELECT COUNT(*) AS n FROM vaults').first();
  return { users: u.n, vaults: v.n };
}
