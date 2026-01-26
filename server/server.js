const express = require('express');
const { MongoClient } = require('mongodb');
const cors = require('cors');

const app = express();
app.use(cors());
app.use(express.json());

// MongoDB Atlas 连接字符串
const url = "mongodb+srv://bookkeeping_db_user:PQAvRPXo2ZPg2VtD@bookkeeping.c4cr1tl.mongodb.net/?appName=Bookkeeping";
const client = new MongoClient(url);

async function start() {
  await client.connect();
  const db = client.db('moneyflow_db');
  console.log("Connected to MongoDB");

  // ==================== 认证相关 API ====================
  
  // 获取用户信息
  app.get('/api/auth/user', async (req, res) => {
    try {
      const user = await db.collection('users').findOne({ username: req.query.username });
      res.json(user);
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 注册用户
  app.post('/api/auth/register', async (req, res) => {
    try {
      await db.collection('users').insertOne(req.body);
      res.json({ success: true });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 注销用户
  app.post('/api/auth/delete', async (req, res) => {
    try {
      const { username, pwd } = req.body;
      if (!username || !pwd || username.trim() !== 'thssh') {
        return res.status(400).json({ success: false, message: 'Invalid arguments' });
      }
      await db.collection('vaults').deleteMany({ username });
      const result = await db.collection('users').deleteMany({ username });
      if (result.deletedCount > 0) {
        res.json({ success: true });
      } else {
        res.status(404).json({ success: false, message: 'User not found' });
      }
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // ==================== Vault 相关 API ====================
  
  // 获取用户数据
  app.get('/api/vault', async (req, res) => {
    try {
      const vault = await db.collection('vaults').findOne({ username: req.query.username });
      res.json(vault);
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 保存用户数据
  app.post('/api/vault/save', async (req, res) => {
    try {
      const { username, ...data } = req.body;
      await db.collection('vaults').updateOne(
        { username }, 
        { $set: data }, 
        { upsert: true }
      );
      res.json({ success: true });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // ==================== 关联用户相关 API ====================
  
  // 检查用户是否存在
  app.get('/api/users/check/:username', async (req, res) => {
    try {
      const user = await db.collection('users').findOne({ username: req.params.username });
      res.json({ exists: !!user });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 添加关联用户
  app.post('/api/users/link', async (req, res) => {
    try {
      const { username, linkedUsername } = req.body;
      
      // 验证两个用户都存在
      const user = await db.collection('users').findOne({ username });
      const linkedUser = await db.collection('users').findOne({ username: linkedUsername });
      
      if (!user) {
        return res.status(404).json({ success: false, message: 'User not found' });
      }
      if (!linkedUser) {
        return res.status(404).json({ success: false, message: 'Linked user not found' });
      }
      
      // 不能关联自己
      if (username === linkedUsername) {
        return res.status(400).json({ success: false, message: 'Cannot link to yourself' });
      }
      
      // 检查是否已经关联
      if (user.linkedUsers && user.linkedUsers.includes(linkedUsername)) {
        return res.status(400).json({ success: false, message: 'Already linked' });
      }
      
      // 双向添加关联
      await db.collection('users').updateOne(
        { username },
        { $addToSet: { linkedUsers: linkedUsername } }
      );
      await db.collection('users').updateOne(
        { username: linkedUsername },
        { $addToSet: { linkedUsers: username } }
      );
      
      res.json({ success: true, message: 'Users linked successfully' });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 获取关联用户列表
  app.get('/api/users/:username/linked', async (req, res) => {
    try {
      const user = await db.collection('users').findOne({ username: req.params.username });
      if (!user) {
        return res.status(404).json({ success: false, message: 'User not found' });
      }
      res.json({ linkedUsers: user.linkedUsers || [] });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 移除关联用户
  app.delete('/api/users/link', async (req, res) => {
    try {
      const { username, linkedUsername } = req.body;
      
      // 双向移除关联
      await db.collection('users').updateOne(
        { username },
        { $pull: { linkedUsers: linkedUsername } }
      );
      await db.collection('users').updateOne(
        { username: linkedUsername },
        { $pull: { linkedUsers: username } }
      );
      
      res.json({ success: true });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 启动服务器
  const PORT = process.env.PORT || 3000;
  app.listen(PORT, () => {
    console.log(`Backend API running on HTTP port ${PORT}`);
  });
}

start().catch(console.error);
