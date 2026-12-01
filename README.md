# ouluchem.com — 站点源码与发布手册

**当前托管：Cloudflare Workers（`ouluchem-site`），GitHub Pages 作为回滚保留。**
**迁移已完成并验收，NS 已切换，Zone 已 `active`。** 详见 `dns/DNS-切换清单.md`。
最后核验：2026-12-01

---

## 这个仓库是什么

一份可以随时搬走的**纯静态站点**：4 个文本文件 + 1 个构建脚本 + 1 个托管配置。
没有数据库、没有后台、没有编译依赖、没有平台私有格式。

```bash
git clone https://github.com/Jakie2026/ouluchem-site.git
cd ouluchem-site
bash build.sh          # 生成 dist/，4 个文件
npx wrangler deploy    # 或者是上传到任何静态托管
```

换任何一台电脑、任何一家托管，内容都不会丢。**这个仓库就是全部。**

---

## 现状（实测）

| 项 | 状态 |
| :-- | :-- |
| 托管 | Cloudflare Workers 静态资源，项目名 `ouluchem-site` |
| 部署方式 | Cloudflare 已连接本仓库，**push 到 `main` 自动构建部署** |
| 构建命令 | `bash build.sh`（白名单组装 `dist/`，纯复制，无凭证） |
| 活跃版本 | `1e33a20d`，traffic 100% |
| 自定义域 | `www.ouluchem.com` + `ouluchem.com`，均为 Worker / Proxied |
| 根域跳转 | Cloudflare Redirect Rule `root-to-www`：`ouluchem.com/*` → 301 → `www.ouluchem.com/${1}` |
| 强制 HTTPS | Always Use HTTPS 已开启 |
| DNS | 12 条已在 Cloudflare Zone 建好；**NS 已切换为 `coraline.ns.cloudflare.com` / `mario.ns.cloudflare.com`，Zone 状态 `active`** |
| 邮件 | 阿里企业邮，MX / SPF / DKIM / DMARC / mail / smtp / imap / pop3 共 8 条，DNS only 原样保留 |
| 回滚 | GitHub Pages 仍开启，`CNAME` 文件仍指向 `www.ouluchem.com` |

> **迁移已完成并验收**：2026-12-01 全链路实测通过——`www.ouluchem.com` 返回 `200` 且 `server: cloudflare`，
> Universal SSL（Let's Encrypt）已签发，根域 301 跳 www，http→https 生效，
> 页面内容与迁移前逐字节一致，邮件四条验证记录均随迁。

## 目录结构

```
ouluchem-site/
├── index.html        # 单文件站点，样式/图标/交互全部内联
├── 404.html          # 品牌化 404
├── robots.txt        # 放行全站 + 指向 sitemap
├── sitemap.xml       # 单页 sitemap
├── build.sh          # 白名单组装 dist/（Cloudflare 构建命令就是它）
├── deploy.sh         # 本地手动部署（需要自己填 API Token）
├── wrangler.toml     # Workers 静态资源配置，只发布 dist/
├── CNAME             # www.ouluchem.com —— 只给 GitHub Pages 回滚用，不进 dist
├── dns/              # 现网 DNS 全量快照 + 切换核对清单
└── MIGRATION.md      # 迁移全过程记录（含回滚预案）
```

**为什么只发布 4 个文件**：`build.sh` 用的是白名单——只复制
`index.html`、`404.html`、`robots.txt`、`sitemap.xml` 进 `dist/`。
所以 `CNAME`、`wrangler.toml`、`dns/`、`*.md`、`.git` **永远不会出现在公网上**。

## 日常发布

改完 `index.html`，然后：

```bash
git add -A
git commit -m "update copy"
git push
```

推上去之后 Cloudflare 自动构建（约 30–40 秒），Deployments 页会出现新版本，
状态 `Ready` 才算成功。实测三次推送，构建耗时 33s / 39s / 37s。

## 验收清单

```
https://www.ouluchem.com/            -> 200，22,873 B
https://www.ouluchem.com/robots.txt  -> 200，70 B
https://www.ouluchem.com/sitemap.xml -> 200，268 B
https://www.ouluchem.com/nope        -> 404 + 自定义页
https://ouluchem.com/                -> 301 -> https://www.ouluchem.com
http://www.ouluchem.com/             -> 301 -> https://
```

以上六项已于 2026-12-01 全部实测通过，第 1 条响应头为 `server: cloudflare`。

## 回滚（三档，从轻到重）

1. **Cloudflare 控制台**：Deployments 页选上一个 `Ready` 版本 → Rollback。秒级。
2. **Git revert**：`git revert <坏提交> && git push`，自动重新部署。分钟级。
3. **退回 GitHub Pages**：把阿里云 NS 改回 `dns11/dns12.hichina.com`。
   `CNAME` 文件一直在仓库里，GitHub Pages 的自定义域名绑定没断。

## 关于 Surge（历史，已彻底退出）

更早由 Surge 托管，`www` CNAME 指向 `geo.surge.world`。退出的原因：
控制台 GitHub OAuth 登录失效返回 404、项目子域 `ouluchem.surge.sh` 返回 403、
`geo.surge.world` 本身只是地理路由落点、不含内容。

仓库里遗留的 `Deploy to Surge` 工作流**已删除**——它每次 push 都失败，
而且一旦 `SURGE_TOKEN` 仍有效，可能在 NS 切换后把站点抢回 Surge。

## 待办（内容侧，与托管无关）

迁移验收通过、稳定跑一周后再动，**迁移期不动内容**。

1. 邮箱从 `276280900@qq.com` 换成 `sales@ouluchem.com`（**先确认该地址真的建过**）
2. 补电话 / WhatsApp / 可寄件地址
3. 英文名与工商登记统一（工商登记为 `Nantong 0-Green Co., Ltd.`，站上写 `Nantong Oulu Chemical Trading Co., Ltd.`）
4. 产品页：CAS、规格、包装、MOQ，至少 3–5 个
5. 提交 Google Search Console + 百度站长

> 询盘表单要外挂（Worker + 邮件 API + Turnstile），静态托管本身跑不了服务端逻辑。
