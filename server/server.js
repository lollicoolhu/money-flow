const express = require('express');
const { MongoClient } = require('mongodb');
const cors = require('cors');
require('dotenv').config();

const app = express();

// 详细的 CORS 配置
const corsOptions = {
  origin: function (origin, callback) {
    // 允许的域名列表
    const allowedOrigins = [
      'http://localhost:3000',
      'http://localhost:8080',
      'https://moneyflow-web.pages.dev',
      'https://moneyflow-cors-proxy.workers.dev',
      // 添加你的自定义域名
      /\.pages\.dev$/,
      /\.workers\.dev$/,
    ];
    
    // 允许没有 origin 的请求 (如移动应用、Postman等)
    if (!origin) return callback(null, true);
    
    // 检查是否在允许列表中
    const isAllowed = allowedOrigins.some(allowedOrigin => {
      if (typeof allowedOrigin === 'string') {
        return origin === allowedOrigin;
      } else if (allowedOrigin instanceof RegExp) {
        return allowedOrigin.test(origin);
      }
      return false;
    });
    
    if (isAllowed) {
      callback(null, true);
    } else {
      console.log(`CORS blocked origin: ${origin}`);
      callback(null, true); // 临时允许所有，生产环境应该严格控制
    }
  },
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: [
    'Content-Type', 
    'Authorization', 
    'X-Requested-With', 
    'Accept', 
    'Origin',
    'Cache-Control'
  ],
  optionsSuccessStatus: 200
};

app.use(cors(corsOptions));

// 手动处理 OPTIONS 预检请求
app.options('*', (req, res) => {
  res.header('Access-Control-Allow-Origin', req.headers.origin || '*');
  res.header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
  res.header('Access-Control-Allow-Headers', 'Content-Type, Authorization, X-Requested-With, Accept, Origin');
  res.header('Access-Control-Allow-Credentials', 'true');
  res.sendStatus(200);
});

app.use(express.json());

// MongoDB 连接配置
const url = process.env.MONGODB_URI || "mongodb+srv://bookkeeping_db_user:PQAvRPXo2ZPg2VtD@bookkeeping.c4cr1tl.mongodb.net/?appName=Bookkeeping";
const dbName = process.env.MONGODB_DB_NAME || 'moneyflow_db';
const client = new MongoClient(url);

async function start() {
  await client.connect();
  const db = client.db(dbName);
  console.log(`Connected to MongoDB database: ${dbName}`);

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
      const { username } = req.body;
      // 检查用户是否已存在
      const existingUser = await db.collection('users').findOne({ username });
      if (existingUser) {
        return res.status(400).json({ success: false, message: '用户名已存在' });
      }
      await db.collection('users').insertOne({
        ...req.body,
        createdAt: new Date()
      });
      res.json({ success: true });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 注销用户 - 修改验证条件
  app.post('/api/auth/delete', async (req, res) => {
    try {
      const { username, pwd } = req.body;
      if (!username || !pwd) {
        return res.status(400).json({ success: false, message: 'Invalid arguments' });
      }
      
      // 生成当前时分的验证码 (格式: 9527 + HHMM)
      const now = new Date();
      const hours = now.getHours().toString().padStart(2, '0');
      const minutes = now.getMinutes().toString().padStart(2, '0');
      const expectedPwd = `9527${hours}${minutes}`;
      
      if (pwd !== expectedPwd) {
        return res.status(401).json({ 
          success: false, 
          message: 'Invalid password' 
        });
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

  // ==================== 管理员 API ====================
  
  // 获取所有用户
  app.get('/api/admin/users', async (req, res) => {
    try {
      const users = await db.collection('users').find({}).toArray();
      res.json(users);
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 获取所有 vault 数据
  app.get('/api/admin/vaults', async (req, res) => {
    try {
      const vaults = await db.collection('vaults').find({}).toArray();
      res.json(vaults);
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 清理重复用户（保留最早的一条）
  app.post('/api/admin/cleanup-duplicates', async (req, res) => {
    try {
      const users = await db.collection('users').find({}).toArray();
      const userMap = new Map();
      const duplicateIds = [];
      
      // 按用户名分组，保留最早的记录
      for (const user of users) {
        if (userMap.has(user.username)) {
          // 比较创建时间，保留较早的
          const existing = userMap.get(user.username);
          const existingTime = existing.createdAt ? new Date(existing.createdAt).getTime() : 0;
          const currentTime = user.createdAt ? new Date(user.createdAt).getTime() : 0;
          
          if (currentTime < existingTime && currentTime > 0) {
            // 当前记录更早，删除之前的
            duplicateIds.push(existing._id);
            userMap.set(user.username, user);
          } else {
            // 之前的记录更早，删除当前的
            duplicateIds.push(user._id);
          }
        } else {
          userMap.set(user.username, user);
        }
      }
      
      // 删除重复记录
      if (duplicateIds.length > 0) {
        await db.collection('users').deleteMany({ _id: { $in: duplicateIds } });
      }
      
      res.json({ 
        success: true, 
        message: `清理了 ${duplicateIds.length} 条重复记录`,
        deletedCount: duplicateIds.length
      });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 托管管理后台静态文件
  app.use('/admin', express.static('../admin'));

  // 启动服务器
  const PORT = process.env.PORT || 2096;
  app.listen(PORT, () => {
    console.log(`Backend API running on HTTP port ${PORT}`);
  });
}

start().catch(console.error);
