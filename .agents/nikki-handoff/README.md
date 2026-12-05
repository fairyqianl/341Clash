# NikkiClash 助手无损交接文档（Start Here）

本目录沉淀了 **NikkiClash**（基于 `FlClash v0.9.5` / `341Clash` 的无限暖暖花仙主题 Android 个人定制版）从零到自动发布的全部设计约束、架构改动、踩坑记录与发布流程。

**任何新接手的 AI 助手，按顺序通读本目录 5 份文档，即可在不依赖历史对话的前提下无损继续开发、排查和发布。**

---

## 1. 快速导航（推荐阅读顺序）

1. **本页（`README.md`）**：项目现状、分支分工、环境约束与绝对红线。
2. **[`01-design-system-and-assets.md`](01-design-system-and-assets.md)**：奇迹花庭视觉系统、角色唯一红线、页面改造映射与素材清单。
3. **[`02-android-memory-and-network.md`](02-android-memory-and-network.md)**：前台显存治理、后台安全自动释放 `FlutterEngine` 五重闸门、Android TUN 冷门私网防 WebRTC 检测方案。
4. **[`03-build-versioning-and-release.md`](03-build-versioning-and-release.md)**：`vX.Y.Z.N` 主线对齐版本号体系、与原版 `341Clash` 的更新隔离、GitHub Actions 全自动构建与 Pre-release 发布流程。
5. **[`04-pitfalls-and-changelog.md`](04-pitfalls-and-changelog.md)**：已踩过的全部坑点、无本地编译器时的防错清单，以及完整提交与版本演进表。

> 仓库通用编码与工程规范仍以根目录 [`AGENTS.md`](../../AGENTS.md) 与 [`341CLASH_BUILD.md`](../../341CLASH_BUILD.md) 为准。

---

## 2. 当前仓库与版本快照

| 项目 | 当前状态 |
| --- | --- |
| 远程仓库 | `origin` = `https://github.com/fairyqianl/341Clash.git`（**Public** 仓库，应用内检查更新免 Token 开箱即用） |
| 上游主线基线 | `FlClash v0.9.5`（`pubspec.yaml`: `0.9.5+2026110401`，基线提交 `deba70d`） |
| 原版备用分支 | `main`（`603aa66`）/ `codex/341clash-v0.9.5` —— 原版 `341Clash`，包名 `com.sqlpxc.clash341`；平时保持冻结不动，仅在需要修 bug 重编时使用 |
| 当前活跃分支 | **`codex/nikki-clash`** —— 个人自用持续更新线（约 2 人使用） |
| 最新代码提交 | `8f683d8`（`feat(release): support vX.Y.Z.N versioning and auto-publish Pre-release on push`） |
| 已发布 Release | `v0.9.5`（`43f8b0f`，Pre-release）与 **`v0.9.5.1`**（`8f683d8`，Pre-release，由 Run #13 全自动构建发布） |
| Android 标识 | `applicationId = "com.sqlpxc.nikkiclash"`（与原版可共存安装）；Kotlin `namespace` 与 MethodChannel 前缀保持 `com.sqlpxc.clash341` 不变 |
| 应用内更新仓库 | `lib/common/constant.dart` 中 `repository = 'fairyqianl/341Clash'`；NikkiClash 通过 **Pre-release + `NikkiClash-*-SHA256SUMS`** 与原版彻底隔离 |

---

## 3. 本机环境现状与工作方式

- **本机无 Flutter / Dart / Go / Java / Android SDK / Gradle / `gh` CLI**：
  - 无法在本地执行 `flutter analyze`、`flutter test`、`build_runner` 或本地打 APK；`plugins/prism_ui` 在本地工作区可能为未初始化 submodule。
  - **所有真实构建、签名与发版均依赖 GitHub Actions（`.github/workflows/build-android-arm64.yml`）**，云端环境为 `ubuntu-latest` + Flutter `3.50.1` + Go `1.27.1` + Temurin Java `17` + Android NDK `r28c`。
- **本机 Git**：
  - Windows PowerShell 下若 `git` 不在默认 `PATH`，可在 `$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/git/cmd/git.exe` 查找。
  - 本地分支默认未设置 upstream tracking，推送需显式执行：`git push origin codex/nikki-clash`。
  - 认证走 HTTPS + Git Credential Manager，**切勿读取、打印或导出任何凭据或仓库 Secrets**。
- **因为本机无编译器，改代码前必须遵守**：
  1. 任何新增/修改的 Dart / Kotlin / Go 符号、参数名、可空性、返回值类型，**必须先读真实源码核实，绝不凭记忆猜测**。
  2. 提交前至少做一次括号配平（`{}` / `()` / `[]`）与 `git diff` 逐行复核。
  3. **严禁直接修改 `@freezed` / `@riverpod` 模型字段**（本机跑不了 `build_runner`）；新增一次性默认配置优先通过 `lib/common/migration.dart` 递增 `upgradeVersion` 实现。

---

## 4. 绝对红线（接手前必看）

1. **角色与视觉红线**：
   - 全 App 角色**仅允许使用花仙暖暖**（樱花粉波浪卷发、白百合+薄荷叶+紫丁香花环、开心果绿与奶油色连衣裙、暖梅棕线稿），**严禁出现大喵（Momo）、NPC 或其他角色**。
   - 卡片与按钮必须保持「奇迹花庭 · 琉璃白金」手绘鎏金琉璃风格，禁止回退为扁平纯色方块。
2. **代码与功能保护红线**：
   - 保持 `android/app/build.gradle.kts` 中 `applicationId = "com.sqlpxc.nikkiclash"` 与 `namespace = "com.sqlpxc.clash341"` 一致。
   - 保持 4 个 GitHub 签名 Secrets（`KEYSTORE_B64` / `KEY_ALIAS` / `STORE_PASSWORD` / `KEY_PASSWORD`）不改动，永不提交 `keystore.jks` 或 `local.properties`。
   - 除非用户明确要求，不要修改设置页文案与翻译（`lib/l10n/`、`arb/`）、TV 启动图标（`mipmap-television-*`）及 `core/` 代理核心逻辑。
   - 「关于」页面已按用户要求移除上游 Telegram 群与原图标贡献者（`June2`、`Arue`），后续合主线时切勿恢复。
3. **版本与发布红线**：
   - 版本号前三位**严格对齐 `pubspec.yaml` 中的主线 FlClash 版本**（当前 `0.9.5`），NikkiClash 迭代只在第 4 位递增（`v0.9.5.1`、`v0.9.5.2`...），不要私自把 `0.9.5` 改成 `0.9.6`。
   - NikkiClash 发布**永远标记为 Pre-release（绝不设为 Latest）**，避免影响 `main` 上原版 `341Clash` 的正式版更新通道。
   - **纯文档提交推送到 `codex/nikki-clash` 时**：当前 workflow 监听 `push` 会自动递推版本并发布 Pre-release，提交信息务必包含 `[skip ci]`（或先在 workflow 中为文档添加 `paths-ignore`），避免触发无意义的空版本发布。
4. **仓库卫生红线（来自 `AGENTS.md`）**：
   - **禁止向仓库内任何文件写入本机用户名、本机绝对路径、主机名或个人邮箱**；一律使用仓库相对路径或 `$HOME` 等占位符。
