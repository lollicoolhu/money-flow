# Android 打包说明

## 构建信息
- **构建日期**: 2026-01-23
- **版本**: 1.0.0 (versionCode: 1)
- **包名**: com.thssh.moneyflow
- **应用名称**: MoneyFlow
- **签名信息**:
  - 公司: Thssh
  - 地区: Beijing, Beijing, CN
  - 密钥别名: upload
  - 有效期: 10000 天

## 网络配置
- ✅ 已配置 HTTP 明文流量支持
- ✅ 已添加网络权限
- ✅ 支持 Android 9.0+ 设备访问 HTTP 服务器

## 构建文件位置
- **APK 文件**: `build/app/outputs/flutter-apk/app-release.apk`
- **文件大小**: 24.5MB
- **签名密钥**: `upload-keystore.jks`
- **密钥配置**: `android/key.properties`

## 签名密钥信息
```
密钥库密码: moneyflow2024
密钥密码: moneyflow2024
密钥别名: upload
密钥文件: upload-keystore.jks
```

⚠️ **重要**: 请妥善保管 `upload-keystore.jks` 文件和密码，这是发布应用更新的唯一凭证！

## 构建命令
```bash
# 清理构建缓存
flutter clean

# 构建 Release APK
flutter build apk --release

# 构建 App Bundle (推荐用于 Google Play)
flutter build appbundle --release
```

## 应用配置
- **最低 Android 版本**: Android 5.0 (API 21)
- **目标 Android 版本**: Android 14 (API 34)
- **支持架构**: armeabi-v7a, arm64-v8a, x86_64
- **网络权限**: INTERNET, ACCESS_NETWORK_STATE
- **明文流量**: 已启用（支持 HTTP）

## 优化设置
- ✅ 代码混淆 (minifyEnabled)
- ✅ 资源压缩 (shrinkResources)
- ✅ 图标树摇优化 (99.7% 减少)

## 网络安全配置
应用已配置允许 HTTP 明文流量，配置文件位于：
`android/app/src/main/res/xml/network_security_config.xml`

如需限制只允许特定域名使用 HTTP，可以修改该文件。

## 安装说明
1. 将 APK 文件传输到 Android 设备
2. 在设备上启用"未知来源"安装
3. 点击 APK 文件进行安装
4. 首次运行时授予网络权限

## 发布到应用商店
如需发布到 Google Play Store，请使用以下命令构建 App Bundle：
```bash
flutter build appbundle --release
```
生成的文件位于: `build/app/outputs/bundle/release/app-release.aab`

## 版本更新
更新版本时，请修改 `android/app/build.gradle` 中的：
- `versionCode`: 每次更新递增（整数）
- `versionName`: 版本号（如 1.0.1, 1.1.0）

## 故障排除

### 无法连接服务器
如果安装后无法连接 HTTP 服务器：
1. 检查网络权限是否已授予
2. 确认 `network_security_config.xml` 配置正确
3. 验证 `AndroidManifest.xml` 中的 `usesCleartextTraffic="true"`

### 构建失败
如果构建失败，请尝试：
1. `flutter clean`
2. `flutter pub get`
3. 删除 `android/.gradle` 目录
4. 重新构建

### 签名错误
如果提示签名错误：
1. 检查 `android/key.properties` 文件路径
2. 确认密钥文件 `upload-keystore.jks` 存在
3. 验证密码是否正确
