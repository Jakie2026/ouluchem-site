# ouluchem.com — 站点源码与发布手册

**当前托管：GitHub Pages（Surge 已停用）**
最后核验：2026-11-30

## 现状（实测）

| 项 | 状态 |
| :-- | :-- |
| 托管 | GitHub Pages，`server: GitHub.com`（Fastly CDN） |
| www 解析 | CNAME → `jakie2026.github.io` |
| 根域 | A → `185.199.108.153` / `109` / `110` / `111` |
| 根域跳转 | `https://ouluchem.com` → 301 → `https://www.ouluchem.com`（Pages 自动） |
| 证书 | Pages 自动签发，状态 approved |
| 强制 HTTPS | `https_enforced = true` |
| 压缩 | gzip，22,873 B → 7,555 B |
| 自定义 404 | 生效（`custom_404`，`404.html`） |
| MX | 阿里企业邮，未受影响 |

## 目录结构

```
ouluchem-site/
├── index.html        # 单文件站点，样式/图标/交互全部内联
├── 404.html          # 品牌化 404
├── robots.txt        # 放行全站 + 指向 sitemap
├── sitemap.xml       # 单页 sitemap
├── CNAME             # www.ouluchem.com（Pages 自定义域名）
└── .github/workflows/deploy.yml   # 遗留：Surge 发布用，已停用，可删
```

## 日常发布

改完直接推 main，Pages 自动构建（约 30–60 秒）：

```powershell
cd ouluchem-site
git add -A
git commit -m "update copy"
git push
```

查看构建状态：

```powershell
& "$env:LOCALAPPDATA\Programs\GitHub CLI\bin\gh.exe" api repos/Jakie2026/ouluchem-site/pages/builds/latest --jq .status
```

## 验收清单

```
https://www.ouluchem.com/            -> 200
https://www.ouluchem.com/robots.txt  -> 200 (70 B)
https://www.ouluchem.com/sitemap.xml -> 200 (268 B)
https://www.ouluchem.com/nope        -> 404 + 自定义页
https://ouluchem.com/                -> 301 -> https://www.ouluchem.com
```

## 关于 Surge（历史）

原先由 Surge 托管，`www` CNAME 指向 `geo.surge.world`。该通道已弃用，原因：

- Surge 控制台登录不可用（GitHub OAuth 客户端失效返回 404；Google 通道网络不通）
- 项目子域名 `ouluchem.surge.sh` 已返回 403
- `geo.surge.world` 只是地理路由终点，浏览器打开会 301 到 surge.sh 官网，本身没有内容

彻底清理：删掉 `.github/workflows/deploy.yml`，并在 Surge 控制台 tear down 旧项目。

## 待办（内容侧，与托管无关）

1. 邮箱从 `276280900@qq.com` 换成 `sales@ouluchem.com`
2. 补电话 / WhatsApp / 可寄件地址
3. 英文名与工商登记统一（工商登记为 `Nantong 0-Green Co., Ltd.`，站上写 `Nantong Oulu Chemical Trading Co., Ltd.`）
4. 产品页：CAS、规格、包装、MOQ，至少 3–5 个
5. 提交 Google Search Console + 百度站长
