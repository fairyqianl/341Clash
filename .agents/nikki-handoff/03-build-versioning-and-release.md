# 03 · 版本号体系、双端云端编译与统一 Pre-release 发布流程

> 正式开发线 `codex/nikki-clash` 已对齐 FlClash `v0.9.7`。隔离试编分支 `codex/nikki-concord-097` 已快进合入。原版 `main` 和 `codex/341clash-v0.9.5` 保持冻结。

## 1. 对齐主线的四段版本号规则（`vX.Y.Z.N`）

- **前三位 `X.Y.Z`**：严格锁死对齐 `pubspec.yaml` 的上游 FlClash 主线版本（当前正式开发线 `0.9.7`），**不要私自修改前三位**。
- **第 4 位 `.N`**：NikkiClash 修订序号，CI 自动递推（`v0.9.5.1` → `v0.9.5.2` → `v0.9.5.3` ...）。
- **合并上游新版（如 `0.9.7`）时**：`pubspec.yaml` 更新为 `0.9.7+...` 后，CI 自动识别新基线并从 `v0.9.7.1` 起步。

Android 的版本名保持 `X.Y.Z`。四段版的 [构建号](../../tool/src/package/android.dart) 为 `2027000000 + ((X × 100 + Y) × 100 + Z) × 1000 + N`。旧版 `v0.9.5.5` 的 ARM64 APK 实际版本码为 `2026112401`。Flutter 切分 ABI 时还会增加偏移，判定能否覆盖安装要查 APK 中的最终值。拒绝 X 超过 6、Y 或 Z 超过 99、N 超过 999 的标签，超出时先重新规划编号。相同标签重复打包保持相同编号。

### 代码侧支持清单
1. [`lib/common/release_version.dart`](../../lib/common/release_version.dart)：
   - `ReleaseVersion` 新增可选字段 `revision`（默认 `0`），正则支持 `(?:\.(\d+))?`。
   - 排序：`v0.9.5` < `v0.9.5.1` < `v0.9.5.2` < `v0.9.5.10` < `v0.9.6` < `v0.9.6.1`。
2. [`lib/common/release_asset.dart`](../../lib/common/release_asset.dart)：
   - `releaseFilePrefix = NikkiIdentity.name`（`NikkiClash`）；`_version` 支持四段版本，同时用 `_stableRebuildTag` 保持拒绝 `v1.2.0+1`。
   - 统一文件名规范（以 `v0.9.5.2` 为例）：
     - Android ARM64：`NikkiClash-0.9.5.2-android-arm64.apk`
     - Windows 安装版：`NikkiClash-0.9.5.2-windows-amd64-setup.exe`（安装包）
     - Windows 便携版：`NikkiClash-0.9.5.2-windows-amd64-portable.zip`（解压即用）
     - 统一校验文件：`NikkiClash-0.9.5.2-SHA256SUMS`（Android 与 Windows 所有产物哈希合并在同一文件中）
3. [`lib/database/migration.dart`](../../lib/database/migration.dart)：
   - `currentVersion = 1` 管备份兼容，`upgradeVersion = 9` 管一次性设置。[`lib/nikki/upgrades.dart`](../../lib/nikki/upgrades.dart) 在原有 1–5 之后注册 6（旧默认蓝）和 7（切到预览通道）。首次安装先应用 `nikkiInstallDefaults` 再一次保存；升级保存失败不推进编号；已完成第 7 步的用户保留手动选择。 暖暖版 8、9 透传配置，保留原有主色、色板和用户选择。数据库仍为 schema 27。
4. [`tool/src/package/windows.dart`](../../tool/src/package/windows.dart)：
   - Inno Setup 的 `APP_VERSION` 使用 `context.version`（如 `0.9.5.2`）而非 `pubspecVersion`，与 Release 标签保持一致。

---

## 2. 与原版 `341Clash` 的更新隔离原理

两个变体共用同一个 Public 仓库 `fairyqianl/341Clash`（[`lib/common/constant.dart`](../../lib/common/constant.dart)），通过通道与校验文件前缀实现双保险隔离：

| 维度 | 原版 `341Clash`（`main` 分支） | `NikkiClash`（`codex/nikki-clash` 分支） |
| --- | --- | --- |
| 更新通道 | `UpdateChannel.stable`（查 `releases/latest`） | `UpdateChannel.pre`（遍历 `releases` 列表） |
| Release 类型 | 若将来发版，走正式版 `Latest` | **永远标记为 `Pre-release`**（从不设为 `Latest`） |
| 校验文件匹配 | 仅认 `341Clash-<ver>-SHA256SUMS` | 仅认 `NikkiClash-<ver>-SHA256SUMS` |

