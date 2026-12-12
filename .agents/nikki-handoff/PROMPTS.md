# 跨助手接手提示词库（可直接复制使用）

换任何 AI 助手（Claude Code、Codex、Antigravity、Cursor、OpenCode 等）时，**先把本仓库根目录打开为工作区，确认位于 `codex/nikki-clash` 分支**，再根据场景直接复制下面对应的提示词即可无损开工。

---

## 模板 1：通用全权接手（最常用，Android + Windows 通用）

```text
请先完整阅读根目录 `AGENTS.md` 以及 `.agents/nikki-handoff/` 目录下的全部文档（从 `.agents/nikki-handoff/README.md` 开始，按需阅读 01~05 号专题文档）。

确认以下基线后再动手：
1. 当前开发分支为 `codex/nikki-clash`（`main` 为原版 341Clash 冻结备用分支，不要改动 `main`）。
2. 本机无 Flutter / Dart / Go / Rust / Android SDK / gh CLI，无法本地编译或跑 build_runner；修改代码前必须先读真实源码核对精确符号与类型，改完做静态检查与 git diff 复核，然后通过推送 `codex/nikki-clash` 触发 `.github/workflows/build-android-arm64.yml`（Android + Windows 统一 4-Job 流水线）自动编译并发布 `vX.Y.Z.N` Pre-release。
3. 严格遵守角色红线（仅花仙暖暖，禁止大喵或其他角色）、视觉风格（奇迹花庭琉璃白金）、双端共存隔离、以及 `AGENTS.md` 脱敏规范（绝不向仓库写入本机路径或用户名）。
4. 若本次落地了新的架构改动、踩坑经验或新版本，收尾时顺手更新 `.agents/nikki-handoff/` 对应章节（`paths-ignore` 已忽略 `.agents/**`，不会多触发发版）。

本次我要做的任务是：
【在这里写你的具体需求】
```

---

## 模板 2：仅修改 Android 端（UI / 内存 / VPN / 兼容性）

```text
请先阅读 `AGENTS.md`、`.agents/nikki-handoff/README.md`、`.agents/nikki-handoff/01-design-system-and-assets.md`、`.agents/nikki-handoff/02-android-memory-and-network.md` 和 `.agents/nikki-handoff/04-pitfalls-and-changelog.md`。

注意保持以下约束：
- 仅改动 `codex/nikki-clash` 分支，不动 `main`。
- 滚动列表与卡片严禁新增 `BackdropFilter`，位图必须设 `cacheWidth`；保留 Android 后台 11.5s 五重闸门释放 `FlutterEngine` 机制及 `VpnService.kt` 的冷门私网 TUN + 显式 DNS `/32` & `/128` 路由。
- 如果只需要验证 Android 端，可以先用 `workflow_dispatch` 选择 `platforms: android` 测试，确认无误再合并发布双端 `vX.Y.Z.N` Pre-release。

本次 Android 端需求：
【在这里写你的具体需求】
```

---

## 模板 3：仅修改 Windows 桌面端（桌面 UI / 托盘 / Helper / 打包）

```text
请先阅读 `AGENTS.md`、`.agents/nikki-handoff/README.md`、`.agents/nikki-handoff/01-design-system-and-assets.md`、`.agents/nikki-handoff/05-windows-desktop.md` 和 `.agents/nikki-handoff/04-pitfalls-and-changelog.md`。

注意保持以下约束：
- 仅改动 `codex/nikki-clash` 分支，确保 `NikkiClash.exe`、`NikkiClashCore.exe`、`NikkiClashHelperService`、命名管道 `\\.\pipe\NikkiClashCore_*`、锁文件、数据目录 `com.sqlpxc\NikkiClash` 与 Inno Setup `app_id` 全局一致，可与原版 FlClash / 341Clash 共存。
- 保持 `lib/pages/home.dart` 中后台休眠逻辑仅对 Android 生效，不影响桌面端窗口与托盘。
- 若只需单独验证 Windows 构建，可用 `workflow_dispatch` 选 `platforms: windows`（含 Rust Helper 单测与 Inno Setup 打包）；正式发版通过推送或 `platforms: all` 发布统一 `SHA256SUMS` Pre-release。

本次 Windows 端需求：
【在这里写你的具体需求】
```

---

## 模板 4：合并上游 FlClash 新版本主线（如升级到 v0.9.6）

```text
请先阅读 `AGENTS.md`、`.agents/nikki-handoff/README.md`、`.agents/nikki-handoff/03-build-versioning-and-release.md`（重点看第 4 节合并主线指南）以及 `.agents/nikki-handoff/04-pitfalls-and-changelog.md`。

目标：将上游 FlClash 的新稳定版本（例如 `v0.9.6`）安全合并到 `codex/nikki-clash`（保持 `main` 原版 341Clash 冻结不动）：
1. 按冲突热点清单逐项核对，保留 NikkiClash 双端品牌隔离、UI 主题与花仙暖暖素材、「关于」页精简项、Android 后台释放引擎与冷门私网 TUN、Windows Helper 隔离、以及 `vX.Y.Z.N` 四段版本号支持。
2. 确认 `lib/common/migration.dart` 的 `upgradeVersion` 严格高于上游值，且 `pubspec.yaml` 更新为新主线版本号后，CI 会自动产出 `v<新主线>.1` 双端 Pre-release。
3. 合并前先列出冲突清单和方案给我确认，确认后再提交推送并跟踪云端双端构建。
```
