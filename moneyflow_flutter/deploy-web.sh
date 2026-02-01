#!/bin/bash

# Flutter Web 部署脚本
# 使用方法: ./deploy-web.sh [选项]

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 默认配置
RENDERER="html"
BASE_HREF="/"
BUILD_MODE="release"
DEPLOY_TYPE=""

# 显示帮助信息
show_help() {
    echo "Flutter Web 部署脚本"
    echo ""
    echo "使用方法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  -r, --renderer RENDERER    Web渲染器 (html|canvaskit) [默认: html]"
    echo "  -b, --base-href PATH       基础路径 [默认: /]"
    echo "  -m, --mode MODE           构建模式 (debug|release) [默认: release]"
    echo "  -d, --deploy TYPE         部署类型 (github|netlify|firebase|docker)"
    echo "  -h, --help                显示此帮助信息"
    echo ""
    echo "示例:"
    echo "  $0                        # 基本构建"
    echo "  $0 -r canvaskit          # 使用 CanvasKit 渲染器"
    echo "  $0 -b /moneyflow/         # 部署到子目录"
    echo "  $0 -d github              # 构建并部署到 GitHub Pages"
}

# 解析命令行参数
while [[ $# -gt 0 ]]; do
    case $1 in
        -r|--renderer)
            RENDERER="$2"
            shift 2
            ;;
        -b|--base-href)
            BASE_HREF="$2"
            shift 2
            ;;
        -m|--mode)
            BUILD_MODE="$2"
            shift 2
            ;;
        -d|--deploy)
            DEPLOY_TYPE="$2"
            shift 2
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

# 检查 Flutter 是否安装
if ! command -v flutter &> /dev/null; then
    echo -e "${RED}错误: Flutter 未安装或不在 PATH 中${NC}"
    exit 1
fi

echo -e "${GREEN}开始 Flutter Web 部署...${NC}"
echo "渲染器: $RENDERER"
echo "基础路径: $BASE_HREF"
echo "构建模式: $BUILD_MODE"

# 清理之前的构建
echo -e "${YELLOW}清理之前的构建...${NC}"
flutter clean

# 获取依赖
echo -e "${YELLOW}获取依赖...${NC}"
flutter pub get

# 构建 Web 版本
echo -e "${YELLOW}构建 Web 版本...${NC}"
BUILD_CMD="flutter build web --$BUILD_MODE --web-renderer $RENDERER"

if [ "$BASE_HREF" != "/" ]; then
    BUILD_CMD="$BUILD_CMD --base-href $BASE_HREF"
fi

echo "执行命令: $BUILD_CMD"
eval $BUILD_CMD

if [ $? -eq 0 ]; then
    echo -e "${GREEN}构建成功!${NC}"
    echo "构建文件位于: build/web/"
else
    echo -e "${RED}构建失败!${NC}"
    exit 1
fi

# 部署处理
case $DEPLOY_TYPE in
    github)
        echo -e "${YELLOW}准备部署到 GitHub Pages...${NC}"
        if [ ! -d ".git" ]; then
            echo -e "${RED}错误: 不是 Git 仓库${NC}"
            exit 1
        fi
        
        # 检查是否有 gh-pages 分支
        if ! git show-ref --verify --quiet refs/heads/gh-pages; then
            echo "创建 gh-pages 分支..."
            git checkout --orphan gh-pages
            git rm -rf .
            git commit --allow-empty -m "Initial gh-pages commit"
            git checkout main
        fi
        
        # 复制构建文件到临时目录
        cp -r build/web /tmp/web-deploy
        
        # 切换到 gh-pages 分支并更新
        git checkout gh-pages
        rm -rf *
        cp -r /tmp/web-deploy/* .
        rm -rf /tmp/web-deploy
        
        # 提交并推送
        git add .
        git commit -m "Deploy web build $(date)"
        git push origin gh-pages
        git checkout main
        
        echo -e "${GREEN}已部署到 GitHub Pages!${NC}"
        ;;
        
    netlify)
        echo -e "${YELLOW}准备 Netlify 部署...${NC}"
        echo "请将 build/web/ 目录拖拽到 Netlify 或使用 Netlify CLI:"
        echo "  npm install -g netlify-cli"
        echo "  cd build/web"
        echo "  netlify deploy --prod"
        ;;
        
    firebase)
        echo -e "${YELLOW}准备 Firebase 部署...${NC}"
        if ! command -v firebase &> /dev/null; then
            echo "请先安装 Firebase CLI:"
            echo "  npm install -g firebase-tools"
            exit 1
        fi
        
        # 检查 firebase.json 是否存在
        if [ ! -f "firebase.json" ]; then
            echo "初始化 Firebase 项目..."
            firebase init hosting
        fi
        
        echo "部署到 Firebase..."
        firebase deploy
        echo -e "${GREEN}已部署到 Firebase Hosting!${NC}"
        ;;
        
    docker)
        echo -e "${YELLOW}构建 Docker 镜像...${NC}"
        
        # 创建 Dockerfile
        cat > Dockerfile << EOF
FROM nginx:alpine
COPY build/web /usr/share/nginx/html
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
EOF
        
        # 构建镜像
        docker build -t moneyflow-web .
        
        echo -e "${GREEN}Docker 镜像构建完成!${NC}"
        echo "运行容器:"
        echo "  docker run -p 8080:80 moneyflow-web"
        ;;
        
    "")
        echo -e "${GREEN}构建完成! 构建文件在 build/web/ 目录${NC}"
        echo ""
        echo "本地测试:"
        echo "  cd build/web"
        echo "  python -m http.server 8000"
        echo "  # 或"
        echo "  npx serve ."
        echo ""
        echo "部署选项:"
        echo "  ./deploy-web.sh -d github    # GitHub Pages"
        echo "  ./deploy-web.sh -d netlify   # Netlify"
        echo "  ./deploy-web.sh -d firebase  # Firebase"
        echo "  ./deploy-web.sh -d docker    # Docker"
        ;;
esac

echo -e "${GREEN}部署脚本执行完成!${NC}"