# MoneyFlow Web 生产环境部署指南

## 📦 构建信息

- **构建时间**: $(date)
- **Flutter版本**: $(flutter --version | head -1)
- **构建模式**: Release
- **Web渲染器**: CanvasKit (高性能)
- **包大小**: $(du -sh build/web | cut -f1)

## 🚀 部署包

生产环境构建包: `moneyflow-web-production.tar.gz`

## 📋 部署步骤

### 1. 服务器要求

- **Web服务器**: Nginx/Apache/Caddy
- **HTTPS**: 必须（PWA功能需要）
- **域名**: 建议使用自定义域名
- **后端API**: 确保API服务器正常运行

### 2. 解压部署包

```bash
# 上传到服务器
scp moneyflow-web-production.tar.gz user@server:/var/www/

# 解压
cd /var/www/
tar -xzf moneyflow-web-production.tar.gz
mv web moneyflow
```

### 3. Nginx 配置示例

```nginx
server {
    listen 80;
    server_name your-domain.com;
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name your-domain.com;
    
    # SSL 证书配置
    ssl_certificate /path/to/certificate.crt;
    ssl_certificate_key /path/to/private.key;
    
    # 安全头
    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains";
    
    # 网站根目录
    root /var/www/moneyflow;
    index index.html;
    
    # 启用 gzip 压缩
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css text/xml text/javascript application/javascript application/xml+rss application/json;
    
    # 静态资源缓存
    location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
    }
    
    # Flutter Web 路由支持
    location / {
        try_files $uri $uri/ /index.html;
    }
    
    # API 代理（如果需要）
    location /api/ {
        proxy_pass http://your-api-server:3000/api/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

### 4. Apache 配置示例

```apache
<VirtualHost *:80>
    ServerName your-domain.com
    Redirect permanent / https://your-domain.com/
</VirtualHost>

<VirtualHost *:443>
    ServerName your-domain.com
    DocumentRoot /var/www/moneyflow
    
    # SSL 配置
    SSLEngine on
    SSLCertificateFile /path/to/certificate.crt
    SSLCertificateKeyFile /path/to/private.key
    
    # 启用压缩
    LoadModule deflate_module modules/mod_deflate.so
    <Location />
        SetOutputFilter DEFLATE
        SetEnvIfNoCase Request_URI \
            \.(?:gif|jpe?g|png)$ no-gzip dont-vary
        SetEnvIfNoCase Request_URI \
            \.(?:exe|t?gz|zip|bz2|sit|rar)$ no-gzip dont-vary
    </Location>
    
    # 缓存配置
    <FilesMatch "\.(css|js|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot)$">
        ExpiresActive On
        ExpiresDefault "access plus 1 year"
    </FilesMatch>
    
    # Flutter 路由支持
    <Directory "/var/www/moneyflow">
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
        
        RewriteEngine On
        RewriteBase /
        RewriteRule ^index\.html$ - [L]
        RewriteCond %{REQUEST_FILENAME} !-f
        RewriteCond %{REQUEST_FILENAME} !-d
        RewriteRule . /index.html [L]
    </Directory>
</VirtualHost>
```

### 5. Docker 部署

```dockerfile
FROM nginx:alpine

# 复制构建文件
COPY build/web /usr/share/nginx/html

# 复制 Nginx 配置
COPY nginx.conf /etc/nginx/conf.d/default.conf

# 暴露端口
EXPOSE 80

# 启动 Nginx
CMD ["nginx", "-g", "daemon off;"]
```

构建和运行：
```bash
docker build -t moneyflow-web .
docker run -d -p 80:80 --name moneyflow moneyflow-web
```

## 🔧 环境配置

### API 服务器配置

确保后端API服务器配置正确的CORS：

```javascript
// server.js
app.use(cors({
  origin: [
    'https://your-domain.com',
    'https://www.your-domain.com'
  ],
  credentials: true
}));
```

### 域名配置

1. **DNS设置**: 将域名指向服务器IP
2. **SSL证书**: 使用Let's Encrypt或购买SSL证书
3. **CDN**: 可选择使用CloudFlare等CDN服务

## 📊 性能优化

### 1. 启用压缩
- Gzip/Brotli 压缩
- 静态资源压缩

### 2. 缓存策略
- 静态资源长期缓存
- HTML文件短期缓存

### 3. CDN配置
- 静态资源CDN加速
- 全球节点分发

## 🔍 监控和分析

### 1. 错误监控
建议集成Sentry等错误监控服务

### 2. 性能监控
- Google Analytics
- Web Vitals监控

### 3. 日志分析
- 访问日志分析
- 错误日志监控

## 🛡️ 安全配置

### 1. HTTPS强制
- 所有HTTP请求重定向到HTTPS
- HSTS头配置

### 2. 安全头
- X-Frame-Options
- X-Content-Type-Options
- X-XSS-Protection
- Content-Security-Policy

### 3. 防火墙
- 只开放必要端口
- DDoS防护

## 📱 PWA功能

应用已配置为PWA，支持：
- 离线使用
- 桌面安装
- 推送通知（需要后端支持）

## 🔄 更新部署

1. 构建新版本
2. 备份当前版本
3. 替换文件
4. 清除缓存
5. 验证功能

## 📞 技术支持

如遇到部署问题，请检查：
1. 服务器日志
2. 浏览器控制台
3. 网络连接
4. API服务状态

---

**部署完成后请访问**: https://your-domain.com
**管理后台**: 通过应用内设置访问