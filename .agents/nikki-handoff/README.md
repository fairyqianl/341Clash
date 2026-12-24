# NikkiClash 长期维护与助手无损交接入口（Start Here）

本目录是 **NikkiClash（Android + Windows 双端个人定制版，正式开发线已对齐 `FlClash v0.9.7`，使用 Concord）** 的唯一权威上下文与长期维护手册。根目录 [`AGENTS.md`](../../AGENTS.md) 已将本页设为 `codex/nikki-clash` 分支的首选入口。

**任何新接手的 AI 助手（Claude Code、Codex、Antigravity、Cursor、OpenCode 等），先读本页再按任务阅读对应专题文档，即可在零历史对话依赖下无损继续开发、排查与发版。**

---

## 1. 文档导航（按需阅读）

| 文档 | 内容与阅读时机 |
| --- | --- |
| **本页（`README.md`）** | **每次必读**：双端当前快照、分支分工、本机环境约束、绝对红线与文档持续维护协议 |
| [`01-design-system-and-assets.md`](01-design-system-and-assets.md) | 改 UI / 换图 / 调样式必读：奇迹花庭双端视觉系统、花仙暖暖唯一角色红线、Android & Windows 组件与素材全表 |
| [`02-android-memory-and-network.md`](02-android-memory-and-network.md) | 改 Android 生命周期 / 内存 / VPN 必读：显存治理、后台 11.5s 五重闸门释放 `FlutterEngine`、TUN 冷门私网防 WebRTC 检测 |
| [`05-windows-desktop.md`](05-windows-desktop.md) | 改 Windows 桌面端 / Helper / 安装包必读：双端共存隔离矩阵、桌面 UI 架构、安装版/便携版自更新机制与待验证项 |
| [`03-build-versioning-and-release.md`](03-build-versioning-and-release.md) | 改版本 / Workflow / 发版 / 合主线必读：`vX.Y.Z.N` 主线对齐版本体系、双平台 4-Job CI 与统一 `SHA256SUMS` Pre-release 流水线 |
| [`04-pitfalls-and-changelog.md`](04-pitfalls-and-changelog.md) | 排障与提交前必读：双端与 CI 历史踩坑集、完整里程碑演进表与关键改动索引 |
| [`PROMPTS.md`](PROMPTS.md) | **给用户使用**：可直接复制发给任意 AI 助手的标准化接手提示词模板（通用、Android、Windows、合并主线） |

> 上游通用工程规则仍以根目录 [`AGENTS.md`](../../AGENTS.md) 与 `.agents/{project,commands,rules,architecture}.md` 为准。

---

## 2. 当前仓库与双端快照（持续更新区）

