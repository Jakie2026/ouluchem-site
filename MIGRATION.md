# ouluchem.com 迁移到 Cloudflare — 操作手册

**起点已核实**：2026-11-30 实测 `https://www.ouluchem.com/` 返回 `server: GitHub.com`、
`x-fastly-request-id`、边缘 `japaneast`，内容 22,873 B。所以这次是 **GitHub Pages → Cloudflare Workers**。
（README 里"Surge 已停用"的说法与实测一致，Surge 是更早的历史状态。）

**本次迁移的原则：页面一个字不改。** 四个站点文件与线上逐字节一致，已在本地用 wrangler
跑通验证。改版是下一步的事，两者分开做，出问题时一眼能分清是谁的问题。

---

## 0. 交付物

| 文件 | 用途 |
| :-- | :-- |
| `ouluchem-cloudflare-migration.zip` | 完整仓库（含 git 历史）+ Cloudflare 配置，`git push` 即用 |
| `index.html` `404.html` `robots.txt` `sitemap.xml` | 与线上逐字节一致，未改动 |
| `wrangler.toml` | Workers 静态资源配置，只发布 `dist/` |
| `build.sh` | 组装 `dist/`（纯复制，无凭证）。Cloudflare 的构建命令填 `bash build.sh` |
| `deploy.sh` | 本地手动部署 |
| `dns/ouluchem.com.zone` | **现网 DNS 全量快照**，可直接在 Cloudflare 后台 Import |
| `dns/DNS-切换清单.md` | DNS 切换逐条核对表 + 邮件验收方法 |
| 本手册 | 按顺序做 |

> **DNS 已代为抓取**：2026-11-30 从权威 NS（`dns11/dns12.hichina.com`）导出的全部公网可见记录，
> 已写成 `dns/ouluchem.com.zone`。第 2 步不必再手工抄，直接导入后逐条核对即可。
> 但仍需去阿里云后台导出一次全量做比对（后台可能有公网查不到的记录）。

原 `deploy.yml`（Surge 遗留）已删除。

**关于 GitHub Actions 部署工作流**：最初准备过 `.github/workflows/deploy-cloudflare.yml`
（wrangler-action 路线），最终**没有采用**。因为 Workers 项目是通过
Cloudflare 后台的 **Connect GitHub** 建的，推送即自动部署，链路已经跑通
（实测 3 次 push → 3 次 `Ready`）。再加一个 Actions 工作流会形成**双重部署**，
需要往仓库里存 `CLOUDFLARE_API_TOKEN`，没必要多一份凭证。所以该文件已移除。

### ⚠️ 关于 `CNAME`：这个文件必须留着

`CNAME` **没有删除，是故意保留的**。原因是实测发现的：

```
GET https://jakie2026.github.io/ouluchem-site/
→ 301  location: https://www.ouluchem.com/
```

这说明 GitHub Pages 上已经绑定了自定义域名，绑定凭据就是仓库根目录的 `CNAME`。
**如果 force push 时把 `CNAME` 删掉，GitHub Pages 的自定义域名会立刻失效**，
`www.ouluchem.com` 的 CNAME 指向 `jakie2026.github.io` 会解析成 404 ——
你的回滚网就断了。

所以处理方式是：**`CNAME` 留在仓库里给 GitHub Pages 用，但用白名单排除在 Cloudflare 的部署产物之外**
（`deploy.sh` 和 `build.sh` 只复制 `index.html` / `404.html` / `robots.txt` / `sitemap.xml`，
本地实测 `/CNAME` 返回 404，确认不会被公开）。

这样两边共存：GitHub Pages 认这个文件，Cloudflare 不发布这个文件。

---

## 1. 先做三件不花钱的确认（10 分钟）

这三件任一为否，后面的努力都会打折。

1. **确认你能登录域名注册商后台**。NS 在那里改，登录不进去就什么都做不了。
   顺手上 2FA、看一眼域名转移锁（transfer lock）是否开启。
2. **确认 `sales@ouluchem.com` 是否真的存在**。MX 指向阿里企业邮只说明"这个域能收信"，
   不代表这个地址建过。从 Gmail 发一封测试信进去，收到才算数。
   （收不到就先别改，表单仍然发到 QQ 邮箱那封信。）
3. **把现在的线上文件存一份到本地**。浏览器另存即可。这是你的回滚底本。

---

## 2. 导出阿里云 DNS 记录（改 NS 之前必须做完）

Cloudflare 的自动扫描**抓不全**邮箱相关记录。漏一条 DKIM，你就发不出信。

在阿里云 DNS 控制台，把现有记录逐条抄下来核对，重点看这几类：

| 类型 | 关键点 |
| :-- | :-- |
| `MX` | 主机记录、优先级、目标（**实测为 `mx1/mx2/mx3.qiye.aliyun.com`，优先级 5/10/15**） |
| `TXT` (SPF) | 根域上的 `v=spf1 include:...`，**必须原样保留** |
| `TXT` (DKIM) | 形如 `selector._domainkey`，**selector 名字每家不同，数清楚有几条** |
| `TXT` (DMARC) | `_dmarc` 记录 |
| `A` / `CNAME` | `www` 等；`mail`、`smtp` 若有也记下 |
| `CAA` | 若有，限制证书颁发机构；迁移后要放行 Let's Encrypt / Google Trust |

