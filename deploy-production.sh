#!/bin/bash

# MoneyFlow 生产环境部署脚本
# 使用方法: ./deploy-production.sh [选项]

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 默认配置
DEPLOY_TYPE="docker"
DOMAIN=""
EMAIL=""
BACKUP=true
SKIP_BUILD=false

# 显示帮助
show_help() {
    echo "MoneyFlow 生产环境部署脚本"
    echo ""
    echo "使用方法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  -t, --type TYPE           部署类型 (docker|manual|k8s) [默认: docker]"
    echo "  -d, --domain DOMAIN       域名"
    echo "  -e, --email EMAIL         SSL证书邮箱"
    echo "  --no-backup              跳过备份"
    echo "  --skip-build             跳过构建步骤"
    echo "  -h, --help               显示帮助信息"
    echo ""
    echo "示例:"
    echo "  $0 -t docker -d example.com -e admin@example.com"
    echo "  $0 -t manual --skip-build"
}

# 解析参数
while [[ $# -gt 0 ]]; do
    case $1 in
        -t|--type)
            DEPLOY_TYPE="$2"
            shift 2
            ;;
        -d|--domain)
            DOMAIN="$2"
            shift 2
            ;;
        -e|--email)
            EMAIL="$2"
            shift 2
            ;;
        --no-backup)
            BACKUP=false
            shift
            ;;
        --skip-build)
            SKIP_BUILD=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo -e "${RED}未知选项: $1${NC}"
            show_help
            exit 1
            ;;
    esac
done

# 检查依赖
check_dependencies() {
    echo -e "${BLUE}检查依赖...${NC}"
    
    if [ "$DEPLOY_TYPE" = "docker" ]; then
        if ! command -v docker &> /dev/null; then
            echo -e "${RED}错误: Docker 未安装${NC}"
            exit 1
        fi
        
        if ! command -v docker-compose &> /dev/null; then
            echo -e "${RED}错误: Docker Compose 未安装${NC}"
            exit 1
        fi
    fi
    
    if [ "$SKIP_BUILD" = false ]; then
        if ! command -v flutter &> /dev/null; then
            echo -e "${RED}错误: Flutter 未安装${NC}"
            exit 1
        fi
    fi
}

# 备份现有部署
backup_existing() {
    if [ "$BACKUP" = true ]; then
        echo -e "${YELLOW}备份现有部署...${NC}"
        BACKUP_DIR="backup/$(date +%Y%m%d_%H%M%S)"
        mkdir -p "$BACKUP_DIR"
        
        if [ -d "moneyflow_flutter/build/web" ]; then
            cp -r moneyflow_flutter/build/web "$BACKUP_DIR/"
            echo "备份保存到: $BACKUP_DIR"
        fi
    fi
}

# 构建应用
build_app() {
    if [ "$SKIP_BUILD" = false ]; then
        echo -e "${YELLOW}构建 Flutter Web 应用...${NC}"
        cd moneyflow_flutter
        
        flutter clean
        flutter pub get
        flutter build web --release --web-renderer canvaskit
        
        cd ..
        echo -e "${GREEN}构建完成${NC}"
    else
        echo -e "${YELLOW}跳过构建步骤${NC}"
    fi
}

# Docker 部署
deploy_docker() {
    echo -e "${YELLOW}使用 Docker 部署...${NC}"
    
    # 更新环境变量
    if [ -n "$DOMAIN" ]; then
        sed -i.bak "s/your-domain.com/$DOMAIN/g" docker-compose.prod.yml
    fi
    
    if [ -n "$EMAIL" ]; then
        sed -i.bak "s/your-email@example.com/$EMAIL/g" docker-compose.prod.yml
    fi
    
    # 构建并启动服务
    docker-compose -f docker-compose.prod.yml build
    docker-compose -f docker-compose.prod.yml up -d
    
    echo -e "${GREEN}Docker 部署完成${NC}"
    echo "访问地址: http://localhost"
    if [ -n "$DOMAIN" ]; then
        echo "域名访问: https://$DOMAIN"
    fi
}

# 手动部署
deploy_manual() {
    echo -e "${YELLOW}手动部署模式...${NC}"
    
    # 创建部署包
    echo "创建部署包..."
    cd moneyflow_flutter
    tar -czf ../moneyflow-web-production.tar.gz -C build web/
    cd ..
    
    echo -e "${GREEN}部署包已创建: moneyflow-web-production.tar.gz${NC}"
    echo ""
    echo "手动部署步骤:"
    echo "1. 上传部署包到服务器"
    echo "2. 解压到 Web 服务器目录"
    echo "3. 配置 Nginx/Apache"
    echo "4. 配置 SSL 证书"
    echo ""
    echo "详细说明请查看: moneyflow_flutter/PRODUCTION_DEPLOYMENT.md"
}

# Kubernetes 部署
deploy_k8s() {
    echo -e "${YELLOW}Kubernetes 部署...${NC}"
    
    if ! command -v kubectl &> /dev/null; then
        echo -e "${RED}错误: kubectl 未安装${NC}"
        exit 1
    fi
    
    # 这里可以添加 K8s 部署逻辑
    echo "K8s 部署功能开发中..."
}

# 部署后检查
post_deploy_check() {
    echo -e "${BLUE}部署后检查...${NC}"
    
    if [ "$DEPLOY_TYPE" = "docker" ]; then
        # 检查容器状态
        echo "检查容器状态..."
        docker-compose -f docker-compose.prod.yml ps
        
        # 健康检查
        echo "等待服务启动..."
        sleep 10
        
        if curl -f http://localhost/health &> /dev/null; then
            echo -e "${GREEN}✓ Web 服务正常${NC}"
        else
            echo -e "${RED}✗ Web 服务异常${NC}"
        fi
    fi
}

# 显示部署信息
show_deploy_info() {
    echo ""
    echo -e "${GREEN}🎉 部署完成!${NC}"
    echo ""
    echo "部署信息:"
    echo "  类型: $DEPLOY_TYPE"
    echo "  时间: $(date)"
    if [ -n "$DOMAIN" ]; then
        echo "  域名: $DOMAIN"
    fi
    echo ""
    echo "访问地址:"
    echo "  本地: http://localhost"
    if [ -n "$DOMAIN" ]; then
        echo "  域名: https://$DOMAIN"
    fi
    echo ""
    echo "管理命令:"
    if [ "$DEPLOY_TYPE" = "docker" ]; then
        echo "  查看日志: docker-compose -f docker-compose.prod.yml logs -f"
        echo "  停止服务: docker-compose -f docker-compose.prod.yml down"
        echo "  重启服务: docker-compose -f docker-compose.prod.yml restart"
    fi
}

# 主流程
main() {
    echo -e "${GREEN}开始 MoneyFlow 生产环境部署...${NC}"
    
    check_dependencies
    backup_existing
    build_app
    
    case $DEPLOY_TYPE in
        docker)
            deploy_docker
            ;;
        manual)
            deploy_manual
            ;;
        k8s)
            deploy_k8s
            ;;
        *)
            echo -e "${RED}不支持的部署类型: $DEPLOY_TYPE${NC}"
            exit 1
            ;;
    esac
    
    if [ "$DEPLOY_TYPE" != "manual" ]; then
        post_deploy_check
    fi
    
    show_deploy_info
}

# 执行主流程
main