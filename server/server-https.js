const express = require('express');
const https = require('https');
const http = require('http');
const fs = require('fs');
const { MongoClient } = require('mongodb');
const cors = require('cors');
require('dotenv').config();

const app = express();

// 详细的 CORS 配置 - 支持 HTTPS
const corsOptions = {
  origin: function (origin, callback) {
    // 允许的域名列表 - 包含 HTTPS 版本
    const allowedOrigins = [
      'http://localhost:3000',
      'http://localhost:8080',
      'https://localhost:3000',
      'https://localhost:8080',
      'https://moneyflow-web.pages.dev',
      'https://wallet.2010100.xyz',
      'https://bwhpass.2010100.xyz',
      'https://moneyflow-cors-proxy.workers.dev',
      // 添加你的自定义域名
      /\.pages\.dev$/,
      /\.workers\.dev$/,
      /\.2010100\.xyz$/,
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
  res.header('Access-Control-Allow-Headers', 'Content-Type, Authorization, X-Requested-With, Accept, Origin, Cache-Control');
  res.header('Access-Control-Allow-Credentials', 'true');
  res.sendStatus(200);
});

app.use(express.json({ limit: '1mb' }));

// 添加安全头
app.use((req, res, next) => {
  res.header('X-Content-Type-Options', 'nosniff');
  res.header('X-Frame-Options', 'DENY');
  res.header('X-XSS-Protection', '1; mode=block');
  if (req.secure) {
    res.header('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
  }
  next();
});

// 健康检查端点
app.get('/api/health', (req, res) => {
  res.json({
    service: 'MoneyFlow API Server',
    version: '2.0.0',
    timestamp: new Date().toISOString(),
    protocol: req.secure ? 'HTTPS' : 'HTTP',
    status: 'healthy'
  });
});

// MongoDB 连接配置
const url = process.env.MONGODB_URI;
const dbName = process.env.MONGODB_DB_NAME;
const client = new MongoClient(url);

function isNonEmptyString(value) {
  return typeof value === 'string' && value.trim().length > 0;
}

function cleanUsername(username) {
  return isNonEmptyString(username) ? username.trim() : '';
}

function badRequest(res, message) {
  return res.status(400).json({ success: false, message });
}

async function ensureIndexes(db) {
  try {
    await db.collection('users').createIndex({ username: 1 }, { unique: true });
  } catch (error) {
    console.warn(`Unable to create users.username unique index: ${error.message}`);
  }

  try {
    await db.collection('vaults').createIndex({ username: 1 }, { unique: true });
  } catch (error) {
    console.warn(`Unable to create vaults.username unique index: ${error.message}`);
  }
}

async function start() {
  await client.connect();
  const db = client.db(dbName);
  await ensureIndexes(db);
  console.log(`Connected to MongoDB database: ${dbName}`);

  // ==================== 认证相关 API ====================
  
  // 获取用户信息
  app.get('/api/auth/user', async (req, res) => {
    try {
      const username = cleanUsername(req.query.username);
      if (!username) return badRequest(res, 'username is required');

      const user = await db.collection('users').findOne({ username });
      res.json(user);
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 注册用户
  app.post('/api/auth/register', async (req, res) => {
    try {
      const username = cleanUsername(req.body.username);
      const salt = req.body.salt;
      if (!username) return badRequest(res, 'username is required');
      if (!isNonEmptyString(salt)) return badRequest(res, 'salt is required');

      const existingUser = await db.collection('users').findOne({ username });
      if (existingUser) {
        return res.status(400).json({ success: false, message: '用户名已存在' });
      }

      await db.collection('users').insertOne({
        ...req.body,
        username,
        linkedUsers: Array.isArray(req.body.linkedUsers) ? req.body.linkedUsers : [],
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
      const username = cleanUsername(req.body.username);
      const { pwd } = req.body;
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
      const username = cleanUsername(req.query.username);
      if (!username) return badRequest(res, 'username is required');

      const vault = await db.collection('vaults').findOne({ username });
      res.json(vault);
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 保存用户数据
  app.post('/api/vault/save', async (req, res) => {
    try {
      const username = cleanUsername(req.body.username);
      const { expectedVersion, iv, data } = req.body;

      if (!username) return badRequest(res, 'username is required');
      if (!isNonEmptyString(iv)) return badRequest(res, 'iv is required');
      if (!isNonEmptyString(data)) return badRequest(res, 'data is required');
      if (expectedVersion !== undefined && !Number.isInteger(expectedVersion)) {
        return badRequest(res, 'expectedVersion must be an integer');
      }

      const now = new Date();
      const existingVault = await db.collection('vaults').findOne({ username });
      const currentVersion = Number.isInteger(existingVault?.version) ? existingVault.version : 0;

      if (existingVault && expectedVersion !== undefined && expectedVersion !== currentVersion) {
        return res.status(409).json({
          success: false,
          message: 'Vault has changed on the server',
          currentVersion,
          updatedAt: existingVault.updatedAt
        });
      }

      const nextVersion = currentVersion + 1;
      const updateFilter = expectedVersion === undefined
        ? { username }
        : {
            username,
            $or: [
              { version: expectedVersion },
              ...(expectedVersion === 0 ? [{ version: { $exists: false } }] : [])
            ]
          };
      const result = await db.collection('vaults').updateOne(
        updateFilter,
        {
          $set: {
            iv,
            data,
            version: nextVersion,
            updatedAt: now
          },
          $setOnInsert: {
            username,
            createdAt: now
          }
        },
        { upsert: true }
      );

      if (expectedVersion !== undefined && result.matchedCount === 0 && result.upsertedCount === 0) {
        const latestVault = await db.collection('vaults').findOne({ username });
        return res.status(409).json({
          success: false,
          message: 'Vault has changed on the server',
          currentVersion: latestVault?.version ?? 0,
          updatedAt: latestVault?.updatedAt
        });
      }

      res.json({ success: true, version: nextVersion, updatedAt: now.toISOString() });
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

  // 托管管理后台静态文件
  app.use('/admin', express.static('../admin'));

  // 检查必需的环境变量
  const requiredEnvVars = ['SSL_KEY_PATH', 'SSL_CERT_PATH', 'HTTPS_PORT', 'MONGODB_URI', 'MONGODB_DB_NAME'];
  const missingVars = requiredEnvVars.filter(varName => !process.env[varName]);
  
  if (missingVars.length > 0) {
    console.error('❌ Missing required environment variables:', missingVars.join(', '));
    console.error('Please set the following in your .env file:');
    console.error('SSL_KEY_PATH=/path/to/privkey.pem');
    console.error('SSL_CERT_PATH=/path/to/fullchain.pem');
    console.error('HTTPS_PORT=2087');
    console.error('MONGODB_URI=mongodb+srv://...');
    console.error('MONGODB_DB_NAME=moneyflow_db');
    process.exit(1);
  }

  const sslKeyPath = process.env.SSL_KEY_PATH;
  const sslCertPath = process.env.SSL_CERT_PATH;
  const HTTPS_PORT = process.env.HTTPS_PORT;
  
  // 检查 SSL 证书文件是否存在
  if (!fs.existsSync(sslKeyPath)) {
    console.error(`❌ SSL key file not found: ${sslKeyPath}`);
    process.exit(1);
  }
  
  if (!fs.existsSync(sslCertPath)) {
    console.error(`❌ SSL certificate file not found: ${sslCertPath}`);
    process.exit(1);
  }
  
  const PORT = process.env.PORT || 2096;
  
  if (fs.existsSync(sslKeyPath) && fs.existsSync(sslCertPath)) {
    // HTTPS 服务器运行在指定端口
    const options = {
      key: fs.readFileSync(sslKeyPath),
      cert: fs.readFileSync(sslCertPath)
    };
    
    https.createServer(options, app).listen(HTTPS_PORT, () => {
      console.log(`✅ Backend API running on HTTPS port ${HTTPS_PORT}`);
      console.log(`🔒 SSL Key: ${sslKeyPath}`);
      console.log(`🔒 SSL Cert: ${sslCertPath}`);
    });
    
    // HTTP 重定向到 HTTPS
    http.createServer((req, res) => {
      const httpsUrl = `https://${req.headers['host'].replace(/:\d+$/, '')}:${HTTPS_PORT}${req.url}`;
      res.writeHead(301, { "Location": httpsUrl });
      res.end();
    }).listen(PORT, () => {
      console.log(`🔄 HTTP server (port ${PORT}) redirecting to HTTPS on port ${HTTPS_PORT}`);
    });
    
  } else {
    console.error('❌ SSL certificate files not found, cannot start HTTPS server');
    process.exit(1);
  }
}

start().catch(console.error);
