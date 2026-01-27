#!/usr/bin/env node

/**
 * 调试Flutter应用中的共享组成员显示问题
 * 模拟用户进入共享页面时的API调用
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

async function debugFlutterIssue() {
  console.log('🔍 调试Flutter应用共享组成员显示问题...\n');

  try {
    // 1. 检查现有的测试用户
    console.log('1️⃣ 检查现有用户...');
    
    const userA = await apiRequest('/api/auth/user?username=flutterUserA');
    console.log('   用户A信息:');
    console.log('   - 用户名:', userA?.username);
    console.log('   - 是否在共享组:', userA?.isInSharedGroup);
    console.log('   - 共享组ID:', userA?.sharedGroupId);
    console.log('   - 加密凭证存在:', !!userA?.encryptedGroupCredentials);

    const userB = await apiRequest('/api/auth/user?username=flutterUserB');
    console.log('   用户B信息:');
    console.log('   - 用户名:', userB?.username);
    console.log('   - 是否在共享组:', userB?.isInSharedGroup);
    console.log('   - 共享组ID:', userB?.sharedGroupId);
    console.log('   - 加密凭证存在:', !!userB?.encryptedGroupCredentials);

    // 2. 如果用户在共享组中，获取共享组信息
    if (userA?.isInSharedGroup && userA?.sharedGroupId) {
      console.log('\n2️⃣ 获取用户A的共享组信息...');
      const groupInfo = await apiRequest(`/api/shared-groups/${userA.sharedGroupId}`);
      console.log('   共享组信息:');
      console.log('   - 组ID:', groupInfo?.groupId);
      console.log('   - 成员列表:', groupInfo?.members);
      console.log('   - 成员数量:', groupInfo?.members?.length);
      console.log('   - 创建时间:', groupInfo?.createdAt);
      
      // 这就是Flutter应该显示的数据
      console.log('\n   🎯 Flutter应该显示的成员:');
      if (groupInfo?.members) {
        groupInfo.members.forEach((member, index) => {
          console.log(`      ${index + 1}. ${member}`);
        });
      }
    } else {
      console.log('\n2️⃣ 用户A不在共享组中');
    }

    if (userB?.isInSharedGroup && userB?.sharedGroupId) {
      console.log('\n3️⃣ 获取用户B的共享组信息...');
      const groupInfo = await apiRequest(`/api/shared-groups/${userB.sharedGroupId}`);
      console.log('   共享组信息:');
      console.log('   - 组ID:', groupInfo?.groupId);
      console.log('   - 成员列表:', groupInfo?.members);
      console.log('   - 成员数量:', groupInfo?.members?.length);
      
      console.log('\n   🎯 Flutter应该显示的成员:');
      if (groupInfo?.members) {
        groupInfo.members.forEach((member, index) => {
          console.log(`      ${index + 1}. ${member}`);
        });
      }
    } else {
      console.log('\n3️⃣ 用户B不在共享组中');
    }

    // 4. 检查Flutter客户端可能遇到的问题
    console.log('\n4️⃣ 检查可能的问题...');
    
    // 检查API响应格式
    if (userA && userA.isInSharedGroup !== undefined) {
      console.log('   ✅ API返回了isInSharedGroup字段');
    } else {
      console.log('   ❌ API没有返回isInSharedGroup字段');
    }
    
    if (userA?.sharedGroupId) {
      console.log('   ✅ API返回了sharedGroupId字段');
    } else {
      console.log('   ❌ API没有返回sharedGroupId字段');
    }

    // 5. 模拟Flutter客户端的逻辑
    console.log('\n5️⃣ 模拟Flutter客户端逻辑...');
    
    if (userA) {
      console.log('   Flutter客户端收到用户信息:');
      console.log('   - user.isInSharedGroup =', userA.isInSharedGroup);
      console.log('   - user.sharedGroupId =', userA.sharedGroupId);
      
      // 模拟Flutter的判断逻辑
      const shouldShowMembers = userA.isInSharedGroup && userA.sharedGroupId;
      console.log('   - 应该显示成员列表:', shouldShowMembers);
      
      if (shouldShowMembers) {
        console.log('   - Flutter会调用 SharedGroupService.getGroupInfo()');
        console.log('   - 然后显示成员列表');
      } else {
        console.log('   - Flutter不会显示成员列表');
        console.log('   - 可能显示"开启共享账本"按钮');
      }
    }

    console.log('\n✅ 调试完成！');

  } catch (error) {
    console.error('❌ 调试过程中发生错误:', error.message);
  }
}

// 运行调试
debugFlutterIssue();