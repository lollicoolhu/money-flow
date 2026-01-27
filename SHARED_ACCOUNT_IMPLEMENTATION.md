# 共享账户实现说明 - 基于账户ID派生密钥方案

## 实现方案

### 核心思路
使用账户ID派生固定的共享密钥，所有有权限的用户都能用相同的密钥访问共享账户数据。

### 数据存储架构

```
1. 个人账户数据
   - 存储位置：MongoDB vaults 集合
   - 加密方式：用户密钥（PBKDF2派生）
   - 内容：用户的个人账户和交易

2. 共享账户基本信息
   - 存储位置：MongoDB vaults 集合的 sharedAccountsPublic 字段
   - 加密方式：明文（JSON字符串）
   - 内容：账户ID、名称、类型、余额、颜色、共享用户列表
   - 用途：让关联用户快速发现共享账户

3. 共享账户详细数据
   - 存储位置：MongoDB shared_accounts 集合
   - 加密方式：基于账户ID派生的共享密钥
   - 内容：完整的账户信息和所有交易记录
   - 用途：所有有权限的用户都能访问完整数据
```

## 密钥派生算法

### 共享密钥生成
```dart
String deriveSharedKey(String accountId) {
  // 使用 SHA-256 哈希账户ID
  final bytes = utf8.encode(accountId);
  final digest = sha256.convert(bytes);
  return digest.toString(); // 64位十六进制字符串
}
```

### 特点
- ✅ 确定性：相同的账户ID总是生成相同的密钥
- ✅ 单向性：无法从密钥反推账户ID
- ✅ 固定长度：256位密钥
- ✅ 所有用户共享：知道账户ID就能派生密钥

## 数据流程

### 1. 创建共享账户

```
Alice 创建共享账户并共享给 Bob:

1. Alice 创建账户
   Account {
     id: "acc-123",
     name: "家庭账户",
     isShared: true,
     sharedWith: ["bob"],
     owner: "alice"
   }

2. 保存到 Alice 的 vault（加密）
   - 使用 Alice 的密钥加密
   - 存储在 vaults.alice

3. 保存基本信息（明文）
   - sharedAccountsPublic: JSON字符串
   - 包含账户基本信息
   - Bob 可以读取

4. 保存详细数据到共享存储
   - 派生共享密钥: deriveSharedKey("acc-123")
   - 加密账户和交易数据
   - 存储在 shared_accounts.acc-123
```

### 2. Bob 登录查看共享账户

```
Bob 登录流程:

1. 加载 Bob 的个人数据
   - 从 vaults.bob 读取
   - 用 Bob 的密钥解密

2. 获取关联用户列表
   - 查询 users.bob.linkedUsers
   - 得到: ["alice"]

3. 读取 Alice 的共享账户基本信息
   - 从 vaults.alice.sharedAccountsPublic 读取
   - 筛选共享给 Bob 的账户
   - 得到: [{ id: "acc-123", name: "家庭账户", ... }]

4. 加载共享账户详细数据
   - 派生共享密钥: deriveSharedKey("acc-123")
   - 从 shared_accounts.acc-123 读取加密数据
   - 用共享密钥解密
   - 得到完整的账户信息和交易记录

5. 合并数据
   - Bob 的个人账户 + Alice 的共享账户
   - Bob 的个人交易 + 共享账户的交易
   - 显示在 UI 中
```

### 3. Bob 添加交易到共享账户

```
Bob 在共享账户中添加交易:

1. Bob 创建交易
   Transaction {
     id: "tx-456",
     accountId: "acc-123",
     type: "expense",
     amount: 500,
     ...
   }

2. 添加到本地数据
   - _transactions.add(tx)
   - 更新账户余额

3. 保存数据
   - 保存 Bob 的个人数据到 vaults.bob
   - 保存共享账户数据到 shared_accounts.acc-123
   - 使用共享密钥加密

4. Alice 下次登录时
   - 从 shared_accounts.acc-123 读取
   - 看到 Bob 添加的交易
   - 数据实时同步
```

## API 端点

### 服务器端 (server/server.js)

```javascript
// 保存共享账户数据
POST /api/shared-accounts/save
Body: {
  accountId: "acc-123",
  encryptedData: { iv: "...", data: "..." }
}

// 获取共享账户数据
GET /api/shared-accounts/:accountId
Response: {
  encryptedData: { iv: "...", data: "..." }
}

// 删除共享账户数据
DELETE /api/shared-accounts/:accountId
```

### 客户端 (DatabaseService)

```dart
// 保存共享账户数据
await DatabaseService.saveSharedAccountData(accountId, encryptedData);

// 获取共享账户数据
final data = await DatabaseService.getSharedAccountData(accountId);

// 删除共享账户数据
await DatabaseService.deleteSharedAccountData(accountId);
```

