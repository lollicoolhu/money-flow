# MoneyFlow on Cloudflare（Workers + D1 + Pages）

把 MoneyFlow 全栈部署到 Cloudflare：
- **后端 API** → Cloudflare Workers（Hono）+ D1（托管 SQLite）
- **Admin 面板** → 同一个 Worker 以静态资源伺服（与 API 同源）
- **Flutter 前端** → Cloudflare Pages

API 路由 / 请求 / 响应结构与原 Express 版本完全一致，Flutter 客户端无需改动。

---

## 一、后端：Workers + D1

### 1. 安装与登录
```bash
cd worker
npm install
npx wrangler login        # 浏览器授权 Cloudflare 账号
```

### 2. 创建 D1 数据库
```bash
npx wrangler d1 create moneyflow
```
把输出里的 `database_id` 填进 [`wrangler.toml`](./wrangler.toml) 的 `database_id`。

### 3. 建表
```bash
npx wrangler d1 execute moneyflow --remote --file=./schema.sql
```

### 4. 导入现有数据（从本地 SQLite）

两种方式任选其一：

**方式 A — 命令行（一步到位）**
```bash
# 在 server/ 下，把 SQLite 数据导出为 D1 SQL（默认输出到 worker/migrations/d1-data.sql）
cd ../server && node scripts/export-to-d1.js

# 回到 worker/ 导入 D1
cd ../worker && npx wrangler d1 execute moneyflow --remote --file=./migrations/d1-data.sql
```
> 该 SQL 使用 `ON CONFLICT UPSERT`，幂等，可重复导入。

**方式 B — Admin 面板 GUI（无需命令行）**
1. 本地起服务读现有 SQLite：`cd ../server && npm start`，打开 `http://localhost:2096/` → 数据库管理 → **导出 JSON 备份**
2. 打开已部署的云端 admin（`https://<worker>/`）→ 数据库管理 → **从备份恢复**，上传刚下载的 JSON

> 此后日常备份/迁移都走「导出 JSON → 恢复 JSON」，不再涉及任何外部数据库。

### 5. 部署 Worker
```bash
npx wrangler deploy
```
部署后得到地址 `https://moneyflow-api.<你的子域>.workers.dev`：
- **API**：`https://moneyflow-api.<子域>.workers.dev/api/...`
- **Admin 面板**：`https://moneyflow-api.<子域>.workers.dev/`（根路径直接打开）

### 6.（推荐）绑定自定义域名 → Flutter 零改动
在 Cloudflare 控制台给该 Worker 绑定你现有的 API 域名（如 `iwallet.2010100.xyz`）。
这样 Flutter 默认的服务器地址不变，**前端无需任何改动**即可切到 Cloudflare 后端。

---

## 二、前端：Flutter → Cloudflare Pages

```bash
cd ../moneyflow_flutter
flutter build web --release
npx wrangler pages deploy build/web --project-name moneyflow-web
```
得到 `https://moneyflow-web.pages.dev`。

**后端地址配置**（二选一）：
- 给 Worker 绑了自定义域名 → 无需改动，开箱即用
- 用 workers.dev 地址 → 在 App 登录页的「服务器设置」里填入 `https://moneyflow-api.<子域>.workers.dev/api`

---

## 三、本地开发

```bash
cd worker
npx wrangler d1 execute moneyflow --local --file=./schema.sql      # 初始化本地 D1
# 可选：导入数据  npx wrangler d1 execute moneyflow --local --file=./migrations/d1-data.sql
npx wrangler dev --local                                          # http://localhost:8787
```
- API：`http://localhost:8787/api/...`
- Admin：`http://localhost:8787/`

---

## 四、备份与运维

Admin 面板「数据库管理」页支持：
- **导出 JSON 备份**（`GET /api/admin/db/dump`）
- **从 JSON 恢复**（`POST /api/admin/db/restore`，幂等 UPSERT）

命令行备份整库：
```bash
npx wrangler d1 export moneyflow --remote --output=backup.sql
```

---

## 注意事项

- **注销/管理口令时区**：口令 `9527+HHMM` 按浏览器本地时间生成，而 Workers 运行在 UTC。
  `wrangler.toml` 的 `ADMIN_TZ_OFFSET_MINUTES`（默认 `480` = UTC+8）用于对齐，按需修改。
- **数据流转统一为「导出 / 导入」**：不再依赖任何外部数据库迁移。日常备份与跨环境搬运
  都走 Admin 的「导出 JSON → 从备份恢复」，或命令行 `export-to-d1.js` + `wrangler d1 execute`。
- **D1 免费额度**：读 500 万/天、写 10 万/天、存储 5 GB，个人使用绰绰有余。
- 原 `server/`（Express + SQLite）保留作自托管回退；确认 Cloudflare 稳定后可删除。
