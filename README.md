# Oulu Chem website

Repository: https://github.com/Jakie2026/ouluchem-site  
Primary site: https://www.ouluchem.com/  
Hosting configuration: Cloudflare Workers static assets (ouluchem-site).

## What this repository contains

A static English-language business website for Oulu Chem, a China-based chemical trading and sourcing business. The site describes sourcing categories and transaction coordination; it does not represent Oulu Chem as a manufacturer and does not claim that listed products are live inventory, confirmed capacity, approved suppliers or regulatory coverage.

## Build and publish

The Cloudflare build command is:

```bash
bash build.sh
```

The script assembles the deployable site into dist/ from an explicit allowlist and copies the products/ directory when present. It currently includes:

- index.html
- 404.html
- privacy.html
- robots.txt
- sitemap.xml
- products/ (when present)
- assets/ (when present)

The script does not deploy and does not require credentials. Deployment is handled by the configured hosting workflow. Do not assume that a successful build alone proves that the public site, DNS, forms or analytics have passed live acceptance.

For a local build:

```bash
bash build.sh
find dist/ -type f -print
```

## Main files

| Path | Purpose |
| --- | --- |
| index.html | Homepage, styles, navigation, enquiry form and analytics-consent logic |
| products/*.html | Individual product reference pages |
| privacy.html | Privacy and analytics information |
| 404.html | Custom not-found page |
| robots.txt | Search crawler instructions |
| sitemap.xml | Canonical public URL list |
| build.sh | Allowlist-based static build |
| wrangler.toml | Cloudflare Workers configuration |
| dns/ | Historical DNS snapshots and migration notes |

## Enquiry form and analytics

The homepage enquiry form submits through Web3Forms using a client-side access key. A configured key and successful code path do not prove email delivery. After any form-related change, run a real end-to-end test and confirm receipt at the intended sales inbox without exposing submitted personal data in public logs.

Google Analytics 4 is consent-based. Verify actual collection in GA4 DebugView or Realtime after accepting analytics consent; verify rejection prevents analytics loading. Confirm key-event configuration in GA4 separately from code deployment.

## Release acceptance checklist

- [ ] Build completes and dist/ contains the expected pages and product directory.
- [ ] Public homepage and all product pages return the expected HTTP status.
- [ ] Canonical host and HTTPS redirects behave as intended.
- [ ] Mobile navigation, primary links and cookie controls work in a real browser.
- [ ] Enquiry form test reaches the intended inbox; failure handling is checked.
- [ ] Analytics loads only after consent and expected events are received.
- [ ] Sitemap URLs resolve and lastmod values reflect actual page changes.
- [ ] No unverified stock, production, certification, registration or delivery claims have been introduced.

## Content and business-claim policy

Oulu Chem is presented as a trading and sourcing business, not a factory. Product availability, supplier identity, specifications, documents, MOQ, lead time, regulatory status, payment terms and export responsibilities must be confirmed for each specific transaction. Do not publish a capability, case study, supplier credential or customer result unless it is supported by evidence and approved for publication.

## Change workflow

Make website changes on a feature branch, review the diff, run the build and relevant checks, then open a pull request to main. Production publication is a separate step and must be explicitly authorized.
