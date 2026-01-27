# 调试指南 - 共享组数据同步问题

## 问题描述
用户刷新页面后无法看到新创建的账户

## 调试步骤

### 1. 查看 Flutter 控制台日志

运行应用时，查看控制台输出的调试信息：

```bash
cd moneyflow_flutter
flutter run
```

### 2. 关键日志点

#### 登录时的日志
```
User is in shared group: <groupId>
Virtual password decrypted successfully
Shared group info loaded: <N> members
Loading virtual vault data...
Loaded <N> accounts and <N> transactions from shared group
```

**如果看到错误**：
- `Encrypted group credentials is null` - 用户的加密凭证丢失
- `Failed to get group info` - 无法获取共享组信息
- `Failed to load shared group data` - 加载数据失败

#### 保存数据时的日志
```
Saving data to shared group: <groupId>
Accounts: <N>, Transactions: <N>
Virtual password exists: true
Shared group salt: <salt>
Saving virtual vault for group: <groupId>
Virtual key derived
Data prepared, encrypting...
Data encrypted, saving to server...
Virtual vault saved successfully
Data saved successfully to shared group
```

**如果看到错误**：
- `SaveData: User or session key is null` - 用户未登录
- `Saving data to personal vault` - 进入了个人模式而不是共享组模式
- `Save virtual vault error` - 保存失败

### 3. 检查共享组状态

在 `saveData` 方法中，如果看到以下日志：

```
Saving data to personal vault
isInSharedGroup: true
sharedGroupId: <groupId>
virtualPassword: false  <-- 问题在这里！
sharedGroup: true
```

这说明 `_virtualPassword` 为 null，导致进入了个人模式。

### 4. 常见问题和解决方案

#### 问题 1: virtualPassword 为 null

**原因**：
- 接受邀请后没有正确设置 `_virtualPassword`
- 登录时解密失败

**解决方案**：
1. 检查 `acceptSharedInvite` 方法是否正确设置了 `_virtualPassword`
2. 检查登录时是否成功解密了虚拟账号密码

#### 问题 2: sharedGroup 为 null

**原因**：
- 无法从服务器获取共享组信息
- SharedGroup 解析失败

**解决方案**：
1. 检查服务器的 `/api/shared-groups/:groupId` 接口
2. 确保返回的数据包含 `salt` 字段

#### 问题 3: 数据保存成功但加载失败

**原因**：
- 加密/解密使用的密钥不一致
- salt 不一致

**解决方案**：
1. 确保保存和加载时使用相同的 salt
2. 检查虚拟账号密码是否正确解密

### 5. 服务器端检查

#### 检查 vault 是否保存
```bash
# 查看服务器日志
cd server
node server.js
```

查找类似的日志：
```
PUT /api/vaults/<groupId>
```

#### 检查共享组信息
使用 API 测试工具（如 Postman）：

```bash
GET http://localhost:3000/api/shared-groups/<groupId>
```

应该返回：
```json
{
  "groupId": "shared_alice_bob",
  "salt": "...",
  "members": ["alice", "bob"],
  "createdAt": "...",
  "isVirtual": true
}
```

### 6. 数据库检查（如果使用 MongoDB）

```javascript
// 连接到 MongoDB
use moneyflow

// 查看共享组
db.shared_groups.find()

// 查看虚拟账号 vault
db.vaults.find({ username: "shared_alice_bob" })

// 查看用户信息
db.users.find({ username: "alice" })
```

### 7. 完整的调试流程

#### 步骤 1: 创建账户
1. 用户 A 登录
2. 创建新账户 "测试账户"
3. **查看日志**：应该看到 "Saving data to shared group"
4. **验证**：刷新页面，账户应该还在

#### 步骤 2: 检查保存
如果账户消失了：
1. 查看保存时的日志
2. 确认进入了共享组模式
3. 确认 virtualPassword 和 sharedGroup 不为 null

#### 步骤 3: 检查加载
1. 退出登录
2. 重新登录
3. **查看日志**：应该看到 "Loaded N accounts"
4. 如果账户数为 0，检查：
   - 虚拟账号密码是否正确解密
   - salt 是否一致
   - 服务器是否返回了 vault 数据

### 8. 快速测试脚本

创建一个测试文件 `test_shared_group.dart`：

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:moneyflow_flutter/services/shared_group_service.dart';
import 'package:moneyflow_flutter/services/encryption_service.dart';

void main() {
  test('Virtual key derivation', () async {
    final password = 'test_password';
    final salt = EncryptionService.generateSalt();
    
    final key1 = await SharedGroupService.deriveVirtualKey(password, salt);
    final key2 = await SharedGroupService.deriveVirtualKey(password, salt);
    
    expect(key1, equals(key2), reason: 'Same password and salt should produce same key');
  });
  
  test('Encrypt and decrypt', () async {
    final password = 'test_password';
    final salt = EncryptionService.generateSalt();
    final key = await SharedGroupService.deriveVirtualKey(password, salt);
    
    final data = {'test': 'data'};
    final encrypted = await EncryptionService.encrypt(data, key);
    final decrypted = await EncryptionService.decrypt(encrypted, key);
    
    expect(decrypted, equals(data));
  });
}
```

运行测试：
```bash
flutter test test_shared_group.dart
```

### 9. 临时解决方案

如果问题持续存在，可以尝试：

#### 方案 1: 重新接受邀请
1. 退出共享组（需要手动清除数据）
2. 重新发送和接受邀请

#### 方案 2: 清除本地缓存
```dart
// 在 AppProvider 中添加
Future<void> clearCache() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  _currentUser = null;
  _sessionKey = null;
  _virtualPassword = null;
  _sharedGroup = null;
  _accounts = [];
  _transactions = [];
  notifyListeners();
}
```

#### 方案 3: 强制重新加载
在 HomeScreen 添加一个刷新按钮：
```dart
IconButton(
  icon: Icon(Icons.refresh),
  onPressed: () async {
    final provider = context.read<AppProvider>();
    if (provider.currentUser != null && provider.sessionKey != null) {
      await provider.login(provider.currentUser!, provider.sessionKey!);
    }
  },
)
```

### 10. 预防措施

#### 在 acceptSharedInvite 后立即验证
```dart
Future<String> acceptSharedInvite(String inviter) async {
  // ... 现有代码 ...
  
  // 验证状态
  if (_virtualPassword == null) {
    return '虚拟账号密码未设置';
  }
  if (_sharedGroup == null) {
    return '共享组信息未加载';
  }
  
  debugPrint('Accept invite success:');
  debugPrint('  virtualPassword: ${_virtualPassword != null}');
  debugPrint('  sharedGroup: ${_sharedGroup != null}');
  debugPrint('  members: ${_sharedGroup!.members}');
  
  return '';
}
```

#### 在 saveData 前验证
```dart
Future<void> saveData() async {
  // 验证状态
  if (_currentUser!.isInSharedGroup) {
    if (_virtualPassword == null) {
      debugPrint('ERROR: virtualPassword is null but user is in shared group!');
      return;
    }
    if (_sharedGroup == null) {
      debugPrint('ERROR: sharedGroup is null but user is in shared group!');
      return;
    }
  }
  
  // ... 继续保存 ...
}
```

## 总结

通过以上调试步骤，你应该能够：
1. 识别问题发生在保存还是加载阶段
2. 确定是 virtualPassword、sharedGroup 还是其他问题
3. 找到根本原因并修复

如果问题仍然存在，请提供：
1. 完整的控制台日志
2. 服务器日志
3. 具体的操作步骤

---

**最后更新**: 2026-01-26
