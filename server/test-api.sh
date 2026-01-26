#!/bin/bash

# MoneyFlow API 测试脚本
# 使用方法: ./test-api.sh

BASE_URL="http://localhost:3000"

echo "=========================================="
echo "MoneyFlow API 测试"
echo "=========================================="
echo ""

# 测试1: 检查用户是否存在
echo "1. 测试检查用户是否存在"
echo "GET $BASE_URL/api/users/check/testuser"
curl -s "$BASE_URL/api/users/check/testuser" | jq '.'
echo ""
echo ""

# 测试2: 获取用户信息
echo "2. 测试获取用户信息"
echo "GET $BASE_URL/api/auth/user?username=testuser"
curl -s "$BASE_URL/api/auth/user?username=testuser" | jq '.'
echo ""
echo ""

# 测试3: 获取关联用户列表
echo "3. 测试获取关联用户列表"
echo "GET $BASE_URL/api/users/testuser/linked"
curl -s "$BASE_URL/api/users/testuser/linked" | jq '.'
echo ""
echo ""

# 测试4: 添加关联用户
echo "4. 测试添加关联用户"
echo "POST $BASE_URL/api/users/link"
curl -s -X POST "$BASE_URL/api/users/link" \
  -H "Content-Type: application/json" \
  -d '{"username":"user1","linkedUsername":"user2"}' | jq '.'
echo ""
echo ""

# 测试5: 移除关联用户
echo "5. 测试移除关联用户"
echo "DELETE $BASE_URL/api/users/link"
curl -s -X DELETE "$BASE_URL/api/users/link" \
  -H "Content-Type: application/json" \
  -d '{"username":"user1","linkedUsername":"user2"}' | jq '.'
echo ""
echo ""

echo "=========================================="
echo "测试完成"
echo "=========================================="
