# MongoDB 清理指南

## 删除 test 数据库

如果你的 MongoDB 中有不需要的 `test` 数据库，可以使用以下方法删除：

### 方法 1: 使用 MongoDB Shell

```bash
# 连接到 MongoDB
mongosh

# 切换到 test 数据库
use test

# 删除 test 数据库
db.dropDatabase()

# 退出
exit
```

### 方法 2: 使用 MongoDB Compass

1. 打开 MongoDB Compass
2. 连接到你的 MongoDB 实例
3. 找到 `test` 数据库
4. 右键点击 → 选择 "Drop Database"
5. 确认删除

### 方法 3: 使用 Node.js 脚本

创建一个清理脚本 `cleanup.js`：

```javascript
const { MongoClient } = require('mongodb');

async function cleanup() {
  const client = new MongoClient('mongodb://localhost:27017');
  
  try {
    await client.connect();
    console.log('Connected to MongoDB');
    
    // 删除 test 数据库
    await client.db('test').dropDatabase();
    console.log('Dropped test database');
    
  } catch (error) {
    console.error('Error:', error);
  } finally {
    await client.close();
  }
}

cleanup();
```

运行：
```bash
node cleanup.js
```

## 防止创建 test 数据库

现在 MoneyFlow Flutter 应用已经：

1. ✅ 移除了 `mongo_dart` 依赖
2. ✅ 使用 HTTP API 而不是直连 MongoDB
3. ✅ 所有数据库操作都通过后端服务器

**不会再自动创建 test 数据库**

## 当前数据库架构

```
客户端 (Flutter/React)
    ↓ HTTP API
后端服务器 (Node.js)
    ↓ MongoDB Driver
MongoDB (moneyflow 数据库)
```

只有后端服务器会连接到 MongoDB，并且明确指定了 `moneyflow` 数据库。

## 验证当前数据库

```bash
# 连接到 MongoDB
mongosh

# 列出所有数据库
show dbs

# 应该只看到：
# - admin
# - config
# - local
# - moneyflow (你的应用数据库)
```

如果看到 `test` 数据库，说明是之前遗留的，可以安全删除。
