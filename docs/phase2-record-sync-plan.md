# 阶段二实施计划：记录级增量同步

> 目标分支：`feature/v2.0-development`　依赖：阶段一已完成（Cloudflare Workers + D1 单域名上线）
> 解决两个痛点：① 多端操作互相覆盖丢数据；② 整包同步写放大（改一笔传 1MB）。
> 上层设计见 [`sync-migration-plan.md`](./sync-migration-plan.md) 第 2 节，本文是可排期的落地计划。

## 已锁定决策

| 项 | 决定 |
|----|------|
| 隐私粒度 | `records.type` 明文（account/transaction/meta），金额/备注/账户名/分类名全在密文里 |
| 同步及时性 | 改动即推（防抖）+ 前台即拉；本期不做 SSE |
| 后端 | Cloudflare D1，`records` 表与现有 `vaults` 并存 |
| 冲突单位 | 单条记录；同一条冲突按 `updated_at` 后写胜（LWW） |

---

## 1. 数据模型与 record_id 策略

每条业务对象 = 一条独立加密记录。复用现有 `EncryptionService.encrypt(map, keyHex) → {iv,data}`，逐条加密。

| 记录类型 `type` | record_id | 明文内容（加密前） | 来源 |
|------|-----------|------|------|
| `account` | `account.id`（现有 UUID） | `Account.toJson()` | 每个账户一条 |
| `transaction` | `transaction.id`（现有 UUID） | `Transaction.toJson()` | 每笔交易一条（含系统调账） |
| `meta` | 固定 `'settings'`（单例） | `{expenseCategories, incomeCategories, accountColors}` | 分类/颜色等无 ID 的设置，合并为一条 |

- 账户、交易已有稳定 UUID，跨设备天然一致，**不会重复炸裂**。
- 分类/颜色是 `List<String>` 无 ID，体量小、变更少，合并成单条 `meta:settings`；改分类只重写这一小条。
- 服务器只见 `type` + 记录数 + 时间，**看不到任何金额/名称**。

---

## 2. 服务端（Worker + D1）

### 2.1 表结构（新增，与 vaults 并存）

```sql
CREATE TABLE IF NOT EXISTS records (
  username   TEXT NOT NULL,
  record_id  TEXT NOT NULL,
  type       TEXT NOT NULL,          -- account | transaction | meta（明文）
  iv         TEXT,                   -- 单条记录 AES-CBC 密文的 IV
  data       TEXT,                   -- 密文；deleted=1 时可为空
  deleted    INTEGER NOT NULL DEFAULT 0,  -- 墓碑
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
```

**seq 分配**：推送时原子预留一段序号（SQLite 3.35+ / D1 支持 `RETURNING`）：
```sql
INSERT INTO sync_state(username,last_seq) VALUES(?, ?)
ON CONFLICT(username) DO UPDATE SET last_seq = last_seq + ? RETURNING last_seq;
```
一次预留 N 个（N=本次变更条数），再逐条回填 `seq`。游标用 seq 比时间戳更可靠（无时钟漂移）。

### 2.2 同步接口（Hono，新增；旧 `/api/vault` 保留兼容）

**拉取（增量）**
```
POST /api/sync/pull   { username, since }     // since=上次游标，首次=0
→ { records: [{record_id, type, iv, data, deleted, version, seq}...],
    cursor: <本批最大 seq>,
    hasMore: <bool> }                         // 分页，单批上限 ~500 条
```

**推送（逐条 CAS）**
```
POST /api/sync/push   { username, changes: [{record_id, type, iv, data, deleted, expectedVersion}...] }
→ { applied:   [{record_id, version, seq}...],
    conflicts: [{record_id, serverVersion, server:{type,iv,data,deleted,version,seq}}...],
    cursor }
```
逐条处理：
- `expectedVersion === 服务器当前 version`（或服务器无此记录且 expectedVersion=0）→ 接受，`version+1`，分配新 `seq`；
- 不一致 → 放入 `conflicts`，**仅该条**不写，返回服务器最新版本供客户端合并；
- 其余照常成功（部分成功）。

D1 实现：`sync_state` 预留 seq → 用 `batch()` 分片（≤50/批）写入接受的记录。CAS 读后写在低并发个人场景可接受；记录级本身已把冲突面缩到单条。

### 2.3 演示（Mock）模式

`DatabaseService._mockHandler` 必须补 `/sync/pull`、`/sync/push` 的 SharedPreferences 版（存 `records` 数组 + 每用户 `last_seq`），否则演示模式同步崩。逻辑与 D1 版一致。

---

## 3. 客户端（Flutter）

### 3.1 EncryptionService
无需改加密原语。新增便捷封装：`encryptRecord(Map)->{iv,data}`、`decryptRecord({iv,data})->Map`，内部即现有 `encrypt/decrypt`。

### 3.2 DatabaseService
新增 `pullSync(username, since)`、`pushSync(username, changes)`；保留 `getVault/saveVault`（迁移与回退用）。

### 3.3 AppProvider —— 同步引擎
新增状态：
- `int _cursor`（上次 seq，持久化到 SharedPreferences）
- `Map<String,int> _recordVersions`（record_id → version）
- `Set<String> _dirty`（待推送的 record_id）

