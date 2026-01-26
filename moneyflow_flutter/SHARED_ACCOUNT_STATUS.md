# 共享账户功能 - 当前状态

## 已完成

### 1. 数据模型扩展 ✅
**User 模型** (`lib/models/user.dart`):
- 添加 `linkedUsers: List<String>` - 关联用户列表
- 向后兼容老数据

**Account 模型** (`lib/models/account.dart`):
- 添加 `isShared: bool` - 是否共享账户
- 添加 `sharedWith: List<String>` - 共享给哪些用户
- 添加 `owner: String?` - 账户所有者（可选）
- 向后兼容老数据

### 2. 编译状态 ✅
- 所有代码编译通过
- 向后兼容性保持
- 老数据可以正常加载

## 待实现

### 阶段1：服务器API（必需）
需要后端实现以下API：

1. **验证用户存在**
   ```
   GET /api/users/check/:username
   Response: { exists: boolean }
   ```

2. **添加关联用户**
   ```
   POST /api/users/link
   Body: { username: string, linkedUsername: string }
   Response: { success: boolean, message: string }
   ```

3. **获取关联用户列表**
   ```
   GET /api/users/:username/linked
   Response: { linkedUsers: string[] }
   ```

4. **移除关联用户**
   ```
   DELETE /api/users/link
   Body: { username: string, linkedUsername: string }
   Response: { success: boolean }
   ```

### 阶段2：客户端实现

#### 2.1 DatabaseService 扩展
- 添加 `checkUserExists(username)` 方法
- 添加 `linkUser(username, linkedUsername)` 方法
- 添加 `getLinkedUsers(username)` 方法
- 添加 `unlinkUser(username, linkedUsername)` 方法

#### 2.2 AppProvider 扩展
- 添加关联用户管理逻辑
- 更新账户统计逻辑（包含关联用户的账户）
- 添加共享账户权限检查

#### 2.3 UI 实现

**关联用户管理页面**:
- 显示当前关联用户列表
- 添加关联用户（输入用户名 → 验证 → 发送邀请）
- 移除关联用户
- 位置：设置页面或个人中心

**账户创建/编辑页面**:
- 添加"共享账户"开关
- 如果是共享账户，显示关联用户选择列表
- 只有账户所有者可以编辑共享设置

**账户列表页面**:
- 显示共享账户标识（图标或标签）
- 显示账户所有者信息
- 区分自己的账户和共享账户

**仪表盘页面**:
- 统计包含关联用户的所有账户
- 可以切换查看：全部/仅自己/仅共享

## 实现建议

### 方案A：完整实现（推荐）
1. 先实现服务器端API
2. 实现客户端服务层
3. 实现UI界面
4. 端到端测试

### 方案B：演示模式先行
1. 在演示模式下实现完整功能
2. 使用本地存储模拟关联用户
3. 等服务器API就绪后集成

## 数据迁移

### 老数据兼容
- `owner` 字段为可选，老数据默认为 `null`
- `isShared` 默认为 `false`
- `sharedWith` 默认为空数组
- `linkedUsers` 默认为空数组

### 新数据规则
- 创建账户时，`owner` 设置为当前用户
- 非共享账户的 `sharedWith` 为空
- 共享账户必须至少有一个 `sharedWith` 用户

## 下一步行动

1. **确认需求**：与后端确认API设计
2. **实现服务器API**：后端开发
3. **实现客户端服务层**：前端开发
4. **实现UI界面**：前端开发
5. **测试**：端到端测试
6. **文档**：更新用户文档

## 预计工作量

- 服务器API：2-3天
- 客户端服务层：1天
- UI实现：2-3天
- 测试和调试：1-2天
- **总计**：6-9天

## 风险和注意事项

1. **数据一致性**：确保共享账户的余额在多个用户间同步
2. **权限控制**：只有所有者可以删除账户或修改共享设置
3. **冲突处理**：多个用户同时修改共享账户时的冲突解决
4. **通知机制**：关联用户邀请的通知方式
5. **隐私保护**：用户可以拒绝关联请求
