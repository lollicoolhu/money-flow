# 虚拟账号共享方案 - 完整实现文档

## 需求确认

### 1. 数据迁移策略
- ✅ 开启共享后，提示"此操作不可恢复"
- ✅ 将所有个人数据迁移到虚拟账号
- ✅ 个人 vault 只保留虚拟账号凭证

### 2. 个人隐私
- ✅ 完全共享，不支持个人账户
- ✅ 所有数据都在虚拟账号中

### 3. UI 显示
- ✅ 标识数据归属（显示创建者）
- ✅ 账户显示"由 Alice 创建"
- ✅ 交易显示"由 Bob 添加"

### 4. 共享确认机制
- ✅ Alice 发起共享请求
- ✅ Bob 收到通知，需要同意
- ✅ 双方同意后建立共享
- ✅ 建立后不可删除（只能添加新成员）

### 5. 多人共享
- ✅ 已有共享组时，添加新成员
- ✅ 新成员需要同意
- ✅ 同意后获得虚拟账号凭证

---

## 数据结构设计

### 1. User Model
```dart
class User {
  final String username;
  final String salt;
  String? sharedGroupId;  // 所属的共享组ID（只能有一个）
  String? encryptedGroupCredentials;  // 加密的虚拟账号密码
  bool isInSharedGroup;  // 是否在共享组中
}
```

### 2. SharedGroup Model
```dart
class SharedGroup {
  final String groupId;  // 虚拟账号名，如 "shared_alice_bob"
  final String salt;  // 虚拟账号的 salt
  final List<String> members;  // 成员列表
  final Map<String, String> pendingInvites;  // 待处理邀请 {username: inviter}
  final DateTime createdAt;
  final bool isVirtual;  // 标记为虚拟账号
}
```

### 3. Account Model
```dart
class Account {
  final String id;
  final String name;
  final double balance;
  final String type;
  final String createdBy;  // 创建者用户名
  final DateTime createdAt;
}
```

### 4. Transaction Model
```dart
class Transaction {
  final String id;
  final String accountId;
  final double amount;
  final String type;
  final String category;
  final String description;
  final String createdBy;  // 创建者用户名
  final DateTime date;
}
```

---

## 工作流程

### 场景 1: Alice 发起共享请求

```
1. Alice 点击"开启共享账本"
2. 显示警告对话框:
   "⚠️ 重要提示
   - 开启共享后，你的所有数据将与共享成员完全可见
   - 此操作不可恢复，无法退出共享组
   - 需要对方同意才能建立共享
   
   确定要继续吗？"
   
3. Alice 确认后，选择要邀请的用户（Bob）
4. 系统创建共享邀请:
   - 保存到 Bob 的 pendingInvites
   - 状态: pending
   
5. Alice 看到提示: "已发送邀请给 Bob，等待对方同意"
```

### 场景 2: Bob 接受邀请

```
1. Bob 登录，看到通知: "Alice 邀请你加入共享账本"
2. 显示详细信息:
   "Alice 想与你共享账本
   - 你们的所有数据将互相可见
   - 此操作不可恢复
   - 建立后无法退出
   
   是否同意？"
   
3. Bob 点击"同意"
4. 系统执行:
   a. 生成虚拟账号名: shared_alice_bob
   b. 生成随机密码: random_password (32 bytes)
   c. 生成 salt
   d. 创建虚拟账号 vault
   
   e. 迁移 Alice 的数据到虚拟账号:
      - 所有账户 (标记 createdBy: alice)
      - 所有交易 (标记 createdBy: alice)
      
   f. 迁移 Bob 的数据到虚拟账号:
      - 所有账户 (标记 createdBy: bob)
      - 所有交易 (标记 createdBy: bob)
      
   g. 加密虚拟账号密码:
      - Alice: encrypt(random_password, alice_key)
      - Bob: encrypt(random_password, bob_key)
      
   h. 更新用户数据:
      - Alice.sharedGroupId = "shared_alice_bob"
      - Alice.encryptedGroupCredentials = encrypted_for_alice
      - Bob.sharedGroupId = "shared_alice_bob"
      - Bob.encryptedGroupCredentials = encrypted_for_bob
      
   i. 清空个人 vault:
      - Alice 的个人 vault 只保留凭证
      - Bob 的个人 vault 只保留凭证
      
5. 双方都看到提示: "共享账本已建立！"
```

