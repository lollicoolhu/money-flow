#!/usr/bin/env node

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

async function cleanup() {
  console.log('🧹 清理测试数据...');
  
  try {
    // 删除测试用户（这会级联删除相关数据）
    const deleteA = await apiRequest('/api/debug/delete-user/testUserA', 'DELETE');
    console.log('删除用户A:', deleteA.success ? '✅ 成功' : '❌ 失败');
    
    const deleteB = await apiRequest('/api/debug/delete-user/testUserB', 'DELETE');
    console.log('删除用户B:', deleteB.success ? '✅ 成功' : '❌ 失败');
    
    console.log('✅ 清理完成');
  } catch (error) {
    console.error('❌ 清理失败:', error.message);
  }
}

cleanup();