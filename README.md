# ouluchem.com — 站点源码与发布手册

线上快照抓取时间：2026-11-30。`index.html` 与线上字节一致（22,873 字节，SHA-256 `f3589c69…b454fa4`，
与 Surge 响应头 `etag` 完全相同）。其余文件（`404.html`、`robots.txt`、`sitemap.xml`）为本次补齐，
`CNAME` 为 Surge 域名声明。

## 目录结构

```
ouluchem-site/
├── index.html                     # 单文件站点，样式/图标/交互全部内联
├── 404.html                       # 品牌化 404（Surge 自动识别根目录 404.html）
├── robots.txt                     # 放行全站 + 指向 sitemap
├── sitemap.xml                    # 单页 sitemap
├── CNAME                          # 内容：www.ouluchem.com
└── .github/workflows/deploy.yml   # 推 main 即自动发布（需配置 SURGE_TOKEN）
```

## 一次性配置（只需登录一次）

```powershell
npm install -g surge
surge login --browser      # 浏览器内用 276280900@qq.com 登录，token 自动写入 ~/.netrc
surge whoami               # 确认登录身份
```

### 1. 强制 HTTPS（当前缺失）

```powershell
surge www.ouluchem.com config --force https
surge www.ouluchem.com config --hsts 31536000   # 可选，浏览器记住一年只走 HTTPS
```

官方 config 文档明确 `force` 在所有套餐可用，改完立即在所有边缘节点生效，不需要重新发布。

### 2. 根域 ouluchem.com 打通

根域没有 A 记录，现在 `ouluchem.com` 直接 NXDOMAIN。**顺序不能颠倒**：

1. 先让 Surge 认领根域（同一份目录发到根域，Surge 才会为它签证书）：

   ```powershell
   cd ouluchem-site
   surge ./ ouluchem.com
   ```

2. 再在阿里云 DNS 加记录：类型 `A`，主机记录 `@`，值 `45.55.110.124`，TTL 600。

   > `45.55.110.124` 是 Surge 官方文档给出的根域 A 记录 IP。早前审计里出现的
   > `138.197.235.123` 在官方文档中查不到出处，以官方值为准。

3. 让根域 301 到 www（SEO 只留一个主域）：

   ```powershell
   surge ouluchem.com config --redirect www.ouluchem.com
   ```

4. 验证：`curl.exe -I https://ouluchem.com` 应返回 301 且 `location: https://www.ouluchem.com/`。

MX 记录保持不动，A 记录与 MX 可共存，收信不受影响。不想动 A 记录的话，另一条路是阿里云
DNS 的「显性 URL 转发」指向 www，但该功能对域名备案状态有要求，需在控制台确认。

## 日常发布

```powershell
cd ouluchem-site
surge ./ www.ouluchem.com        # 改了 index.html 就重发这一条
```

`CNAME` 文件存在时可直接 `surge ./`，域名不用再敲。

## GitHub Actions 自动发布

1. 生成 token：`surge token`
2. 仓库 Settings → Secrets → Actions 新建 `SURGE_TOKEN`，粘贴上一步的值
3. 推 main 即自动上线，工作流见 `.github/workflows/deploy.yml`

## 上线校验清单

```powershell
curl.exe -I https://www.ouluchem.com           # 200 + server: Surge
curl.exe -I http://www.ouluchem.com            # 301 → https
curl.exe -I https://ouluchem.com               # 301 → https://www.
curl.exe -sI https://www.ouluchem.com/robots.txt   # 200 text/plain
curl.exe -sI https://www.ouluchem.com/nope     # 404 + 自定义页面
```

## 回滚

Surge 每次发布都是一个可回滚的 revision，控制台项目页可直接切回上一版；本地也保留本仓库历史。

## 已知基线（2026-11-30 实测）

| 项 | 状态 |
| :-- | :-- |
| www 解析 | 172.104.96.133（geo.surge.world 就近节点，东京 nrt-01） |
| 证书 | Let's Encrypt，仅 `www.ouluchem.com`，到期 2027-02-18，自动续期 |
| http → https | 未跳转（200 直出），待第 1 步修复 |
| 根域 | 无 A 记录，不可达，待第 2 步修复 |
| 邮件 | 阿里企业邮，MX 在根域，与 A 记录不冲突 |
