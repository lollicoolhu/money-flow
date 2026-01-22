# MoneyFlow Flutter 项目结构

## 目录结构

```
moneyflow_flutter/
├── lib/
│   ├── main.dart                    # 应用入口
│   ├── constants.dart               # 常量定义
│   │
│   ├── models/                      # 数据模型
│   │   ├── account.dart            # 账户模型
│   │   ├── transaction.dart        # 交易模型
│   │   ├── transaction_type.dart   # 交易类型枚举
│   │   └── user.dart               # 用户模型
│   │
│   ├── providers/                   # 状态管理
│   │   └── app_provider.dart       # 应用全局状态
│   │
│   ├── screens/                     # 页面
│   │   ├── auth_screen.dart        # 登录/注册页面
│   │   ├── home_screen.dart        # 主页面（导航）
│   │   ├── dashboard_screen.dart   # 仪表盘
│   │   ├── accounts_screen.dart    # 账户管理
│   │   ├── transactions_screen.dart # 交易记录
│   │   └── system_ledger_screen.dart # 系统账本
│   │
│   └── services/                    # 服务层
│       ├── database_service.dart   # MongoDB 数据库服务
│       ├── encryption_service.dart # 加密服务
│       └── gemini_service.dart     # AI 服务
│
├── android/                         # Android 平台配置
├── ios/                            # iOS 平台配置
├── macos/                          # macOS 平台配置
├── windows/                        # Windows 平台配置
├── web/                            # Web 平台配置
│
├── pubspec.yaml                    # 依赖配置
├── README.md                       # 项目说明
├── DEPLOYMENT.md                   # 部署指南
└── PROJECT_STRUCTURE.md            # 本文件
```

## 核心模块说明

### 1. Models (数据模型)

#### Account (账户)
```dart
class Account {
  final String id;              // 唯一标识
  final String name;            // 账户名称
  final String type;            // 账户类型（现金、银行卡等）
  double balance;               // 当前余额
  double? recordedBalance;      // 记录的实际余额（用于对账）
  final String color;           // 显示颜色
}
```

#### Transaction (交易)
```dart
class Transaction {
  final String id;              // 唯一标识
  final String accountId;       // 关联账户
  final String? toAccountId;    // 转账目标账户
  final TransactionType type;   // 交易类型
  final double amount;          // 金额
  final String category;        // 分类
  final DateTime date;          // 日期
  final String note;            // 备注
}
```

#### User (用户)
```dart
class User {
  final String username;        // 用户名
  final String salt;            // 加密盐值
}
```

### 2. Services (服务层)

#### DatabaseService (数据库服务)
负责与 MongoDB 的所有交互：
- `connect()` - 连接数据库
- `findUser()` - 查找用户
- `registerUser()` - 注册用户
- `getVault()` - 获取加密数据
- `saveVault()` - 保存加密数据

#### EncryptionService (加密服务)
提供端到端加密功能：
- `generateSalt()` - 生成随机盐值
- `deriveKey()` - 从密码派生密钥（PBKDF2）
- `encrypt()` - 加密数据（AES-256-CBC）
- `decrypt()` - 解密数据

#### GeminiService (AI 服务)
集成 Google Gemini AI：
- `getFinancialInsights()` - 获取财务建议

### 3. Providers (状态管理)

#### AppProvider
使用 Provider 模式管理全局状态：

**状态**:
- `currentUser` - 当前登录用户
- `accounts` - 账户列表
- `transactions` - 交易列表
- `isDataLoaded` - 数据加载状态
- `aiInsight` - AI 建议
- `dbStatus` - 数据库连接状态

**方法**:
- `login()` - 用户登录
- `logout()` - 用户登出
- `addAccount()` - 添加账户
- `updateAccount()` - 更新账户
- `deleteAccount()` - 删除账户
- `addTransaction()` - 添加交易
- `deleteTransaction()` - 删除交易
- `recordBalance()` - 记录实际余额
- `settleAll()` - 执行对账结算
- `saveData()` - 保存数据到数据库

### 4. Screens (页面)

#### AuthScreen (认证页面)
- 用户登录/注册
- MongoDB 连接配置
- Gemini API Key 配置

#### HomeScreen (主页面)
- 底部导航栏
- AI 建议显示
- 数据库状态指示器

