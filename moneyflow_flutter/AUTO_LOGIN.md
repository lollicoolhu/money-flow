# 自动登录功能说明

## 功能概述

MoneyFlow Flutter 应用现在支持自动登录功能。登录成功后，应用会将登录凭证安全地保存在本地，下次打开应用时会自动登录，无需重新输入用户名和密码。

## 工作原理

### 1. 登录时保存凭证

当用户成功登录后，应用会在本地 SharedPreferences 中保存以下信息：

```dart
- MF_USERNAME: 用户名
- MF_SESSION_KEY: 加密密钥（从密码派生）
- MF_GEMINI_KEY: Gemini API Key（可选）
```

### 2. 启动时自动登录

应用启动时会经过以下流程：

```
启动应用
    ↓
显示启动屏幕（SplashScreen）
    ↓
检查本地是否有保存的登录凭证
    ↓
    ├─ 有凭证 → 尝试自动登录
    │   ↓
    │   ├─ 成功 → 进入主页（HomeScreen）
    │   └─ 失败 → 显示登录页（AuthScreen）
    │
    └─ 无凭证 → 显示登录页（AuthScreen）
```

### 3. 退出登录

用户点击退出登录时：
1. 显示确认对话框
2. 清除本地保存的登录凭证
3. 清空应用数据
4. 返回登录页

## 安全性

### 数据加密

- **密码不会被保存**：只保存从密码派生的加密密钥
- **密钥派生**：使用 PBKDF2 算法从密码和盐值派生密钥
- **数据加密**：所有用户数据使用 AES-256-CBC 加密后存储

### 本地存储

- 使用 Flutter 的 `shared_preferences` 包
- Android: 存储在应用私有目录，其他应用无法访问
- iOS: 存储在 Keychain（更安全）
- Web: 存储在 localStorage

### 自动登录失败场景

以下情况会导致自动登录失败，需要重新登录：

1. **用户不存在**：服务器上找不到该用户（可能被删除）
2. **密钥错误**：保存的密钥无法解密数据（密码已更改）
3. **网络错误**：无法连接到服务器（非演示模式）
4. **数据损坏**：本地存储的数据损坏

## 用户体验

### 首次登录

1. 打开应用 → 显示登录页
2. 输入用户名和密码
3. 点击"开启安全同步"
4. 登录成功 → 进入主页
5. **凭证已自动保存**

### 再次打开应用

1. 打开应用 → 显示启动屏幕（加载中...）
2. 自动登录中...
3. 登录成功 → 直接进入主页
4. **无需重新输入密码**

### 退出登录

1. 点击右上角退出按钮
2. 确认退出
3. 返回登录页
4. **下次需要重新登录**

## 演示模式

演示模式下的自动登录：

- ✅ 支持自动登录
- ✅ 数据存储在本地 SharedPreferences
- ✅ 无需服务器连接
- ✅ 适合快速体验和离线使用

## 代码实现

### AppProvider

```dart
/// 尝试自动登录
Future<bool> tryAutoLogin() async {
  final prefs = await SharedPreferences.getInstance();
  final username = prefs.getString('MF_USERNAME');
  final sessionKey = prefs.getString('MF_SESSION_KEY');
  
  if (username == null || sessionKey == null) {
    return false;
  }
  
  final user = await DatabaseService.findUser(username);
  if (user == null) {
    await clearAutoLogin();
    return false;
  }
  
  await login(user, sessionKey, geminiApiKey);
  return true;
}

/// 清除自动登录信息
Future<void> clearAutoLogin() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('MF_USERNAME');
  await prefs.remove('MF_SESSION_KEY');
  await prefs.remove('MF_GEMINI_KEY');
}
```

### SplashScreen

```dart
class SplashScreen extends StatefulWidget {
  @override
  void initState() {
    super.initState();
    _checkAutoLogin();
  }
  
  Future<void> _checkAutoLogin() async {
    final provider = context.read<AppProvider>();
    final success = await provider.tryAutoLogin();
    
    if (success) {
      Navigator.pushReplacement(context, HomeScreen());
    } else {
      Navigator.pushReplacement(context, AuthScreen());
    }
  }
}
```

## 常见问题

### Q: 自动登录安全吗？

A: 是的。我们只保存加密密钥，不保存原始密码。密钥存储在应用私有空间，其他应用无法访问。

### Q: 如何禁用自动登录？

A: 点击退出登录即可。下次打开应用需要重新登录。

### Q: 更换设备后能自动登录吗？

A: 不能。自动登录凭证只保存在当前设备上。更换设备需要重新登录。

### Q: 忘记密码怎么办？

A: 目前没有密码重置功能。如果忘记密码，需要注册新账户。建议妥善保管密码。

### Q: 卸载应用后重新安装能自动登录吗？

A: 不能。卸载应用会清除所有本地数据，包括自动登录凭证。

## 与 React 版本的区别

| 功能 | React 版本 | Flutter 版本 |
|------|-----------|-------------|
| 自动登录 | ❌ 不支持 | ✅ 支持 |
| 本地模式 | ✅ 支持 | ✅ 支持（演示模式） |
| 云端同步 | ✅ 支持 | ✅ 支持 |
| 退出登录 | ✅ 支持 | ✅ 支持 |

## 未来改进

- [ ] 添加生物识别认证（指纹/面容）
- [ ] 支持多账户切换
- [ ] 添加密码重置功能
- [ ] 支持会话过期自动登出
- [ ] 添加安全设置选项（如：自动登出时间）
