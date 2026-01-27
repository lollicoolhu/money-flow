#!/usr/bin/env node

// 快速API测试脚本
const http = require('http');
const url = require('url');

const BASE_URL = 'http://localhost:3000/api';

async function apiRequest(path, method = 'GET', body = null) {
  return new Promise((resolve) => {
    const parsedUrl = url.parse(`${BASE_URL}${path}`);
    const options = {
      hostname: parsedUrl.hostname,
      port: parsedUrl.port,
      path: parsedUrl.path,
      method: method,
      headers: { 'Content-Type': 'application/json' }
    };

    const req = http.request(options, (res) => {
      let data = '';
      res.on('data', (chunk) => { data += chunk; });
      res.on('end', () => {
        try {
          resolve({
            status: res.statusCode,
            ok: res.statusCode >= 200 && res.statusCode < 300,
            data: JSON.parse(data)
          });
        } catch (error) {
          resolve({ status: res.statusCode, ok: false, error: 'Invalid JSON' });
        }
      });
    });

    req.on('error', (error) => {
      resolve({ status: 0, ok: false, error: error.message });
    });

    if (body) req.write(JSON.stringify(body));
    req.end();
  });
}

async function quickTest() {
  console.log('🚀 Quick API Test');
  console.log('================');
  
  const tests = [
    {
      name: 'Server Health',
      test: async () => {
        const response = await apiRequest('/auth/user?username=test');
        return response.status !== 0;
      }
    },
    {
      name: 'User Registration',
      test: async () => {
        const response = await apiRequest('/auth/register', 'POST', {
          username: 'quicktest_user',
          salt: 'test_salt',
          linkedUsers: [],
          pendingInvites: []
        });
        return response.ok;
      }
    },
    {
      name: 'Invite Flow',
      test: async () => {
        // Register second user
        await apiRequest('/auth/register', 'POST', {
          username: 'quicktest_user2',
          salt: 'test_salt2',
          linkedUsers: [],
          pendingInvites: []
        });
        
        // Send invite
        const inviteResponse = await apiRequest('/shared-groups/invite', 'POST', {
          inviter: 'quicktest_user',
          invitee: 'quicktest_user2'
        });
        
        if (!inviteResponse.ok) return false;
        
        // Check pending invites
        const pendingResponse = await apiRequest('/users/quicktest_user2/pending-invites');
        return pendingResponse.ok && pendingResponse.data.invites.length > 0;
      }
    }
  ];
  
  let passed = 0;
  for (const test of tests) {
    try {
      const result = await test.test();
      console.log(`${result ? '✅' : '❌'} ${test.name}`);
      if (result) passed++;
    } catch (error) {
      console.log(`💥 ${test.name}: ${error.message}`);
    }
  }
  
  console.log(`\n📊 Result: ${passed}/${tests.length} tests passed`);
  
  if (passed === tests.length) {
    console.log('🎉 All tests passed! Server is ready.');
    process.exit(0);
  } else {
    console.log('⚠️  Some tests failed. Check server status.');
    process.exit(1);
  }
}

quickTest().catch(console.error);