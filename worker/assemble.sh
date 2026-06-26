#!/usr/bin/env bash
# 组装 Worker 的静态资源目录 public/：
#   public/        ← Flutter web 构建产物（根路径 /）
#   public/cfg/    ← Admin 后台（/cfg）
# API 由 Worker 脚本处理 /api/*，不在静态资源里。
set -e
cd "$(dirname "$0")"

FLUTTER_WEB="../moneyflow_flutter/build/web"
ADMIN="../admin"

if [ ! -f "$FLUTTER_WEB/index.html" ]; then
  echo "❌ 未找到 Flutter web 构建产物：$FLUTTER_WEB"
  echo "   请先在 moneyflow_flutter/ 运行：flutter build web --release"
  exit 1
fi

rm -rf public
mkdir -p public/cfg

# Flutter web → 根目录
cp -R "$FLUTTER_WEB/." public/
# Admin → /cfg
cp "$ADMIN/index.html" "$ADMIN/app.js" public/cfg/

# ── 禁用 service worker 注册 ──────────────────────────────────
# Flutter 默认在 flutter_bootstrap.js 里注册 SW，会长期缓存旧版 main.dart.js，
# 导致发版后老用户看到旧代码/旧图标。去掉 serviceWorkerSettings 即不再注册。
# 配合 web/index.html 里的自愈脚本（注销历史 SW），彻底解决缓存问题。
if [ -f public/flutter_bootstrap.js ]; then
  python3 - <<'PY'
import re
p = 'public/flutter_bootstrap.js'
s = open(p).read()
s = re.sub(r'_flutter\.loader\.load\(\{.*?\}\);',
           '_flutter.loader.load({});', s, flags=re.DOTALL)
open(p, 'w').write(s)
print('  service worker 注册已移除')
PY
fi

# 清理无用文件
find public -name '.DS_Store' -delete 2>/dev/null || true

echo "✅ 组装完成：public/ 共 $(find public -type f | wc -l | tr -d ' ') 个文件"
echo "   /     → Flutter web"
echo "   /cfg  → Admin"
