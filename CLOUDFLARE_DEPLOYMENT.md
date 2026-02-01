# 🌐 Cloudflare Pages & Workers 部署指南

## 📋 概述

Cloudflare Pages 是理想的 Flutter Web 部署平台，提供：
- 免费静态网站托管
- 全球 CDN 加速
- 自动 HTTPS
- Git 集成自动部署
- 自定义域名支持
- 边缘计算功能

## 🚀 方案一：Cloudflare Pages 部署

### 1. 准备工作

确保你有：
- Cloudflare 账户
- GitHub/GitLab 仓库
- 已构建的 Flutter Web 应用

### 2. 通过 Git 自动部署

#### 步骤 1: 推送代码到 Git 仓库
```bash
# 确保代码已提交
git add .
git commit -m "准备 Cloudflare Pages 部署"
git push origin main
```

#### 步骤 2: 连接 Cloudflare Pages
1. 登录 [Cloudflare Dashboard](https://dash.cloudflare.com)
2. 选择 "Pages" → "Create a project"
3. 连接你的 Git 仓库
4. 选择 MoneyFlow 项目

#### 步骤 3: 配置构建设置
```yaml
# 构建配置
Framework preset: None
Build command: cd moneyflow_flutter && flutter build web --release --web-renderer canvaskit
Build output directory: moneyflow_flutter/build/web
Root directory: /
```

#### 步骤 4: 环境变量设置
在 Cloudflare Pages 设置中添加：
```
FLUTTER_WEB=true
NODE_VERSION=18
```

### 3. 手动上传部署

如果不想使用 Git 集成：

1. 构建应用：
```bash
cd moneyflow_flutter
flutter build web --release --web-renderer canvaskit
```

2. 压缩构建文件：
```bash
cd build/web
zip -r moneyflow-web.zip .
```

3. 在 Cloudflare Pages 中选择 "Upload assets"
4. 上传 zip 文件

### 4. 自定义域名配置

1. 在 Pages 项目设置中选择 "Custom domains"
2. 添加你的域名
3. 按照提示配置 DNS 记录

## 🔧 方案二：Cloudflare Workers 部署

### 1. 安装 Wrangler CLI

```bash
npm install -g wrangler
wrangler login
```

### 2. 创建 Workers 项目

```bash
mkdir moneyflow-worker
cd moneyflow-worker
wrangler init
```

### 3. 配置 wrangler.toml

```toml
name = "moneyflow-web"
main = "src/index.js"
compatibility_date = "2024-01-01"

[site]
bucket = "../moneyflow_flutter/build/web"

[[kv_namespaces]]
binding = "CACHE"
id = "your-kv-namespace-id"
preview_id = "your-preview-kv-namespace-id"

[vars]
ENVIRONMENT = "production"
```

### 4. 创建 Worker 脚本

```javascript
// src/index.js
import { getAssetFromKV, mapRequestToAsset } from '@cloudflare/kv-asset-handler'

addEventListener('fetch', event => {
  event.respondWith(handleRequest(event.request))
})

async function handleRequest(request) {
  const options = {}

  try {
    // 处理 SPA 路由
    if (request.method === 'GET') {
      const url = new URL(request.url)
      
      // 如果是 API 请求，代理到后端
      if (url.pathname.startsWith('/api/')) {
        return fetch(request)
      }
      
      // 静态资源直接返回
      if (url.pathname.match(/\.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot|wasm)$/)) {
        return await getAssetFromKV(event, options)
      }
      
      // SPA 路由重写到 index.html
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
    }

    return await getAssetFromKV(event, options)
  } catch (e) {
    // 如果资源不存在，返回 index.html (SPA 支持)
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
```

### 5. 部署到 Workers

```bash
# 构建 Flutter 应用
cd ../moneyflow_flutter
flutter build web --release --web-renderer canvaskit

# 部署 Worker
cd ../moneyflow-worker
wrangler publish
```

## 🔄 方案三：混合部署 (Pages + Workers)

### 1. Pages 托管静态文件

使用 Cloudflare Pages 托管 Flutter Web 应用

### 2. Workers 处理 API

创建 Worker 来处理 API 请求和服务器端逻辑：

```javascript
// api-worker.js
export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url)
    
    // CORS 处理
    const corsHeaders = {
      'Access-Control-Allow-Origin': 'https://your-pages-domain.pages.dev',
      'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    }
    
    if (request.method === 'OPTIONS') {
      return new Response(null, { headers: corsHeaders })
    }
    
    // API 路由处理
    if (url.pathname.startsWith('/api/')) {
      // 代理到你的后端 API
      const apiUrl = `https://your-backend-api.com${url.pathname}`
      const response = await fetch(apiUrl, {
        method: request.method,
        headers: request.headers,
        body: request.body,
      })
      
      const newResponse = new Response(response.body, response)
      Object.entries(corsHeaders).forEach(([key, value]) => {
        newResponse.headers.set(key, value)
      })
      
      return newResponse
    }
    
    return new Response('Not Found', { status: 404 })
  }
}
```

## 📁 自动化部署脚本

创建 Cloudflare 部署脚本：

```bash
#!/bin/bash
# deploy-cloudflare.sh

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