#### DashboardScreen (仪表盘)
- 总资产统计
- 账户数量
- 交易记录数
- 账户余额分布图（饼图）

#### AccountsScreen (账户管理)
- 账户列表展示
- 创建新账户
- 编辑账户信息
- 删除账户

#### TransactionsScreen (交易记录)
- 交易列表展示
- 添加新交易（支出/收入/转账）
- 删除交易
- 自动更新账户余额

#### SystemLedgerScreen (系统账本)
- 显示调账记录
- 坏账统计
- 同步收益统计

## 数据流

```
用户操作
  ↓
Screen (UI)
  ↓
Provider (状态管理)
  ↓
Service (业务逻辑)
  ↓
MongoDB (数据持久化)
```

## 加密流程

### 注册流程
```
1. 用户输入用户名和密码
2. 生成随机 salt
3. 使用 PBKDF2 从密码和 salt 派生密钥
4. 将用户名和 salt 存入数据库
5. 密钥保存在内存中（不存储）
```

### 登录流程
```
1. 用户输入用户名和密码
2. 从数据库获取用户的 salt
3. 使用相同算法派生密钥
4. 使用密钥解密用户数据
5. 如果解密成功，登录成功
```

### 数据保存流程
```
1. 收集 accounts 和 transactions 数据
2. 转换为 JSON
3. 使用 AES-256-CBC 加密
4. 生成随机 IV
5. 将 IV 和加密数据存入数据库
```

## 状态管理

使用 Provider 模式：

```dart
// 在 main.dart 中提供
ChangeNotifierProvider(
  create: (_) => AppProvider(),
  child: MaterialApp(...),
)

// 在页面中使用
final provider = context.watch<AppProvider>();
final accounts = provider.accounts;

// 修改状态
context.read<AppProvider>().addAccount(account);
```

## 依赖关系

```
main.dart
  └── AppProvider
      ├── DatabaseService
      │   └── mongo_dart
      ├── EncryptionService
      │   ├── crypto
      │   └── encrypt
      └── GeminiService
          └── google_generative_ai
```

## 扩展指南

### 添加新功能

1. **添加新的数据模型**
   - 在 `lib/models/` 创建新文件
   - 实现 `toJson()` 和 `fromJson()` 方法

2. **添加新的页面**
   - 在 `lib/screens/` 创建新文件
   - 在 `HomeScreen` 添加导航

3. **添加新的服务**
   - 在 `lib/services/` 创建新文件
   - 在 `AppProvider` 中调用

4. **修改数据结构**
   - 更新模型类
   - 更新加密/解密逻辑
   - 考虑数据迁移

### 性能优化建议

1. **使用 const 构造函数**
   ```dart
   const Text('Hello')  // 而不是 Text('Hello')
   ```

2. **避免不必要的重建**
   ```dart
   context.watch<AppProvider>()  // 监听所有变化
   context.select((AppProvider p) => p.accounts)  // 只监听 accounts
   ```

3. **使用 ListView.builder**
   ```dart
   ListView.builder(
     itemCount: items.length,
     itemBuilder: (context, index) => ItemWidget(items[index]),
   )
   ```

4. **图片优化**
   - 使用适当的图片格式
   - 实现图片缓存

### 测试建议

1. **单元测试**
   ```dart
   test('Account balance calculation', () {
     final account = Account(...);
     expect(account.balance, equals(100.0));
   });
   ```

2. **Widget 测试**
   ```dart
   testWidgets('Login button test', (WidgetTester tester) async {
     await tester.pumpWidget(MyApp());
     expect(find.text('登录'), findsOneWidget);
   });
   ```

3. **集成测试**
   - 测试完整的用户流程
   - 测试数据库交互

## 常见问题

### Q: 如何添加新的账户类型？
A: 在 `constants.dart` 的 `accountTypes` 列表中添加。

### Q: 如何修改加密算法？
A: 修改 `encryption_service.dart`，注意保持向后兼容。

### Q: 如何添加新的交易分类？
A: 在 `constants.dart` 的 `categories` 中添加。

### Q: 如何更换数据库？
A: 实现新的 `DatabaseService`，保持接口一致。

## 贡献指南

1. Fork 项目
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启 Pull Request

## 代码规范

- 使用 `flutter analyze` 检查代码
- 遵循 Dart 官方风格指南
- 为公共 API 添加文档注释
- 保持函数简短和单一职责
