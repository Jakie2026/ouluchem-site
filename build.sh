#!/usr/bin/env bash
# 只做「白名单组装」：把要发布的站点文件复制到 dist/。
# 不部署、不需要凭证，Cloudflare / GitHub Actions 的 build 步骤都调用它。
set -euo pipefail

SRC=(index.html 404.html privacy.html robots.txt sitemap.xml _headers)
rm -rf dist && mkdir -p dist

for f in "${SRC[@]}"; do
  [ -f "$f" ] && cp "$f" dist/
done

# 改版后若出现目录，自动带上（现在还没有，不会报错）
[ -d assets ] && cp -r assets dist/
[ -d products ] && cp -r products dist/

# CNAME / wrangler.toml / .git / dns / *.md 等一律不进 dist，不会上 CDN
echo "dist/ 内容："
find dist -type f | sort
