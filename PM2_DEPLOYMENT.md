# 🚀 PM2 部署指南

## 📋 环境配置

### 1. 创建 .env 文件

在 `server/` 目录下创建 `.env` 文件：

```bash
# 复制示例配置
cp server/.env.example server/.env

# 编辑配置
nano server/.env
```

配置内容：
```env
# HTTP 服务器配置
PORT=2096

# HTTPS 服务器配置
HTTPS_PORT=2087
SSL_KEY_PATH=/etc/letsencrypt/live/bwhpass.2010100.xyz/privkey.pem
SSL_CERT_PATH=/etc/letsencrypt/live/bwhpass.2010100.xyz/fullchain.pem

# 数据库配置
MONGODB_URI=mongodb+srv://bookkeeping_db_user:PQAvRPXo2ZPg2VtD@bookkeeping.c4cr1tl.mongodb.net/?appName=Bookkeeping
MONGODB_DB_NAME=moneyflow_db
```

### 2. 安装依赖

```bash
cd server
npm install
```

## 🔧 PM2 部署

### 安装 PM2
```bash
npm install -g pm2
```

### 启动 HTTPS 服务
```bash
# 启动 HTTPS 服务器
pm2 start server-https.js --name "moneyflow-https"

# 查看状态
pm2 status

# 查看日志
pm2 logs moneyflow-https
```

### PM2 配置文件 (可选)

创建 `ecosystem.config.js`:
```javascript
module.exports = {
  apps: [{
    name: 'moneyflow-https',
    script: 'server-https.js',
    cwd: './server',
    instances: 1,
    autorestart: true,
    watch: false,
    max_memory_restart: '1G',
    env: {
      NODE_ENV: 'production'
    }
  }]
};
```

使用配置文件启动：
```bash
pm2 start ecosystem.config.js
```

## 🔒 删除用户接口

删除用户的密码验证已更新为动态验证：

- **格式**: `9527` + 当前时分 (HHMM)
- **示例**: 如果当前时间是 14:20，密码为 `952714:20`
- **API**: `POST /api/auth/delete`
- **参数**: `{ "username": "thssh", "pwd": "952714:20" }`

## ✅ 验证部署

```bash
# 测试 HTTPS 服务
curl https://bwhpass.2010100.xyz:2087/api/health

# 测试删除接口 (替换为当前时间)
curl -X POST https://bwhpass.2010100.xyz:2087/api/auth/delete \
  -H "Content-Type: application/json" \
  -d '{"username":"testuser","pwd":"9527HHMM"}'
```

## 🛠️ 管理命令

```bash
# 重启服务
pm2 restart moneyflow-https

# 停止服务
pm2 stop moneyflow-https

# 删除服务
pm2 delete moneyflow-https

# 查看详细信息
pm2 show moneyflow-https

# 监控
pm2 monit
```