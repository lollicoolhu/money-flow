#!/bin/bash

# CORS 测试脚本

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}🧪 CORS 配置测试${NC}"
echo ""

# 测试函数
test_cors() {
    local url=$1
    local origin=$2
    local name=$3
    
    echo -n "测试 $name... "
    
    response=$(curl -s -w "%{http_code}" -o /dev/null \
        -H "Origin: $origin" \
        -H "Access-Control-Request-Method: GET" \
        -H "Access-Control-Request-Headers: Content-Type" \
        -X OPTIONS "$url" 2>/dev/null || echo "000")
    
    if [ "$response" = "200" ] || [ "$response" = "204" ]; then
        echo -e "${GREEN}✓ 通过${NC}"
        return 0
    else
        echo -e "${RED}✗ 失败 (HTTP $response)${NC}"
        return 1
    fi
}

# 测试 API 连接
test_api() {
    local url=$1
    local name=$2
    
    echo -n "测试 $name API... "
    
    response=$(curl -s -w "%{http_code}" -o /dev/null "$url/health" 2>/dev/null || echo "000")
    
    if [ "$response" = "200" ]; then
        echo -e "${GREEN}✓ 可访问${NC}"
        return 0
    else
        echo -e "${RED}✗ 不可访问 (HTTP $response)${NC}"
        return 1
    fi
}

echo "1. 测试 API 服务器连接:"
test_api "http://localhost:3000/api" "本地开发服务器"
test_api "http://bwhpass.2010100.xyz:2086/api" "生产服务器"
test_api "https://moneyflow-cors-proxy.workers.dev/api" "CORS 代理"

echo ""
echo "2. 测试 CORS 配置:"

# 测试不同来源的 CORS
origins=(
    "http://localhost:3000"
    "https://moneyflow-web.pages.dev"
    "https://example.pages.dev"
)

apis=(
    "http://localhost:3000/api"
    "http://bwhpass.2010100.xyz:2086/api"
    "https://moneyflow-cors-proxy.workers.dev/api"
)

for origin in "${origins[@]}"; do
    echo ""
    echo "来源: $origin"
    for api in "${apis[@]}"; do
        api_name=$(echo "$api" | sed 's|.*://||' | sed 's|/.*||')
        test_cors "$api" "$origin" "$api_name"
    done
done

echo ""
echo "3. 测试实际 API 调用:"

# 测试实际的 API 调用
test_real_api() {
    local url=$1
    local origin=$2
    local name=$3
    
    echo -n "测试 $name 实际调用... "
    
    response=$(curl -s -w "%{http_code}" -o /tmp/api_response \
        -H "Origin: $origin" \
        -H "Content-Type: application/json" \
        "$url/health" 2>/dev/null || echo "000")
    
    if [ "$response" = "200" ]; then
        echo -e "${GREEN}✓ 成功${NC}"
        # 显示响应内容
        if [ -f /tmp/api_response ]; then
            content=$(cat /tmp/api_response)
            if [ ${#content} -gt 0 ]; then
                echo "    响应: $content"
            fi
        fi
        return 0
    else
        echo -e "${RED}✗ 失败 (HTTP $response)${NC}"
        return 1
    fi
}

for api in "${apis[@]}"; do
    api_name=$(echo "$api" | sed 's|.*://||' | sed 's|/.*||')
    test_real_api "$api" "https://moneyflow-web.pages.dev" "$api_name"
done

echo ""
echo -e "${BLUE}📋 测试总结:${NC}"
echo ""
echo "如果看到很多 ✗ 失败，可能的原因:"
echo "1. 服务器未启动"
echo "2. CORS 配置不正确"
echo "3. 网络连接问题"
echo ""
echo "推荐解决方案:"
echo "1. 使用 CORS 代理: ./deploy-cors-proxy.sh"
echo "2. 更新服务器配置: 重启 server/server.js"
echo "3. 检查防火墙设置"
echo ""
echo "获取帮助:"
echo "  ./fix-cors-issue.sh - 交互式修复工具"
echo "  cat CORS_SOLUTION.md - 详细解决方案"

# 清理临时文件
rm -f /tmp/api_response