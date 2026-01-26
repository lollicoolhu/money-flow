# 共享账户和关联用户设计

## 功能需求

### 1. 关联用户
- 用户可以邀请其他用户成为关联用户
- 邀请时验证用户是否存在
- 账户统计包含双方所有账户

### 2. 共享账户
- 创建账户时可以选择是否共享
- 共享账户可以添加关联用户
- 关联用户可以共同记账

## 数据模型设计

### User 模型扩展
```dart
class User {
  final String username;
  final String salt;
  final List<String> linkedUsers; // 关联用户列表
}
```

### Account 模型扩展
```dart
class Account {
  final String id;
  final String name;
  final String type;
  final double balance;
  final String color;
  final double? recordedBalance;
  final bool isShared;           // 是否共享账户
  final List<String> sharedWith; // 共享给哪些用户
  final String owner;            // 账户所有者
}
```

## API 设计

### 1. 验证用户存在
```
GET /api/users/check/:username
Response: { exists: boolean }
```

### 2. 添加关联用户
```
POST /api/users/link
Body: { username: string, linkedUsername: string }
Response: { success: boolean }
```

### 3. 获取关联用户列表
```
GET /api/users/:username/linked
Response: { linkedUsers: string[] }
```

## 实现步骤

1. 扩展数据模型
2. 更新 API 服务
3. 实现关联用户管理界面
4. 实现共享账户创建
5. 更新统计逻辑
