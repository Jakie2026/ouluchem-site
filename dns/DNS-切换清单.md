# Cloudflare 迁移 · DNS 切换核对清单

> 配套文件：`dns/ouluchem.com.zone`（记录现状快照）
> 更新时间：2026-12-01
> 当前 NS：`coraline.ns.cloudflare.com` / `mario.ns.cloudflare.com`（已切换，注册局已生效）
> 原 NS（已停用，回滚时用）：`dns11.hichina.com` / `dns12.hichina.com`（阿里云）

---

## 零、现在的真实状态（先看这段）

**迁移已全部完成：DNS 已切到 Cloudflare，Zone `active`，HTTPS 正常，站点内容与原件逐字节一致。**

已完成并有实测证据：

| 项目 | 状态 |
| :-- | :-- |
| Worker 项目 `ouluchem-site` | 已部署，版本 `042dac30`，100% Ready |
| 站点内容 | 与 GitHub Pages 线上原件**逐字节一致**（4 个文件） |
| 自定义域 `www.ouluchem.com` | 已绑定，Worker / Proxied |
| 自定义域 `ouluchem.com`（根域） | 已绑定，Worker / Proxied |
| 根域 301 跳 www | `root-to-www` 规则已启用（1/10） |
| Always Use HTTPS | **已开启** |
| DNS 记录 | 12 条，MX / SPF / DKIM / DMARC / mail·smtp·imap·pop3 全部完好且仅 DNS |
| DNSSEC | 已确认关闭，无需处理 |

**已完成**：NS 切换已于 2026-12-01 执行完毕。Zone 状态 `active`，Universal SSL 已签发，公网已实测落在 Cloudflare。

---

## 一、切换前你要做的 2 件事

### 1. 导出阿里云后台的完整记录（保险）

`dns/ouluchem.com.zone` 记录的是**公网能查到的记录**，不等于后台全量。后台可能还有未生效的记录、各种验证用 TXT、内部子域。

**动作**：阿里云控制台 → 云解析 DNS → `ouluchem.com` → 导出记录 → 留一份在本地。这就是你回滚的保险。

> 好消息：Cloudflare 侧那 12 条我们已经逐条和公网权威解析比对过了，邮件 8 条一条不少。

### 2. 确认 `sales@ouluchem.com` 这个信箱已创建

MX 指向阿里企业邮只证明"域名能收信"，**不证明 `sales@` 已建**。首页联系邮箱目前只有 `276280900@qq.com`，`sales@` 是否存在尚未验证。

**动作**：阿里企业邮后台 → 账号管理 → 查 `sales@ouluchem.com`。没有就先建，或建别名转发。

---

## 二、改 NS 的具体操作（唯一必做步骤）

1. 登录阿里云 → 域名 → `ouluchem.com` → **DNS 修改 / 修改 DNS 服务器**
2. 删掉现有的：
   - `dns11.hichina.com`
   - `dns12.hichina.com`
3. 填上 Cloudflare 的两个：
   - `coraline.ns.cloudflare.com`
   - `mario.ns.cloudflare.com`
4. 保存。通常 10 分钟–2 小时生效，最长 24 小时。

> 切换期间站点和邮件**不会中断**：Cloudflare 里的记录已经和阿里云一模一样（邮件部分完全一致），解析换手不会丢记录。

---

## 三、我为什么敢直接切（而不是先降 TTL）

阿里云侧记录 TTL 均为 600 秒（10 分钟）。Cloudflare 侧记录内容已与公网权威解析逐条对齐，因此换手后最坏情况是 10 分钟内新旧解析并存，不会出现记录缺失。想更保守可以先把阿里云 TTL 调到 300，但不是必须。

---

## 四、切换后立刻验收（我来做，你只需说一声"切好了"）

### 网站
```bash
curl -sI https://www.ouluchem.com/            # 期望 200，content-length: 22873
curl -sI https://www.ouluchem.com/robots.txt  # 期望 200
curl -sI https://www.ouluchem.com/sitemap.xml # 期望 200
curl -sI https://www.ouluchem.com/nope        # 期望 404（自定义 404 页）
curl -sI https://ouluchem.com/                # 期望 301 → https://www.ouluchem.com/
curl -sI http://www.ouluchem.com/             # 期望 301 → https://（Always Use HTTPS）
```

### 邮件（比网站更重要，最容易被跳过）

1. **外部 → 你**：用 Gmail / QQ 发一封到 `sales@ouluchem.com`（或 `postmaster@`），确认收到。
2. **你 → 外部**：从你的企业邮发一封到 Gmail，在 Gmail 里"显示原始邮件"，查三个头：
   - `spf=pass`
   - `dkim=pass`
   - `dmarc=pass`

任何一项不是 pass，说明 SPF/DKIM/DMARC 没迁对，**立刻修**。

---

## 五、回滚预案

改 NS 后一周内，**不要动 GitHub 仓库设置和 Custom domain**（仓库根目录的 `CNAME` 文件已保留，值 `www.ouluchem.com`）。

要回滚：
1. 阿里云 → 域名 → DNS 修改 → NS 改回 `dns11.hichina.com` / `dns12.hichina.com`
2. 约 10 分钟生效

> 注意：GitHub Pages 侧的根域 A 记录和 www CNAME 在 Cloudflare Zone 里已被删除（为绑定 Worker 自定义域），但**阿里云侧原记录仍在**。所以回滚到阿里云 DNS 就能立即恢复 GitHub Pages。

---

## 六、千万不要做的事

| ❌ 不要 | 原因 |
| :-- | :-- |
| 在根域 `@` 手工建 CNAME | 与 MX 冲突，域名解析直接失败。根域跳转已用 Redirect Rule 实现，不需要 CNAME |
| 指望 Cloudflare 自动继承邮箱记录 | 它只扫公网可见的，验证用 TXT 常扫不到。本 Zone 的 DKIM 就是手工补的 |
| 把 `mail`/`smtp`/`imap`/`pop3` 开橙色云朵 | 邮件客户端连不上 |
| 删掉 Cloudflare Zone 里那两条 Worker 记录 | 那两条就是自定义域本身，删了站点 522/1016 |
| 加 CAA 记录 | 现在没有，加了万一限制错 CA，证书签发会失败 |
| 在阿里云继续留着旧 A 记录当"备份" | 一旦 NS 切走，阿里云侧的记录就完全不参与解析，备份意义为零，只会误导 |