DEPLOY_TYPE="pages"  # pages 或 workers
PROJECT_NAME="moneyflow-web"

show_help() {
    echo "Cloudflare 部署脚本"
    echo ""
    echo "使用方法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  -t, --type TYPE       部署类型 (pages|workers) [默认: pages]"
    echo "  -p, --project NAME    项目名称 [默认: moneyflow-web]"
    echo "  -h, --help           显示帮助"
}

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
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo "未知选项: $1"
            show_help
            exit 1
            ;;
    esac
done

echo -e "${GREEN}开始 Cloudflare 部署...${NC}"
echo "部署类型: $DEPLOY_TYPE"
echo "项目名称: $PROJECT_NAME"

# 构建 Flutter 应用
echo -e "${YELLOW}构建 Flutter Web 应用...${NC}"
cd moneyflow_flutter
flutter clean
flutter pub get
flutter build web --release --web-renderer canvaskit
cd ..

if [ "$DEPLOY_TYPE" = "pages" ]; then
    echo -e "${YELLOW}部署到 Cloudflare Pages...${NC}"
    
    # 检查是否安装了 wrangler
    if ! command -v wrangler &> /dev/null; then
        echo "安装 Wrangler CLI..."
        npm install -g wrangler
    fi
    
    # 部署到 Pages
    cd moneyflow_flutter/build/web
    wrangler pages publish . --project-name="$PROJECT_NAME"
    
elif [ "$DEPLOY_TYPE" = "workers" ]; then
    echo -e "${YELLOW}部署到 Cloudflare Workers...${NC}"
    
    # 创建 Workers 项目（如果不存在）
    if [ ! -d "moneyflow-worker" ]; then
        mkdir moneyflow-worker
        cd moneyflow-worker
        wrangler init --yes
        cd ..
    fi
    
    # 部署 Worker
    cd moneyflow-worker
    wrangler publish
fi

echo -e "${GREEN}部署完成!${NC}"
echo ""
echo "访问地址:"
echo "  Cloudflare 域名: https://$PROJECT_NAME.pages.dev"
echo "  自定义域名: 在 Cloudflare Dashboard 中配置"
```

## 🔧 配置文件

### _headers 文件 (Pages)

在 `moneyflow_flutter/build/web/` 目录创建 `_headers` 文件：

```
/*
  X-Frame-Options: DENY
  X-Content-Type-Options: nosniff
  X-XSS-Protection: 1; mode=block
  Referrer-Policy: strict-origin-when-cross-origin

/assets/*
  Cache-Control: public, max-age=31536000, immutable

/*.js
  Cache-Control: public, max-age=31536000, immutable

/*.css
  Cache-Control: public, max-age=31536000, immutable

/index.html
  Cache-Control: public, max-age=0, must-revalidate
```

### _redirects 文件 (SPA 支持)

```
/*    /index.html   200
```

## 🚀 快速开始

### 1. 最简单的方式 - Pages 手动上传

```bash
# 构建应用
cd moneyflow_flutter
flutter build web --release --web-renderer canvaskit

# 创建部署包
cd build/web
zip -r moneyflow-cloudflare.zip .

# 上传到 Cloudflare Pages Dashboard
```

### 2. 自动化部署

```bash
# 给脚本执行权限
chmod +x deploy-cloudflare.sh

# 部署到 Pages
./deploy-cloudflare.sh -t pages -p moneyflow-web

# 或部署到 Workers
./deploy-cloudflare.sh -t workers -p moneyflow-api
```

## 💡 优势

### Cloudflare Pages
- ✅ 免费托管
- ✅ 全球 CDN
- ✅ 自动 HTTPS
- ✅ Git 集成
- ✅ 预览部署
- ✅ 自定义域名

### Cloudflare Workers
- ✅ 边缘计算
- ✅ API 代理
- ✅ 服务器端逻辑
- ✅ KV 存储
- ✅ 低延迟

## 📊 性能优化

1. **启用 Brotli 压缩** (自动)
2. **全球 CDN 缓存** (自动)
3. **HTTP/3 支持** (自动)
4. **图片优化** (可选)

## 🔒 安全特性

- 自动 DDoS 防护
- Web Application Firewall
- Bot 管理
- 速率限制

## 💰 费用

- **Pages**: 免费 (500 builds/month)
- **Workers**: 免费 (100,000 requests/day)
- **自定义域名**: 免费
- **SSL 证书**: 免费

选择 Cloudflare Pages 是最简单的开始方式！