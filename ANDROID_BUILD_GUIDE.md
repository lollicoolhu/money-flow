# 📱 Android APK 构建指南

## 🎉 构建完成

✅ **APK 已成功构建！**

### 📊 构建信息
- **应用名称**: MoneyFlow
- **包名**: com.thssh.moneyflow
- **版本**: 1.0.0 (versionCode: 1)
- **APK 大小**: 24.5MB
- **构建时间**: 2026-02-01 00:34
- **签名状态**: ✅ 已签名 (生产密钥)

### 📁 输出文件
```
android-builds/
├── moneyflow-latest.apk          # 最新版本 APK
└── moneyflow-20260201_003516.apk # 带时间戳的备份
```

## 🚀 快速构建

### 使用构建脚本 (推荐)
```bash
# 基本构建
./build-android.sh

# 清理后构建
./build-android.sh --clean

# 同时构建 APK 和 AAB
./build-android.sh --aab

# 查看帮助
./build-android.sh --help
```

### 手动构建
```bash
cd moneyflow_flutter
flutter build apk --release
```

## 📱 安装方法

### 方法 1: 直接安装 (推荐)
1. 将 `android-builds/moneyflow-latest.apk` 传输到 Android 设备
2. 在设备上启用 "未知来源" 安装：
   - 设置 → 安全 → 未知来源 (Android 7 及以下)
   - 设置 → 应用和通知 → 特殊应用访问 → 安装未知应用 (Android 8+)
3. 点击 APK 文件进行安装

### 方法 2: ADB 安装
```bash
# 确保设备已连接并启用 USB 调试
adb devices

# 安装 APK
adb install android-builds/moneyflow-latest.apk

# 如果需要覆盖安装
adb install -r android-builds/moneyflow-latest.apk
```

### 方法 3: 无线安装
1. 使用文件传输应用 (如 AirDroid, Send Anywhere)
2. 将 APK 发送到设备
3. 在设备上打开并安装

## 🔧 构建配置

### Android 配置
```gradle
// android/app/build.gradle
android {
    compileSdk 34
    defaultConfig {
        applicationId "com.thssh.moneyflow"
        minSdk 21          // 支持 Android 5.0+
        targetSdk 34       // 最新 Android 版本
        versionCode 1
        versionName "1.0.0"
    }
}
```

### 签名配置
```properties
# android/key.properties
storePassword=moneyflow2024
keyPassword=moneyflow2024
keyAlias=upload
storeFile=../../upload-keystore.jks
```

## 🛠️ 构建选项

### APK vs AAB
- **APK**: 直接安装文件，适合侧载安装
- **AAB**: Google Play 发布格式，支持动态交付

```bash
# 构建 APK (侧载安装)
flutter build apk --release

# 构建 AAB (Google Play 发布)
flutter build appbundle --release
```

### 构建变体
```bash
# 发布版本 (生产)
flutter build apk --release

# 调试版本 (开发)
flutter build apk --debug

# 性能分析版本
flutter build apk --profile
```

## 📋 应用权限

当前应用请求的权限：
- **网络访问**: 连接 API 服务器
- **存储访问**: 保存应用数据
- **网络状态**: 检查网络连接

## 🔍 故障排除

### 常见问题

#### 1. 签名错误
```
错误: 找不到签名配置
解决: 确保 key.properties 和 upload-keystore.jks 文件存在
```

#### 2. 构建失败
```bash
# 清理并重新构建
flutter clean
flutter pub get
flutter build apk --release
```

#### 3. 安装失败
```
错误: INSTALL_PARSE_FAILED_NO_CERTIFICATES
解决: 确保 APK 已正确签名
```

#### 4. 版本冲突
```bash
# 卸载旧版本后重新安装
adb uninstall com.thssh.moneyflow
adb install android-builds/moneyflow-latest.apk
```

## 🚀 发布到 Google Play

### 准备 AAB 文件
```bash
# 构建 App Bundle
flutter build appbundle --release

# AAB 文件位置
# build/app/outputs/bundle/release/app-release.aab
```

### 发布步骤
1. 登录 [Google Play Console](https://play.google.com/console)
2. 创建新应用或选择现有应用
3. 上传 AAB 文件
4. 填写应用信息和描述
5. 设置定价和分发
6. 提交审核

## 📊 性能优化

### APK 大小优化
```bash
# 启用代码压缩和资源压缩
flutter build apk --release --shrink

# 分析 APK 大小
flutter build apk --analyze-size
```

### 构建优化
```bash
# 并行构建
flutter build apk --release --dart-define=flutter.inspector.structuredErrors=true
```

## 🎯 下一步

1. **测试应用**: 在不同设备上测试功能
2. **性能测试**: 检查内存使用和响应速度
3. **用户反馈**: 收集测试用户的反馈
4. **版本更新**: 根据反馈优化应用
5. **正式发布**: 发布到应用商店

## 📞 技术支持

如果遇到构建或安装问题：
1. 检查 Flutter 和 Android SDK 版本
2. 查看构建日志中的错误信息
3. 确保设备满足最低系统要求 (Android 5.0+)
4. 验证签名配置是否正确

🎉 **恭喜！你的 MoneyFlow Android 应用已准备就绪！**