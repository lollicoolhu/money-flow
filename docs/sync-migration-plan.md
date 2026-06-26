# MoneyFlow 数据库迁移 + 同步重构方案

> 状态：阶段一已完成并转向 Cloudflare　目标分支：`feature/v2.0-development`
> 解决两个真实问题：① 多端操作互相覆盖丢数据；② 整包同步写放大（改一笔传 1MB）。

## ⚠️ 部署目标变更（2026-06）

阶段一最初实现为 **VPS + Express + 本地 SQLite**，现已转向 **Cloudflare 全栈**：

| 层 | 原方案 | 现方案 |
|----|--------|--------|
| 后端 API | Express.js | Cloudflare Workers（Hono）`worker/` |
| 数据库 | 本地 SQLite 文件 | Cloudflare D1（托管 SQLite，SQL 表结构不变） |
| Admin | Express 静态伺服 | Worker 同源静态资源（根路径 /） |
| 前端 | — | Cloudflare Pages（flutter build web） |

- 部署步骤见 [`worker/README.md`](../worker/README.md)。
- `server/`（Express+SQLite）保留作自托管回退。
- **阶段二（记录级同步）依然适用**：D1 同样支持 `records` 表与 `/sync` 接口，
  下文 2.x 设计不变，只是落在 D1 上而非本地 SQLite。CAS 在 D1 上为 read-then-write
  （无交互式事务），低并发可接受；记录级同步是消除竞争的最终解。
  → **可排期的落地计划见 [`phase2-record-sync-plan.md`](./phase2-record-sync-plan.md)**。

---

## 0. 现状速览（为什么要改）

| 项目 | 现状 |
|------|------|
| 服务器 | Express + MongoDB Atlas，`mongodb` 原生驱动（非 mongoose） |
| 数据表 | `users`、`vaults` 两张；`vaults` = `{username, iv, data, version, updatedAt}` |
| 加密 | 端到端：`data` 是 AES-CBC 整包密文，服务器**永远读不到明文**；密钥由用户密码 PBKDF2 派生，从不上传 |
| 云同步单位 | **整个 vault**（`{accounts, transactions, expenseCategories, incomeCategories, accountColors}` 一起加密） |
| 并发控制 | 整包单一 `version` 整数，乐观锁 CAS；任意字段冲突 → 整包 409 |
| 冲突表现 | 客户端 409 → `_dbStatus='conflict'`，内存改动不持久化 → **覆盖/丢失** |
| 演示模式 | `DatabaseService._mockHandler` 用 SharedPreferences 完整复刻服务器 API |
| 本地备份 | `BackupService` 导出/导入**明文 JSON 文件**（`version:1.0.0`），与云同步独立 |
| 双服务器入口 | `server.js`（HTTP）/ `server-https.js`（HTTPS）路由逻辑重复 |

**根因**：同步与冲突的最小单位都是「整个账本」。这同时造成覆盖和写放大。

---

## 阶段一：MongoDB → SQLite（保持 blob 模型，低风险先落地）

目标：把存储引擎换成本地 SQLite，**API 与客户端零改动**，先把后端轻量化、把数据保住。不动同步模型。

### 1.1 依赖与配置

- 新增 `better-sqlite3`，移除 `mongodb`。
- 新增环境变量 `DB_PATH`（默认 `./data/moneyflow.db`）；生产建议绝对路径如 `/var/lib/moneyflow/moneyflow.db`。
- `.gitignore` 增加：`data/`、`*.db`、`*.db-wal`、`*.db-shm`。
- `.env.example` 移除 `MONGODB_URI` / `MONGODB_DB_NAME`，加入 `DB_PATH`（迁移期间两者并存，导入脚本用得到 Mongo）。

### 1.2 SQLite 表结构

