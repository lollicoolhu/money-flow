# MoneyFlow 快速开始指南

## 项目结构

```
moneyflow/
├── moneyflow_flutter/    # Flutter 主应用
├── server/               # Express.js 后端服务
└── web_old/             # React 旧版本（归档）
```

## 1. 启动后端服务器

### 安装依赖
```bash
cd server
npm install
```

### 配置环境变量（可选）
```bash
cp .env.example .env
# 编辑 .env 文件，修改 MongoDB 连接字符串和端口
```

### 启动服务器
```bash
# 开发模式（自动重启）
npm run dev

# 生产模式
npm start
```

服务器默认运行在 `http://localhost:3000`

### 测试 API
```bash
# 确保服务器正在运行，然后执行测试脚本
./test-api.sh
```

## 2. 运行 Flutter 应用

### 安装依赖
```bash
cd moneyflow_flutter
flutter pub get
```

### 配置服务器地址
编辑 `lib/constants.dart`，确保 API_BASE_URL 指向你的服务器：
```dart
static const String API_BASE_URL = 'http://localhost:3000';
```

### 运行应用

#### 桌面版（macOS）
```bash
flutter run -d macos
```

#### 移动版（iOS 模拟器）
```bash
flutter run -d ios
```

#### 移动版（Android 模拟器/设备）
```bash
flutter run -d android
```

#### Web 版
```bash
flutter run -d chrome
```

### 打包 Android APK
```bash
flutter build apk --release
# APK 位置: build/app/outputs/flutter-apk/app-release.apk
```

## 3. 功能说明

### 当前可用功能
- ✅ 用户注册和登录（加密存储）
- ✅ 账户管理（创建、编辑、删除、余额记录）
- ✅ 交易记录（收入、支出、转账、编辑、删除）
- ✅ 仪表盘（近12个月收支趋势图）
- ✅ 系统账本（月末结算）
- ✅ 响应式UI（手机、平板、桌面）
- ✅ 演示模式和服务器模式切换

### 开发中功能
- 🚧 关联用户管理
- 🚧 共享账户创建和管理
- 🚧 多用户账户统计

## 4. 开发模式

### 演示模式
- 数据存储在本地（SharedPreferences）
- 无需服务器连接
- 适合快速测试和演示

### 服务器模式
- 数据存储在 MongoDB Atlas
- 需要后端服务器运行
- 支持多设备同步

切换方式：在应用右上角点击图标切换模式

## 5. API 端点

### 认证
- `GET /api/auth/user?username=<username>` - 获取用户
- `POST /api/auth/register` - 注册用户
- `POST /api/auth/delete` - 删除用户

### 数据管理
- `GET /api/vault?username=<username>` - 获取数据
- `POST /api/vault/save` - 保存数据

### 关联用户（新）
- `GET /api/users/check/:username` - 检查用户存在
- `POST /api/users/link` - 添加关联
- `GET /api/users/:username/linked` - 获取关联列表
- `DELETE /api/users/link` - 移除关联

## 6. 故障排除

### 服务器无法启动
- 检查 MongoDB 连接字符串是否正确
- 确保端口 3000 未被占用
- 查看错误日志

### Flutter 应用无法连接服务器
- 确保服务器正在运行
- 检查 `constants.dart` 中的 API_BASE_URL
- Android 模拟器使用 `http://10.0.2.2:3000`
- iOS 模拟器使用 `http://localhost:3000`
- 真机使用电脑的局域网 IP

### Android 打包后无法登录
- 确保配置了网络权限（已配置）
- 确保配置了 HTTP 访问（已配置）
- 检查 API_BASE_URL 是否使用真实 IP

## 7. 下一步开发

1. **测试服务器 API**
   - 启动服务器
   - 运行测试脚本
   - 验证关联用户功能

2. **实现客户端服务层**
   - 扩展 DatabaseService
   - 添加关联用户方法

3. **实现 UI 界面**
   - 关联用户管理页面
   - 共享账户创建界面

4. **端到端测试**
   - 测试关联用户流程
   - 测试共享账户功能

## 8. 相关文档

- [项目结构说明](PROJECT_STRUCTURE.md)
- [Flutter App 文档](moneyflow_flutter/README.md)
- [服务器 API 文档](server/README.md)
- [共享账户设计](moneyflow_flutter/SHARED_ACCOUNT_DESIGN.md)
- [实现状态](moneyflow_flutter/SHARED_ACCOUNT_STATUS.md)
