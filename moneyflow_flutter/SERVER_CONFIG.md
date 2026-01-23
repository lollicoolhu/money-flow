# 服务器配置说明

## 默认服务器地址

MoneyFlow 默认使用以下服务器：

```
http://bwhpass.2010100.xyz:2086/api
```

## 配置位置

服务器地址配置在 `lib/services/database_service.dart` 文件中：

```dart
static const String _defaultUrl = 'http://bwhpass.2010100.xyz:2086/api';
```

## 使用方式

### 1. 默认模式（服务器模式）

应用启动时会自动连接到默认服务器。

**优点**：
- 数据云端同步
- 多设备共享
- 数据持久化

**要求**：
- 服务器必须在线
- 网络连接正常
- 服务器 API 正常运行

### 2. 演示模式（Mock 模式）

如果无法连接到服务器，可以切换到演示模式。

**优点**：
- 无需网络连接
- 本地数据存储
- 快速体验功能

**限制**：
- 数据仅存储在本地
- 无法多设备同步
- 卸载应用后数据丢失

## 切换服务器地址

### 方法 1：修改代码（推荐）

编辑 `lib/services/database_service.dart`：

```dart
static const String _defaultUrl = 'http://your-server.com:port/api';
```

### 方法 2：运行时设置（未来功能）

未来版本将支持在应用内设置服务器地址：

```dart
await DatabaseService.setServerUrl('http://your-server.com:port/api');
```

## 服务器 API 要求

服务器必须提供以下 API 端点：

### 1. 用户认证

**查找用户**
```
GET /api/auth/user?username={username}
Response: User 对象或 null
```

**注册用户**
```
POST /api/auth/register
Body: User 对象
Response: { success: true }
```

### 2. 数据保险库

**获取保险库**
```
GET /api/vault?username={username}
Response: Vault 对象或 null
```

**保存保险库**
```
POST /api/vault/save
Body: { username, encryptedAccounts, encryptedTransactions }
Response: { success: true }
```

## 数据格式

### User 对象
```json
{
  "username": "string",
  "passwordHash": "string",
  "sessionKey": "string"
}
```

### Vault 对象
```json
{
  "encryptedAccounts": "string (encrypted JSON)",
  "encryptedTransactions": "string (encrypted JSON)"
}
```

## 安全性

### 数据加密
- 所有数据使用 AES-256-CBC 加密
- 密钥由用户密码派生（PBKDF2）
- 服务器只存储加密数据，无法解密

### 传输安全
- 建议使用 HTTPS 协议
- 当前使用 HTTP（开发环境）
- 生产环境应升级到 HTTPS

## 故障排查

### 连接失败

**错误信息**：
```
无法连接至指定的服务器。请检查地址是否正确，或开启"演示模式"直接体验。
```

**可能原因**：
1. 服务器未启动
2. 网络连接问题
3. 服务器地址错误
4. 防火墙阻止

**解决方案**：
1. 检查服务器是否在线：
   ```bash
   curl http://bwhpass.2010100.xyz:2086/api/health
   ```

2. 检查网络连接：
   ```bash
   ping bwhpass.2010100.xyz
   ```

3. 切换到演示模式：
   - 在登录页面选择"演示模式"
   - 或修改代码设置 `_useMock = true`

### API 错误

**错误信息**：
```
远程响应异常 (404/500)
```

**可能原因**：
1. API 端点不存在
2. 服务器内部错误
3. 数据格式错误

**解决方案**：
1. 检查服务器日志
2. 验证 API 端点
3. 测试 API 响应

## 开发环境配置

### 本地开发

如果在本地开发，可以使用 localhost：

```dart
static const String _defaultUrl = 'http://localhost:3000/api';
```

### 局域网测试

如果在局域网内测试，使用局域网 IP：

```dart
static const String _defaultUrl = 'http://192.168.1.100:3000/api';
```

### 生产环境

生产环境使用域名和 HTTPS：

```dart
static const String _defaultUrl = 'https://api.moneyflow.com';
```

## 服务器部署

### 后端服务器

MoneyFlow 后端服务器需要：
- Node.js 环境
- MongoDB 数据库
- Express 框架

### 启动服务器

```bash
# 安装依赖
npm install

# 启动服务器
npm start

# 或使用 PM2
pm2 start server.js
```

### 环境变量

```bash
PORT=2086
MONGODB_URI=mongodb://localhost:27017/moneyflow
NODE_ENV=production
```

## 测试服务器连接

### 使用 curl

```bash
# 测试健康检查
curl http://bwhpass.2010100.xyz:2086/api/health

# 测试用户查询
curl "http://bwhpass.2010100.xyz:2086/api/auth/user?username=test"

# 测试用户注册
curl -X POST http://bwhpass.2010100.xyz:2086/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"username":"test","passwordHash":"hash","sessionKey":"key"}'
```

### 使用 Postman

1. 导入 API 集合
2. 设置环境变量：`BASE_URL = http://bwhpass.2010100.xyz:2086/api`
3. 测试各个端点

## 常见问题

### Q: 如何切换到演示模式？
A: 在登录页面选择"演示模式"选项，或在代码中设置 `_useMock = true`。

### Q: 演示模式的数据存储在哪里？
A: 数据存储在 SharedPreferences 中，位于应用的本地存储。

### Q: 如何备份演示模式的数据？
A: 演示模式数据无法直接备份，建议使用服务器模式进行数据同步。

### Q: 服务器地址可以包含路径吗？
A: 可以，例如 `http://example.com/moneyflow/api`。

### Q: 支持 HTTPS 吗？
A: 支持，只需将地址改为 `https://` 开头即可。

### Q: 如何查看当前使用的服务器地址？
A: 可以在应用设置中查看（未来功能），或查看代码中的 `_defaultUrl` 常量。

## 相关文件

- `lib/services/database_service.dart` - 数据库服务实现
- `lib/providers/app_provider.dart` - 应用状态管理
- `lib/screens/auth_screen.dart` - 登录页面

## 更新日志

### v2.1 (2026-01-22)
- 更新默认服务器地址为 `http://bwhpass.2010100.xyz:2086/api`
- 从 `http://localhost:3000/api` 迁移

### v1.0 (2026-01-22)
- 初始版本
- 支持服务器模式和演示模式
- 默认使用 localhost

## 总结

MoneyFlow 现在默认连接到 `http://bwhpass.2010100.xyz:2086/api` 服务器。如果无法连接，可以切换到演示模式进行本地体验。未来版本将支持在应用内自定义服务器地址。