```sql
PRAGMA journal_mode = WAL;          -- 读写并发更好
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS users (
  username   TEXT PRIMARY KEY,
  salt       TEXT NOT NULL,
  data       TEXT,                  -- 其余 user 字段（linkedUsers/sharedGroupId/... ）整体存 JSON
  created_at TEXT
);

-- vaults 预留分片复合主键：阶段一所有人 chunk_id='default'，阶段二平滑升级
CREATE TABLE IF NOT EXISTS vaults (
  username   TEXT NOT NULL,
  chunk_id   TEXT NOT NULL DEFAULT 'default',
  iv         TEXT NOT NULL,
  data       TEXT NOT NULL,         -- 现有整包密文，原样搬过来
  version    INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT,
  created_at TEXT,
  PRIMARY KEY (username, chunk_id)
);
```

> 关键设计：`vaults` 用 `(username, chunk_id)` 复合主键，阶段一全是 `'default'`。这样阶段二要分片/记录化时，表结构不必再迁移。

### 1.3 数据访问层 `server/db.js`

抽出一个薄封装，`server.js` 与 `server-https.js` 共同 `require`，消除两份重复路由里的 DB 代码：

```js
// server/db.js  —— 同步 API，零回调
const Database = require('better-sqlite3');
const db = new Database(process.env.DB_PATH || './data/moneyflow.db');
db.pragma('journal_mode = WAL');
// initSchema(); 建表

module.exports = {
  getUser(username) {...},
  insertUser(userObj) {...},
  deleteUser(username) {...},          // 连带删 vaults
  getVault(username) {...},            // chunk_id='default'，回填成旧响应形状
  saveVault({username, iv, data, expectedVersion}) {...}, // 原 CAS 逻辑用 SQL 事务实现
  // admin
  allUsers() {...}, allVaults() {...},
};
```

- 乐观锁 CAS 用 SQLite 事务 + `UPDATE ... WHERE version = ?` 实现，语义与现在 Mongo 完全一致（含 `expectedVersion===0` 视为不存在的兼容分支）。
- `getVault` 返回体保持旧字段名（`version`/`updatedAt`），**客户端无感**。

### 1.4 路由改造

`server.js` / `server-https.js` 里所有 `db.collection('xxx').yyy()` 调用替换为 `require('./db')` 的方法。**路由路径、请求/响应 JSON 结构一字不改**。`/api/admin/*` 一并迁移。

### 1.5 ⭐ 导入：Atlas → SQLite（一次性迁移脚本）

`server/scripts/migrate-from-mongo.js`，要求**幂等、可重复跑、带校验**：

1. 用 `MONGODB_URI` 连 Atlas（只读），用 `DB_PATH` 开/建 SQLite。
2. 拉 `users` 全量 → 写入 SQLite `users`（已存在则按 username UPSERT）。
3. 拉 `vaults` 全量 → 写入 SQLite `vaults`（`chunk_id='default'`，保留 `version`/`updatedAt`/`createdAt`）。
4. 清理 Mongo 历史里的重复 username（沿用现有 `cleanup-duplicates` 逻辑，保留最早一条）。
5. **校验**：逐条比对源/目标的 `count`、每个 vault 的 `version` 与 `data` 长度；输出 `迁移 N 用户 / M vault，差异 0` 报告。
6. 失败可重跑（UPSERT 不会重复插入）。

运行方式：`MONGODB_URI=... DB_PATH=./data/moneyflow.db node scripts/migrate-from-mongo.js`
（凭据由你在运行时提供，脚本不硬编码、不入库。）

### 1.6 ⭐ 导出：SQLite → JSON（备份/可移植）

`server/scripts/dump-sqlite.js`：把 `users` + `vaults` 导出成单个 JSON（结构与 `/api/admin/*` 一致），用于：
- 离线备份（除了直接 `cp moneyflow.db`）；
- 必要时反向导回 Mongo 或导入新机器（配套 `restore-json.js`）。

> 备份铁律：SQLite 本体的备份就是**复制那一个 `.db` 文件**；JSON dump 是人类可读的二级备份。

