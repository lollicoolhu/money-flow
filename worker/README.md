# MoneyFlow on Cloudflare（单 Worker：Web + Admin + API + D1）

把 MoneyFlow 全栈部署到**一个** Cloudflare Worker，同一域名下：

| 路径 | 内容 | 来源 |
|------|------|------|
| `/` | Flutter web 前端 | `public/`（由 `assemble.sh` 从 `moneyflow_flutter/build/web` 复制） |
| `/cfg` | Admin 后台 | `public/cfg/`（从 `admin/` 复制） |
| `/api/*` | API | Worker 脚本（Hono）+ D1 |

线上：`https://iwallet.2010100.xyz`（`/` 应用、`/cfg` 后台、`/api` 接口）。
API 路由 / 请求 / 响应结构与原 Express 版本一致，Flutter 客户端无需改动。

> 静态资源由 `assemble.sh` 组装到 `public/`（已 gitignore）。`npm run deploy` / `npm run dev` 会自动先组装。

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

### 5. 构建前端并部署 Worker
```bash
# 先构建 Flutter web（产物供 assemble.sh 取用）
cd ../moneyflow_flutter && flutter build web --release

# 回到 worker/ 部署（npm run deploy 会先跑 assemble.sh 组装 public/）
cd ../worker && npm run deploy
```
部署后：
- `https://moneyflow-api.<你的子域>.workers.dev/` → Flutter web
- `.../cfg` → Admin 后台
- `.../api/...` → API

### 6.（推荐）绑定自定义域名 → Flutter 零改动
在 Cloudflare 控制台或 `wrangler.toml` 的 `routes` 给该 Worker 绑定你现有域名
（如 `iwallet.2010100.xyz`）。前端默认 API 地址 `https://iwallet.2010100.xyz/api`
与该域名同源，**无需任何改动**。

> 单域名整站都在这个 Worker 上：`/` 应用、`/cfg` 后台、`/api` 接口。
> 不需要 Cloudflare Pages，也不需要额外的前端域名。

---

## 二、本地开发

```bash
cd worker
npx wrangler d1 execute moneyflow --local --file=./schema.sql      # 初始化本地 D1
# 可选：导入数据  npx wrangler d1 execute moneyflow --local --file=./migrations/d1-data.sql
npm run dev                                                        # 先组装 public/ 再起 http://localhost:8787
```
- Web：`http://localhost:8787/`
- Admin：`http://localhost:8787/cfg`
- API：`http://localhost:8787/api/...`

---

## 三、备份与运维

打开 `https://iwallet.2010100.xyz/cfg` → 数据库管理，支持：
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