- `releases/latest` 永不返回 Pre-release，原版 `341Clash` 用户永不误弹窗。
- [`lib/common/request.dart`](../../lib/common/request.dart) 的 `UpdateChannel.pre` 仅接受附带 `NikkiClash-<ver>-SHA256SUMS` 的 Release。保留统一校验文件及原有文件名，兼容仍在应用内校验、安装的旧客户端。
- 从 v0.9.7.2 起，由 [更新动作](../../lib/providers/actions/update.dart) 在手动或自动检查后询问用户。确认后，[更新链接](../../lib/common/app_update.dart) 只按本仓库、目标标签及匹配的资产名生成。Android 使用系统浏览器下载 APK，Windows 按安装形态下载 EXE 或 ZIP。仅有标签或文件不匹配时打开该版本页面。系统未能打开时可复制链接。
- 浏览器下载后由用户核对 SHA-256 并安装。常规更新不进入应用内下载或静默安装。开发者菜单的显式下载测试单独保留。回归入口为 [更新对话框](../../test/widgets/update_dialog_test.dart) 和 [浏览器分流](../../test/widgets/update_browser.dart)。

---

## 3. 双端统一自动化 Workflow（4-Job 流水线）

核心文件：[`.github/workflows/build-android-arm64.yml`](../../.github/workflows/build-android-arm64.yml)（文件名沿用旧名以保持链接稳定，工作流显示名为 **`Build NikkiClash (Android + Windows)`**，默认 `contents: read`，仅发布任务使用 `contents: write`，按分支分别排队执行测试和发版，`cancel-in-progress: false`）。