改造点：
- **每个变更操作**（addAccount/updateAccount/deleteAccount、addTransaction/edit/delete、settleAll、改分类/颜色）→ 标记对应 record_id 进 `_dirty` → 触发**防抖推送**（如 1.5s 合并）。
- **pushSync**：取 dirty 记录，逐条加密（删除则 `deleted=1`、data 空），带 `expectedVersion` 上传；成功 → 更新 `_recordVersions`、清 dirty、推进 `_cursor`；冲突 → 用服务器返回的该条解密合并（LWW 比 `updated_at`），刷新本地。
- **pullSync**：App 启动 + 前台恢复（`WidgetsBindingObserver.didChangeAppLifecycleState → resumed`）时调用；按 `_cursor` 增量拉，解密、按 record_id 合并进 `_accounts/_transactions/meta`，处理墓碑删除，重算余额（沿用 `LedgerService`），推进游标。
- 删除走**墓碑**：本地删 → 推 `deleted=1` 记录，确保多端一致。
- 去掉旧的「整包 conflict 状态」；冲突在记录级静默合并。

### 3.4 生命周期接线
`FlowHomeScreen`（或根部件）实现 `WidgetsBindingObserver`，`resumed` 时 `pullSync`；变更后防抖 `pushSync`；登录后首次全量 `pullSync`。

---

## 4. blob → records 首次迁移（客户端）

新客户端首次同步时：
1. `pullSync(since=0)`：若服务器**已有 records** → 走记录级路径；
2. 若服务器**只有旧 `vaults` blob、无 records**（老用户）：
   - 照常 `getVault` + 解密整包；
   - 拆成记录：每个 account→`account.id`、每笔 tx→`tx.id`、设置→`meta:settings`，各自加密；
   - `pushSync` 批量上传；
   - 成功后置「已迁移」标记（一条 `meta` 字段或本地 pref）；
   - **旧 `vaults` blob 保留作备份**，确认无误后再清。
- 服务器全程不解密，纯存储转发。

---

## 5. 本地备份文件（BackupService）

- 导出仍是**全量快照** JSON（用户无感），`version` 升到 `2.0.0`；
- **导入**改为：读快照 → 内存重建状态 → 走 `pushSync` 写成记录（而非旧 `saveVault`）；
- 兼容旧 `1.0.0` 文件导入（向后兼容读取）。

---

## 6. 冲突解决

- A 改记录#1、B 改记录#2 → 不同 record_id，**永不冲突**。
- 仅「两端改同一条」冲突：默认 **LWW 按 `updated_at`**；共享账本可选「保留两条」（拆出新 record_id）作为后续增强。
- 墓碑：所有设备游标越过后由后台任务物理清理老墓碑（本期可暂不做，留接口）。

---

## 7. 测试策略

- **单元**：同步引擎合并、逐条 CAS、墓碑、blob→records 拆分正确性。
- **集成（双端模拟）**：
  - 设备 A 改 tx1、设备 B 改 tx2 → 两者都保留（核心验收）；
  - 两端都改 tx1 → LWW，不整包覆盖；
  - 一端删、一端改同一条 → 墓碑/LWW 行为确定。
- **演示模式**：mock `/sync` 跑通 demo 全流程。
- **迁移**：老 blob 用户首启 → records 数量/余额与迁移前一致。
- **回归**：写放大验证（改一笔的上传体积 ≈ 单条，不再是整包）。

---

## 8. 里程碑与排期（独立工作包）

每个包可独立提交、独立验证；M1/M2 可并行。

| 里程碑 | 内容 | 交付 | 粗估 |
|--------|------|------|------|
| **M1 服务端** | `records`+`sync_state` 表、`/sync/pull`、`/sync/push`、seq 分配、批处理；worker 本地 D1 测试 | worker 接口 + 测试脚本 | 1–1.5 天 |
| **M2 客户端底座** | EncryptionService 单条封装、DatabaseService `pullSync/pushSync`、`_mockHandler` 同步实现 | 可调用的同步 API + mock 平价 | 1 天 |
| **M3 同步引擎** | AppProvider 游标/dirty/防抖推送、前台拉取、记录级合并、墓碑删除、生命周期接线 | 端到端记录级同步 | 1.5–2 天 |
| **M4 迁移 + 备份** | blob→records 首启迁移、BackupService 2.0.0 导入走记录级、兼容旧档 | 老用户无缝升级 | 1 天 |
| **M5 加固** | 双端集成测试、冲突边界、墓碑清理接口、灰度开关、写放大验证 | 测试 + 可回退开关 | 1–1.5 天 |

**建议顺序**：M1 →（M2 并行）→ M3 → M4 → M5。总量约 5.5–7 人日。

---

## 9. 风险与回退

- `records` 与 `vaults` **并存**；迁移后旧 blob 留底，客户端保留 `saveVault` 通道。
- **灰度开关**（本地 pref / `meta` 标记）：可在「整包 vault」与「记录级」之间切换，出问题即回退。
- **Mock 平价**：每加一个 `/sync` 接口同步补 `_mockHandler`，CI 跑 demo 流程。
- D1 CAS 为 read-then-write（无交互式事务），低并发可接受；记录级已将冲突面缩到单条。
- seq 用 `sync_state` 原子预留，避免多端并发游标相撞。
