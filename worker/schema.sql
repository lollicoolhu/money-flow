-- MoneyFlow D1 表结构（与 SQLite 版本一致）
-- D1 由 Cloudflare 托管，无需设置 WAL/journal 等 pragma。

CREATE TABLE IF NOT EXISTS users (
  username   TEXT PRIMARY KEY,
  salt       TEXT NOT NULL,
  data       TEXT,               -- 其余字段序列化为 JSON（linkedUsers/sharedGroupId/...）
  created_at TEXT
);

-- vaults 使用 (username, chunk_id) 复合主键，阶段一全部为 'default'，
-- 阶段二记录级分片时 chunk_id 承载 record_id，表结构无需再变。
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

-- ── 阶段二：记录级增量同步 ─────────────────────────────────────
CREATE TABLE IF NOT EXISTS records (
  username   TEXT NOT NULL,
  record_id  TEXT NOT NULL,
  type       TEXT NOT NULL,          -- account | transaction | meta（明文）
  iv         TEXT,                   -- 单条记录 AES-CBC 密文的 IV
  data       TEXT,                   -- 密文；deleted=1 时可为空
  deleted    INTEGER NOT NULL DEFAULT 0,  -- 墓碑标记
  version    INTEGER NOT NULL DEFAULT 1,  -- 每条记录各自乐观锁
  seq        INTEGER NOT NULL,       -- 服务器分配的单调序号（同步游标）
  updated_at TEXT NOT NULL,
  PRIMARY KEY (username, record_id)
);

CREATE INDEX IF NOT EXISTS idx_records_cursor ON records(username, seq);

-- 每用户单调 seq 计数器，保证多端并发推送时游标不撞
CREATE TABLE IF NOT EXISTS sync_state (
  username TEXT PRIMARY KEY,
  last_seq INTEGER NOT NULL DEFAULT 0
);