### 场景 3: 用户登录（已在共享组）

```
1. Alice 登录，输入密码
2. 派生 Alice 的密钥
3. 解密 Alice 的个人数据
4. 检查 Alice.sharedGroupId
5. 如果有共享组:
   a. 解密虚拟账号密码:
      virtual_password = decrypt(encryptedGroupCredentials, alice_key)
      
   b. 获取虚拟账号信息:
      GET /api/users/shared_alice_bob
      → { salt, members: [alice, bob] }
      
   c. 派生虚拟账号密钥:
      virtual_key = PBKDF2(virtual_password, virtual_salt)
      
   d. 加载虚拟账号数据:
      GET /api/vaults/shared_alice_bob
      → { encryptedData }
      data = decrypt(encryptedData, virtual_key)
      
   e. 显示所有数据:
      - 账户列表（显示创建者）
      - 交易列表（显示创建者）
      
6. Alice 看到:
   - 账户 A (由你创建)
   - 账户 B (由 Bob 创建)
   - 交易 1 (由你添加)
   - 交易 2 (由 Bob 添加)
```

### 场景 4: 添加新成员（Charlie）

```
前提: Alice 和 Bob 已经在共享组 shared_alice_bob

1. Alice 点击"添加共享成员"
2. 选择 Charlie
3. 显示警告:
   "⚠️ 添加新成员
   - Charlie 将能看到所有现有数据
   - 需要 Charlie 同意
   - 添加后无法移除
   
   确定要邀请 Charlie 吗？"
   
4. Alice 确认，系统发送邀请给 Charlie
5. Charlie 收到通知: "Alice 邀请你加入共享账本（已有成员: Alice, Bob）"
6. Charlie 同意后:
   a. 虚拟账号名保持不变: shared_alice_bob
   b. 解密虚拟账号密码（用 Alice 的密钥）
   c. 用 Charlie 的密钥加密虚拟账号密码
   d. 保存到 Charlie.encryptedGroupCredentials
   e. 迁移 Charlie 的数据到虚拟账号
   f. 更新 members: [alice, bob, charlie]
   
7. Alice, Bob, Charlie 都能看到所有数据
```

### 场景 5: 添加账户/交易

```
1. Alice 添加新账户 "家庭基金"
2. 系统自动:
   - 标记 createdBy: alice
   - 保存到虚拟账号 vault
   
3. Bob 登录后看到:
   - 家庭基金 (由 Alice 创建)
   
4. Bob 添加交易到"家庭基金"
5. 系统自动:
   - 标记 createdBy: bob
   - 保存到虚拟账号 vault
   
6. Alice 刷新后看到:
   - 交易记录 (由 Bob 添加)
```

---

## API 设计

### 1. 发送共享邀请
```
POST /api/shared-groups/invite
Body: {
  "inviter": "alice",
  "invitee": "bob"
}
Response: {
  "success": true,
  "message": "Invitation sent"
}
```

### 2. 获取待处理邀请
```
GET /api/users/:username/pending-invites
Response: {
  "invites": [
    {
      "inviter": "alice",
      "timestamp": "2026-01-26T10:00:00Z"
    }
  ]
}
```

### 3. 接受邀请（创建共享组）
```
POST /api/shared-groups/accept
Body: {
  "inviter": "alice",
  "invitee": "bob",
  "virtualPassword": "random_generated",
  "salt": "virtual_salt",
  "encryptedCredentials": {
    "alice": "encrypted_for_alice",
    "bob": "encrypted_for_bob"
  },
  "migratedData": {
    "accounts": [...],
    "transactions": [...]
  }
}
Response: {
  "groupId": "shared_alice_bob",
  "members": ["alice", "bob"]
}
```

### 4. 添加成员到现有共享组
```
POST /api/shared-groups/:groupId/add-member
Body: {
  "newMember": "charlie",
  "encryptedCredentials": "encrypted_for_charlie",
  "migratedData": {
    "accounts": [...],
    "transactions": [...]
  }
}
Response: {
  "success": true,
  "members": ["alice", "bob", "charlie"]
}
```

### 5. 获取共享组信息
```
GET /api/shared-groups/:groupId
Response: {
  "groupId": "shared_alice_bob",
  "salt": "...",
  "members": ["alice", "bob"],
  "createdAt": "2026-01-26T10:00:00Z",
  "isVirtual": true
}
```

