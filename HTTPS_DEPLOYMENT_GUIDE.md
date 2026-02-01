# 🔒 HTTPS 部署指南 - bwhpass.2010100.xyz

## 目标
为 bwhpass.2010100.xyz:2086 配置 HTTPS 支持，从根本上解决混合内容问题。

## 🚀 部署方案

### 方案 1: 使用 Let's Encrypt + Nginx 反向代理 (推荐)

#### 步骤 1: 安装必要软件
```bash
# 更新系统
sudo apt update && sudo apt upgrade -y

# 安装 Nginx
sudo apt install nginx -y

# 安装 Certbot (Let's Encrypt 客户端)
sudo apt install certbot python3-certbot-nginx -y
```

#### 步骤 2: 配置 Nginx
```bash
# 创建 Nginx 配置文件
sudo nano /etc/nginx/sites-available/bwhpass.2010100.xyz
```

配置内容：
```nginx
server {
    listen 80;
    server_name bwhpass.2010100.xyz;
    
    # 重定向到 HTTPS
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name bwhpass.2010100.xyz;
    
    # SSL 证书配置 (Certbot 会自动添加)
    # ssl_certificate /etc/letsencrypt/live/bwhpass.2010100.xyz/fullchain.pem;
    # ssl_certificate_key /etc/letsencrypt/live/bwhpass.2010100.xyz/privkey.pem;
    
    # SSL 安全配置
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-RSA-AES128-GCM-SHA256:ECDHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers off;
    
    # 反向代理到 Node.js 应用
    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
        
        # CORS 头
        add_header 'Access-Control-Allow-Origin' '*' always;
        add_header 'Access-Control-Allow-Methods' 'GET, POST, PUT, DELETE, OPTIONS' always;
        add_header 'Access-Control-Allow-Headers' 'Content-Type, Authorization, X-Requested-With, Accept, Origin' always;
        
        # 处理 OPTIONS 预检请求
        if ($request_method = 'OPTIONS') {
            add_header 'Access-Control-Allow-Origin' '*';
            add_header 'Access-Control-Allow-Methods' 'GET, POST, PUT, DELETE, OPTIONS';
            add_header 'Access-Control-Allow-Headers' 'Content-Type, Authorization, X-Requested-With, Accept, Origin';
            add_header 'Access-Control-Max-Age' 1728000;
            add_header 'Content-Type' 'text/plain; charset=utf-8';
            add_header 'Content-Length' 0;
            return 204;
        }
    }
}
```

#### 步骤 3: 启用配置
```bash
# 启用站点配置
sudo ln -s /etc/nginx/sites-available/bwhpass.2010100.xyz /etc/nginx/sites-enabled/

# 测试 Nginx 配置
sudo nginx -t

# 重启 Nginx
sudo systemctl restart nginx
```

#### 步骤 4: 获取 SSL 证书
```bash
# 使用 Certbot 获取 Let's Encrypt 证书
sudo certbot --nginx -d bwhpass.2010100.xyz

# 设置自动续期
sudo crontab -e
# 添加以下行：
# 0 12 * * * /usr/bin/certbot renew --quiet
```

#### 步骤 5: 更新 Node.js 应用
```bash
# 确保 Node.js 应用在 3000 端口运行
cd /path/to/your/server
npm install
node server.js
```

### 方案 2: 直接在 Node.js 中配置 HTTPS

#### 创建 HTTPS 版本的服务器
```javascript
// server-https.js
const express = require('express');
const https = require('https');
const fs = require('fs');
const { MongoClient } = require('mongodb');
const cors = require('cors');

const app = express();

// 现有的 CORS 和 API 配置...
// (复制 server.js 中的所有配置)

// SSL 证书配置
const options = {
  key: fs.readFileSync('/etc/letsencrypt/live/bwhpass.2010100.xyz/privkey.pem'),
  cert: fs.readFileSync('/etc/letsencrypt/live/bwhpass.2010100.xyz/fullchain.pem')
};

// 启动 HTTPS 服务器
const PORT = process.env.PORT || 2086;
https.createServer(options, app).listen(PORT, () => {
  console.log(`Backend API running on HTTPS port ${PORT}`);
});

// 可选：HTTP 重定向到 HTTPS
const http = require('http');
http.createServer((req, res) => {
  res.writeHead(301, { "Location": "https://" + req.headers['host'] + req.url });
  res.end();
}).listen(80);
```

## 🛠️ 快速部署脚本

创建自动化部署脚本：
```bash
#!/bin/bash
# deploy-https.sh

echo "🔒 开始部署 HTTPS 版本..."

# 1. 更新系统
sudo apt update && sudo apt upgrade -y

# 2. 安装依赖
sudo apt install nginx certbot python3-certbot-nginx -y

# 3. 创建 Nginx 配置
sudo tee /etc/nginx/sites-available/bwhpass.2010100.xyz > /dev/null << 'EOF'
server {
    listen 80;
    server_name bwhpass.2010100.xyz;
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name bwhpass.2010100.xyz;
    
    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
        
        add_header 'Access-Control-Allow-Origin' '*' always;
        add_header 'Access-Control-Allow-Methods' 'GET, POST, PUT, DELETE, OPTIONS' always;
        add_header 'Access-Control-Allow-Headers' 'Content-Type, Authorization, X-Requested-With, Accept, Origin' always;
        
        if ($request_method = 'OPTIONS') {
            add_header 'Access-Control-Allow-Origin' '*';
            add_header 'Access-Control-Allow-Methods' 'GET, POST, PUT, DELETE, OPTIONS';
            add_header 'Access-Control-Allow-Headers' 'Content-Type, Authorization, X-Requested-With, Accept, Origin';
            add_header 'Access-Control-Max-Age' 1728000;
            add_header 'Content-Type' 'text/plain; charset=utf-8';
            add_header 'Content-Length' 0;
            return 204;
        }
    }
}
EOF

# 4. 启用配置
sudo ln -sf /etc/nginx/sites-available/bwhpass.2010100.xyz /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl restart nginx

# 5. 获取 SSL 证书
sudo certbot --nginx -d bwhpass.2010100.xyz --non-interactive --agree-tos --email your-email@example.com

# 6. 设置自动续期
echo "0 12 * * * /usr/bin/certbot renew --quiet" | sudo crontab -

echo "✅ HTTPS 部署完成!"
echo "访问地址: https://bwhpass.2010100.xyz"
```

## 🔧 更新 Flutter 配置

部署完成后，更新 Flutter 应用配置：

```dart
// lib/services/database_service.dart
static const String _prodDirectUrl = 'https://bwhpass.2010100.xyz/api';
```

## ✅ 验证步骤

1. **测试 HTTPS 连接**:
   ```bash
   curl https://bwhpass.2010100.xyz/api/auth/user?username=test
   ```

2. **检查 SSL 证书**:
   ```bash
   openssl s_client -connect bwhpass.2010100.xyz:443 -servername bwhpass.2010100.xyz
   ```

3. **更新前端配置并重新部署**

## 🎯 预期结果

- ✅ bwhpass.2010100.xyz 支持 HTTPS
- ✅ 自动重定向 HTTP 到 HTTPS  
- ✅ 解决混合内容问题
- ✅ 保持所有 API 功能正常
- ✅ SSL 证书自动续期

这样就能从根本上解决混合内容问题，不需要代理层！