**做法**：截图 + 文字各存一份。然后在 Cloudflare 逐条手工建，建完对着清单打勾。
不要指望"导入后 Cloudflare 会自动继承"——它不会。

> 提示：阿里云支持导出 zone 文件，若控制台有该按钮优先用导出，比截图可靠。

---

## 3. 在 Cloudflare 添加站点并核对记录

1. Cloudflare 控制台 → Add a site → 输入 `ouluchem.com` → 选 Free 计划。
2. 等它扫描完，**逐条核对**：把扫描结果和第 2 步的清单对比，
   缺的手工补，标错的改回来。**尤其 MX / SPF / DKIM / DMARC 四条必须齐全**。
3. 确认无误后再改 NS——顺序不能反。

---

## 4. 改 NS（真正的切换点）

在注册商后台，把 NS 改成 Cloudflare 给的两个地址（形如 `xxx.ns.cloudflare.com`）。

- 改之前 24 小时，把 NS 记录的 TTL 降到 300 秒（如果注册商允许），回滚更快。
- 改完后**立刻**测试收发信，别只看网站能不能打开：
  - 从 Gmail / QQ 各发一封到 `sales@ouluchem.com`，确认收到
  - 从 `sales@ouluchem.com` 发一封到 Gmail，确认到达且不进垃圾箱
  - 若发信失败，先查 DKIM / SPF 是否漏建，不要急着重装邮箱

DNS 生效通常几分钟到几小时。这期间网站仍由 GitHub Pages 提供服务（因为 `www` 的
CNAME 还指着 `jakie2026.github.io`，Cloudflare 只是接管解析），**站点不会中断**。

---

## 5. 部署到 Cloudflare Workers

**推荐路线：Cloudflare 直接连 GitHub 仓库。** 这样你只管 `git push`，构建和部署由 Cloudflare 做，
不需要把 API Token 交给任何第三方，也不用在本地装 Node。

### 5a. 在 Cloudflare 里连仓库

1. Cloudflare 控制台 → Compute (Workers) → Create an app → **Connect GitHub**。
2. 首次会跳 GitHub 授权，选 **Only select repositories** → 只勾 `Jakie2026/ouluchem-site`。
   （最小权限，别选 All repositories。授权随时可在 GitHub → Settings → Applications 撤销。）
3. 回到 Cloudflare，选仓库 `ouluchem-site`，分支 `main`。
4. **构建命令填 `bash build.sh`**，部署命令留默认（`npx wrangler deploy`）。
   > 这一步不能空着。`wrangler.toml` 指向 `./dist`，而仓库里没有 `dist` 目录——
   > 不跑 `build.sh` 会直接报找不到 assets 目录。
5. 保存，等第一次构建。成功后页面会给一个 `https://ouluchem-site.<子域>.workers.dev` 地址。

### 5b. 备用路线：GitHub Actions + API Token

如果你更想自己掌控部署凭证（也有道理）：

Cloudflare 控制台 → My Profile → API Tokens → Create Token →
模板 **Edit Cloudflare Workers** → 记下 Token 和 Account ID。

在 GitHub 仓库 → Settings → Secrets and variables → Actions 加两个 secret：
`CLOUDFLARE_API_TOKEN`、`CLOUDFLARE_ACCOUNT_ID`。之后 `git push` 就由 Actions 部署。

### 5c. 本地手动部署

```bash
npm install -g wrangler   # 需要 Node 22+
wrangler login
bash deploy.sh            # 组装 dist/ 并部署
```

### 5d. 把新代码推上去

**用普通 push，不要 `--force`。** 远端 `main`（`e3d95c3`）是本地历史的一部分，
本地比它多 3 个提交，可以直接快进推送：

```bash
git push origin main
```

> 不要 force push。force 会让 Cloudflare 的部署记录和提交历史对不上，
> 也容易把远端别人的改动静默抹掉。

---

## 6. 绑定域名（关键，别搞错顺序）

**顺序很重要：先验证部署能跑，再绑域名。**

1. 部署成功后，先访问 Workers 给的 `*.workers.dev` 地址，
   确认首页、404、robots 都正常。地址坏了就不要绑域名。
2. Workers 项目 → Settings → Domains & Routes → Add custom domain →
   填 `www.ouluchem.com`。证书自动签发。
3. 确认 `https://www.ouluchem.com` 返回 200，且 `server` 头不再是 `GitHub.com`。

### 根域 301 到 www（不要用 CNAME）

根域挂着 MX，**绝不能在根域建 CNAME**（DNS 规范冲突，且会破坏邮件）。

用 Redirect Rules：Cloudflare → 你的域名 → Rules → Redirect Rules →
Create rule：
- When: `Hostname equals ouluchem.com`
- Then: Static redirect → `https://www.ouluchem.com` + 保留路径
- Status: `301`

也可以在同一页用 Bulk Redirects，效果一样。

### 强制 HTTPS

SSL/TLS → Edge Certificates → 打开 **Always Use HTTPS**。
加密模式选 **Full (strict)**。

