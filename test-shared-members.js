#!/usr/bin/env node

/**
 * 共享组成员显示测试
 * 测试场景：
 * 1. 注册用户A和用户B
 * 2. 用户A邀请用户B
 * 3. 用户B接受邀请
 * 4. 用户A和用户B分别查询共享组成员
 */

const http = require('http');

const BASE_URL = 'http://localhost:3000';

async function apiRequest(endpoint, method = 'GET', data = null) {
  return new Promise((resolve, reject) => {
    const url = new URL(endpoint, BASE_URL);
    
    const options = {
      hostname: url.hostname,
      port: url.port,
      path: url.pathname + url.search,
      method: method,
      headers: {
        'Content-Type': 'application/json',
      },
    };

    if (data) {
      const jsonData = JSON.stringify(data);
      options.headers['Content-Length'] = Buffer.byteLength(jsonData);
    }

    const req = http.request(options, (res) => {
      let responseData = '';
      
      res.on('data', (chunk) => {
        responseData += chunk;
      });
      
      res.on('end', () => {
        try {
          const parsed = JSON.parse(responseData);
          resolve(parsed);
        } catch (e) {
          resolve({ error: 'Invalid JSON response', raw: responseData });
        }
      });
    });

    req.on('error', (error) => {
      reject(error);
    });

    if (data) {
      req.write(JSON.stringify(data));
    }
    
    req.end();
  });
}

async function deriveKey(password, salt) {
  // 简化的密钥派生，实际应该使用PBKDF2
  const crypto = require('crypto');
  return crypto.pbkdf2Sync(password, salt, 100000, 32, 'sha256').toString('base64');
}

