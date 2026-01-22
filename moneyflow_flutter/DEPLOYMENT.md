# MoneyFlow Flutter 部署指南

## MongoDB 数据库部署

### 方案 1: 本地 MongoDB

```bash
# macOS (使用 Homebrew)
brew install mongodb-community
brew services start mongodb-community

# Ubuntu/Debian
sudo apt-get install mongodb
sudo systemctl start mongodb

# Docker
docker run -d -p 27017:27017 --name mongodb mongo:latest
```

连接字符串: `mongodb://localhost:27017/moneyflow`

### 方案 2: MongoDB Atlas (云端)

1. 访问 https://www.mongodb.com/cloud/atlas
2. 创建免费账户
3. 创建集群
4. 配置网络访问（添加 IP 白名单或允许所有 IP: 0.0.0.0/0）
5. 创建数据库用户
6. 获取连接字符串

连接字符串示例: `mongodb+srv://username:password@cluster0.xxxxx.mongodb.net/moneyflow`

### 方案 3: Docker Compose

创建 `docker-compose.yml`:

```yaml
version: '3.8'
services:
  mongodb:
    image: mongo:latest
    container_name: moneyflow_mongodb
    ports:
      - "27017:27017"
    environment:
      MONGO_INITDB_ROOT_USERNAME: admin
      MONGO_INITDB_ROOT_PASSWORD: password123
      MONGO_INITDB_DATABASE: moneyflow
    volumes:
      - mongodb_data:/data/db

volumes:
  mongodb_data:
```

启动:
```bash
docker-compose up -d
```

连接字符串: `mongodb://admin:password123@localhost:27017/moneyflow?authSource=admin`

## 应用部署

### Web 部署

#### 构建
```bash
flutter build web --release
```

#### 部署到 Firebase Hosting
```bash
npm install -g firebase-tools
firebase login
firebase init hosting
firebase deploy
```

#### 部署到 Netlify
1. 将 `build/web` 目录上传到 Netlify
2. 或连接 Git 仓库自动部署

#### 部署到 GitHub Pages
```bash
flutter build web --base-href "/your-repo-name/"
# 将 build/web 内容推送到 gh-pages 分支
```

### Windows 部署

```bash
flutter build windows --release
```

生成的可执行文件位于: `build/windows/runner/Release/`

创建安装包:
- 使用 Inno Setup
- 使用 NSIS
- 使用 WiX Toolset

### macOS 部署

```bash
flutter build macos --release
```

生成的 .app 文件位于: `build/macos/Build/Products/Release/`

创建 DMG:
```bash
# 使用 create-dmg
npm install -g create-dmg
create-dmg build/macos/Build/Products/Release/moneyflow_flutter.app
```

提交到 Mac App Store:
1. 在 Xcode 中配置签名
2. 使用 Application Loader 上传

### iOS 部署

```bash
flutter build ios --release
```

在 Xcode 中:
1. 打开 `ios/Runner.xcworkspace`
2. 配置签名和证书
3. Archive 并上传到 App Store Connect

### Android 部署

#### 生成签名密钥
```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

#### 配置签名
创建 `android/key.properties`:
```properties
storePassword=your_store_password
keyPassword=your_key_password
keyAlias=upload
storeFile=/path/to/upload-keystore.jks
```

#### 构建 APK
```bash
flutter build apk --release
```

#### 构建 App Bundle (推荐用于 Google Play)
```bash
flutter build appbundle --release
```

生成的文件:
- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`

## 环境配置

### 生产环境配置

创建 `lib/config/env.dart`:

```dart
class Environment {
  static const String mongodbUri = String.fromEnvironment(
    'MONGODB_URI',
    defaultValue: 'mongodb://localhost:27017/moneyflow',
  );
  
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );
}
```

使用环境变量构建:
```bash
flutter build web --dart-define=MONGODB_URI=your_uri --dart-define=GEMINI_API_KEY=your_key
```

## 性能优化

### Web 优化
```bash
# 启用 CanvasKit (更好的性能)
flutter build web --web-renderer canvaskit

# 或使用 HTML 渲染器 (更小的体积)
flutter build web --web-renderer html
```

### 代码混淆
```bash
flutter build apk --obfuscate --split-debug-info=build/debug-info
```

## 监控和日志

### 集成 Firebase Crashlytics
```yaml
dependencies:
  firebase_core: ^latest
  firebase_crashlytics: ^latest
```

### 集成 Sentry
```yaml
dependencies:
  sentry_flutter: ^latest
```

## 安全建议

1. **不要在代码中硬编码敏感信息**
   - 使用环境变量
   - 使用 Flutter 的 `--dart-define`

2. **MongoDB 安全**
   - 启用认证
   - 使用强密码
   - 限制网络访问
   - 定期备份数据

3. **应用安全**
   - 启用代码混淆
   - 使用 HTTPS
   - 实施证书固定（Certificate Pinning）

4. **数据加密**
   - 应用已实现端到端加密
   - 确保用户使用强密码

## 持续集成/持续部署 (CI/CD)

### GitHub Actions 示例

创建 `.github/workflows/deploy.yml`:

```yaml
name: Deploy

on:
  push:
    branches: [ main ]

jobs:
  build-web:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.x'
      - run: flutter pub get
      - run: flutter build web --release
      - name: Deploy to Firebase
        uses: FirebaseExtended/action-hosting-deploy@v0
        with:
          repoToken: '${{ secrets.GITHUB_TOKEN }}'
          firebaseServiceAccount: '${{ secrets.FIREBASE_SERVICE_ACCOUNT }}'
          channelId: live
          projectId: your-project-id
```

## 故障排除

### MongoDB 连接问题
- 检查防火墙设置
- 验证连接字符串格式
- 确认 MongoDB 服务运行状态

### 构建失败
- 清理缓存: `flutter clean`
- 重新获取依赖: `flutter pub get`
- 更新 Flutter: `flutter upgrade`

### 平台特定问题
- iOS: 检查 Xcode 版本和证书
- Android: 检查 Gradle 版本和 SDK
- Web: 检查浏览器兼容性

## 更新和维护

### 更新依赖
```bash
flutter pub upgrade
```

### 检查过时的包
```bash
flutter pub outdated
```

### 数据库迁移
如果需要修改数据结构，创建迁移脚本并在应用启动时运行。

## 支持

如有问题，请：
1. 查看 [README.md](README.md)
2. 提交 Issue
3. 查看 Flutter 官方文档
