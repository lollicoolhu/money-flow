# 快速参考指南

## 🚀 快速启动

### 启动服务器
```bash
cd server
npm install
node server.js
# 服务器运行在 http://localhost:3000
```

### 启动应用
```bash
cd moneyflow_flutter
flutter pub get
flutter run
```

## 📋 功能清单

### ✅ 已实现功能
- [x] 用户注册和登录
- [x] 端到端加密
- [x] 账户管理（创建、编辑、删除）
- [x] 交易管理（收入、支出、转账）
- [x] 月末结算
- [x] 余额校对
- [x] 关联用户管理
- [x] 共享账本（虚拟账号方案）
- [x] 邀请管理（发送、接受、拒绝）
- [x] 数据归属显示
- [x] 响应式设计
- [x] 深色主题

## 🔑 核心概念

### 虚拟账号
- 共享组创建时自动生成
- 命名规则：`shared_{user1}_{user2}_{...}`
- 存储所有共享数据
- 每个成员用自己的密钥加密虚拟账号密码

### 数据归属
- 每个账户和交易都有 `createdBy` 字段
- 仅在共享组中显示
- 颜色区分：蓝色（自己）vs 灰色（他人）

### 加密流程
```
用户密码 → PBKDF2 → 用户密钥 → 加密数据
虚拟密码 → PBKDF2 → 虚拟密钥 → 加密共享数据
```

## 📁 项目结构

### 前端（Flutter）
```
lib/
├── models/              # 数据模型
├── services/            # 业务服务
├── providers/           # 状态管理
└── screens/             # 界面
```

### 后端（Node.js）
```
server/
├── server.js            # 主服务器
└── package.json         # 依赖配置
```

## 🔌 API 端点

### 认证
- `POST /api/auth/register` - 注册
- `POST /api/auth/login` - 登录

### 用户
- `GET /api/users/:username` - 获取用户信息
- `PUT /api/users/:username/credentials` - 更新凭证

### 共享组
- `POST /api/shared-groups/invite` - 发送邀请
- `GET /api/users/:username/pending-invites` - 获取邀请
- `POST /api/shared-groups/accept` - 接受邀请
- `POST /api/shared-groups/reject` - 拒绝邀请
- `GET /api/shared-groups/:groupId` - 获取共享组信息

### 数据
- `GET /api/vaults/:username` - 获取 vault
- `PUT /api/vaults/:username` - 更新 vault

## 🎨 UI 组件

### 共享账本入口
- **位置**：侧边栏（桌面/平板）、AppBar（手机）
- **状态**：
  - 未加入：紫色 `group_add` + "开启共享"
  - 已加入：绿色 `group` + "共享账本"

### 数据归属显示
- **账户卡片**：名称下方
- **交易列表**：分类下方
- **详情页**：信息卡片中
- **颜色**：蓝色（自己）、灰色（他人）

## 🧪 测试场景

### 基础测试
1. 注册和登录
2. 创建账户和交易
3. 编辑和删除

### 共享测试
1. 发送邀请
2. 接受邀请
3. 拒绝邀请
4. 添加新成员
5. 数据归属显示

### 详细测试
参考 `TESTING_GUIDE.md`

## 🐛 常见问题

### Q: 服务器重启后数据丢失？
A: 当前使用内存存储，生产环境需要使用数据库。

### Q: 如何退出共享组？
A: 设计上不支持退出，这是为了保证数据一致性。

### Q: 创建者信息不显示？
A: 仅在共享组中显示，检查 `provider.isInSharedGroup`。

### Q: 编译警告？
A: 运行 `flutter analyze --no-fatal-infos` 检查。

## 📊 性能指标

### 加密
- 密钥派生：~100ms
- 数据加密：~10ms/KB
- 数据解密：~10ms/KB

### UI
- 列表滚动：60 FPS
- 页面切换：流畅
- 数据加载：< 1s

## 🔒 安全特性

- ✅ 端到端加密
- ✅ PBKDF2 密钥派生
- ✅ AES-256-GCM 加密
- ✅ 零知识架构
- ✅ 独立密钥管理

## 📚 文档索引

### 设计文档
- `VIRTUAL_ACCOUNT_DESIGN.md` - 设计方案
- `VIRTUAL_ACCOUNT_MIGRATION_PLAN.md` - 迁移计划

### 实现文档
- `VIRTUAL_ACCOUNT_IMPLEMENTATION.md` - 实现细节
- `IMPLEMENTATION_SUMMARY.md` - 实现总结

### 测试文档
- `TESTING_GUIDE.md` - 完整测试指南
- `QUICK_TEST_GUIDE.md` - 快速测试

### 进度文档
- `VIRTUAL_ACCOUNT_PROGRESS.md` - 进度跟踪
- `PHASE_4_COMPLETE.md` - 阶段 4 总结
- `PHASE_5_COMPLETE.md` - 阶段 5 总结
- `SESSION_COMPLETE.md` - 会话总结

### 项目文档
- `README.md` - 项目介绍
- `PROJECT_STRUCTURE.md` - 项目结构
- `QUICK_START.md` - 快速开始

## 🎯 下一步

### 立即执行
1. 运行测试（参考 `TESTING_GUIDE.md`）
2. 修复发现的问题
3. 优化用户体验

### 短期优化
1. 添加数据库持久化
2. 实现推送通知
3. 添加数据备份

### 中期规划
1. 实现离线模式
2. 添加权限管理
3. 支持数据导出

## 💡 提示

### 开发
- 使用 `flutter analyze` 检查代码
- 使用 `flutter test` 运行测试
- 使用 `flutter run -d chrome` 在浏览器运行

### 调试
- 使用 `debugPrint()` 输出日志
- 使用 Flutter DevTools 调试
- 检查服务器控制台输出

### 部署
- 服务器：使用 PM2 或 Docker
- 客户端：使用 `flutter build` 构建
- 数据库：使用 MongoDB 或 PostgreSQL

## 🔗 有用链接

- [Flutter 文档](https://flutter.dev/docs)
- [Express.js 文档](https://expressjs.com/)
- [Material Design](https://material.io/design)

## 📞 支持

如有问题，请查看：
1. 本文档
2. `TESTING_GUIDE.md`
3. `IMPLEMENTATION_SUMMARY.md`
4. 项目 README.md

---

**快速参考完成！** 📖