### 1.7 验证与回滚

- 验证：`server/quick-test.js` / `test-api.sh` 对新后端全跑一遍（注册→存 vault→取 vault→冲突 409→删除）。
- 回滚：阶段一不删 Atlas 数据，保留 `MONGODB_URI` 一段时间；SQLite 出问题可切回 Mongo 版 `db.js`（保留旧实现一个 commit）。

### 阶段一交付清单
- [ ] `package.json`：+`better-sqlite3` −`mongodb`
- [ ] `server/db.js`（SQLite 封装 + 建表 + WAL）
- [ ] `server.js` / `server-https.js` 改用 `db.js`
- [ ] `server/scripts/migrate-from-mongo.js`（导入，幂等+校验）
- [ ] `server/scripts/dump-sqlite.js` + `restore-json.js`（导出/导回）
- [ ] `.env.example` / `.gitignore` 更新
- [ ] 跑通 `test-api.sh`，客户端连新后端无改动验证

---

## 阶段二：记录级增量同步（解决覆盖 + 写放大）

目标：把同步/冲突单位从「整包」缩到「单条记录」。这是独立的大块，**后端加表加接口、客户端改同步引擎**。

### 2.1 新表 `records`（与 `vaults` 并存，加法迁移）

```sql
CREATE TABLE IF NOT EXISTS records (
  username   TEXT NOT NULL,
  record_id  TEXT NOT NULL,        -- 客户端生成 UUID，跨设备稳定
  type       TEXT NOT NULL,        -- account | transaction | category | meta（可选加密隐藏）
  iv         TEXT NOT NULL,
  data       TEXT,                 -- 单条记录 AES 密文；deleted=1 时可为空
  deleted    INTEGER NOT NULL DEFAULT 0,  -- 墓碑
  version    INTEGER NOT NULL DEFAULT 1,  -- 每条记录各自乐观锁
  seq        INTEGER NOT NULL,     -- 服务器分配的单调递增序号（同步游标用）
  updated_at TEXT NOT NULL,
  PRIMARY KEY (username, record_id)
);
CREATE INDEX IF NOT EXISTS idx_records_cursor ON records(username, seq);
```

- 服务器维护每用户单调 `seq`（或全局自增），作为**同步游标**，比时间戳更可靠（无时钟漂移问题）。

### 2.2 同步协议（新增，旧 `/vault` 保留兼容）

**拉取（增量）**
```
GET /api/sync/pull?username=X&since=<seq>
→ { records:[{record_id,type,iv,data,deleted,version,seq}...], cursor:<maxSeq> }
```
只返回 `seq > since` 的记录；客户端解密、按 `record_id` 合并进本地状态，保存新 `cursor`。

**推送（逐条 CAS）**
```
POST /api/sync/push
body: { username, changes:[{record_id,type,iv,data,deleted,expectedVersion}...] }
→ { applied:[{record_id,version,seq}...], conflicts:[{record_id,serverVersion,server:{...}}...], cursor }
```
服务器**逐条**处理：
- `expectedVersion === 服务器当前 version` → 接受，`version+1`，分配新 `seq`；
- 不一致 → 放进 `conflicts`，**仅该条**回滚，返回服务器最新版本供客户端合并；
- 其余记录照常成功（部分成功，不全或全无）。

### 2.3 冲突解决（按记录，不再整包）

- A 改记录#1、B 改记录#2 → 不同 `record_id`，**永不冲突**。
- 仅「两端改同一条」冲突：个人记账默认 **后写胜（按 `updated_at`）**；可选「保留两条」策略给共享账本。
- 删除走墓碑：`deleted=1` 参与同步，确保多端删除一致；所有设备游标越过后由后台清理任务物理删除老墓碑。

### 2.4 ⭐ 导入/导出与迁移（重点）

这是你特别强调的部分，涉及四条数据通路，逐一明确：

