# MoneyFlow 项目结构说明

## 项目重构完成 ✅

### 新的项目结构

```
moneyflow/
├── moneyflow_flutter/          # Flutter 主应用（iOS/Android/macOS/Windows/Web）
│   ├── lib/                    # Dart 源代码
│   │   ├── models/            # 数据模型（User, Account, Transaction）
│   │   ├── providers/         # 状态管理（AppProvider）
│   │   ├── screens/           # 页面（Dashboard, Accounts, Transactions等）
│   │   ├── services/          # 服务层（DatabaseService, EncryptionService）
│   │   └── utils/             # 工具类（Responsive）
│   ├── android/               # Android 平台配置
│   ├── ios/                   # iOS 平台配置
│   ├── macos/                 # macOS 平台配置
│   ├── windows/               # Windows 平台配置
│   └── web/                   # Web 平台配置
│
├── server/                     # Express.js 后端服务（新建）
│   ├── server.js              # 主服务器文件
│   ├── package.json           # Node.js 依赖
│   ├── .env.example           # 环境变量示例
│   └── README.md              # 服务器文档
│
└── web_old/                    # React Web 旧版本（归档）
    ├── components/            # React 组件
    ├── services/              # 服务层
    └── package.json           # 旧版依赖
```

## 后端服务器功能

### 已实现的 API

#### 1. 认证相关
- `GET /api/auth/user?username=<username>` - 获取用户信息
- `POST /api/auth/register` - 注册新用户
- `POST /api/auth/delete` - 删除用户账户

#### 2. 数据管理
- `GET /api/vault?username=<username>` - 获取用户数据
- `POST /api/vault/save` - 保存用户数据

#### 3. 关联用户管理（新增）
- `GET /api/users/check/:username` - 检查用户是否存在
- `POST /api/users/link` - 添加关联用户（双向）
- `GET /api/users/:username/linked` - 获取关联用户列表
- `DELETE /api/users/link` - 移除关联用户（双向）

### 关联用户 API 特性

1. **用户验证**：添加关联前验证两个用户都存在
2. **防止自关联**：不允许用户关联自己
3. **重复检查**：防止重复添加关联
4. **双向关联**：A关联B时，B也自动关联A
5. **双向移除**：移除关联时同时更新两个用户
6. **错误处理**：完整的错误处理和状态码

## 下一步开发计划

### 阶段1：服务器部署和测试 🚧
1. 安装服务器依赖：`cd server && npm install`
2. 配置环境变量（如需要）
3. 启动服务器：`npm run dev`
4. 测试关联用户 API

### 阶段2：Flutter 客户端集成 📱
1. **扩展 DatabaseService**
   - 添加 `checkUserExists(username)` 方法
   - 添加 `linkUser(username, linkedUsername)` 方法
   - 添加 `getLinkedUsers(username)` 方法
   - 添加 `unlinkUser(username, linkedUsername)` 方法

2. **扩展 AppProvider**
   - 添加关联用户状态管理
   - 更新账户统计逻辑（包含关联用户账户）
   - 添加共享账户权限检查

3. **实现 UI 界面**
   - 关联用户管理页面
   - 共享账户创建/编辑界面
   - 账户列表显示共享标识
   - 仪表盘支持切换查看范围

### 阶段3：测试和优化 🧪
1. 端到端测试
2. 数据同步测试
3. 权限控制测试
4. 性能优化

## 技术栈

### Flutter App
- Flutter 3.x
- Provider（状态管理）
- Shared Preferences（本地存储）
- HTTP（网络请求）
- PBKDF2（加密）

### Backend Server
- Node.js + Express
- MongoDB Atlas
- CORS

### 旧版 Web（归档）
- React 19
- Vite
- TypeScript
- Recharts

## 数据模型准备情况

### User 模型 ✅
```dart
class User {
  final String username;
  final String pwd;
  final List<String> linkedUsers;  // 新增：关联用户列表
}
```

### Account 模型 ✅
```dart
class Account {
  final String id;
  final String name;
  final double balance;
  final bool isShared;              // 新增：是否共享账户
  final List<String> sharedWith;    // 新增：共享给哪些用户
  final String? owner;              // 新增：账户所有者
}
```

## 开发状态

- ✅ 项目结构重构完成
- ✅ 后端服务器代码完成
- ✅ 关联用户 API 实现
- ✅ 数据模型扩展完成
- ✅ Git 提交完成
- 🚧 服务器部署和测试（待进行）
- 🚧 客户端服务层实现（待进行）
- 🚧 UI 界面实现（待进行）

## 相关文档

- [项目总览](README.md)
- [Flutter App 文档](moneyflow_flutter/README.md)
- [服务器 API 文档](server/README.md)
- [共享账户设计](moneyflow_flutter/SHARED_ACCOUNT_DESIGN.md)
- [实现状态](moneyflow_flutter/SHARED_ACCOUNT_STATUS.md)
- [Android 打包指南](moneyflow_flutter/ANDROID_BUILD.md)
