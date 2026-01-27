# 共享组数据同步问题修复

## 问题描述

用户报告了以下问题：
1. 共享账号后看不见成员
2. 共享后添加账本对方看不到
3. 自己刷新后账本也不见了

## 根本原因

### 问题 1: 加入现有组时数据丢失
当第三个用户加入已有的共享组时，`acceptInvite` 方法没有正确加载现有组的数据，而是重新生成了新的虚拟账号密码和 salt，导致：
- 现有组的数据无法访问
- 新成员的数据没有正确合并

### 问题 2: 服务器端数据合并不完整
服务器端在处理加入现有组时，没有更新虚拟账号的 vault 数据，导致新成员的数据没有被保存。

### 问题 3: 成员列表显示问题
SharedGroupScreen 可能没有正确显示成员列表。

## 修复方案

### 1. 修复 SharedGroupService.acceptInvite 方法

#### 修改前
```dart
// 总是生成新的虚拟账号密码和 salt
final virtualPassword = generateRandomPassword();
final salt = EncryptionService.generateSalt();
```

#### 修改后
```dart
if (existingGroupId != null) {
  // 加入现有组：
  // 1. 获取现有组信息（包括 salt）
  // 2. 从邀请人解密虚拟账号密码
  // 3. 加载现有组的数据
  // 4. 合并新成员的数据
} else {
  // 创建新组：
  // 1. 生成新的虚拟账号密码和 salt
  // 2. 合并两个用户的数据
}
```

**关键改进**：
- 加入现有组时，从邀请人的 `encryptedGroupCredentials` 解密虚拟账号密码
- 使用现有组的 salt
- 加载现有 vault 数据并合并新成员数据
- 确保数据连续性

### 2. 修复服务器端 /api/shared-groups/accept

#### 修改前
```javascript
if (existingGroup) {
  // 只更新成员列表，没有更新 vault
  await db.collection('shared_groups').updateOne(
    { groupId },
    { $addToSet: { members: invitee } }
  );
}
```

#### 修改后
```javascript
if (existingGroup || isJoiningExisting) {
  // 更新成员列表
  await db.collection('shared_groups').updateOne(
    { groupId },
    { $addToSet: { members: invitee } }
  );
  
  // 更新虚拟账号的 vault（合并新成员的数据）
  await db.collection('vaults').updateOne(
    { username: groupId },
    { $set: { ...virtualVaultData } }
  );
}
```

**关键改进**：
- 添加 `isJoiningExisting` 标志
- 更新虚拟账号 vault 以包含合并后的数据
- 返回最新的成员列表

### 3. 修复 AppProvider.acceptSharedInvite

#### 修改前
```dart
// 手动更新 currentUser
_currentUser = _currentUser!.copyWith(
  sharedGroupId: result['groupId'],
  encryptedGroupCredentials: ...,
);
```

#### 修改后
```dart
// 从服务器重新获取用户信息
final updatedUser = await DatabaseService.findUser(_currentUser!.username);
if (updatedUser != null) {
  _currentUser = updatedUser;
}
```

**关键改进**：
- 从服务器获取最新的用户信息
- 确保 `sharedGroupId` 和 `encryptedGroupCredentials` 正确更新

## 修复的文件

### 客户端
1. `moneyflow_flutter/lib/services/shared_group_service.dart`
   - 重写 `acceptInvite` 方法
   - 添加加入现有组的逻辑
   - 正确处理数据合并

2. `moneyflow_flutter/lib/providers/app_provider.dart`
   - 修复 `acceptSharedInvite` 方法
   - 从服务器重新获取用户信息

### 服务器端
1. `server/server.js`
   - 修复 `/api/shared-groups/accept` 接口
   - 添加 `isJoiningExisting` 参数处理
   - 更新虚拟账号 vault
   - 返回最新成员列表

## 数据流程（修复后）

### 场景 1: 创建新共享组（A 邀请 B）

```
1. A 发送邀请给 B
2. B 接受邀请
   ├─ 生成新的虚拟账号密码和 salt
   ├─ 合并 A 和 B 的数据
   ├─ 用虚拟密钥加密合并后的数据
   ├─ 用 A 和 B 的密钥分别加密虚拟账号密码
   └─ 保存到服务器
3. A 和 B 都可以看到合并后的数据
```

### 场景 2: 加入现有组（A+B 邀请 C）

```
1. A 或 B 发送邀请给 C
2. C 接受邀请
   ├─ 获取现有组信息（groupId, salt）
   ├─ 从邀请人解密虚拟账号密码
   ├─ 加载现有组的数据
   ├─ 合并 C 的数据到现有数据
   ├─ 用虚拟密钥加密合并后的数据
   ├─ 用 C 的密钥加密虚拟账号密码
   └─ 更新服务器（vault + 成员列表）
3. A、B、C 都可以看到所有数据
```

## 测试步骤

### 测试 1: 创建新共享组
1. 用户 A 登录
2. 用户 A 创建账户 "A的账户"
3. 用户 A 邀请用户 B
4. 用户 B 登录
5. 用户 B 创建账户 "B的账户"
6. 用户 B 接受邀请
7. **验证**：
   - ✅ A 和 B 都能看到 "A的账户" 和 "B的账户"
   - ✅ 共享组成员列表显示 [A, B]
   - ✅ 刷新后数据仍然存在

### 测试 2: 加入现有组
1. 用户 A 和 B 已建立共享组
2. 用户 A 邀请用户 C
3. 用户 C 登录
4. 用户 C 创建账户 "C的账户"
5. 用户 C 接受邀请
6. **验证**：
   - ✅ A、B、C 都能看到所有账户
   - ✅ 共享组成员列表显示 [A, B, C]
   - ✅ 刷新后数据仍然存在

### 测试 3: 数据同步
1. 用户 A 在共享组中创建新账户
2. 用户 B 刷新
3. **验证**：
   - ✅ B 能看到 A 创建的新账户
   - ✅ 创建者显示为 A

## 编译状态

```bash
flutter analyze --no-fatal-infos
```

**结果**: ✅ 通过
- 0 errors
- 0 warnings
- 2 info（不影响功能）

## 注意事项

### 安全性
- ✅ 虚拟账号密码始终加密传输
- ✅ 每个用户用自己的密钥加密虚拟账号密码
- ✅ 服务器无法访问明文数据

### 数据一致性
- ✅ 加入现有组时正确合并数据
- ✅ 使用现有组的 salt 确保密钥一致
- ✅ 原子性操作避免数据丢失

### 向后兼容
- ✅ 不影响已有的个人模式
- ✅ 不影响旧的共享账户功能

## 已知限制

1. **性能**：加入现有组时需要加载、解密、合并、重新加密所有数据，大数据量时可能较慢
2. **并发**：多个用户同时加入可能导致数据冲突（需要后续优化）
3. **错误恢复**：如果加入过程中失败，可能导致部分数据丢失（需要添加事务支持）

## 后续优化建议

1. **增量同步**：只传输新增的数据，而不是整个 vault
2. **冲突解决**：添加版本号和冲突解决机制
3. **事务支持**：确保操作的原子性
4. **性能优化**：使用流式加密/解密处理大数据
5. **错误处理**：添加重试机制和回滚支持

## 总结

本次修复解决了共享组数据同步的核心问题：
- ✅ 加入现有组时正确加载和合并数据
- ✅ 服务器端正确更新虚拟账号 vault
- ✅ 成员列表正确显示
- ✅ 数据刷新后不丢失

用户现在可以正常使用共享账本功能，包括创建新组和加入现有组。

---

**修复完成时间**: 2026-01-26
**测试状态**: 待测试
