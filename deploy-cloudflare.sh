#!/bin/bash

# MoneyFlow Cloudflare 部署脚本
# 支持 Cloudflare Pages 和 Workers 部署

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 默认配置
DEPLOY_TYPE="pages"
PROJECT_NAME="moneyflow-web"
DOMAIN=""
AUTO_DEPLOY=false
CREATE_HEADERS=true

# 显示帮助
show_help() {
    echo "MoneyFlow Cloudflare 部署脚本"
    echo ""
    echo "使用方法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  -t, --type TYPE       部署类型 (pages|workers|manual) [默认: pages]"
    echo "  -p, --project NAME    项目名称 [默认: moneyflow-web]"
    echo "  -d, --domain DOMAIN   自定义域名"
    echo "  -a, --auto           自动部署 (需要 wrangler 登录)"
    echo "  --no-headers         不创建 _headers 文件"
    echo "  -h, --help           显示帮助信息"
    echo ""
    echo "部署类型说明:"
    echo "  pages    - Cloudflare Pages 自动部署"
    echo "  workers  - Cloudflare Workers 部署"
    echo "  manual   - 创建手动上传包"
    echo ""
    echo "示例:"
    echo "  $0 -t pages -p my-moneyflow -a"
    echo "  $0 -t manual"
    echo "  $0 -t workers -p moneyflow-api"
}

# 解析参数
while [[ $# -gt 0 ]]; do
    case $1 in
        -t|--type)
            DEPLOY_TYPE="$2"
            shift 2
            ;;
        -p|--project)
            PROJECT_NAME="$2"
            shift 2
            ;;
        -d|--domain)
            DOMAIN="$2"
            shift 2
            ;;
        -a|--auto)
            AUTO_DEPLOY=true
            shift
            ;;
        --no-headers)
            CREATE_HEADERS=false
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
    
    if ! command -v flutter &> /dev/null; then
        echo -e "${RED}错误: Flutter 未安装${NC}"
        exit 1
    fi
    
    if [ "$AUTO_DEPLOY" = true ] || [ "$DEPLOY_TYPE" = "workers" ]; then
        if ! command -v wrangler &> /dev/null; then
            echo -e "${YELLOW}安装 Wrangler CLI...${NC}"
            npm install -g wrangler
        fi
        
        # 检查登录状态
        if ! wrangler whoami &> /dev/null; then
            echo -e "${YELLOW}请先登录 Cloudflare:${NC}"
            wrangler login
        fi
    fi
}

# 构建 Flutter 应用
build_flutter() {
    echo -e "${YELLOW}构建 Flutter Web 应用...${NC}"
    
    cd moneyflow_flutter
    
    # 清理并构建
    flutter clean
    flutter pub get
    flutter build web --release --web-renderer canvaskit
    
    echo -e "${GREEN}Flutter 构建完成${NC}"
    cd ..
}