**(A) blob → records（首次升级，客户端做）**
- 新客户端启动检测到云端只有旧 `vaults`、无 `records` 时：
  1. 照常解密整包；
  2. 把每个 account/transaction/category/meta 拆成独立记录，**各自生成稳定 `record_id`**（交易用其现有 `id` 字段，account 同理，保证跨设备一致、不重复炸裂）；
  3. 单条加密后通过 `/sync/push` 批量上传；
  4. 成功后标记已迁移；**旧 `vaults` 行保留为备份**，确认无误后再清。
- 服务器侧无需解密，纯转发存储。

**(B) 本地备份文件 `BackupService`（明文 JSON，需跟进）**
- 现有导出 `{version:'1.0.0', accounts, transactions, ...}` 是**全量快照**，与记录化不冲突——它本就是从内存的完整状态序列化。
- 调整点：
  - 导出 `version` 升到 `'2.0.0'`，结构保持「全量快照」（用户无感，仍是完整 accounts/transactions/categories）。
  - **导入**改为：读快照 → 在内存重建状态 → 走 `/sync/push` 写成记录（而非旧的整包 `saveVault`）。
  - 兼容旧 `1.0.0` 文件导入（向后兼容读取）。
- 结论：本地备份**对用户体验不变**，仅内部落库路径从 blob 改为记录。

**(C) 演示(Mock)模式**
- `_mockHandler` 必须新增 `/sync/pull`、`/sync/push` 的本地实现（SharedPreferences 存 `records` 列表 + 每用户 `seq`），否则演示模式同步崩。
- 演示↔真机数据互导沿用 (B) 的备份文件通道。

**(D) 服务端运维导出**
- `dump-sqlite.js` 扩展支持导出 `records` 表（密文原样），用于整库备份/迁移到新机。

### 2.5 客户端改造面

- `EncryptionService`：增加**单条记录**加/解密（现有整包方法保留给备份/迁移用）。
- `DatabaseService`：加 `pullSync(since)` / `pushSync(changes)`；保留旧 `getVault/saveVault` 给迁移与回退。
- `AppProvider`：
  - 维护本地 `cursor` 与每条记录的 `version`；
  - 增删改 → 标记 dirty 记录 → 防抖批量 `pushSync`；
  - 启动/前台 → `pullSync` 合并；
  - 冲突走逐条合并，不再有「整包 conflict 状态」。
- 新增轻量**同步引擎**：dirty 队列 + 游标 + 合并 + 重试。

### 2.6 已定决策（✅ 已确认）

| 决策 | 选定 | 含义 |
|------|------|------|
| **隐私粒度** | ✅ (a) 服务器可见 `type` + 记录数量 + 修改时间 | 金额/备注/账户名/分类名全在密文里，服务器不可见。`records.type` 明文存储，便于调试运维 |
| **同步及时性** | ✅ (a) 改动即推 + 前台即拉 | 改动防抖后立即 `pushSync`；App 切前台 `pullSync`。SSE 准实时作为将来可选增强，本期不做 |

> 据此：`records.type` 字段明文（account/transaction/category/meta）；不实现 SSE/长连接，客户端用「dirty 队列防抖推送 + 生命周期前台拉取」。

---

## 总体推进顺序

1. **阶段一**（本次先做）：SQLite 迁移 + Atlas 导入脚本 + 导出/回退脚本 → 后端落地、数据保住、客户端零改。
2. **阶段二**（独立排期）：`records` 表 + `/sync` 接口 + 客户端同步引擎 + blob→records 迁移 + 备份格式升级 + mock 同步。

## 风险与回滚
- 阶段一：保留 Atlas 数据与 Mongo 版 `db.js` 一个 commit；SQLite 文件 + JSON dump 双备份。
- 阶段二：`records` 与 `vaults` 并存，迁移后旧 blob 留底；客户端保留旧 `saveVault` 通道可回退。
- 演示模式：每加一个服务器接口，同步补 `_mockHandler`，CI 跑一遍 demo 流程。