### 触发与忽略规则
- **`push` 到 `codex/nikki-clash`**：
  - 发布流程忽略 `**.md`、`.agents/**` 和 `.github/workflows/verify-flclash.yml`。单独修改验证工具只触发 [§4](#4-未来合并上游-flclash-主线的参考步骤) 的兼容检查。
  - 代码/素材改动推送后自动同时编译 Android ARM64 与 Windows AMD64，递推下一版 `v<base>.<N>` 并发布 Pre-release。
- **`workflow_dispatch`（手动控制）**：
  - `source_tag` 留空自动递推。手填只接受当前基线的 `vX.Y.Z.N`，可省略 `v`，`N` 取 1 至 999，不能有前导零。发布时拒绝复用其他提交的标签。
  - `publish_release`：布尔值，默认 `true`（取消勾选可用于纯试编验证）。
  - `platforms` 可选 `all`（默认）、`android`、`windows`、`tests`。选 `tests` 只运行回归，不签名、不打包、不发版。新标签只编一端时只留 Actions 产物。要补发单端，指定当前提交已经发布的预发布标签。
- **`push` 到 `main`**：仅编译产出 Artifact，`SHOULD_PUBLISH=false`，绝不误发 NikkiClash Pre-release。

### 4 个 Job 流程

1. **meta** 核对 [Concord 固定提交](upstream/pin.json)、应用 [TUN 补丁](../../tool/nikki/windows-tun.patch)、校验 CA 并生成本地化。运行发布脚本测试、静态分析、`test/tool`、`test/nikki` 和定向回归，覆盖旧库升级、URL 订阅信任、配置路径、暂停订阅、更新、隔离、网络和界面。仅在测试时关闭 setup 构建钩子。两端打包各自检出新副本，共用相同的依赖准备步骤。
2. **android-arm64** 使用 Flutter 3.50.3、Go 1.27.3、Java 17 与 NDK r28c。先预演，再运行 `dart tool/package.dart android`。签名只在这个步骤使用原有 4 项 Secrets。退出时清除临时签名文件，保留运行 Gradle 单测所需的 SDK 路径。[APK 检查](../../.github/scripts/verify-android.sh) 要求签名匹配、包名无 `.dev` 后缀，核对版本、核心接口及网卡参数。随后运行五模块单测，包括 `observer` 的多版本网络回放。
3. **windows-amd64** 使用 Windows 2022、NASM、LLVM 和 Inno Setup 6，运行 Helper 与插件测试。生成安装版和便携包，检查网卡地址、DLL → Core → Helper 摘要。[安装验证](../../.github/scripts/verify-windows.ps1) 仅在 GitHub 托管的临时 Windows 环境运行，核对安装注册项、卸载器和两种包中的文件。
4. **publish** 对完整双端包先用 [prepare-release.mjs](../../.github/scripts/prepare-release.mjs) 核对文件名、版本、提交、大小和摘要，再独立运行 `dart tool/package.dart merge` 与 `check`。要求两份 SHA-256 清单一致，逐件复算。只有 `refs/heads/codex/nikki-clash` 且 `should_publish=true` 才执行发布步骤。单端补发必须属于同一提交的现有预发布，保留端摘要从 GitHub API 获取，最后更新总清单。

**独立回归**。手动选 `platforms=tests` 或在最后一条提交信息中写入 `[test only]`。此时仅运行 meta，跳过签名、打包和发布，保留 Rust 构建钩子。

- 完整回归先构建调试版 Concord，检查 `tool/check_sent_config.dart` 并设置 `CONCORD_BIN`，再运行 `dart run tool/test.dart -- --reporter expanded`，不采集用不到的覆盖率，30 分钟超时。初测失败时由上游工具单独重跑相关文件，[报告脚本](../../.github/scripts/flutter-failures.mjs) 分开标明初测和复测结果。以整体退出码判断是否通过。
- 定向复测时，在带标记的提交末尾单独写一行 `Tests: test/pages/home_test.dart test/views/dashboard/layout_test.dart`。文件名用空格分隔，只接受已存在的 `test/**/…_test.dart` 路径。使用 `flutter test` 单独运行这些文件。提交信息会公开，只写仓库相对路径。

本机可用 `node --test .github/scripts/prepare-release.test.mjs` 检查双端发布和两种补包。`tool/package.dart check` 检查合并目录下的暖暖版三份产物与校验清单。`test/tool/flutter_pin_test.dart` 读取现行工作流；Telegram、Homebrew 等上游检查读取 `upstream-build-reference.yaml.disabled`，不要恢复 `build.yaml` 来修测试。

---

## 4. 未来合并上游 FlClash 主线的参考步骤

在 `codex/nikki-*` 分支根目录使用带内置 `fetch` 的 Node.js（已测 24）和支持 `merge-tree --merge-base` 的 Git。[预演脚本](preview-upstream.mjs) 默认与兼容性工作流均读取 [candidate.json](upstream/candidate.json)，核对标签指向的完整提交及其 `concord` 子模块提交。`--ci` 限开发线和工作流指定的试编分支。只读预演的范围不授予试编或签名权限。

```powershell
node .agents/nikki-handoff/preview-upstream.mjs
node .agents/nikki-handoff/preview-upstream.mjs --latest
node .agents/nikki-handoff/preview-upstream.mjs --preview
```

三种模式按需选一。默认固定候选。`--latest` 查询官方 Latest 稳定版，`--preview` 从官方 Releases 首页最多 100 条中按发布时间选预览版。查询失败、提交不符或找不到匹配版本时中止。按需查询不会改写候选文件，也不用于自动构建。

合并预演使用已提交的 `HEAD`，在临时裸仓库获取上游最近 256 层历史，完成后清理。唯一共同祖先及其 Concord 必须匹配 `pin.json`。校验失败先核对历史深度、实际基线与锁定值。不要为通过预演而提前更改构建锁。

- `dependencies` 列出 Concord 与 Prism UI 的提交对照以及变动的依赖和工具链文件。`workingTreeChecks` 检查当前检出目录中的定制，不能证明合并结果正确。复核前先检查工作树，适配后再运行 `node --test .agents/nikki-handoff/upstream/*.test.mjs .github/scripts/*.test.mjs`。

- `direct` 列出原始冲突，`mapped` 对上游基线与目标的 Android 源码模拟包名和目录替换。`review` 收集上游变动的关键文件。`identityReview` 单列未报映射冲突、但含原版标识或打包与协议常量的候选文件。按内容筛查会有误报，仍需核对打包脚本和卸载路径。
- `kept` 仅在预演临时树中保留[清单](upstream/brand-assets.json)已核实的同路径品牌图片，须三方均为普通文件且本地 Git 对象匹配。`manual` 是重算后的冲突，脚本核对除 `kept` 外无增减。缺图、改名、删除、类型变化、未核实图片与 XML 留给人工，包名映射若将覆盖已有文件则预演中止。换图时先人工核准，再只更新对应的 `git rev-parse HEAD:<相对路径>` 对象。正式适配须再次确认，预演不写入合并分支。
- `migrations` 分别报告新增重号 `overlap`、已复用且语义可能不同的 `reused`、新增或改名步骤 `changed`。版本不明、表缺号、重号或不识别的展开会中止。只比较步骤名无法识别同名函数体变化，务必核对迁移源码。暖暖版保留 6、7。若候选含 `_followIconColor` 或 `_dropSystemRed`，不要把用户的橙色 `0xFFF04D13` 和红色 `0xFFFF383C` 跟随上游改写或从色板移除。不能只抬版本号。
- 换目标先用 `node .agents/nikki-handoff/preview-upstream.mjs <tag> <完整提交SHA>` 只读预演。核对发布来源、返回的 `target` 和 `concord` 以及新版本的构建脚本后，再单独更新 `candidate.json` 的三个字段。仅在隔离适配实际更新了上游基线时才同步更新 [构建锁 pin.json](upstream/pin.json)，其 Concord 必须与同一提交的 gitlink 一致。不要跟踪浮动分支。

[Verify FlClash compatibility](../../.github/workflows/verify-flclash.yml) 只在开发分支或指定试编分支推送上述脚本、`upstream/**` 验证文件或该工作流时运行。它读取仓库，不使用签名凭据，不写标签。Linux 在独立副本核对 JNI、FFI 与 IPC，检查 Android ARM64 JNI，运行会话、配置合成和提供者缓存路径、TUN 选项与 Windows 路由规划测试。Windows 编译上游 Helper，在临时副本中验证服务名、注册表键、管道前缀和协议号，不安装服务。摘要和日志给出预演结果。测试通过只表明这些接口与拟议适配可行，实际整合与双端构建见第 5 节。

1. 保持 `main` 冻结。核对候选提交、共同祖先和[历史冲突](04-pitfalls-and-changelog.md)，在隔离分支逐项适配。独立检查上游发版脚本与依赖变动，特别是编译期间能接触签名的代码。
2. 重点核查以下定制冲突热点：
   - **版本与更新**：`lib/common/constant.dart`、`release_version.dart`、`release_asset.dart`、`lib/database/migration.dart`、`network.dart`、`link_receiver.dart`、`lib/common/nikki_identity.dart`、`lib/nikki/upgrades.dart`（先核对 [04 §1](04-pitfalls-and-changelog.md) 的重号处理）、`test/common/app_update_test.dart`、`test/tool/package_test.dart`。
   - **Android 定制**：`android/app/build.gradle.kts`、`MainActivity.kt`、`AppPlugin.kt`、`NikkiDefaults.kt`、`VpnService.kt`、`lib/nikki/home_shell.dart`、`lib/plugins/app.dart`。
   - **Windows 定制**：[`tool/nikki/windows-tun.patch`](../../tool/nikki/windows-tun.patch)、`plugins/native/rust/src/{launch,proxy}/windows.rs`、`build_config.yaml`、`lib/common/path.dart`、`windows/{CMakeLists.txt,runner/*,packaging/exe/*}`、`services/helper/{build.rs,names.txt,src/service/{hub,protocol,peer,windows}.rs}`、`tool/src/package/windows.dart`。
   - **Nikki UI 与素材**：`lib/nikki/*`、`lib/ui/nikki/*`、`lib/ui/scaffold/*`、`lib/manager/{app_manager,window_manager}.dart`、`lib/providers/state/theme.dart`、`lib/views/{about,tools,dashboard/*,proxies/*,profiles/profiles,connection/requests*}.dart`、`pubspec.yaml`。
   - **CI**：`.github/workflows/build-android-arm64.yml`（确认固定 `CA_BUNDLE`、Flutter/Go/NDK 版本与上游新要求一致）。
3. 本地检查通过后，按第 5 节在获准的试编分支验证回归、签名、覆盖安装和双端成品。核对关于页、隔离标识、后台长连接、主题和备份恢复。若涉及共享基础改动，再核对完整回归。记录同一提交的双端产物与摘要。
4. 将未解冲突、兼容性检查、试编和设备验收结果交给维护者。由维护者决定是否正式合入并授权发布。开发线推送代码可能立即触发 Pre-release，预演通过或试编成功都不代替这个决定。

## 5. Concord 隔离试编

隔离分支 `codex/nikki-concord-097` 使用与发版相同的 [四任务工作流](../../.github/workflows/build-android-arm64.yml)。原 `nikki-concord-trial.yml` 已停用。试编会计算候选四段版本，正常签名和打包，只在 Actions 中短期保存产物，不推标签也不创建 Release。试编包与正式版共用应用标识和签名，安装会覆盖原应用，测试前请备份配置。

- 普通推送同时验证双端。只有试编分支推送可用 `[android only]` 或 `[windows only]` 单独验证一端，单端不会合并清单。不要混用单项标记。仅回归使用第 3 节的 `[test only]`。
- 在工作流 `env` 只维护一份上一版基准。`UPGRADE_FROM`、`UPGRADE_VERSION_CODE`、`UPGRADE_APK_SHA256`、`UPGRADE_SETUP_SHA256` 分别取自已发布四段版本、最终 ARM64 APK 和两份已核实资产。当前试编验证基准为 `v0.9.7.1`，最终版本码 `2027909001`，摘要见下方发布记录。不要根据文件名推断版本码。Android 固定签名证书指纹独立保留，新 APK 必须递增。仅试编下载基准包并先核验摘要，Android 校验证书与包信息，Windows 在一次性托管运行器覆盖安装。
- [构建选择](../../.github/scripts/build-plan.mjs) 使用工作流 `&trial` 指定的单一精确分支。沿用既有授权，改名时同步调整 `meta.if` 的完整引用并运行 `node --test .github/scripts/*.test.mjs`，不要使用分支通配符。两个单端标记不能同时出现。发布还受开发分支和 `should_publish` 双重约束。
- `tool/test.dart` 的复测统计见 [测试摘要](../../.github/scripts/flutter-failures.mjs)。首轮与复测通过数不能相加。Windows Helper 端口测试会写入和清除注册表，只在临时托管环境运行。

### 已验证范围

- 试编 #9 验证 Windows Helper 77 项与插件 10 项测试。不要直接提交为检查补丁而改过的子模块指针。
- 统一工作流 #29（运行 `50089144022`，提交 `a0037ab`）四项任务均成功。候选 `v0.9.6.1` 通过 551 项 Flutter 定向测试和 Android 的 `common`、`service`、`app`、`core` 四模块单测。新旧 APK 证书一致，版本码从 `2026112401` 增至 `2027908001`，其中新包的 ARM64 偏移为 2000。Windows 通过[覆盖安装、便携包与卸载检查](05-windows-desktop.md)。三份产物的文件名与 SHA-256 均通过应用更新器校验，发布步骤跳过。
- 仍需实机核对 Android 覆盖安装与配置保留、双端 VPN 或 TUN 路由、Windows Helper 实际启停和应用内更新下载及安装。便携版沿用手动更新。
- **正式发布。** `8c378ac` 已通过 `--ff-only` 合入 `codex/nikki-clash`，统一工作流 #31（run `50316788706`）四个任务全部成功并发布 `v0.9.6.1` Pre-release（非 Latest）。发布资产已独立复算：APK `3504321e1f25df67ea8fd10c6331bffe82f554461570ad9ae34a57681c27b30b`，便携版 `788cf4dad0884cab7a38c4c3c197fabb88316505318eeec669a8d7132776a9e0`，安装版 `5db5365b72b014bc73f45387b5719e2116068410e780f8ec51f212f85e6310a2`，三份哈希均与统一 `NikkiClash-0.9.6.1-SHA256SUMS` 及 GitHub 资产摘要一致。
- [试编 #32](https://github.com/fairyqianl/341Clash/actions/runs/51245398446) 对 `9885a59` 构建候选 `v0.9.6.2`。715 项定向测试通过。Android 签名与上一版一致，ARM64 版本码升至 `2027908002`。Windows 在托管运行器上验证从 `v0.9.6.1` 覆盖安装、便携包和静默卸载。双端三份产物的统一校验通过，发布步骤已跳过。
- [完整回归 #33](https://github.com/fairyqianl/341Clash/actions/runs/51245888150) 的 `9a83310` 仅增加试编分支不得发布或修复已有标签的测试。Flutter 通过 6,862 项，跳过 8 项，未打包。合入带有仅测试标记的提交时，核对最终推送的末条提交消息和整批路径，避免误选测试流程。
- [统一工作流 #36](https://github.com/fairyqianl/341Clash/actions/runs/51512379209) 的 `4b4d6e4` 四项任务全部成功，发布 [v0.9.6.2 Pre-release](https://github.com/fairyqianl/341Clash/releases/tag/v0.9.6.2)。715 项 Flutter 定向测试和 Android 四模块单测通过。APK 签名与 `v0.9.6.1` 相同，ARM64 版本码为 `2027908002`。发布后独立复算 APK `628634290a304a443518edac0b3eb3a0a088ffbe9000c96fe5873dea235d07b4`、便携版 `0a520b0a643e134de42aa066913458eea48e1720cfa536e5b3dc2c77c34257cd`、安装版 `56e3f9e81b9eae30e363250f736631ce5d8bf13c27a143036e2fc0e0896f47ab`，均与 `NikkiClash-0.9.6.2-SHA256SUMS` 及 GitHub 资产摘要一致。覆盖安装证据来自 #32，后台持续联网和资源占用仍需真机复测。

### v0.9.7 同步与发布

- 从 `57dc409` 建立隔离分支，合入 [FlClash v0.9.7](https://github.com/concord-net/FlClash/releases/tag/v0.9.7) 的 `d488ab6`，合并提交为 `de5a3f7`。构建使用 Concord `75f4014`、Prism UI `c661c80` 和 Flutter `3.50.3`。本地 40 项 Node 测试通过。
- [完整回归 #43](https://github.com/fairyqianl/341Clash/actions/runs/51602100808) 的 `2372abd` 构建 Concord 并验证配置。首轮 7,196 项通过、8 项跳过。两个用量记录开关测试在共享进程失败，按上游规则单独运行 `test/plugins/service_test.dart` 后 27 项全部通过。不要把复测数累加到首轮。
- [隔离试编 #44](https://github.com/fairyqianl/341Clash/actions/runs/51602257636) 在 `79b91c0` 增加四个定向测试文件，应用源码与 #43 相同。799 项通过，25 项需要外部核心的配置合成测试由完整回归执行。APK 证书与 `v0.9.6.2` 一致。Windows 托管运行器验证从 `v0.9.6.2` 覆盖安装、便携包和静默卸载。试编发布步骤跳过。
- [兼容性 #8](https://github.com/fairyqianl/341Clash/actions/runs/51607537075) 和[正式构建 #45](https://github.com/fairyqianl/341Clash/actions/runs/51607536974) 均通过。正式构建定向回归 799 项通过、25 项跳过。Android 五模块测试通过，最终 ARM64 版本码 `2027909001`。发布 [v0.9.7.1 Pre-release](https://github.com/fairyqianl/341Clash/releases/tag/v0.9.7.1) 后，独立复算 APK `cddd8c7fa61b1e6f9af54cf072052da6c47c6b4872fb91bb62029da49e3e153f`、便携版 `00645e0dee102969831750337c0896676d1fc02a4c926f7087b3519cab1858a1`、安装版 `bca42e67472c40472b73cf3579c788f5edc372191f8cba76daa75d2d2ee70f50`，均匹配统一清单和 GitHub 资产摘要。真机联网、交互、资源占用仍待验证。

### v0.9.7.2 浏览器下载与仪表盘外观

- [试编 #47](https://github.com/fairyqianl/341Clash/actions/runs/51982188234) 在 `0ae30ec` 通过四项检查。定向 Flutter 测试通过 936 项，跳过 25 项。双端打包、Windows 从 v0.9.7.1 覆盖安装、签名与清单检查均通过。试编不发布。
- [首次试编 #46](https://github.com/fairyqianl/341Clash/actions/runs/51981300067) 的开发者下载测试在模拟请求返回前检查状态。改为等待界面稳定后再检查，保留下载中和校验失败的断言。
- 新逻辑由发起检查的客户端决定。v0.9.7.1 升级到新版仍使用旧流程。真机回归需用新版检查更高版本，核对系统默认浏览器接管、安装包类型和取消行为，同时观察出口国旗、连接花章与断开告警。
- [正式构建 #48](https://github.com/fairyqianl/341Clash/actions/runs/51985422666) 在 `5da9907` 发布 [v0.9.7.2 Pre-release](https://github.com/fairyqianl/341Clash/releases/tag/v0.9.7.2)，与 #47 仅有本页交接记录差异。四项任务通过，定向回归 936 项通过、25 项跳过。Android 最终版本码 `2027909002`。以下为从公开链接独立复算的 SHA-256，均与统一清单和 GitHub 摘要一致。

| 产物 | SHA-256 |
| --- | --- |
| Android ARM64 APK | `8870f2082552eb8170d87e4e96d726c1e741212bdc9335033583f79ea0ceb605` |
| Windows AMD64 便携版 | `6270e3e8c77b8186456bc6effdcee2993f477a536612b2cd8b1a62ae48177f04` |
| Windows AMD64 安装版 | `2d8237ff93a78f732a60e7a58d3a0687bcb21152397208c1370519dfab00d688` |
