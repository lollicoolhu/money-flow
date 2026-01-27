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
      if (!user) {
        return res.status(404).json(null);
      }
      
      // 返回用户信息，包含共享组状态
      const userInfo = {
        username: user.username,
        salt: user.salt,
        linkedUsers: user.linkedUsers || [],
        sharedGroupId: user.sharedGroupId || null,
        encryptedGroupCredentials: user.encryptedGroupCredentials || null,
        pendingInvites: user.pendingInvites || [],
        isInSharedGroup: !!user.sharedGroupId, // 添加这个字段
        createdAt: user.createdAt
      };
      
      res.json(userInfo);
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
      if (!username || !pwd || pwd.trim() !== 'thssh') {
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

  // ==================== 调试接口 ====================
  
  // 删除用户（仅用于测试）
  app.delete('/api/debug/delete-user/:username', async (req, res) => {
    try {
      const username = req.params.username;
      
      // 删除用户
      await db.collection('users').deleteOne({ username });
      
      // 删除用户的vault
      await db.collection('vaults').deleteOne({ username });
      
      // 从共享组中移除用户
      await db.collection('shared_groups').updateMany(
        { members: username },
        { $pull: { members: username } }
      );
      
      // 删除空的共享组
      await db.collection('shared_groups').deleteMany({ members: { $size: 0 } });
      
      // 删除虚拟账号vault（如果共享组被删除）
      const remainingGroups = await db.collection('shared_groups').find({}).toArray();
      const activeGroupIds = remainingGroups.map(g => g.groupId);
      
      await db.collection('vaults').deleteMany({
        isVirtual: true,
        username: { $not: { $in: activeGroupIds } }
      });
      
      res.json({ success: true, message: `User ${username} deleted` });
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

  // 获取用户信息
  app.get('/api/users/:username', async (req, res) => {
    try {
      const user = await db.collection('users').findOne({ username: req.params.username });
      if (!user) {
        return res.status(404).json({ success: false, message: 'User not found' });
      }
      
      // 返回用户信息（不包含敏感信息）
      const userInfo = {
        username: user.username,
        isInSharedGroup: !!user.sharedGroupId,
        sharedGroupId: user.sharedGroupId || null,
        encryptedGroupCredentials: user.encryptedGroupCredentials || null,
        createdAt: user.createdAt
      };
      
      res.json(userInfo);
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // ==================== 虚拟账号共享组 API ====================
  
  // 发送共享邀请
  app.post('/api/shared-groups/invite', async (req, res) => {
    try {
      const { inviter, invitee, existingGroupId, virtualPassword } = req.body;
      
      // 验证用户存在
      const inviterUser = await db.collection('users').findOne({ username: inviter });
      const inviteeUser = await db.collection('users').findOne({ username: invitee });
      
      if (!inviterUser || !inviteeUser) {
        return res.status(404).json({ success: false, message: 'User not found' });
      }
      
      // 检查邀请人是否已在共享组中
      if (existingGroupId && inviterUser.sharedGroupId !== existingGroupId) {
        return res.status(403).json({ success: false, message: 'Inviter not in this group' });
      }
      
      // 检查被邀请人是否已在共享组中
      if (inviteeUser.sharedGroupId) {
        return res.status(400).json({ success: false, message: 'User already in a shared group' });
      }
      
      // 添加邀请到被邀请人的待处理列表
      const inviteData = {
        inviter,
        timestamp: new Date(),
        existingGroupId: existingGroupId || null
      };
      
      // 如果是加入现有组，包含虚拟账号密码
      if (existingGroupId && virtualPassword) {
        inviteData.virtualPassword = virtualPassword;
      }
      
      await db.collection('users').updateOne(
        { username: invitee },
        { 
          $push: { 
            pendingInvites: inviteData
          }
        }
      );
      
      res.json({ success: true, message: 'Invitation sent' });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 获取待处理邀请
  app.get('/api/users/:username/pending-invites', async (req, res) => {
    try {
      const user = await db.collection('users').findOne({ username: req.params.username });
      
      if (!user) {
        return res.status(404).json({ success: false, message: 'User not found' });
      }
      
      res.json({ invites: user.pendingInvites || [] });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 接受邀请并创建/加入共享组
  app.post('/api/shared-groups/accept', async (req, res) => {
    try {
      const { 
        inviter, 
        invitee, 
        groupId, 
        salt, 
        encryptedCredentials, 
        virtualVaultData,
        isJoiningExisting
      } = req.body;
      
      // encryptedCredentials: { inviter: "encrypted_pwd", invitee: "encrypted_pwd" }
      // virtualVaultData: 虚拟账号的加密数据
      
      const inviterUser = await db.collection('users').findOne({ username: inviter });
      const inviteeUser = await db.collection('users').findOne({ username: invitee });
      
      if (!inviterUser || !inviteeUser) {
        return res.status(404).json({ success: false, message: 'User not found' });
      }
      
      // 检查是否是新建共享组还是加入现有组
      const existingGroup = await db.collection('shared_groups').findOne({ groupId });
      
      let virtualPassword = null;
      
      if (existingGroup || isJoiningExisting) {
        // 加入现有组 - 从待处理邀请中获取虚拟账号密码
        const pendingInvite = inviteeUser.pendingInvites?.find(invite => invite.inviter === inviter);
        if (pendingInvite && pendingInvite.virtualPassword) {
          virtualPassword = pendingInvite.virtualPassword;
        } else {
          return res.status(400).json({ success: false, message: 'Virtual password not found in invite' });
        }
        
        // 加入现有组
        await db.collection('shared_groups').updateOne(
          { groupId },
          { 
            $addToSet: { members: invitee },
            $set: { updatedAt: new Date() }
          }
        );
        
        // 合并数据：获取现有vault数据，然后合并新成员的数据
        const existingVault = await db.collection('vaults').findOne({ username: groupId });
        
        if (existingVault) {
          // 解析现有数据和新数据
          const existingAccounts = existingVault.data ? JSON.parse(existingVault.data).accounts || [] : [];
          const existingTransactions = existingVault.data ? JSON.parse(existingVault.data).transactions || [] : [];
          
          const newData = JSON.parse(virtualVaultData.data);
          const newAccounts = newData.accounts || [];
          const newTransactions = newData.transactions || [];
          
          // 合并数据
          const mergedData = {
            accounts: [...existingAccounts, ...newAccounts],
            transactions: [...existingTransactions, ...newTransactions]
          };
          
          // 重新加密合并后的数据
          const mergedVaultData = {
            ...virtualVaultData,
            data: JSON.stringify(mergedData)
          };
          
          console.log(`Merging data: existing ${existingAccounts.length} accounts + new ${newAccounts.length} accounts = ${mergedData.accounts.length} total`);
          
          // 更新vault
          await db.collection('vaults').updateOne(
            { username: groupId },
            { 
              $set: {
                ...mergedVaultData,
                updatedAt: new Date()
              }
            }
          );
        } else {
          // 如果没有现有vault，直接创建
          await db.collection('vaults').insertOne({
            username: groupId,
            ...virtualVaultData,
            isVirtual: true,
            createdAt: new Date()
          });
        }
      } else {
        // 创建新共享组
        await db.collection('shared_groups').insertOne({
          groupId,
          salt,
          members: [inviter, invitee],
          createdAt: new Date(),
          updatedAt: new Date(),
          isVirtual: true
        });
        
        // 创建虚拟账号的 vault
        await db.collection('vaults').insertOne({
          username: groupId,
          ...virtualVaultData,
          isVirtual: true,
          createdAt: new Date()
        });
      }
      
      // 更新邀请人的共享组信息
      await db.collection('users').updateOne(
        { username: inviter },
        { 
          $set: { 
            sharedGroupId: groupId,
            encryptedGroupCredentials: encryptedCredentials[inviter]
          }
        }
      );
      
      // 更新被邀请人的共享组信息
      await db.collection('users').updateOne(
        { username: invitee },
        { 
          $set: { 
            sharedGroupId: groupId,
            encryptedGroupCredentials: encryptedCredentials[invitee]
          },
          $pull: { pendingInvites: { inviter } }
        }
      );
      
      // 获取最新的成员列表
      const updatedGroup = await db.collection('shared_groups').findOne({ groupId });
      
      res.json({ 
        success: true, 
        groupId,
        members: updatedGroup ? updatedGroup.members : [inviter, invitee],
        virtualPassword: virtualPassword // 返回虚拟账号密码（仅用于加入现有组）
      });
    } catch (error) {
      console.error('Accept invite error:', error);
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 拒绝邀请
  app.post('/api/shared-groups/reject', async (req, res) => {
    try {
      const { inviter, invitee } = req.body;
      
      await db.collection('users').updateOne(
        { username: invitee },
        { $pull: { pendingInvites: { inviter } } }
      );
      
      res.json({ success: true });
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 获取共享组信息
  app.get('/api/shared-groups/:groupId', async (req, res) => {
    try {
      const group = await db.collection('shared_groups').findOne({ groupId: req.params.groupId });
      
      if (!group) {
        return res.status(404).json({ success: false, message: 'Group not found' });
      }
      
      res.json(group);
    } catch (error) {
      res.status(500).json({ success: false, message: error.message });
    }
  });

  // 更新用户的加密凭证（用于添加新成员时）
  app.put('/api/users/:username/credentials', async (req, res) => {
    try {
      const { encryptedGroupCredentials } = req.body;
      
      await db.collection('users').updateOne(
        { username: req.params.username },
        { $set: { encryptedGroupCredentials } }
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
