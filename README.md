<div align="center">

<img src="app/images/nightly.png" width="140px" />

# 林伍德蝴蝶每日构建版 · 浩科社区优化版 / Linwood Butterfly Nightly (Haoke Edition)

> 基于开源项目 [LinwoodDev/Butterfly](https://github.com/LinwoodDev/Butterfly)（`v2.6.5`，AGPL-3.0）二次优化的安卓本地无限画布笔记与绘图应用 · 非上游官方发布

- **公开下载入口 / Official Download Page**: https://www.haoke.org/software/7a318e019c7da837
- **当前正式版本 / Formal Release**: `v2.6.5-haoke.2` (`versionCode = 216`, Package: `dev.linwood.butterfly.nightly`)
- **许可证 / License**: `AGPL-3.0-only`（代码）；`CC-BY-SA-4.0`（上游品牌与文档）
- **正式安装包校验 / Release APK Verification**:
  - 架构 / ABIs: `arm64-v8a`, `armeabi-v7a`, `x86_64` (Android 7.0+ / API 24+, targetSdk 36)
  - 大小 / Size: `142,718,023` bytes (~136.1 MB)
  - APK SHA-256: `4a12ed56d646420476eb48496cc23c1a0f451b770e69240bf4d464e61b2847ef`
  - 签名证书 / Signing Cert SHA-256: `2634cbd6f8e2b791b666fef1cde457f95662387ea292320c69f9a56dfc33dc01`

### 本版核心改动 / Highlights in `v2.6.5-haoke.2`

1. **「晨纸手账 · 暖光磨砂 / Warm Paper Atelier」全界面与自适应图标重塑**：浅色晨纸与深色暖曜石双主题、零 M3 薰衣草紫残影的 98% 不透明暖纸弹窗与菜单、首页快速开始/最近笔记双列卡片、悬浮毛玻璃底栏、双分组暖纸设置页与同风格自适应桌面图标（含单色主题图标与防白屏冷启动页）。
2. **中英文双语与系统首选语言严格路由**：完整汉化 1060+ 词条，系统第一语言为中文任意变体时显示简体中文，其余语言显示英文。
3. **11 项离线核心增强功能**：4 槽快速画笔预设与一键线宽、封闭图形填充色、A4/B5/16:9 标准纸张页框与按页框分页 PDF 导出、离线本地 ZIP 全量备份与安全还原、快捷 LaTeX 公式面板与离线算式求值（`=`）、离线语音批注与画布锚点、分屏对照视图与截屏插图、选区透明/带背景 PNG 复制与分享、多选对齐分布与等宽等高、边缘防误触与隐藏 UI 沉浸隐藏状态栏、页面排序与快速跳页。
4. **内置浩科 Ed25519 签名更新通知（Android v1）**：支持首页静默检查与设置页手动检查，严格校验 Ed25519 签名、产品/包名/通道/证书一致性与防回滚，仅通过系统浏览器打开已校验版本页，无后台常驻服务与静默下载。
5. **自动化与真机验证**：`flutter analyze` 0 问题；9/9 单元测试通过；Redmi K30 Pro（Android 12, 60Hz）冷启动 `470ms`，SurfaceFlinger 实测 125 帧 `0 (0.0%)` 掉帧（P50 `16.72ms` / P95 `16.81ms` / P99 `16.85ms`），无崩溃与 ANR。

---

<img src="https://raw.githubusercontent.com/LinwoodDev/butterfly/develop/app/images/logo.png" width="350px" />

# Butterfly (Upstream Project)

> 🎨 Take notes, draw freely, and organize ideas across an endless workspace 🎨

[![Latest release)](https://img.shields.io/github/v/release/LinwoodDev/butterfly?color=EBB733&style=for-the-badge&logo=github&logoColor=EBB733)](https://github.com/LinwoodDev/butterfly/releases)
[![GitHub License badge](https://img.shields.io/github/license/LinwoodDev/butterfly?color=EBB733&style=for-the-badge&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxOTIiIGhlaWdodD0iMTkyIiBmaWxsPSIjZWJiNzMzIiB2aWV3Qm94PSIwIDAgMjU2IDI1NiI%2BPHJlY3Qgd2lkdGg9IjI1NiIgaGVpZ2h0PSIyNTYiIGZpbGw9Im5vbmUiPjwvcmVjdD48cmVjdCB4PSIzMiIgeT0iNDgiIHdpZHRoPSIxOTIiIGhlaWdodD0iMTYwIiByeD0iOCIgc3Ryb2tlLXdpZHRoPSIxNiIgc3Ryb2tlPSIjZWJiNzMzIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIGZpbGw9Im5vbmUiPjwvcmVjdD48bGluZSB4MT0iNzYiIHkxPSI5NiIgeDI9IjE4MCIgeTI9Ijk2IiBmaWxsPSJub25lIiBzdHJva2U9IiNlYmI3MzMiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgc3Ryb2tlLXdpZHRoPSIxNiI%2BPC9saW5lPjxsaW5lIHgxPSI3NiIgeTE9IjEyOCIgeDI9IjE4MCIgeTI9IjEyOCIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZWJiNzMzIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIHN0cm9rZS13aWR0aD0iMTYiPjwvbGluZT48bGluZSB4MT0iNzYiIHkxPSIxNjAiIHgyPSIxODAiIHkyPSIxNjAiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ViYjczMyIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiBzdHJva2Utd2lkdGg9IjE2Ij48L2xpbmU%2BPC9zdmc%2B)](https://github.com/LinwoodDev/butterfly/blob/main/LICENSE)
[![GitHub Repo stars](https://img.shields.io/github/stars/LinwoodDev/butterfly?color=EBB733&logo=github&logoColor=EBB733&style=for-the-badge)](https://github.com/LinwoodDev/butterfly)
[![Matrix badge](https://img.shields.io/matrix/linwood:matrix.org?style=for-the-badge&color=EBB733&logo=matrix&logoColor=EBB733&label=Matrix)](https://linwood.dev/matrix)
[![Discord badge](https://img.shields.io/discord/735424757142519848?style=for-the-badge&color=EBB733&logo=discord&logoColor=EBB733&label=Discord)](https://discord.linwood.dev)
[![Download](https://img.shields.io/github/downloads/LinwoodDev/butterfly/total?color=EBB733&style=for-the-badge&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxOTIiIGhlaWdodD0iMTkyIiBmaWxsPSIjZWJiNzMzIiB2aWV3Qm94PSIwIDAgMjU2IDI1NiI+PHJlY3Qgd2lkdGg9IjI1NiIgaGVpZ2h0PSIyNTYiIGZpbGw9Im5vbmUiPjwvcmVjdD48cG9seWxpbmUgcG9pbnRzPSI4NiAxMTAuMDExIDEyOCAxNTIgMTcwIDExMC4wMTEiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ViYjczMyIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiBzdHJva2Utd2lkdGg9IjE2Ij48L3BvbHlsaW5lPjxsaW5lIHgxPSIxMjgiIHkxPSI0MCIgeDI9IjEyOCIgeTI9IjE1MS45NzA1NyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZWJiNzMzIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIHN0cm9rZS13aWR0aD0iMTYiPjwvbGluZT48cGF0aCBkPSJNMjE2LDE1MnY1NmE4LDgsMCwwLDEtOCw4SDQ4YTgsOCwwLDAsMS04LThWMTUyIiBmaWxsPSJub25lIiBzdHJva2U9IiNlYmI3MzMiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgc3Ryb2tlLXdpZHRoPSIxNiI+PC9wYXRoPjwvc3ZnPg==)](https://butterfly.linwood.dev/downloads)
</div>

<p align="center">
    <a href="https://butterfly.linwood.dev"><b>Website</b></a> •
    <a href="https://butterfly.linwood.dev/downloads"><b>Download</b></a> •
    <a href="https://go.linwood.dev/butterfly/translate"><b>Crowdin</b></a> •
    <a href="https://go.linwood.dev/matrix"><b>Matrix</b></a> •
    <a href="https://go.linwood.dev/discord"><b>Discord</b></a> •
    <a href="https://floss.social/@linwood"><b>Mastodon</b></a> •
    <a href="https://bsky.app/profile/linwood.dev"><b>Bluesky</b></a> •
    <a href="https://linwood.dev"><b>Linwood</b></a> •
    <a href="CONTRIBUTING.md"><b>Contribute</b></a>
</p>

---

<img
  src="docs/src/assets/img/showcase-canvas.png"
  alt="Butterfly canvas showing notes, drawings, pages, and editing tools"
  width="100%"
/>

## Think visually. Keep your canvas yours.

Butterfly is an open-source app for people who think better with space around their ideas. Instead of writing everything from top to bottom on a fixed page, you get an endless workspace where you can place notes, sketches, diagrams, images, and documents wherever they make sense.

Use it for class notes, meeting notes, research, math, worksheets, planning, whiteboarding, storyboards, product sketches, or any project that starts messy and needs room to grow. Write by hand with a stylus, touch, or mouse, type text and Markdown, add shapes and lines, place images and photos, import PDFs, SVGs, and image files, then export your work as PDF, SVG, images, or portable Butterfly files.

## Features

* **✍️ Tunable drawing tools:** Shape each pen around your workflow with smoothing, thinning, pressure behavior, zoom-dependent strokes, and shape detection.
* **🧩 Mixed content:** Combine handwriting, text, Markdown, shapes, images, photos, PDFs, SVGs, rulers, grids, textures, laser pointer notes, and presentation tools.
* **🛠️ Always editable:** Move, resize, recolor, reorder, and refine most elements later instead of starting over.
* **🗂️ Project structure:** Organize large documents with multiple pages, page folders, layers, named areas, and waypoints.
* **🎨 Reusable setup:** Save templates, packs, palettes, stamps, and text styles so your favorite layouts and tools follow you.
* **🚀 Quick start:** Jump in from recent files, search, folders, imports, quick-start templates, and storage locations.
* **🔒 Local first:** Work offline, store files locally, choose a different data directory, or connect WebDAV and Nextcloud.
* **📤 Flexible export:** Share your work as PDF, SVG, images, or portable Butterfly files.
* **🤝 Experimental collaboration:** Work together with end-to-end encrypted sessions through Swamp or a self-hosted WebSocket server.

## Your work belongs to you

Your files stay under your control. Work offline, store documents on your device, choose a different data directory, or connect WebDAV and Nextcloud if you want your own sync setup. There is no required account, no required subscription, and no required proprietary cloud.

Butterfly is free, community translated, available on phones, tablets, desktops, and the web, and developed in public under the AGPL-3.0 license.

<p align="center">
  <img
    src="docs/src/assets/img/showcase-tools.png"
    alt="Butterfly tool settings"
    width="49%"
  />
  <img
    src="docs/src/assets/img/showcase-templates.png"
    alt="Butterfly template browser"
    width="49%"
  />
</p>

## Get Butterfly

Try Butterfly in your browser, install it on your devices, or explore the documentation:

* [Download Butterfly](https://butterfly.linwood.dev/downloads)
* [Try the web app](https://web.butterfly.linwood.dev) (Chromium-based browsers are recommended)
* [Read the documentation](https://butterfly.linwood.dev/docs/v2/intro)
* [Join the community](https://butterfly.linwood.dev/community)

---

## Contributing

We are happy to see that you are interested in contributing to Butterfly.
To get started, visit [the contributing guide](CONTRIBUTING.md).

## License

The code is open source and licensed under the [AGPL-3.0](./LICENSE) license.
All images in `app/images/` and content in `docs/` are licensed under the [CC-BY-SA-4.0](./BRANDING_LICENSE) license.
The files in `api` are licensed under the [Apache-2.0](./api/LICENSE) license instead of the AGPL-3.0 license to allow the use of the API without the need to open source the code (for example for extensions or other external services).
