# Flutter Web 部署指南

## 1. 构建 Web 版本

### 基本构建
```bash
cd moneyflow_flutter
flutter build web
```

### 生产环境构建（推荐）
```bash
# 优化构建，启用压缩和混淆
flutter build web --release --web-renderer html

# 或使用 canvaskit 渲染器（更好的性能）
flutter build web --release --web-renderer canvaskit
```

### 指定基础路径（如果部署在子目录）
```bash
flutter build web --base-href /moneyflow/
```

## 2. 构建输出

构建完成后，所有文件将在 `build/web/` 目录中：
- `index.html` - 主页面
- `main.dart.js` - 应用代码
- `flutter.js` - Flutter 引擎
- `assets/` - 资源文件
- `icons/` - 应用图标

## 3. 部署选项

### 选项 1: 静态文件托管服务

#### GitHub Pages
1. 将 `build/web/` 内容推送到 `gh-pages` 分支
2. 在仓库设置中启用 GitHub Pages

#### Netlify
1. 拖拽 `build/web/` 文件夹到 Netlify
2. 或连接 Git 仓库自动部署

#### Vercel
```bash
npm i -g vercel
cd build/web
vercel
```

#### Firebase Hosting
```bash
npm install -g firebase-tools
firebase login
firebase init hosting
# 选择 build/web 作为公共目录
firebase deploy
```

### 选项 2: 传统 Web 服务器

#### Apache
将 `build/web/` 内容复制到 Apache 的 `htdocs` 目录

#### Nginx
```nginx
server {
    listen 80;
    server_name your-domain.com;
    root /path/to/build/web;
    index index.html;
    
    location / {
        try_files $uri $uri/ /index.html;
    }
}
```

#### 简单 HTTP 服务器（测试用）
```bash
cd build/web
python -m http.server 8000
# 或
npx serve .
```

### 选项 3: Docker 部署

创建 `Dockerfile`：
```dockerfile
FROM nginx:alpine
COPY build/web /usr/share/nginx/html
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

构建和运行：
```bash
docker build -t moneyflow-web .
docker run -p 8080:80 moneyflow-web
```

## 4. 环境配置

### 服务器 URL 配置
在 `lib/constants.dart` 中配置服务器地址：

```dart
class Constants {
  // 开发环境
  static const String devServerUrl = 'http://localhost:3000';
  
  // 生产环境
  static const String prodServerUrl = 'https://your-api-server.com';
  
  // 根据构建模式选择
  static String get serverUrl {
    return kDebugMode ? devServerUrl : prodServerUrl;
  }
}
```

### CORS 配置
确保后端服务器允许 Web 域名的跨域请求：

```javascript
// server.js 中添加
app.use(cors({
  origin: ['http://localhost:3000', 'https://your-web-domain.com'],
  credentials: true
}));
```

## 5. 性能优化

### 启用 Web 优化
```bash
flutter build web --release --dart-define=FLUTTER_WEB_USE_SKIA=true
```

### 压缩资源
```bash
# 使用 gzip 压缩
gzip -r build/web/

# 或在服务器配置中启用压缩
```

### PWA 支持
应用已配置为 PWA，包含：
- `manifest.json` - 应用清单
- Service Worker - 离线支持
- 应用图标 - 各种尺寸

## 6. 部署检查清单

- [ ] 构建成功无错误
- [ ] 服务器 URL 配置正确
- [ ] CORS 配置允许 Web 域名
- [ ] HTTPS 配置（生产环境推荐）
- [ ] 图标和资源文件正常加载
- [ ] 响应式设计在不同设备上正常
- [ ] PWA 功能测试（可安装、离线使用）

## 7. 常见问题

### 路由问题
如果使用 Flutter 路由，确保服务器配置支持 SPA：
```nginx
location / {
    try_files $uri $uri/ /index.html;
}
```

### 加载缓慢
- 使用 `--web-renderer canvaskit` 提升性能
- 启用服务器压缩
- 使用 CDN 加速

### 跨域问题
- 配置后端 CORS
- 或使用代理服务器

## 8. 监控和分析

### 添加 Google Analytics
在 `web/index.html` 中添加：
```html
<!-- Google Analytics -->
<script async src="https://www.googletagmanager.com/gtag/js?id=GA_MEASUREMENT_ID"></script>
<script>
  window.dataLayer = window.dataLayer || [];
  function gtag(){dataLayer.push(arguments);}
  gtag('js', new Date());
  gtag('config', 'GA_MEASUREMENT_ID');
</script>
```

### 错误监控
考虑集成 Sentry 或其他错误监控服务。

## 9. 自动化部署

### GitHub Actions 示例
```yaml
name: Deploy to GitHub Pages
on:
  push:
    branches: [ main ]
jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v2
    - uses: subosito/flutter-action@v2
    - run: flutter build web --release
    - uses: peaceiris/actions-gh-pages@v3
      with:
        github_token: ${{ secrets.GITHUB_TOKEN }}
        publish_dir: ./build/web
```

这样就可以实现代码推送后自动部署到 Web。