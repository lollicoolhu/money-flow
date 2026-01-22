# MoneyFlow Flutter 快速开始指南

## 5 分钟快速体验

### 前置条件
- ✅ 已安装 Flutter SDK
- ✅ 已安装 MongoDB（或使用 Docker）

### 步骤 1: 启动 MongoDB

**选项 A: 使用 Docker（推荐）**
```bash
docker run -d -p 27017:27017 --name mongodb mongo:latest
```

**选项 B: 本地 MongoDB**
```bash
# macOS
brew services start mongodb-community

# Linux
sudo systemctl start mongodb
```

### 步骤 2: 获取项目依赖
```bash
cd moneyflow_flutter
flutter pub get
```

### 步骤 3: 运行应用

**Web 版本（最快）**
```bash
flutter run -d chrome
```

**桌面版本**
```bash
# macOS
flutter run -d macos

# Windows
flutter run -d windows
```

### 步骤 4: 首次使用

1. 应用启动后，点击"高级连接设置"
2. 确认 MongoDB 连接地址：`mongodb://localhost:27017/moneyflow`
3. 点击"创建新账户"
4. 输入用户名（如：demo）和密码（如：123456）
5. 点击"创建新账户"按钮

🎉 完成！现在你可以开始使用了。

## 常用操作

### 创建第一个账户
1. 点击底部导航栏的"账户"
2. 点击右下角的 + 按钮
3. 填写账户信息：
   - 名称：工资卡
   - 类型：银行卡
   - 初始余额：10000
   - 选择一个颜色
4. 点击"创建"

### 记录第一笔交易
1. 点击底部导航栏的"交易"
2. 点击右下角的 + 按钮
3. 选择交易类型（支出/收入/转账）
4. 填写交易信息：
   - 账户：工资卡
   - 金额：100
   - 分类：餐饮
   - 日期：今天
   - 备注：午餐
5. 点击"保存"

### 查看统计
1. 点击底部导航栏的"仪表盘"
2. 查看总资产、账户分布等信息

## 使用 MongoDB Atlas（云端数据库）

如果你想使用云端数据库而不是本地 MongoDB：

### 步骤 1: 创建 MongoDB Atlas 账户
1. 访问 https://www.mongodb.com/cloud/atlas
2. 注册免费账户
3. 创建一个免费集群（M0）

### 步骤 2: 配置网络访问
1. 在 Atlas 控制台，进入 "Network Access"
2. 点击 "Add IP Address"
3. 选择 "Allow Access from Anywhere" (0.0.0.0/0)
4. 点击 "Confirm"

### 步骤 3: 创建数据库用户
1. 进入 "Database Access"
2. 点击 "Add New Database User"
3. 创建用户名和密码
4. 权限选择 "Read and write to any database"
5. 点击 "Add User"

### 步骤 4: 获取连接字符串
1. 进入 "Clusters"
2. 点击 "Connect"
3. 选择 "Connect your application"
4. 复制连接字符串，类似：
   ```
   mongodb+srv://username:password@cluster0.xxxxx.mongodb.net/moneyflow
   ```

### 步骤 5: 在应用中使用
1. 启动应用
2. 点击"高级连接设置"
3. 粘贴你的连接字符串
4. 点击"创建新账户"或"开启安全同步"

## 启用 AI 财务建议

### 步骤 1: 获取 Gemini API Key
1. 访问 https://makersuite.google.com/app/apikey
2. 登录 Google 账户
3. 点击 "Create API Key"
4. 复制生成的 API Key

### 步骤 2: 在应用中配置
1. 启动应用
2. 点击"高级连接设置"
3. 在 "Gemini API Key" 输入框中粘贴你的 API Key
4. 登录后，应用会自动生成财务建议

## 测试数据

想要快速测试？使用以下测试数据：

### 测试账户
```
账户 1:
- 名称: 工资卡
- 类型: 银行卡
- 余额: 10000
- 颜色: 蓝色

账户 2:
- 名称: 支付宝
- 类型: 支付宝
- 余额: 5000
- 颜色: 绿色
```

### 测试交易
```
交易 1:
- 类型: 支出
- 账户: 工资卡
- 金额: 500
- 分类: 餐饮
- 日期: 今天

交易 2:
- 类型: 收入
- 账户: 工资卡
- 金额: 8000
- 分类: 工资
- 日期: 今天

交易 3:
- 类型: 转账
- 从: 工资卡
- 到: 支付宝
- 金额: 2000
- 日期: 今天
```

## 常见问题

### Q: 无法连接到 MongoDB
**A**: 检查以下几点：
1. MongoDB 服务是否运行？
   ```bash
   # 检查 Docker 容器
   docker ps
   
   # 或检查本地服务
   brew services list  # macOS
   systemctl status mongodb  # Linux
   ```
2. 连接字符串是否正确？
3. 防火墙是否阻止了连接？

### Q: 忘记密码怎么办？
**A**: 由于使用端到端加密，忘记密码将无法恢复数据。建议：
1. 定期导出数据备份（功能开发中）
2. 使用密码管理器保存密码

### Q: 如何在多个设备间同步？
**A**: 
1. 使用 MongoDB Atlas 云端数据库
2. 在所有设备上使用相同的用户名和密码登录
3. 数据会自动同步

### Q: Web 版本和 Flutter 版本的数据能互通吗？
**A**: 可以！两个版本：
- 使用相同的数据库结构
- 使用相同的加密算法
- 可以共享同一个 MongoDB 数据库

### Q: 如何切换到其他平台？
**A**: 
```bash
# 查看可用设备
flutter devices

# 运行到指定设备
flutter run -d <device-id>
```

## 下一步

- 📖 阅读 [README.md](README.md) 了解完整功能
- 🚀 阅读 [DEPLOYMENT.md](DEPLOYMENT.md) 学习如何部署
- 🏗️ 阅读 [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md) 了解项目结构
- 🔄 阅读 [COMPARISON.md](COMPARISON.md) 对比 Web 和 Flutter 版本

## 获取帮助

- 📝 提交 Issue
- 💬 查看文档
- 🌟 Star 项目支持我们

## 快速命令参考

```bash
# 安装依赖
flutter pub get

# 运行应用
flutter run -d chrome          # Web
flutter run -d macos           # macOS
flutter run -d windows         # Windows

# 构建发布版本
flutter build web              # Web
flutter build macos            # macOS
flutter build windows          # Windows
flutter build apk              # Android APK
flutter build appbundle        # Android App Bundle
flutter build ios              # iOS

# 清理缓存
flutter clean

# 检查代码
flutter analyze

# 运行测试
flutter test

# 查看可用设备
flutter devices

# 更新依赖
flutter pub upgrade
```

## 开发模式

启用热重载进行开发：
```bash
flutter run -d chrome
# 修改代码后按 'r' 热重载
# 按 'R' 热重启
# 按 'q' 退出
```

## 性能分析

```bash
# 启用性能分析
flutter run --profile

# 在 Chrome DevTools 中查看性能
flutter run -d chrome --profile
```

祝你使用愉快！🎉
