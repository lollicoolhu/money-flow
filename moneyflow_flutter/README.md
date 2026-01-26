# MoneyFlow Flutter

一个跨平台的个人记账应用，使用 Flutter 开发，支持 Android、iOS、Web 和桌面平台。

## 功能特性

- 📊 **仪表盘**：总览财务状况，查看收支趋势
- 💰 **账户管理**：管理多个账户，记录余额，月末结算
- 📝 **交易记录**：记录收入、支出和转账
- 📖 **系统账本**：追溯坏账和余额调整记录
- 🔐 **数据加密**：使用 PBKDF2 + AES-CBC 加密
- 🌓 **深色模式**：自动跟随系统主题
- 📱 **响应式设计**：适配手机、平板和桌面

## 快速开始

### 环境要求

- Flutter SDK 3.5.0+
- Dart 3.0+
- Android Studio / Xcode (用于移动端开发)

### 安装依赖

```bash
flutter pub get
```

### 运行应用

```bash
# Web
flutter run -d chrome

# Android
flutter run -d android

# iOS
flutter run -d ios

# macOS
flutter run -d macos
```

### 构建发布版本

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release

# Web
flutter build web --release
```

## 配置说明

### 服务器模式

默认连接到远程服务器：`http://bwhpass.2010100.xyz:2086/api`

可以在登录页面的设置中修改服务器地址。

### 演示模式

在登录页面启用"演示模式"可以在本地体验应用，无需连接服务器。

## Android 打包

详细的 Android 打包说明请查看 [ANDROID_BUILD.md](ANDROID_BUILD.md)

签名密钥信息：
- 密钥库密码：moneyflow2024
- 密钥别名：upload
- 包名：com.thssh.moneyflow

## 数据兼容性

应用支持处理老版本数据，详见 [DATA_COMPATIBILITY_FIX.md](DATA_COMPATIBILITY_FIX.md)

## 故障排查

登录问题请参考 [LOGIN_TROUBLESHOOTING.md](LOGIN_TROUBLESHOOTING.md)

## 技术栈

- **框架**：Flutter 3.5.0
- **状态管理**：Provider
- **加密**：encrypt, pointycastle
- **图表**：fl_chart
- **网络**：http
- **本地存储**：shared_preferences

## 项目结构

```
lib/
├── main.dart                 # 应用入口
├── constants.dart            # 常量定义
├── types.ts                  # 类型定义
├── models/                   # 数据模型
│   ├── account.dart
│   ├── transaction.dart
│   ├── transaction_type.dart
│   └── user.dart
├── providers/                # 状态管理
│   └── app_provider.dart
├── screens/                  # 页面
│   ├── auth_screen.dart
│   ├── home_screen.dart
│   ├── dashboard_screen.dart
│   ├── accounts_screen.dart
│   ├── transactions_screen.dart
│   └── system_ledger_screen.dart
├── services/                 # 服务
│   ├── database_service.dart
│   └── encryption_service.dart
└── utils/                    # 工具
    └── responsive.dart
```

## 开发说明

### 添加新功能

1. 在 `lib/models/` 中定义数据模型
2. 在 `lib/providers/` 中添加状态管理逻辑
3. 在 `lib/screens/` 中创建页面
4. 在 `lib/services/` 中添加业务逻辑

### 代码规范

- 使用 `flutter analyze` 检查代码
- 遵循 Dart 官方代码风格
- 提交前运行 `flutter test`

## 许可证

MIT License

## 作者

Thssh - Beijing, China
