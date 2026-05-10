# 共享账本功能测试指南

## 🎉 问题已解决！

**根本原因**：用户h1和h2之前已经在各自的共享组中，服务器拒绝向已在共享组的用户发送邀请。

**解决方案**：已重置用户状态，现在可以正常测试共享功能。

## ✅ 验证结果

```bash
# 邀请发送成功
curl -X POST "http://localhost:3000/api/shared-groups/invite" \
  -H "Content-Type: application/json" \
  -d '{"inviter":"h1","invitee":"h2"}'
# 响应：{"success":true,"message":"Invitation sent"}

# 邀请接收成功
curl "http://localhost:3000/api/users/h2/pending-invites"
# 响应：{"invites":[{"inviter":"h1","timestamp":"2026-01-27T06:47:49.100Z","existingGroupId":null}]}
```

## 📋 完整测试步骤

### 1. 准备工作

确保服务器正在运行：
```bash
cd server
node server.js
# 应该看到：Backend API running on HTTP port 3000
```

### 2. 测试场景：h1邀请h2

#### 步骤1：h1发送邀请
1. 在Flutter应用中登录用户 `h1`
2. 进入"共享账本"页面
3. 点击"开启共享账本"
4. 输入用户名：`h2`
5. 发送邀请

**预期结果**：显示"已发送邀请给 h2，等待对方同意"

#### 步骤2：h2接收邀请
1. 在另一个浏览器窗口或设备上登录用户 `h2`
2. 进入"共享账本"页面
3. 应该看到来自h1的邀请

**预期结果**：显示"h1 邀请你加入共享账本"

#### 步骤3：h2接受邀请
1. 点击"接受"按钮
2. 确认对话框中点击"同意并加入"

**预期结果**：
- 显示"已加入共享账本！"
- 页面显示共享组信息
- 显示2个成员：h1和h2

### 3. 测试数据同步

#### 步骤1：h1创建账户
1. h1进入"账户"页面
2. 添加新账户，如"h1的银行卡"
3. 刷新页面验证数据保存

#### 步骤2：h2查看共享数据
1. h2刷新页面或重新登录
2. 进入"账户"页面
3. 应该能看到h1创建的账户

#### 步骤3：h2创建账户
1. h2添加新账户，如"h2的现金"
2. 刷新页面验证数据保存

#### 步骤4：h1查看更新数据
1. h1刷新页面
2. 应该能看到两个账户：h1的和h2的
3. 账户应该显示创建者信息

### 4. 测试交易同步

#### 步骤1：h1创建交易
1. h1进入"交易"页面
2. 添加一笔收入或支出
3. 刷新验证

#### 步骤2：h2查看交易
1. h2刷新页面
2. 进入"交易"页面
3. 应该能看到h1的交易
4. 交易应该显示创建者信息

## 🔍 调试检查点

### 控制台日志检查

在浏览器开发者工具的控制台中，应该看到以下关键日志：

#### h2接受邀请时：
```
=== LOGIN: SHARED GROUP MODE ===
User is in shared group: shared_h1_h2
Virtual password decrypted successfully
Shared group info loaded: 2 members
Loaded X accounts and X transactions from shared group
=== LOGIN: SHARED GROUP SETUP COMPLETE ===
```

#### 添加账户时：
```
Adding account: 测试账户
Current user in shared group: true
Shared group ID: shared_h1_h2
Virtual password exists: true
Shared group exists: true
=== SHARED GROUP MODE ===
Saving data to shared group: shared_h1_h2
Data saved successfully to shared group
```

### API检查

可以通过以下API检查状态：

```bash
# 检查用户状态
curl "http://localhost:3000/api/auth/user?username=h1"
curl "http://localhost:3000/api/auth/user?username=h2"

# 检查共享组信息
curl "http://localhost:3000/api/shared-groups/shared_h1_h2"

# 检查虚拟账号数据
curl "http://localhost:3000/api/vault?username=shared_h1_h2"
```

## 🚨 常见问题

### 问题1：邀请发送失败
- 检查被邀请用户是否存在
- 检查被邀请用户是否已在其他共享组中
- 检查网络连接

### 问题2：数据不同步
- 检查控制台日志中的共享组模式标识
- 验证虚拟账号密码是否正确解密
- 检查服务器端数据存储

### 问题3：UI显示问题
- 刷新页面重新加载数据
- 检查暗色模式下的文字颜色
- 验证成员列表显示

## 🎯 测试重点

1. **邀请流程**：发送→接收→接受
2. **数据合并**：两个用户的数据正确合并
3. **实时同步**：一方修改，另一方能看到
4. **创建者显示**：数据显示正确的创建者
5. **UI适配**：暗色模式下文字清晰可见

---

**现在可以开始测试了！** 如果遇到任何问题，请提供详细的控制台日志和具体的操作步骤。