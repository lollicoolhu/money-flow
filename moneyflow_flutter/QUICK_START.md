# MoneyFlow Flutter 快速启动指南

## 环境要求
- Flutter SDK 3.24.0+
- Dart 3.5.0+
- Java 17 或 21
- Android SDK (用于 Android)
- Chrome (用于 Web)

## 安装依赖
```bash
flutter pub get
```

## 运行项目

### Web 版本（推荐用于快速测试）
```bash
flutter run -d chrome
```

### Android 版本
```bash
# 查看可用设备
flutter devices

# 在真实设备上运行
flutter run -d <device_id>

# 构建 APK
flutter build apk --release
```

### macOS 版本
```bash
flutter run -d macos
```

## 常见问题

### 1. Gradle 编译错误
如果遇到 "Unsupported class file major version" 错误：
- 已修复：Gradle 已升级到 8.5
- Java 版本兼容性已解决

### 2. 首次构建时间长
- 第一次构建需要下载 Gradle 和依赖
- 预计需要 3-5 分钟
- 后续构建会快很多

### 3. 锁文件冲突
```bash
pkill -f gradle
rm -rf android/.gradle
flutter clean
flutter pub get
```

### 4. MongoDB 连接
- 本地开发不需要 MongoDB
- 数据存储在本地 SharedPreferences
- 如需 MongoDB，配置 `.env` 文件

## 项目结构
```
lib/
├── main.dart              # 应用入口
├── constants.dart         # 常量配置
├── models/               # 数据模型
│   ├── account.dart
│   ├── transaction.dart
│   ├── transaction_type.dart
│   └── user.dart
├── providers/            # 状态管理
│   └── app_provider.dart
├── screens/              # 页面
│   ├── auth_screen.dart
│   ├── home_screen.dart
│   ├── dashboard_screen.dart
│   ├── accounts_screen.dart
│   ├── transactions_screen.dart
│   └── system_ledger_screen.dart
└── services/             # 服务层
    ├── database_service.dart
    ├── encryption_service.dart
    └── gemini_service.dart
```

## 功能特性
- ✅ 用户认证（本地加密）
- ✅ 账户管理
- ✅ 交易记录
- ✅ 复式记账
- ✅ 数据可视化
- ✅ AI 财务建议（需要 Gemini API Key）
- ✅ 多平台支持（Web、Android、macOS、iOS、Windows）

## 开发提示
- 使用 `r` 热重载
- 使用 `R` 热重启
- 使用 `q` 退出
- 使用 `h` 查看帮助

## 更多文档
- [项目结构](PROJECT_STRUCTURE.md)
- [部署指南](DEPLOYMENT.md)
- [Android 编译修复](ANDROID_BUILD_FIX.md)
- [功能对比](COMPARISON.md)