---

## UI 设计

### 1. 共享账本入口
**位置**: 侧边栏 / 设置页面

**按钮**:
- 未加入共享: "开启共享账本" (蓝色按钮)
- 已加入共享: "共享账本管理" (显示成员列表)

### 2. 开启共享对话框
```
┌─────────────────────────────────────┐
│  ⚠️  开启共享账本                    │
├─────────────────────────────────────┤
│                                     │
│  重要提示：                          │
│  • 你的所有数据将与共享成员完全可见   │
│  • 此操作不可恢复，无法退出共享组     │
│  • 需要对方同意才能建立共享          │
│                                     │
│  选择要邀请的用户：                  │
│  [下拉选择框: Bob ▼]                │
│                                     │
│  [ 取消 ]  [ 我已了解，发送邀请 ]    │
└─────────────────────────────────────┘
```

### 3. 邀请通知
```
┌─────────────────────────────────────┐
│  🔔 共享账本邀请                     │
├─────────────────────────────────────┤
│                                     │
│  Alice 邀请你加入共享账本            │
│                                     │
│  加入后：                            │
│  • 你们的所有数据将互相可见          │
│  • 此操作不可恢复                    │
│  • 无法退出共享组                    │
│                                     │
│  [ 拒绝 ]  [ 同意并加入 ]            │
└─────────────────────────────────────┘
```

### 4. 账户卡片显示
```
┌─────────────────────────────────────┐
│  💰 家庭基金                         │
│  ¥10,000.00                         │
│                                     │
│  👤 由 Alice 创建                    │
│  📅 2026-01-26                      │
└─────────────────────────────────────┘
```

### 5. 交易列表显示
```
┌─────────────────────────────────────┐
│  超市购物                            │
│  -¥500.00                           │
│  👤 由 Bob 添加                      │
│  📅 2026-01-26                      │
└─────────────────────────────────────┘
```

### 6. 共享组管理
```
┌─────────────────────────────────────┐
│  共享账本成员                        │
├─────────────────────────────────────┤
│  👤 Alice (你)                       │
│  👤 Bob                              │
│                                     │
│  [ + 添加新成员 ]                    │
│                                     │
│  ⚠️ 注意：无法移除成员或退出共享组    │
└─────────────────────────────────────┘
```

---

## 实现步骤

### Phase 1: 数据模型更新
- [ ] 更新 User 模型
- [ ] 创建 SharedGroup 模型
- [ ] 更新 Account 模型（添加 createdBy）
- [ ] 更新 Transaction 模型（添加 createdBy）

### Phase 2: 服务器 API
- [ ] POST /api/shared-groups/invite
- [ ] GET /api/users/:username/pending-invites
- [ ] POST /api/shared-groups/accept
- [ ] POST /api/shared-groups/:groupId/add-member
- [ ] GET /api/shared-groups/:groupId
- [ ] 虚拟账号 vault 管理

### Phase 3: 客户端服务
- [ ] SharedGroupService
- [ ] 更新 DatabaseService
- [ ] 数据迁移逻辑

### Phase 4: 应用逻辑
- [ ] 发送邀请流程
- [ ] 接受邀请流程
- [ ] 登录时加载共享数据
- [ ] 保存数据到虚拟账号
- [ ] 添加新成员流程

### Phase 5: UI 实现
- [ ] 共享账本入口
- [ ] 开启共享对话框
- [ ] 邀请通知
- [ ] 账户/交易显示创建者
- [ ] 共享组管理页面

---

## 测试场景

### 场景 1: 建立共享
1. Alice 发起邀请
2. Bob 接受邀请
3. 验证数据迁移
4. 验证双方都能看到所有数据

### 场景 2: 添加第三人
1. Alice 邀请 Charlie
2. Charlie 接受
3. 验证 Charlie 能看到所有历史数据
4. 验证三人数据同步

### 场景 3: 数据归属显示
1. Alice 创建账户
2. Bob 添加交易
3. 验证显示正确的创建者

---

## 安全考虑

1. **密码安全**: 虚拟账号密码使用加密安全的随机数生成
2. **密钥派生**: 使用 PBKDF2，1000 次迭代
3. **数据加密**: AES-256-CBC
4. **权限验证**: 服务器验证用户是否属于共享组

---

## 下一步

开始实现 Phase 1: 数据模型更新
