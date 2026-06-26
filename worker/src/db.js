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

// ── 阶段二：记录级增量同步 ────────────────────────────────────

function rowToRecord(row) {
  if (!row) return null;
  return {
    record_id: row.record_id,
    type: row.type,
    iv: row.iv,
    data: row.data,
    deleted: row.deleted === 1,
    version: row.version,
    seq: row.seq,
    updated_at: row.updated_at,
  };
}

/**
 * 增量拉取：返回 seq > since 的所有记录（按 seq 升序），单批上限 500 条。
 */
export async function pullRecords(DB, username, since, limit = 500) {
  const { results } = await DB.prepare(`
    SELECT record_id, type, iv, data, deleted, version, seq, updated_at
    FROM records
    WHERE username = ? AND seq > ?
    ORDER BY seq ASC
    LIMIT ?
  `).bind(username, since, limit + 1).all();

  const hasMore = results.length > limit;
  const records = hasMore ? results.slice(0, limit) : results;
  const cursor = records.length > 0 ? records[records.length - 1].seq : since;

  return {
    records: records.map(rowToRecord),
    cursor,
    hasMore,
  };
}

/**
 * 逐条 CAS 推送。
 * 步骤：① 批量读现有记录 → ② 判断冲突/接受 → ③ 原子预留 seq → ④ 批量写入。
 * 返回 { applied, conflicts, cursor }。
 */
export async function pushRecords(DB, username, changes) {
  const now = new Date().toISOString();

  if (changes.length === 0) {
    const state = await DB.prepare(
      'SELECT last_seq FROM sync_state WHERE username = ?'
    ).bind(username).first();
    return { applied: [], conflicts: [], cursor: state?.last_seq ?? 0 };
  }

  // ① 批量读取现有记录（一次 batch，减少往返）
  const readStmts = changes.map((c) =>
    DB.prepare(
      'SELECT record_id, type, iv, data, deleted, version, seq, updated_at FROM records WHERE username = ? AND record_id = ?'
    ).bind(username, c.record_id)
  );
  const batchResults = await DB.batch(readStmts);

  const existingMap = {};
  for (let i = 0; i < changes.length; i++) {
    const row = batchResults[i].results?.[0];
    if (row) existingMap[changes[i].record_id] = row;
  }

  // ② 区分接受 vs 冲突
  const accepted = [];
  const conflicts = [];

  for (const change of changes) {
    const existing = existingMap[change.record_id];
    const currentVersion = existing ? existing.version : 0;

    if (existing && change.expectedVersion !== undefined && change.expectedVersion !== currentVersion) {
      conflicts.push({
        record_id: change.record_id,
        serverVersion: currentVersion,
        server: rowToRecord(existing),
      });
    } else {
      accepted.push({ change, currentVersion });
    }
  }

  if (accepted.length === 0) {
    const state = await DB.prepare(
      'SELECT last_seq FROM sync_state WHERE username = ?'
    ).bind(username).first();
    return { applied: [], conflicts, cursor: state?.last_seq ?? 0 };
  }

  // ③ 原子预留 seq 段（RETURNING 语法，D1 / SQLite 3.35+ 支持）
  const seqRow = await DB.prepare(`
    INSERT INTO sync_state(username, last_seq) VALUES(?, ?)
    ON CONFLICT(username) DO UPDATE SET last_seq = last_seq + ? RETURNING last_seq
  `).bind(username, accepted.length, accepted.length).first();

  const lastSeq = seqRow.last_seq;
  const firstSeq = lastSeq - accepted.length + 1;

  // ④ 批量写入（每批 ≤ 50）
  const applied = [];
  const writeStmts = [];

  for (let i = 0; i < accepted.length; i++) {
    const { change, currentVersion } = accepted[i];
    const newVersion = currentVersion + 1;
    const seq = firstSeq + i;
    const { record_id, type, iv, data, deleted } = change;

    writeStmts.push(
      DB.prepare(`
        INSERT INTO records (username, record_id, type, iv, data, deleted, version, seq, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(username, record_id) DO UPDATE SET
          type = excluded.type,
          iv = excluded.iv,
          data = excluded.data,
          deleted = excluded.deleted,
          version = excluded.version,
          seq = excluded.seq,
          updated_at = excluded.updated_at
      `).bind(username, record_id, type, iv ?? null, data ?? null, deleted ? 1 : 0, newVersion, seq, now)
    );

    applied.push({ record_id, version: newVersion, seq });
  }

  for (let i = 0; i < writeStmts.length; i += 50) {
    const batch = writeStmts.slice(i, i + 50);
    if (batch.length) await DB.batch(batch);
  }

  return { applied, conflicts, cursor: lastSeq };
}

// ── 管理统计 ─────────────────────────────────────────────────

/** 每用户 records 汇总（迁移状态看板用） */
export async function recordStats(DB) {
  const { results } = await DB.prepare(`
    SELECT
      r.username,
      COUNT(*) AS total,
      SUM(CASE WHEN r.deleted = 1 THEN 1 ELSE 0 END) AS deleted,
      SUM(CASE WHEN r.type = 'account' THEN 1 ELSE 0 END) AS accounts,
      SUM(CASE WHEN r.type = 'transaction' THEN 1 ELSE 0 END) AS transactions,
      MAX(r.seq) AS last_seq,
      MAX(r.updated_at) AS last_updated,
      ss.last_seq AS cursor
    FROM records r
    LEFT JOIN sync_state ss ON ss.username = r.username
    GROUP BY r.username
  `).all();
  return results;
}

/** 单用户所有 records 明细（admin 详情用，含密文）*/
export async function recordsForUser(DB, username) {
  const { results } = await DB.prepare(`
    SELECT record_id, type, iv, data, deleted, version, seq, updated_at
    FROM records
    WHERE username = ?
    ORDER BY seq ASC
  `).bind(username).all();
  return results.map(r => ({ ...r, deleted: r.deleted === 1 }));
}

/** records + sync_state 行数（db/info 用） */
export async function recordCounts(DB) {
  const r = await DB.prepare('SELECT COUNT(*) AS n FROM records').first();
  const s = await DB.prepare('SELECT COUNT(*) AS n FROM sync_state').first();
  return { records: r.n, syncUsers: s.n };
}

// ── Admin 配置（TOTP 相关）────────────────────────────────────

export async function getAdminConfig(DB, key) {
  const row = await DB.prepare('SELECT value FROM admin_config WHERE key = ?').bind(key).first();
  return row?.value ?? null;
}

export async function setAdminConfig(DB, key, value) {
  await DB.prepare(`
    INSERT INTO admin_config(key, value) VALUES(?, ?)
    ON CONFLICT(key) DO UPDATE SET value = excluded.value
  `).bind(key, value).run();
}
