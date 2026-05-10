# 邀请问题诊断报告

## 问题现状

用户反馈：`api/users/h2/pending-invites` 获取到的 invites 一直为空

## 根本原因

经过调试发现，**邀请功能本身是正常工作的**，问题在于：

### 用户状态检查

```bash
# 检查用户h1状态
curl "http://localhost:3000/api/auth/user?username=h1"
# 结果：h1已在共享组 "shared_h1_s1" 中

# 检查用户h2状态  
curl "http://localhost:3000/api/auth/user?username=h2"
# 结果：h2已在共享组 "shared_h2_s2" 中
```

### 服务器逻辑

服务器在 `/api/shared-groups/invite` 接口中有以下检查：

```javascript
// 检查被邀请人是否已在共享组中
if (inviteeUser.sharedGroupId) {
  return res.status(400).json({ 
    success: false, 
    message: 'User already in a shared group' 
  });
}
```

**因为h1和h2都已经在各自的共享组中，所以无法互相发送邀请。**

## 验证测试

为了验证邀请功能正常，我创建了两个新用户进行测试：

```bash
# 1. 创建测试用户
curl -X POST "http://localhost:3000/api/auth/register" \
  -H "Content-Type: application/json" \
  -d '{"username":"test1","salt":"testsalt1","linkedUsers":[],"pendingInvites":[]}'

curl -X POST "http://localhost:3000/api/auth/register" \
  -H "Content-Type: application/json" \
  -d '{"username":"test2","salt":"testsalt2","linkedUsers":[],"pendingInvites":[]}'

# 2. 发送邀请
curl -X POST "http://localhost:3000/api/shared-groups/invite" \
  -H "Content-Type: application/json" \
  -d '{"inviter":"test1","invitee":"test2"}'
# 结果：{"success":true,"message":"Invitation sent"}

# 3. 检查邀请
curl "http://localhost:3000/api/users/test2/pending-invites"
# 结果：{"invites":[{"inviter":"test1","timestamp":"2026-01-27T06:46:37.275Z","existingGroupId":null}]}
```

✅ **邀请功能完全正常！**

## 解决方案

### 方案1：使用新用户测试（推荐）

创建两个全新的用户来测试共享功能：

1. 在Flutter应用中注册两个新用户（如 `user_a` 和 `user_b`）
2. 确保这两个用户都没有加入任何共享组
3. 用其中一个用户向另一个发送邀请
4. 测试完整的邀请-接受流程

### 方案2：重置现有用户（需要清理数据）

如果要继续使用h1和h2，需要：

1. 清除他们的共享组信息
2. 删除相关的共享组数据
3. 重置为未加入共享组状态

**注意：这会丢失现有的共享数据！**

### 方案3：测试添加新成员功能

由于h1和h2都已在共享组中，可以测试：

1. h1邀请一个新用户（如test3）加入 `shared_h1_s1` 组
2. 或者h2邀请一个新用户加入 `shared_h2_s2` 组

## 建议的测试步骤

1. **立即测试**：使用已创建的test1和test2用户
   - 在Flutter应用中登录test1
   - 发送邀请给test2
   - 登录test2查看和接受邀请

2. **完整测试**：创建新的用户对
   - 注册两个全新用户
   - 测试完整的共享流程
   - 验证数据同步功能

## 结论

**邀请API没有问题，问题在于测试用户已经在共享组中。**

需要使用未加入共享组的用户来测试邀请功能。