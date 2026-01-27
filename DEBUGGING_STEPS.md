# 调试步骤指南

## 问题现状

1. **UI问题**: 共享账户页面文字和背景糊在一起看不清 ✅ **已修复**
2. **数据同步问题**: 
   - 看不到共享的账号
   - 账户页添加账户刷新后又不见了
   - 对方也看不到

## 已完成的修复

### ✅ UI显示问题修复
- 修复了共享组界面在暗色模式下的文字颜色
- 添加了适当的背景色和边框
- 改善了成员列表的可读性

### ✅ 调试日志增强
- 在 `addAccount` 方法中添加了详细日志
- 在 `saveData` 方法中添加了完整的状态检查
- 在 `login` 方法中添加了共享组模式的详细日志

## 调试步骤

### 1. 启动应用并查看日志

```bash
# 启动服务器
cd server
node server.js

# 启动Flutter应用
cd moneyflow_flutter
flutter run -d chrome --web-port 8081
```

### 2. 测试场景1: 创建新共享组

1. **用户A操作**:
   - 注册/登录用户A
   - 创建一个账户"A的账户"
   - 查看控制台日志，应该看到：
     ```
     Adding account: A的账户
     === PERSONAL MODE ===
     Saving data to personal vault
     ```

2. **用户A邀请用户B**:
   - 进入共享账本页面
   - 点击"开启共享账本"
   - 输入用户B的用户名
   - 发送邀请

3. **用户B操作**:
   - 注册/登录用户B
   - 创建一个账户"B的账户"
   - 进入共享账本页面，应该看到待处理邀请
   - 接受邀请
   - 查看控制台日志，应该看到：
     ```
     === LOGIN: SHARED GROUP MODE ===
     User is in shared group: shared_userA_userB
     Virtual password decrypted successfully
     Shared group info loaded: 2 members
     Loaded X accounts and X transactions from shared group
     ```

4. **验证结果**:
   - 用户A和用户B都应该能看到2个账户
   - 刷新页面后数据应该保持

### 3. 关键日志检查点

#### 登录时的日志
```
=== LOGIN: SHARED GROUP MODE ===
User is in shared group: shared_xxx
User encryptedGroupCredentials exists: true
Virtual password decrypted successfully
Shared group info loaded: X members
Loaded X accounts and X transactions from shared group
=== LOGIN: SHARED GROUP SETUP COMPLETE ===
```

#### 添加账户时的日志
```
Adding account: 测试账户
Current user in shared group: true
Shared group ID: shared_xxx
Virtual password exists: true
Shared group exists: true
Account added, total accounts: X
Calling saveData...
```

#### 保存数据时的日志
```
=== SaveData called ===
SaveData: Checking shared group status...
  isInSharedGroup: true
  sharedGroupId: shared_xxx
  virtualPassword exists: true
  sharedGroup exists: true
  sharedGroup members: [userA, userB]
=== SHARED GROUP MODE ===
Saving data to shared group: shared_xxx
Accounts: X, Transactions: X
Data saved successfully to shared group
=== SaveData completed ===
```

### 4. 常见问题诊断

#### 问题1: 进入个人模式而不是共享组模式
**日志表现**:
```
=== PERSONAL MODE ===
Reason for personal mode:
  isInSharedGroup: false/true
  sharedGroupId: null/xxx
  virtualPassword: false
  sharedGroup: false
```

**可能原因**:
- 用户的 `sharedGroupId` 为空
- `virtualPassword` 没有正确设置
- `sharedGroup` 信息没有加载

#### 问题2: 虚拟账号密码解密失败
**日志表现**:
```
Failed to load shared group data: Exception: xxx
```

**可能原因**:
- 用户的 `encryptedGroupCredentials` 为空或损坏
- 解密密钥不正确

#### 问题3: 共享组信息获取失败
**日志表现**:
```
Failed to get group info
```

**可能原因**:
- 服务器端共享组数据不存在
- 网络连接问题

### 5. 手动验证步骤

#### 检查数据库状态
```bash
# 检查用户信息
curl "http://localhost:3000/api/auth/user?username=testuser"

# 检查共享组信息
curl "http://localhost:3000/api/shared-groups/shared_testuser1_testuser2"

# 检查vault数据
curl "http://localhost:3000/api/vault?username=shared_testuser1_testuser2"
```

#### 预期响应
1. **用户信息**应该包含:
   ```json
   {
     "username": "testuser",
     "sharedGroupId": "shared_xxx",
     "encryptedGroupCredentials": "..."
   }
   ```

2. **共享组信息**应该包含:
   ```json
   {
     "groupId": "shared_xxx",
     "members": ["user1", "user2"],
     "salt": "..."
   }
   ```

3. **Vault数据**应该包含加密的账户和交易数据

### 6. 如果问题仍然存在

请提供以下信息：

1. **完整的控制台日志**（从登录到添加账户的完整过程）
2. **具体的操作步骤**
3. **预期结果 vs 实际结果**
4. **是否有任何错误信息**

### 7. 临时解决方案

如果问题持续存在，可以尝试：

1. **清除浏览器缓存和本地存储**
2. **重新注册新用户进行测试**
3. **检查网络连接和服务器状态**
4. **使用浏览器开发者工具查看网络请求**

---

**下一步**: 请按照上述步骤进行测试，并提供详细的日志输出，这样我就能准确定位问题所在。