| 项目 | 当前状态 |
| --- | --- |
| 远程仓库 | `origin` = `https://github.com/fairyqianl/341Clash.git`（**Public** 仓库，应用内更新免 Token 开箱即用） |
| 上游主线基线 | 正式开发线已对齐 FlClash `v0.9.7`（`d488ab6`），`pubspec.yaml` 为 `0.9.7+2026110401`；原版备用分支 `main` / `codex/341clash-v0.9.5` 保持 `v0.9.5`（`deba70d`）。同步下一版先看[版本发现和预演](03-build-versioning-and-release.md)。预演使用 `candidate.json`，正式构建使用 `pin.json`。 |
| 隔离试编 | `codex/nikki-concord-097` 对齐 FlClash `v0.9.7`（`d488ab6`）、Concord `75f4014`、Prism UI `c661c80` 和 Flutter `3.50.3`。升级起点为 `v0.9.6.2`。旧试编线 `codex/nikki-concord-096` 保留在 `9a83310`。见 [03 §5](03-build-versioning-and-release.md)。 |
| 试编结果 | [#43](https://github.com/fairyqianl/341Clash/actions/runs/51602100808) 的 `2372abd` 完整回归按上游复测规则通过。[#44](https://github.com/fairyqianl/341Clash/actions/runs/51602257636) 的 `79b91c0` 只扩充定向测试清单，双端打包和 Windows 覆盖安装通过。 |
| 签名打包 | [统一工作流 #45](https://github.com/fairyqianl/341Clash/actions/runs/51607536974) 通过双端打包，发布 [v0.9.7.1 Pre-release](https://github.com/fairyqianl/341Clash/releases/tag/v0.9.7.1)。三份资产已复算 SHA-256，见 [03 §5](03-build-versioning-and-release.md)。 |
| 定制入口 | [品牌与隔离标识](../../lib/common/nikki_identity.dart)、[一次性配置迁移](../../lib/nikki/upgrades.dart)、[首页与后台释放](../../lib/nikki/home_shell.dart)、[Android 网络默认值](../../android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt)。纯展示组件保留在 `lib/ui/nikki/`。 |
| 原版备用分支 | `main`（`603aa66`）/ `codex/341clash-v0.9.5` —— 原版 `341Clash`（Android `com.sqlpxc.clash341`）；平时保持冻结，仅在原版出问题需重编时使用 |
| 当前活跃分支 | **`codex/nikki-clash`** —— Android + Windows 双端持续更新线（小范围自用） |
| 最新功能提交 | `79b91c0` 通过快进合入，保留暖暖版主题、双端标识、后台释放保护和双栈默认地址。设置迁移到 9，数据库仍是 schema 27。见[里程碑](04-pitfalls-and-changelog.md)。 |
| 已发布 Pre-release | `v0.9.5`（`43f8b0f`，Android）→ `v0.9.5.1`（`8f683d8`，Android）→ `v0.9.5.2`（`7c18f03`，开始双端统一发布）→ `v0.9.5.3`（`f38a0cf`）→ `v0.9.5.4`（`de1ffe5`）→ `v0.9.5.5`（`44cd3ac`）→ `v0.9.6.1`（`8c378ac`）→ `v0.9.6.2`（`4b4d6e4`）→ **`v0.9.7.1`**（`79b91c0`，FlClash `v0.9.7` / Concord `75f4014`，Android ARM64 + Windows AMD64） |
| Android 标识 | `applicationId = "com.sqlpxc.nikkiclash"`；Kotlin `namespace` 与 MethodChannel 保持 `com.sqlpxc.clash341` |
| Windows 标识 | `NikkiClash.exe` / `NikkiClashCore.exe` / `NikkiClashHelperService` / `\\.\pipe\NikkiClashCore_*` / `com.sqlpxc\NikkiClash` / Inno `app_id = 9E4A2D18-7B3F-4C6E-A195-3D8F6B2E40C7` |
| 统一 CI 文件 | [`.github/workflows/build-android-arm64.yml`](../../.github/workflows/build-android-arm64.yml)。回归用 `[test only]` 或 `platforms=tests`，详见 [03 §3](03-build-versioning-and-release.md)。 |

---

## 3. 本机环境约束与开发工作方式

- **当前工作区默认没有 Flutter / Dart / Go / Rust(`cargo`) / Java / Android SDK / Gradle / Inno Setup / `gh` CLI**。先核对实际可用工具。隔离副本可以做部分本地验证，完整构建仍看双端流水线。
  - 本机不能运行 `flutter analyze`、`flutter test`、`build_runner`、`cargo test` 或本地打包；`plugins/prism_ui` 在本地工作区可能为未初始化 submodule。
  - **全部编译、Rust Helper 单测、签名与 Pre-release 发布均由 GitHub Actions 云端执行**（`ubuntu-latest` 编 Android ARM64、`windows-2022` 编 Windows AMD64 `setup.exe` + `portable.zip`、末尾合并统一 `SHA256SUMS` 发版）。
- **本机 Git**：
  - Windows PowerShell 下若 `git` 不在默认 `PATH`，可在 `$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/git/cmd/git.exe` 查找。
  - 本地分支默认未设 upstream tracking，发布和试编要分开。先核对当前分支，试编使用 `git push origin codex/nikki-concord-097`，开发线使用 `git push origin codex/nikki-clash`。
  - 认证走 HTTPS + Git Credential Manager，**严禁读取、打印或导出任何凭据或仓库 Secrets**。
- **无本地编译器时的防错铁律**：
  1. 任何新增或引用的 Dart / Kotlin / Rust / Go / Inno Setup 符号、参数名、可空性与返回值类型，**必须先读真实源码确认，绝不凭记忆猜测**。
  2. 推送前做括号配平检查（`{}` / `()` / `[]`）与 `git diff` 逐行复核。
  3. **严禁直接增删 `@freezed` / `@riverpod` 模型字段**（本机无 `build_runner`）；新增一次性设置在 `lib/nikki/upgrades.dart` 追加空闲编号，并在 [`lib/database/migration.dart`](../../lib/database/migration.dart) 同步 `upgradeVersion`。同步上游时先看 [重号记录](04-pitfalls-and-changelog.md)，保留已发布的 6 和 7。
  4. **发布流程**忽略 Markdown、`.agents/**` 和独立验证工作流。仅运行测试时，在推送的最后一条提交信息中添加 `[test only]`，详见 [03 §3](03-build-versioning-and-release.md)。手动编译可取消勾选 `publish_release`。

---

## 4. 绝对红线（所有平台共用）

1. **角色与视觉红线**：
   - 全 App 角色**仅允许使用花仙暖暖**（樱花粉波浪卷发、白百合+薄荷叶+紫丁香花环、开心果绿奶油长裙、暖梅棕线稿），**严禁出现大喵（Momo）、NPC 或其他角色**。
   - 保持「奇迹花庭 · 琉璃白金」手绘鎏金琉璃风格，禁止回退为扁平纯色方块。
2. **双端共存隔离红线**：
   - **Android**：保持 `applicationId = "com.sqlpxc.nikkiclash"` 与 `namespace = "com.sqlpxc.clash341"`；不改动 4 个签名 Secrets，永不提交 `keystore.jks` / `local.properties`；保留 TV 图标不动。
   - **Windows**：`NikkiClash.exe`、`NikkiClashCore.exe`、`NikkiClashHelperService`、命名管道前缀 `\\.\pipe\NikkiClashCore_`、锁文件 `NikkiClash.lock`、数据目录 `com.sqlpxc\NikkiClash` 与 Inno Setup `app_id` 必须**全局一致**，确保与原版 `FlClash` / `341Clash` 共存互不冲突（详见 [`05-windows-desktop.md`](05-windows-desktop.md)）。
3. **业务与隐私红线**：
   - 「关于」页已按用户要求移除上游 Telegram 群与原图标贡献者（`June2`、`Arue`），合并主线时不可恢复。
   - 除非明确要求，不改设置菜单翻译（`lib/l10n/`、`arb/`）与 `core/` 代理核心逻辑。
   - 遵守 `AGENTS.md` 脱敏要求：**严禁向仓库文件写入本机用户名、本机绝对路径、主机名或个人邮箱**。
4. **版本与发布红线**：
   - 前三位严格对齐 `pubspec.yaml` 主线版本号（正式线 `0.9.7`），NikkiClash 修订只递增第 4 位（`vX.Y.Z.N`）。
   - NikkiClash **永远发布为 Pre-release（绝不设为 Latest）**，且必须附带合并后的 `NikkiClash-<version>-SHA256SUMS`。

---

## 5. 长期维护协议（Living Doc Protocol）

为了保证后续任意助手都能持续无损接手，每次在 `codex/nikki-clash` 落地实质变更后，**收尾时同步更新本目录对应位置**（因为 `paths-ignore` 已忽略 `.agents/**`，单独补文档也不会触发无谓构建）：

1. **新发了版本 / 新合了主线**：更新本页「第 2 节：快照」的 `最新功能提交` / `已发布 Pre-release`，并在 [`04-pitfalls-and-changelog.md`](04-pitfalls-and-changelog.md) 里程碑表追加一行。
2. **新增 UI 组件或素材**：在 [`01-design-system-and-assets.md`](01-design-system-and-assets.md) 登记组件职责与素材路径。
3. **改动 Android 生命周期 / 内存 / VPN**：同步更新 [`02-android-memory-and-network.md`](02-android-memory-and-network.md)。
4. **改动 Windows 标识 / Helper / 打包 / 桌面交互**：同步更新 [`05-windows-desktop.md`](05-windows-desktop.md)。
5. **踩到新坑（编译错误、真机异常、CI 脚本坑）**：记录到 [`04-pitfalls-and-changelog.md`](04-pitfalls-and-changelog.md) 第 1 节，让下一位助手永不再踩。