# 创建 Cloudflare 配置文件
create_cf_config() {
    if [ "$CREATE_HEADERS" = true ]; then
        echo -e "${YELLOW}创建 Cloudflare 配置文件...${NC}"
        
        # 创建 _headers 文件
        cat > moneyflow_flutter/build/web/_headers << 'EOF'
/*
  X-Frame-Options: DENY
  X-Content-Type-Options: nosniff
  X-XSS-Protection: 1; mode=block
  Referrer-Policy: strict-origin-when-cross-origin
  Permissions-Policy: camera=(), microphone=(), geolocation=()

/assets/*
  Cache-Control: public, max-age=31536000, immutable

/*.js
  Cache-Control: public, max-age=31536000, immutable

/*.css
  Cache-Control: public, max-age=31536000, immutable

/*.wasm
  Cache-Control: public, max-age=31536000, immutable
  Content-Type: application/wasm

/index.html
  Cache-Control: public, max-age=0, must-revalidate

/manifest.json
  Cache-Control: public, max-age=86400

/flutter_service_worker.js
  Cache-Control: public, max-age=0, must-revalidate
EOF

        # 创建 _redirects 文件 (SPA 支持)
        cat > moneyflow_flutter/build/web/_redirects << 'EOF'
# SPA 路由支持
/*    /index.html   200

# API 代理 (如果需要)
# /api/*  https://your-api-server.com/api/:splat  200
EOF

        echo "✓ 配置文件已创建"
    fi
}

# Pages 部署
deploy_pages() {
    echo -e "${YELLOW}部署到 Cloudflare Pages...${NC}"
    
    if [ "$AUTO_DEPLOY" = true ]; then
        # 自动部署
        cd moneyflow_flutter/build/web
        
        echo "使用 Wrangler 部署到 Pages..."
        wrangler pages publish . --project-name="$PROJECT_NAME"
        
        cd ../../..
        
        echo -e "${GREEN}自动部署完成!${NC}"
        echo "访问地址: https://$PROJECT_NAME.pages.dev"
        
    else
        # 手动部署包
        echo "创建手动部署包..."
        cd moneyflow_flutter/build/web
        
        # 创建部署包
        zip -r "../../cloudflare-pages-deploy.zip" .
        cd ../../..
        
        echo -e "${GREEN}部署包已创建: moneyflow_flutter/cloudflare-pages-deploy.zip${NC}"
        echo ""
        echo "手动部署步骤:"
        echo "1. 访问 https://dash.cloudflare.com"
        echo "2. 选择 Pages → Create a project → Upload assets"
        echo "3. 上传 cloudflare-pages-deploy.zip"
        echo "4. 设置项目名称: $PROJECT_NAME"
    fi
}

# Workers 部署
deploy_workers() {
    echo -e "${YELLOW}部署到 Cloudflare Workers...${NC}"
    
    # 创建 Workers 项目目录
    WORKER_DIR="moneyflow-worker"
    
    if [ ! -d "$WORKER_DIR" ]; then
        echo "创建 Workers 项目..."
        mkdir -p "$WORKER_DIR/src"
        
        # 创建 wrangler.toml
        cat > "$WORKER_DIR/wrangler.toml" << EOF
name = "$PROJECT_NAME"
main = "src/index.js"
compatibility_date = "2024-01-01"

[site]
bucket = "../moneyflow_flutter/build/web"

[vars]
ENVIRONMENT = "production"
EOF

        # 创建 Worker 脚本
        cat > "$WORKER_DIR/src/index.js" << 'EOF'
import { getAssetFromKV, mapRequestToAsset } from '@cloudflare/kv-asset-handler'

addEventListener('fetch', event => {
  event.respondWith(handleRequest(event.request))
})

async function handleRequest(request) {
  const options = {
    // 缓存配置
    cacheControl: {
      browserTTL: null,
      edgeTTL: 2 * 60 * 60 * 24, // 2 days
      bypassCache: false,
    },
  }

  try {
    const url = new URL(request.url)
    
    // 处理 CORS 预检请求
    if (request.method === 'OPTIONS') {
      return new Response(null, {
        headers: {
          'Access-Control-Allow-Origin': '*',
          'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
          'Access-Control-Allow-Headers': 'Content-Type, Authorization',
        },
      })
    }
    
    // API 代理 (如果需要)
    if (url.pathname.startsWith('/api/')) {
      // 这里可以添加 API 代理逻辑
      return new Response('API endpoint', { status: 200 })
    }
    
    // 静态资源处理
    if (url.pathname.match(/\.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot|wasm)$/)) {
      return await getAssetFromKV(event, options)
    }
    
    // SPA 路由支持 - 所有其他请求返回 index.html
    const modifiedRequest = mapRequestToAsset(request, {
      mapRequestToAsset: req => {
        const url = new URL(req.url)
        if (!url.pathname.includes('.')) {
          url.pathname = '/index.html'
        }
        return new Request(url.toString(), req)
      }
    })
    
    return await getAssetFromKV(event, {
      ...options,
      mapRequestToAsset: modifiedRequest
    })

  } catch (e) {
    // 错误处理 - 返回 index.html
    try {
      let notFoundResponse = await getAssetFromKV(event, {
        mapRequestToAsset: req => new Request(`${new URL(req.url).origin}/index.html`, req),
      })

      return new Response(notFoundResponse.body, {
        ...notFoundResponse,
        status: 200,
      })
    } catch (e) {}

    return new Response(e.message || e.toString(), { status: 500 })
  }
}
EOF

        # 创建 package.json
        cat > "$WORKER_DIR/package.json" << EOF
{
  "name": "$PROJECT_NAME",
  "version": "1.0.0",
  "description": "MoneyFlow Cloudflare Worker",
  "main": "src/index.js",
  "scripts": {
    "deploy": "wrangler publish"
  },
  "dependencies": {
    "@cloudflare/kv-asset-handler": "^0.3.0"
  }
}
EOF
    fi
    
    # 安装依赖并部署
    cd "$WORKER_DIR"
    
    if [ ! -d "node_modules" ]; then
        npm install
    fi
    
    echo "部署 Worker..."
    wrangler publish
    
    cd ..
    
    echo -e "${GREEN}Workers 部署完成!${NC}"
    echo "访问地址: https://$PROJECT_NAME.your-subdomain.workers.dev"
}

# 手动部署包
create_manual_package() {
    echo -e "${YELLOW}创建手动部署包...${NC}"
    
    cd moneyflow_flutter/build/web
    
    # 创建不同格式的部署包
    zip -r "../../cloudflare-manual-deploy.zip" .
    tar -czf "../../cloudflare-manual-deploy.tar.gz" .
    
    cd ../../..
    
    echo -e "${GREEN}手动部署包已创建:${NC}"
    echo "  ZIP 格式: moneyflow_flutter/cloudflare-manual-deploy.zip"
    echo "  TAR.GZ 格式: moneyflow_flutter/cloudflare-manual-deploy.tar.gz"
    echo ""
    echo -e "${BLUE}部署选项:${NC}"
    echo "1. Cloudflare Pages (推荐):"
    echo "   - 访问 https://dash.cloudflare.com"
    echo "   - Pages → Create project → Upload assets"
    echo "   - 上传 ZIP 文件"
    echo ""
    echo "2. 其他静态托管服务:"
    echo "   - Netlify: 拖拽 ZIP 文件"
    echo "   - Vercel: 解压后使用 vercel 命令"
    echo "   - GitHub Pages: 推送到 gh-pages 分支"
}

# 显示部署结果
show_result() {
    echo ""
    echo -e "${GREEN}🎉 部署完成!${NC}"
    echo ""
    echo "部署信息:"
    echo "  类型: $DEPLOY_TYPE"
    echo "  项目: $PROJECT_NAME"
    echo "  时间: $(date)"
    
    if [ -n "$DOMAIN" ]; then
        echo "  域名: $DOMAIN"
    fi
    
    echo ""
    echo "访问地址:"
    
    case $DEPLOY_TYPE in
        pages)
            if [ "$AUTO_DEPLOY" = true ]; then
                echo "  Cloudflare Pages: https://$PROJECT_NAME.pages.dev"
            else
                echo "  部署后访问: https://$PROJECT_NAME.pages.dev"
            fi
            ;;
        workers)
            echo "  Cloudflare Workers: https://$PROJECT_NAME.your-subdomain.workers.dev"
            ;;
        manual)
            echo "  根据选择的托管服务而定"
            ;;
    esac
    
    if [ -n "$DOMAIN" ]; then
        echo "  自定义域名: https://$DOMAIN"
    fi
    
    echo ""
    echo "后续步骤:"
    echo "1. 测试所有功能"
    echo "2. 配置自定义域名 (可选)"
    echo "3. 设置 DNS 记录"
    echo "4. 配置 SSL 证书 (自动)"
}

# 主流程
main() {
    echo -e "${GREEN}开始 MoneyFlow Cloudflare 部署...${NC}"
    echo "部署类型: $DEPLOY_TYPE"
    echo "项目名称: $PROJECT_NAME"
    echo ""
    
    check_dependencies
    build_flutter
    create_cf_config
    
    case $DEPLOY_TYPE in
        pages)
            deploy_pages
            ;;
        workers)
            deploy_workers
            ;;
        manual)
            create_manual_package
            ;;
        *)
            echo -e "${RED}不支持的部署类型: $DEPLOY_TYPE${NC}"
            exit 1
            ;;
    esac
    
    show_result
}

# 执行主流程
main