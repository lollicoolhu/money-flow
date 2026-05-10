# 虚拟账号共享方案设计

## 核心概念

当用户 A 和用户 B 建立共享关系时，系统创建一个虚拟账号，所有共享数据都存储在这个虚拟账号中。

## 数据结构

### 1. 用户数据结构
```json
{
  "username": "alice",
  "salt": "user_salt",
  "encryptedData": "...",  // 用户自己的密钥加密
  "sharedGroups": [
    {
      "groupId": "shared_alice_bob",
      "encryptedCredentials": "..."  // 用 alice 的密钥加密的虚拟账号密码
    }
  ]
}
```

### 2. 虚拟账号数据结构
```json
{
  "username": "shared_alice_bob",  // 虚拟账号名
  "salt": "virtual_salt",
  "encryptedData": "...",  // 用虚拟账号密钥加密的共享数据
  "members": ["alice", "bob"],  // 成员列表
  "isVirtual": true
}
```

## 工作流程

### 场景 1: 建立共享关系

```
1. Alice 添加 Bob 为共享用户
2. 系统检查是否已有共享组
3. 如果没有，创建虚拟账号:
   - 生成虚拟账号名: shared_alice_bob
   - 生成随机密码: random_password
   - 生成 salt
   - 派生虚拟账号密钥: PBKDF2(random_password, salt)
   
4. 将虚拟账号密码加密存储到 Alice 和 Bob 的 vault:
   - Alice: encrypt(random_password, alice_key) → alice.sharedGroups
   - Bob: encrypt(random_password, bob_key) → bob.sharedGroups
   
5. 创建虚拟账号的 vault:
   - 初始数据为空
   - 成员列表: [alice, bob]
```

### 场景 2: 用户登录

```
1. Alice 登录，输入密码
2. 派生 Alice 的密钥
3. 解密 Alice 的个人数据
4. 检查 Alice.sharedGroups
5. 对每个共享组:
   - 解密虚拟账号密码: decrypt(encryptedCredentials, alice_key)
   - 派生虚拟账号密钥: PBKDF2(virtual_password, virtual_salt)
   - 加载虚拟账号的数据: decrypt(virtual_vault, virtual_key)
   
6. 合并数据:
   - 个人账户 + 共享账户
   - 个人交易 + 共享交易
```

### 场景 3: 添加账户/交易

```
用户可以选择数据归属:
- 选项 1: 个人账户 → 保存到个人 vault
- 选项 2: 共享账户 → 保存到虚拟账号 vault

或者简化为:
- 所有数据都保存到虚拟账号 vault
- 个人 vault 只存储虚拟账号凭证
```

### 场景 4: 移除共享用户

```
1. Alice 移除 Bob
2. 从虚拟账号的 members 中移除 Bob
3. 从 Bob 的 sharedGroups 中移除该组
4. Bob 下次登录时无法访问虚拟账号数据
```

## 数据模型更新

### User Model
```dart
class User {
  final String username;
  final String salt;
  List<SharedGroup> sharedGroups;  // 新增
}

class SharedGroup {
  final String groupId;  // 虚拟账号名
  final String encryptedCredentials;  // 加密的虚拟账号密码
}
```

### Account Model
```dart
class Account {
  final String id;
  final String name;
  final double balance;
  final String type;
  final String owner;  // 'personal' 或 虚拟账号名
}
```

## API 设计

### 1. 创建共享组
```
POST /api/shared-groups
Body: {
  "members": ["alice", "bob"],
  "virtualPassword": "encrypted_for_each_member"
}
Response: {
  "groupId": "shared_alice_bob",
  "salt": "virtual_salt"
}
```

### 2. 获取虚拟账号信息
```
GET /api/users/:virtualUsername
Response: {
  "username": "shared_alice_bob",
  "salt": "...",
  "isVirtual": true,
  "members": ["alice", "bob"]
}
```

### 3. 保存虚拟账号数据
```
POST /api/vaults/:virtualUsername
Body: {
  "encryptedData": "..."
}
```

## 优势

1. **完全共享**: 所有数据都在虚拟账号中，成员完全可见
2. **安全性**: 虚拟账号密码用各自的密钥加密存储
3. **灵活性**: 可以有多个共享组
4. **权限控制**: 移除成员只需更新 members 列表

## 实现步骤

### Phase 1: 数据模型
- [ ] 更新 User 模型，添加 sharedGroups
- [ ] 更新 Account 模型，添加 owner 字段
- [ ] 创建 SharedGroup 模型

### Phase 2: 服务器 API
- [ ] POST /api/shared-groups - 创建共享组
- [ ] GET /api/shared-groups/:groupId - 获取共享组信息
- [ ] PUT /api/shared-groups/:groupId/members - 更新成员
- [ ] DELETE /api/shared-groups/:groupId - 删除共享组

### Phase 3: 客户端服务
- [ ] SharedGroupService - 管理共享组
- [ ] 更新 DatabaseService - 支持虚拟账号
- [ ] 更新 EncryptionService - 处理虚拟账号密钥

### Phase 4: 应用逻辑
- [ ] 登录时加载共享组数据
- [ ] 保存时分离个人和共享数据
- [ ] UI 显示数据归属

### Phase 5: UI 更新
- [ ] 创建共享组界面
- [ ] 账户显示归属标识
- [ ] 交易显示归属标识

## 示例场景

### Alice 和 Bob 的共享账本

**初始状态**:
- Alice 有个人账户: 储蓄 ¥5000
- Bob 有个人账户: 零花钱 ¥3000

**建立共享后**:
- 创建虚拟账号: `shared_alice_bob`
- Alice 看到: 储蓄 ¥5000 + 零花钱 ¥3000 = ¥8000
- Bob 看到: 储蓄 ¥5000 + 零花钱 ¥3000 = ¥8000

**数据迁移选项**:
1. 保留个人账户，新建共享账户
2. 将所有数据迁移到共享账户

## 问题和考虑

### Q1: 如何处理已有数据？
**方案 1**: 建立共享时，数据保持在个人 vault，新数据存入共享 vault
**方案 2**: 建立共享时，提示用户是否迁移数据到共享 vault

### Q2: 如何命名虚拟账号？
**方案**: `shared_{sorted_usernames}` 例如: `shared_alice_bob`

### Q3: 多个共享组？
**支持**: 用户可以属于多个共享组，每个组有独立的虚拟账号

### Q4: 虚拟账号密码如何生成？
**方案**: 使用加密安全的随机数生成器，生成 32 字节随机密码

## 下一步

请确认这个方案是否符合你的需求，然后我开始实现。
