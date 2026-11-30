#!/usr/bin/env bash
# 本地或 CI 的「组装 + 部署」。需要 CLOUDFLARE_API_TOKEN 环境变量。
set -euo pipefail
bash build.sh
npx wrangler deploy