### 共享密钥服务 (SharedKeyService)

```dart
// 保存共享账户（自动加密）
await SharedKeyService.saveSharedAccountData(
  accountId: "acc-123",
  accountData: account.toJson(),
  transactions: transactions,
);

// 获取共享账户（自动解密）
final data = await SharedKeyService.getSharedAccountData("acc-123");
// 返回: { account: {...}, transactions: [...] }

// 删除共享账户
await SharedKeyService.deleteSharedAccountData("acc-123");
```

## 测试步骤

### 准备工作

1. 启动服务器
```bash
cd server
npm install
npm start
```

2. 启动 Flutter 应用
```bash
cd moneyflow_flutter
flutter run
```

### 测试场景

#### 场景 1：创建共享账户

```
1. Alice 注册并登录
   - 用户名: alice
   - 密码: 123456

2. Bob 注册并登录
   - 用户名: bob
   - 密码: 123456

3. Alice 添加 Bob 为关联用户
   - 进入"关联用户"页面
   - 输入: bob
   - 点击"添加"
   - ✅ 验证：Bob 出现在列表中

4. Alice 创建共享账户
   - 进入"账户"页面
   - 点击"新建账户"
   - 账户名称: 家庭账户
   - 初始余额: 10000
   - 开启"共享账户"
   - 勾选 bob
   - 点击"创建"
   - ✅ 验证：账户创建成功，显示共享图标
```

#### 场景 2：Bob 查看共享账户

```
1. 退出登录

2. Bob 登录
   - 用户名: bob
   - 密码: 123456

3. 查看账户列表
   - ✅ 验证：能看到"家庭账户"
   - ✅ 验证：显示共享图标
   - ✅ 验证：余额显示 10000

4. 查看仪表盘
   - ✅ 验证：总净资产包含共享账户
   - ✅ 验证：统计正确
```

#### 场景 3：Bob 添加交易

```
1. Bob 在共享账户中添加交易
   - 进入"交易"页面
   - 点击"新建交易"
   - 选择账户: 家庭账户
   - 类型: 支出
   - 金额: 500
   - 分类: 餐饮
   - 点击"创建"
   - ✅ 验证：交易创建成功
   - ✅ 验证：账户余额变为 9500

2. 退出登录

3. Alice 登录
   - ✅ 验证：能看到 Bob 添加的交易
   - ✅ 验证：账户余额为 9500
   - ✅ 验证：交易列表中有 Bob 的交易
```

#### 场景 4：数据同步

```
1. Alice 添加交易
   - 在家庭账户中添加收入 1000
   - 余额变为 10500

2. Bob 登录
   - ✅ 验证：看到 Alice 的交易
   - ✅ 验证：余额为 10500
   - ✅ 验证：数据实时同步
```

## 安全性分析

### 优点
✅ 数据加密存储
✅ 所有有权限的用户都能访问
✅ 实现简单，易于维护
✅ 支持实时数据同步

### 限制
⚠️ 密钥可预测（知道账户ID就能派生密钥）
⚠️ 无法撤销单个用户的访问权限（需要重新加密）
⚠️ 服务器管理员理论上可以访问（如果知道算法）

### 适用场景
- ✅ 家庭记账
- ✅ 团队财务管理
- ✅ 合租账目
- ✅ 小型组织财务

### 不适用场景
- ❌ 高度敏感的财务数据
- ❌ 需要细粒度权限控制
- ❌ 需要审计日志

## 后续优化方向

### 短期优化
1. 添加访问日志
2. 实现冲突检测
3. 添加数据版本控制

### 长期优化
1. 升级到公钥加密方案
2. 实现细粒度权限控制
3. 添加端到端加密
4. 实现 WebSocket 实时同步

## 故障排查

### 问题：Bob 看不到 Alice 的共享账户

**检查：**
1. Alice 是否已将账户共享给 Bob
2. Alice 和 Bob 是否是关联用户
3. 查看浏览器控制台错误
4. 检查服务器日志

### 问题：数据不同步

**检查：**
1. 网络连接是否正常
2. 服务器是否运行
3. 查看 _dbStatus 状态
4. 尝试退出重新登录

### 问题：解密失败

**检查：**
1. 账户ID是否正确
2. 服务器数据是否完整
3. 查看错误日志
4. 尝试重新保存数据

## 总结

基于账户ID派生密钥的方案提供了一个简单实用的共享账户解决方案，适合大多数个人和小型团队使用。虽然安全性不如公钥加密方案，但实现简单，易于维护，能够满足基本的共享需求。
