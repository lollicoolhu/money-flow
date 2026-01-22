# Android 编译问题修复说明

## 问题描述
Android 版本编译失败，错误信息：
```
BUG! exception in phase 'semantic analysis'
Unsupported class file major version 65
```

## 根本原因
- Java 21 与 Gradle 7.6.3 不兼容
- Gradle 7.6.3 最高支持 Java 19
- Java 21 需要 Gradle 8.5 或更高版本

## 修复内容

### 1. 更新 Gradle 版本
**文件**: `android/gradle/wrapper/gradle-wrapper.properties`
```properties
# 从 7.6.3 升级到 8.5
distributionUrl=https\://services.gradle.org/distributions/gradle-8.5-all.zip
```

### 2. 更新 Android Gradle Plugin 和 Kotlin
**文件**: `android/settings.gradle`
```groovy
plugins {
    id "dev.flutter.flutter-plugin-loader" version "1.0.0"
    id "com.android.application" version "8.1.0" apply false  // 从 7.3.0 升级
    id "org.jetbrains.kotlin.android" version "1.9.0" apply false  // 从 1.7.10 升级
}
```

### 3. 更新编译配置
**文件**: `android/app/build.gradle`
```groovy
android {
    compileSdk = 34  // 明确指定版本
    
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17  // 从 1.8 升级
        targetCompatibility = JavaVersion.VERSION_17
    }
    
    kotlinOptions {
        jvmTarget = '17'  // 从 1.8 升级
    }
    
    defaultConfig {
        minSdk = 21  // 明确指定
        targetSdk = 34
        versionCode = 1
        versionName = "1.0.0"
    }
}
```

### 4. 修复加密服务代码
**文件**: `lib/services/encryption_service.dart`
- 移除 `as encrypt` 别名导入
- 修复类型转换问题：`Uint8List.fromList()`

## 构建命令

### 调试版本
```bash
# 在设备上运行
flutter run -d <device_id>

# 构建 APK
flutter build apk --debug
```

### 发布版本
```bash
flutter build apk --release
```

## 验证环境
```bash
flutter doctor -v
```

确保：
- ✓ Flutter SDK 已安装
- ✓ Android toolchain 已配置
- ✓ Java 版本兼容（推荐 Java 17 或 21）

## 注意事项
1. 首次构建会下载 Gradle 8.5，需要较长时间
2. 如遇到锁文件冲突，运行：
   ```bash
   pkill -f gradle
   rm -rf android/.gradle
   flutter clean
   ```
3. 建议在真实设备上测试，模拟器可能有额外问题

## 兼容性矩阵
| Java 版本 | Gradle 版本 | Android Gradle Plugin |
|----------|------------|---------------------|
| 17       | 7.3+       | 7.2+                |
| 21       | 8.5+       | 8.1+                |

## 当前配置
- Java: 21
- Gradle: 8.5
- Android Gradle Plugin: 8.1.0
- Kotlin: 1.9.0
- Compile SDK: 34
- Min SDK: 21
- Target SDK: 34