---

## 7. 验收清单

逐条跑，全部通过才算迁完：

```bash
# 1. 首页：200，且不再是 GitHub 的 server 头
curl -sSI https://www.ouluchem.com/ | grep -iE "server|content-length"

# 2. 根域跳转：301 → https://www.ouluchem.com/
curl -sSI https://ouluchem.com/ | head -3

# 3. 自定义 404：404 + 标题 "Page not found | Oulu Chem"
curl -sS -o /dev/null -w "%{http_code}\n" https://www.ouluchem.com/nope

# 4. robots / sitemap：200
curl -sS -o /dev/null -w "%{http_code}\n" https://www.ouluchem.com/robots.txt
curl -sS -o /dev/null -w "%{http_code}\n" https://www.ouluchem.com/sitemap.xml

# 5. 内容没变：应为 22873
curl -sS https://www.ouluchem.com/ | wc -c
```

外加两条**邮件**验收（比网站更重要）：

- 外部邮箱 → `sales@ouluchem.com` 能收到
- `sales@ouluchem.com` → 外部邮箱能发出，且 SPF/DKIM 校验通过
  （收件方点"显示原文"看 `spf=pass` `dkim=pass`）

### 已实测确认的一个行为差异（不必修，但你要知道）

本地实测发现：直接访问 `/404.html` 这个路径时，

| 环境 | `/404.html` | `/404` | `/nope` |
| :-- | :-- | :-- | :-- |
| GitHub Pages（现在） | 200 | 200 | 404 |
| Cloudflare Workers（迁移后） | **307 → 跳 `/404`** | 200 | 404 |

原因：Workers 的静态资源会把 `.html` 后缀自动规范化（去掉后缀），这是它的默认行为。

**影响评估：几乎没有。**
- 真正的 404 场景（访问不存在的路径如 `/nope`）两边都是 **404 + 正确的自定义标题**，这才是用户和搜索引擎真正会遇到的。
- `/404.html` 这个 URL 本身没有任何页面链接到它，也没进 sitemap，不构成 SEO 问题。
- 如果有人收藏了 `/404.html`，会跳到 `/404`，内容一样。

如果哪天想消掉这个 307，可以在 `wrangler.toml` 的 `[assets]` 里加
`html_handling = "auto-trailing-slash"` 之外的策略试，但**不建议为此调整**——
现在的效果已经正确，改配置引入新风险不值得。

---

## 8. 回滚方案

出问题时按这个顺序退，**不要慌着重装**：

| 症状 | 回滚动作 | 生效时间 |
| :-- | :-- | :-- |
| 网站打不开 | Cloudflare DNS 里把 `www` 的 CNAME 改回 `jakie2026.github.io` | 几分钟 |
| 想彻底退出 Cloudflare | 注册商后台把 NS 改回阿里云的 | 几分钟到几小时 |
| 邮件收不到 | 立刻检查 MX 记录是否在 Cloudflare 里存在且值正确 | 几分钟 |
| 发信失败 | 查 DKIM selector 是否漏建、SPF 是否被改动 | 几分钟 |

**关键点**：GitHub Pages 那边的部署先不要关。等 Cloudflare 稳定跑够一周，
再回 GitHub 仓库 Settings → Pages → 关掉。这一周就是你的安全网。

---

## 9. 关于"掌握源代码"

你现在的源码结构（迁移后）：

```
ouluchem-site/
├── index.html                              # 站点首页（单文件，样式内联）
├── 404.html                                # 品牌化 404
├── robots.txt
├── sitemap.xml
├── CNAME                                   # 保留给 GitHub Pages 回滚用，不参与 Cloudflare 部署
├── wrangler.toml                           # Cloudflare 配置
├── build.sh                                # 组装 dist/（Cloudflare 构建命令）
├── deploy.sh                               # 本地部署脚本
├── dns/
│   ├── ouluchem.com.zone                   # 现网 DNS 全量快照，可直接 Import
│   └── DNS-切换清单.md                      # 逐条核对表 + 邮件验收
└── .git/                                   # 完整历史（含本次迁移提交）
```

三层都在你手里：

1. **代码在 GitHub 仓库**，私有或公开由你定。建议改成 private（Pages 免费版要求公开，
   Cloudflare 没这要求），这样 `index.html` 不再对全网可读，文案和 README 里的内部待办不外泄。
2. **本地有完整副本**（migration.zip 含 `.git`），不依赖任何平台。
3. **部署凭证在你手上**（Cloudflare 后台的 GitHub 连接可随时断开重连；
   本地部署用的 API Token 由你自己在 Cloudflare 生成，随时可撤销）。

没有任何一环被平台锁定。要换别家，把这几个文件拷过去就行。

---

## 10. 迁移完成后才做的事

迁移和改版分开。等第 7 步全绿、跑够一周没问题，再动内容：

1. 换邮箱到 `sales@ouluchem.com`（确认存在后）
2. 补电话 / WhatsApp
3. 产品页：CAS、规格、包装、MOQ
4. 提交 Search Console + 百度站长

这些是新的一轮工作，不要和迁移混在一起。
