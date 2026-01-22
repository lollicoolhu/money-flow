# MoneyFlow Flutter

一个支持多平台（Windows、macOS、iOS、Web、Android）的财务管理应用，直接连接 MongoDB 数据库。

## 功能特性

- ✅ 用户认证（注册/登录）
- ✅ 端到端加密数据存储
- ✅ 账户管理（创建、编辑、删除）
- ✅ 交易记录（收入、支出、转账）
- ✅ 财务数据可视化仪表盘
- ✅ AI 财务建议（基于 Google Gemini）
- ✅ 系统调账记录追溯
- ✅ 多平台支持（Windows、macOS、iOS、Web、Android）

## 技术栈

- **Flutter**: 跨平台 UI 框架
- **MongoDB**: 直接连接数据库（使用 mongo_dart）
- **Provider**: 状态管理
- **Crypto**: 端到端加密
- **FL Chart**: 数据可视化
- **Google Generative AI**: AI 财务建议

## 前置要求

1. Flutter SDK (>= 3.0.0)
2. MongoDB 数据库实例
3. （可选）Google Gemini API Key

## 安装步骤

### 1. 克隆项目并安装依赖

```bash
cd moneyflow_flutter
flutter pub get
```

### 2. 配置 MongoDB

确保你有一个运行中的 MongoDB 实例。可以使用：

- 本地 MongoDB: `mongodb://localhost:27017/moneyflow`
- MongoDB Atlas: `mongodb+srv://username:password@cluster.mongodb.net/moneyflow`
- Docker: `docker run -d -p 27017:27017 mongo`

### 3. 运行应用

#### Web
```bash
flutter run -d chrome
```

#### Windows
```bash
flutter run -d windows
```

#### macOS
```bash
flutter run -d macos
```

#### iOS (需要 Mac 和 Xcode)
```bash
flutter run -d ios
```

#### Android
```bash
flutter run -d android
```

## 数据库结构

### Users Collection
```json
{
  "username": "string",
  "salt": "string"
}
```

### Vaults Collection
```json
{
  "username": "string",
  "iv": "string",
  "data": "string (encrypted)"
}
```

加密后的数据包含：
```json
{
  "accounts": [
    {
      "id": "string",
      "name": "string",
      "type": "string",
      "balance": "number",
      "color": "string"
    }
  ],
  "transactions": [
    {
      "id": "string",
      "accountId": "string",
      "toAccountId": "string?",
      "type": "INCOME|EXPENSE|TRANSFER",
      "amount": "number",
      "category": "string",
      "date": "string",
      "note": "string"
    }
  ]
}
```

## 使用说明

### 首次使用

1. 启动应用后，在登录界面点击"高级连接设置"
2. 输入你的 MongoDB 连接字符串
3. （可选）输入 Gemini API Key 以启用 AI 建议
4. 点击"创建新账户"注册
5. 输入用户名和密码（密码用于加密，请牢记）

### 创建账户

1. 进入"账户"标签页
2. 点击右下角的 + 按钮
3. 填写账户信息（名称、类型、初始余额、颜色）
4. 点击"创建"

### 记录交易

1. 进入"交易"标签页
2. 点击右下角的 + 按钮
3. 选择交易类型（支出/收入/转账）
4. 填写交易详情
5. 点击"保存"

### 查看统计

- 在"仪表盘"标签页查看总资产、账户分布等统计信息
- 在"系统账本"标签页查看调账记录

## 安全性

- 所有用户数据在客户端使用 AES-256 加密
- 密码通过 PBKDF2 派生密钥
- 数据库中只存储加密后的数据
- 即使数据库被攻破，没有用户密码也无法解密数据

## 平台特定配置

### Web
Web 平台可能需要配置 CORS。如果使用 MongoDB Atlas，确保添加你的域名到白名单。

### iOS/macOS
需要在 `Info.plist` 中添加网络权限。

### Android
需要在 `AndroidManifest.xml` 中添加网络权限：
```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

## 故障排除

### MongoDB 连接失败
- 检查 MongoDB 服务是否运行
- 检查连接字符串是否正确
- 检查网络防火墙设置

### 加密/解密错误
- 确保使用正确的密码
- 如果忘记密码，数据将无法恢复

## 开发计划

- [ ] 数据导出/导入功能
- [ ] 预算管理
- [ ] 账单提醒
- [ ] 多币种支持
- [ ] 深色模式

## 许可证

MIT License

## 贡献

欢迎提交 Issue 和 Pull Request！
