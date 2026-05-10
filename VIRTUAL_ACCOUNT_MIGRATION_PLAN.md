# 虚拟账号方案 - 迁移实现计划

## 当前状态

已完成：
- ✅ 更新数据模型（User, SharedGroup, Account, Transaction）
- ✅ 添加 createdBy 字段到 Account 和 Transaction

待修复：
- ❌ 11 个编译错误（缺少 createdBy 参数）

## 实现策略

由于这是一个重大架构变更，建议分阶段实现：

### 阶段 1: 向后兼容修复（立即执行）
**目标**: 修复编译错误，保持现有功能正常工作

**步骤**:
1. 修复所有创建 Account 的地方，添加 `createdBy: currentUser.username`
2. 修复所有创建 Transaction 的地方，添加 `createdBy: currentUser.username`
3. 确保应用可以正常编译和运行
4. 现有功能不受影响

**预计时间**: 30分钟

### 阶段 2: 服务器 API 实现
**目标**: 实现共享组相关的服务器端 API

**API 列表**:
1. POST /api/shared-groups/invite - 发送邀请
2. GET /api/users/:username/pending-invites - 获取待处理邀请
3. POST /api/shared-groups/accept - 接受邀请并创建共享组
4. POST /api/shared-groups/:groupId/add-member - 添加新成员
5. GET /api/shared-groups/:groupId - 获取共享组信息
6. PUT /api/users/:username - 更新用户信息（包括共享组凭证）

**预计时间**: 2小时

### 阶段 3: 客户端服务实现
**目标**: 实现共享组管理服务

**文件**:
1. `lib/services/shared_group_service.dart` - 共享组服务
   - 生成虚拟账号名
   - 生成随机密码
   - 加密/解密虚拟账号凭证
   - 数据迁移逻辑

2. 更新 `lib/services/database_service.dart`
   - 添加共享组相关 API 调用
   - 支持虚拟账号 vault 操作

3. 更新 `lib/providers/app_provider.dart`
   - 登录时加载共享组数据
   - 保存数据到虚拟账号 vault
   - 处理邀请逻辑

**预计时间**: 3小时

### 阶段 4: UI 实现
**目标**: 实现共享组管理界面

**页面/组件**:
1. 共享账本入口（侧边栏）
2. 开启共享对话框
3. 邀请通知
4. 共享组管理页面
5. 账户/交易显示创建者

**预计时间**: 2小时

### 阶段 5: 测试和优化
**目标**: 完整测试所有场景

**测试场景**:
1. 建立共享（双向确认）
2. 数据迁移验证
3. 添加第三人
4. 数据同步
5. 创建者显示

**预计时间**: 1小时

## 总预计时间: 8-9 小时

## 建议

考虑到这是一个重大变更，建议：

**选项 A: 分阶段实现**
- 先完成阶段 1，确保现有功能正常
- 然后逐步实现阶段 2-5
- 每个阶段完成后进行测试

**选项 B: 创建新分支**
- 在新分支上完整实现
- 完成后合并到主分支

**选项 C: 简化方案**
- 保留当前的共享账户方案（基于账户ID的密钥派生）
- 只添加创建者显示功能
- 不实现完全共享

## 当前建议

我建议先执行**阶段 1**，修复编译错误，确保应用可以正常运行。然后你可以决定：
1. 继续实现完整的虚拟账号方案
2. 或者采用简化方案

你希望如何进行？
