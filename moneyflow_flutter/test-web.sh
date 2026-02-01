#!/bin/bash

# Flutter Web 本地测试脚本

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}启动 Flutter Web 开发服务器...${NC}"

# 检查 Flutter 是否安装
if ! command -v flutter &> /dev/null; then
    echo "错误: Flutter 未安装或不在 PATH 中"
    exit 1
fi

# 获取依赖
echo -e "${YELLOW}获取依赖...${NC}"
flutter pub get

# 启动开发服务器
echo -e "${YELLOW}启动开发服务器...${NC}"
echo "服务器将在 http://localhost:3000 启动"
echo "按 Ctrl+C 停止服务器"

flutter run -d web-server --web-port 3000