async function testSharedMembers() {
  console.log('🧪 开始测试共享组成员显示功能...\n');

  try {
    // 1. 注册用户A
    console.log('1️⃣ 注册用户A...');
    const userA = {
      username: 'testUserA',
      password: 'password123',
      salt: 'saltA123'
    };
    
    const registerA = await apiRequest('/api/auth/register', 'POST', userA);
    console.log('   用户A注册结果:', registerA.success ? '✅ 成功' : '❌ 失败');
    if (!registerA.success) {
      console.log('   错误:', registerA.message);
    }

    // 2. 注册用户B
    console.log('2️⃣ 注册用户B...');
    const userB = {
      username: 'testUserB',
      password: 'password456',
      salt: 'saltB456'
    };
    
    const registerB = await apiRequest('/api/auth/register', 'POST', userB);
    console.log('   用户B注册结果:', registerB.success ? '✅ 成功' : '❌ 失败');
    if (!registerB.success) {
      console.log('   错误:', registerB.message);
    }

    // 3. 用户A邀请用户B
    console.log('3️⃣ 用户A邀请用户B...');
    const inviteResult = await apiRequest('/api/shared-groups/invite', 'POST', {
      inviter: 'testUserA',
      invitee: 'testUserB',
      existingGroupId: null,
      virtualPassword: null
    });
    console.log('   邀请结果:', inviteResult.success ? '✅ 成功' : '❌ 失败');
    if (!inviteResult.success) {
      console.log('   错误:', inviteResult.message);
      return;
    }

    // 4. 检查用户B的待处理邀请
    console.log('4️⃣ 检查用户B的待处理邀请...');
    const pendingInvites = await apiRequest('/api/users/testUserB/pending-invites');
    console.log('   待处理邀请:', pendingInvites.invites?.length || 0, '个');
    if (pendingInvites.invites && pendingInvites.invites.length > 0) {
      console.log('   邀请详情:', pendingInvites.invites[0]);
    }

    // 5. 用户B接受邀请
    console.log('5️⃣ 用户B接受邀请...');
    
    // 准备用户B的数据（空数据，因为是新用户）
    const userBKey = await deriveKey(userB.password, userB.salt);
    const emptyData = {
      accounts: [],
      transactions: []
    };
    
    // 模拟加密数据（简化版）
    const encryptedData = {
      iv: 'test_iv_b',
      data: JSON.stringify(emptyData)
    };

    const acceptResult = await apiRequest('/api/shared-groups/accept', 'POST', {
      inviter: 'testUserA',
      invitee: 'testUserB',
      groupId: 'shared_testUserA_testUserB',
      salt: 'shared_salt_123',
      encryptedCredentials: {
        testUserA: JSON.stringify({ iv: 'iv_a', data: 'encrypted_virtual_password_for_a' }),
        testUserB: JSON.stringify({ iv: 'iv_b', data: 'encrypted_virtual_password_for_b' })
      },
      virtualVaultData: encryptedData,
      isJoiningExisting: false
    });
    
    console.log('   接受邀请结果:', acceptResult.success ? '✅ 成功' : '❌ 失败');
    if (!acceptResult.success) {
      console.log('   错误:', acceptResult.message);
      return;
    }
    console.log('   返回的成员列表:', acceptResult.members);

    // 6. 查询共享组信息
    console.log('6️⃣ 查询共享组信息...');
    const groupId = 'shared_testUserA_testUserB';
    const groupInfo = await apiRequest(`/api/shared-groups/${groupId}`);
    console.log('   共享组信息查询结果:', groupInfo.success !== false ? '✅ 成功' : '❌ 失败');
    if (groupInfo.success !== false) {
      console.log('   共享组ID:', groupInfo.groupId);
      console.log('   成员列表:', groupInfo.members);
      console.log('   成员数量:', groupInfo.members?.length || 0);
      console.log('   创建时间:', groupInfo.createdAt);
    } else {
      console.log('   错误:', groupInfo.message);
    }

    // 7. 用户A查询自己的信息（检查是否已加入共享组）
    console.log('7️⃣ 用户A查询自己的信息...');
    const userAInfo = await apiRequest('/api/users/testUserA');
    console.log('   用户A信息查询结果:', userAInfo.success !== false ? '✅ 成功' : '❌ 失败');
    if (userAInfo.success !== false) {
      console.log('   用户A是否在共享组:', userAInfo.isInSharedGroup);
      console.log('   用户A的共享组ID:', userAInfo.sharedGroupId);
      console.log('   用户A的加密凭证存在:', !!userAInfo.encryptedGroupCredentials);
    }

    // 8. 用户B查询自己的信息（检查是否已加入共享组）
    console.log('8️⃣ 用户B查询自己的信息...');
    const userBInfo = await apiRequest('/api/users/testUserB');
    console.log('   用户B信息查询结果:', userBInfo.success !== false ? '✅ 成功' : '❌ 失败');
    if (userBInfo.success !== false) {
      console.log('   用户B是否在共享组:', userBInfo.isInSharedGroup);
      console.log('   用户B的共享组ID:', userBInfo.sharedGroupId);
      console.log('   用户B的加密凭证存在:', !!userBInfo.encryptedGroupCredentials);
    }

    // 9. 模拟Flutter客户端的完整流程
    console.log('9️⃣ 模拟Flutter客户端获取共享组成员流程...');
    
    // 9.1 用户A登录后获取共享组信息
    console.log('   9.1 用户A获取共享组信息...');
    if (userAInfo.isInSharedGroup && userAInfo.sharedGroupId) {
      const groupInfoForA = await apiRequest(`/api/shared-groups/${userAInfo.sharedGroupId}`);
      console.log('       用户A获取到的共享组信息:', groupInfoForA.success !== false ? '✅ 成功' : '❌ 失败');
      if (groupInfoForA.success !== false) {
        console.log('       用户A看到的成员:', groupInfoForA.members);
      }
    } else {
      console.log('       ❌ 用户A不在共享组中或共享组ID为空');
    }

    // 9.2 用户B登录后获取共享组信息
    console.log('   9.2 用户B获取共享组信息...');
    if (userBInfo.isInSharedGroup && userBInfo.sharedGroupId) {
      const groupInfoForB = await apiRequest(`/api/shared-groups/${userBInfo.sharedGroupId}`);
      console.log('       用户B获取到的共享组信息:', groupInfoForB.success !== false ? '✅ 成功' : '❌ 失败');
      if (groupInfoForB.success !== false) {
        console.log('       用户B看到的成员:', groupInfoForB.members);
      }
    } else {
      console.log('       ❌ 用户B不在共享组中或共享组ID为空');
    }

    console.log('\n✅ 测试完成！');

  } catch (error) {
    console.error('❌ 测试过程中发生错误:', error.message);
  }
}

// 运行测试
testSharedMembers();