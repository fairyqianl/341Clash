# 03 · 版本号体系、双端云端编译与统一 Pre-release 发布流程

> 第 1 至 3 节描述开发线的发布流程。v0.9.6 隔离试编使用第 5 节的工作流，不触发发布。

## 1. 对齐主线的四段版本号规则（`vX.Y.Z.N`）

- **前三位 `X.Y.Z`**：严格锁死对齐 `pubspec.yaml` 的上游 FlClash 主线版本（开发线 `0.9.5`，试编线 `0.9.6`），**不要私自修改前三位**。
- **第 4 位 `.N`**：NikkiClash 修订序号，CI 自动递推（`v0.9.5.1` → `v0.9.5.2` → `v0.9.5.3` ...）。
- **将来合并上游新版（如 `0.9.6`）时**：`pubspec.yaml` 更新为 `0.9.6+...` 后，CI 自动识别新基线并从 `v0.9.6.1` 起步。

### 代码侧支持清单
1. [`lib/common/release_version.dart`](../../lib/common/release_version.dart)：
   - `ReleaseVersion` 新增可选字段 `revision`（默认 `0`），正则支持 `(?:\.(\d+))?`。
   - 排序：`v0.9.5` < `v0.9.5.1` < `v0.9.5.2` < `v0.9.5.10` < `v0.9.6` < `v0.9.6.1`。
2. [`lib/common/release_asset.dart`](../../lib/common/release_asset.dart)：
   - `releaseFilePrefix = NikkiIdentity.name`（`NikkiClash`）；`_version` 支持四段版本，同时用 `_stableRebuildTag` 保持拒绝 `v1.2.0+1`。
   - 统一文件名规范（以 `v0.9.5.2` 为例）：
     - Android ARM64：`NikkiClash-0.9.5.2-android-arm64.apk`
     - Windows 安装版：`NikkiClash-0.9.5.2-windows-amd64-setup.exe`（支持应用内自动校验更新）
     - Windows 便携版：`NikkiClash-0.9.5.2-windows-amd64-portable.zip`（解压即用，更新时跳转 Release 页）
     - 统一校验文件：`NikkiClash-0.9.5.2-SHA256SUMS`（Android 与 Windows 所有产物哈希合并在同一文件中）
3. [`lib/database/migration.dart`](../../lib/database/migration.dart)：
   - `currentVersion = 1` 管备份兼容，`upgradeVersion = 7` 管一次性设置。[`lib/nikki/upgrades.dart`](../../lib/nikki/upgrades.dart) 在原有 1–5 之后注册 6（旧默认蓝）和 7（切到预览通道）。首次安装先应用 `nikkiInstallDefaults` 再一次保存；升级保存失败不推进编号；已完成第 7 步的用户保留手动选择。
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
- [`lib/common/request.dart`](../../lib/common/request.dart) 的 `UpdateChannel.pre` 仅接受附带 `NikkiClash-<ver>-SHA256SUMS` 的 Release，下载前先核对 SHA-256。

---

## 3. 双端统一自动化 Workflow（4-Job 流水线）

核心文件：[`.github/workflows/build-android-arm64.yml`](../../.github/workflows/build-android-arm64.yml)（文件名沿用旧名以保持链接稳定，工作流显示名为 **`Build NikkiClash (Android + Windows)`**，默认 `contents: read`，仅发布任务使用 `contents: write`，按分支分别排队执行测试和发版，`cancel-in-progress: false`）。

### 触发与忽略规则
- **`push` 到 `codex/nikki-clash`**：
  - 发布流程忽略 `**.md`、`.agents/**` 和 `.github/workflows/verify-flclash.yml`。单独修改验证工具只触发 [§4](#4-未来合并上游-flclash-主线的参考步骤) 的兼容检查。
  - 代码/素材改动推送后自动同时编译 Android ARM64 与 Windows AMD64，递推下一版 `v<base>.<N>` 并发布 Pre-release。
- **`workflow_dispatch`（手动控制）**：
  - `source_tag` 留空自动递推。手填只接受当前基线的 `vX.Y.Z.N`，可省略 `v`，`N` 为不带前导零的正整数。发布时拒绝复用其他提交的标签。
  - `publish_release`：布尔值，默认 `true`（取消勾选可用于纯试编验证）。
  - `platforms` 可选 `all`（默认）、`android`、`windows`、`tests`。选 `tests` 只运行回归，不签名、不打包、不发版。新标签只编一端时只留 Actions 产物。要补发单端，指定当前提交已经发布的预发布标签。
- **`push` 到 `main`**：仅编译产出 Artifact，`SHOULD_PUBLISH=false`，绝不误发 NikkiClash Pre-release。

### 4 个 Job 流程
1. **`meta`（`ubuntu-latest`）**：先执行 [发布脚本测试](../../.github/scripts/prepare-release.test.mjs)，再读取 `pubspec.yaml` 前三位、拉取远端 tag 计算 `RELEASE_TAG`、决定 `should_publish` / `build_android` / `build_windows`。
2. **`android-arm64`（`ubuntu-latest`）**：Flutter `3.50.1` + Go `1.27.1` + Java `17` + NDK `r28c` + 拉取固定 SHA-256 CA bundle → 临时关闭 Go/Rust 构建钩子，执行定向 Flutter 静态分析和 29 个测试文件 → 还原 `pubspec.yaml` 再解码 4 个 Android 签名 Secrets → `dart tool/package.dart android --targets apk --arch arm64 --env stable --tag ...` → 上传 `artifact-android-arm64`（含 `.apk`、`SHA256SUMS`、`manifest.json`）。
3. **`windows-amd64`（`windows-latest`）**：开启 `core.longpaths` + 安装 Inno Setup 6 + Rust cache + Go `1.27.1` + Flutter `3.50.1` + 固定 CA bundle → 对照 Android 校验 Windows 的 TUN 和 DNS，运行 Rust `windows::tests` 和 **`cargo test --manifest-path services/helper/Cargo.toml --features windows-service`** + `dart tool/package.dart windows --targets exe,zip --arch amd64 --env stable --tag ...` → 上传 `artifact-windows-amd64`（含 `setup.exe`、`portable.zip`、`SHA256SUMS`、`manifest.json`）。
4. **`publish`（`ubuntu-latest`）** 使用 [prepare-release.mjs](../../.github/scripts/prepare-release.mjs) 检查两端清单的文件名、版本、提交、长度和 SHA-256。单端补发还要核对标签指向、预发布状态，从 GitHub API 读取留存产物的 `digest`。缺项即停。三份安装包的哈希合为一份 `SHA256SUMS`，补发时最后更新清单。

签名前的 29 个定向测试文件覆盖安装隔离、更新、迁移、内网地址、主题分层、导航、窗口缩放、字体、出站状态、代理分组焦点、导出和打包。定向检查失败会阻止发版。仅手动编译 Windows 时不会运行 Android Job。

**独立回归**。手动选 `platforms=tests`，或在推送的最后一条提交信息中写入 `[test only]`。此时仅运行 `meta`，临时关闭 Go 构建钩子，保留 Rust，跳过签名、打包和发布。与双端发布分开排队。发版时保持目标提交不变，发布结束后再推文档。

- 默认运行 `dart run tool/test.dart -- --reporter expanded`，不采集用不到的覆盖率，30 分钟超时。初测失败时由上游工具单独重跑相关文件，[报告脚本](../../.github/scripts/flutter-failures.mjs) 分开标明初测和复测结果。以整体退出码判断是否通过。
- 定向复测时，在带标记的提交末尾单独写一行 `Tests: test/pages/home_test.dart test/views/dashboard/layout_test.dart`。文件名用空格分隔，只接受已存在的 `test/**/…_test.dart` 路径。使用 `flutter test` 单独运行这些文件。提交信息会公开，只写仓库相对路径。

本机可用 `node --test .github/scripts/prepare-release.test.mjs` 检查双端发布和两种补包。`tool/package.dart check` 检查合并目录下的暖暖版三份产物与校验清单。`test/tool/flutter_pin_test.dart` 读取现行工作流；Telegram、Homebrew 等上游检查读取 `upstream-build-reference.yaml.disabled`，不要恢复 `build.yaml` 来修测试。

---

## 4. 未来合并上游 FlClash 主线的参考步骤

当前验证目标是 [FlClash v0.9.6](https://github.com/concord-net/FlClash/releases/tag/v0.9.6)。在开发或试编分支根目录使用 Node.js 和支持 `merge-tree --merge-base` 的 Git。[预演脚本](preview-upstream.mjs) 默认读取 [pin.json](upstream/pin.json)，核对标签指向的完整提交及其 `concord` 子模块提交。

```powershell
node .agents/nikki-handoff/preview-upstream.mjs
```

脚本只读取已提交的 `HEAD`，在临时裸仓库获取上游最近 256 层历史，完成后清理。若找不到共同祖先，先核对浅克隆边界。它不会改工作树、引用或子模块。

- `direct` 列出原始冲突，`mapped` 对上游基线与目标的 Android 源码模拟包名和目录替换。`review` 收集上游变动的关键文件。`identityReview` 单列未报映射冲突、但含原版标识或打包与协议常量的候选文件。按内容筛查会有误报，仍需核对打包脚本和卸载路径。
- `migrations` 在 `lib/common` 和 `lib/database` 查找迁移表，`overlap` 给出上游新增范围内的重号，`conflicts` 列出双方函数名。未识别时检查 `needsReview`，不能把 `null` 当作无冲突。
- 换目标先用 `node .agents/nikki-handoff/preview-upstream.mjs <tag> <完整提交SHA>` 只读预演。核对发布来源、返回的 `target` 和 `concord` 以及新版本的构建脚本后，再更新 `pin.json` 的三个字段并单独推送。不要跟踪浮动分支。

[Verify FlClash compatibility](../../.github/workflows/verify-flclash.yml) 只在开发分支推送上述脚本、`upstream/**` 验证文件或该工作流时运行。它读取仓库，不使用签名凭据，不写标签。Linux 在独立副本核对 JNI、FFI 与 IPC，检查 Android ARM64 JNI，运行会话、TUN 选项与 Windows 路由规划测试。Windows 编译上游 Helper，在临时副本中验证服务名、注册表键、管道前缀和协议号，不安装服务。摘要和日志给出预演结果。测试通过只表明这些接口与拟议适配可行，实际整合与双端构建见第 5 节。

1. 保持 `main`（原版 `341Clash`）不动。先核对上游提交 SHA 和共同祖先，用独立临时仓库预演合并，避免混用同名标签。若上游已切换到 Concord，先看 [04 §1 的同步预演记录](04-pitfalls-and-changelog.md)，单独验证新版核心和打包链路后再将结果合入 `codex/nikki-clash`。
2. 重点核查以下定制冲突热点：
   - **版本与更新**：`lib/common/constant.dart`、`release_version.dart`、`release_asset.dart`、`lib/database/migration.dart`、`network.dart`、`link_receiver.dart`、`lib/common/nikki_identity.dart`、`lib/nikki/upgrades.dart`（先核对 [04 §1](04-pitfalls-and-changelog.md) 的重号处理）、`test/common/app_update_test.dart`、`test/tool/package_test.dart`。
   - **Android 定制**：`android/app/build.gradle.kts`、`MainActivity.kt`、`AppPlugin.kt`、`NikkiDefaults.kt`、`VpnService.kt`、`lib/nikki/home_shell.dart`、`lib/plugins/app.dart`。
   - **Windows 定制**：[`tool/nikki/windows-tun.patch`](../../tool/nikki/windows-tun.patch)、`plugins/rust_api/rust/src/{launch,proxy}/windows.rs`、`build_config.yaml`、`lib/common/path.dart`、`windows/{CMakeLists.txt,runner/*,packaging/exe/*}`、`services/helper/{build.rs,names.txt,src/service/{hub,protocol,peer,windows}.rs}`、`tool/src/package/windows.dart`。
   - **Nikki UI 与素材**：`lib/nikki/*`、`lib/ui/nikki/*`、`lib/ui/scaffold/*`、`lib/manager/{app_manager,window_manager}.dart`、`lib/providers/state/theme.dart`、`lib/views/{about,tools,dashboard/*,proxies/*,profiles/profiles,connection/requests*}.dart`、`pubspec.yaml`。
   - **CI**：`.github/workflows/build-android-arm64.yml`（确认固定 `CA_BUNDLE`、Flutter/Go/NDK 版本与上游新要求一致）。
3. 核对关于页、独立标识和双端回归。在迁移完发布流程并完成打包验证前，保持试编分支独立。

## 5. Concord 隔离试编

[试编工作流](../../.github/workflows/nikki-concord-trial.yml) 仅监听 `codex/nikki-concord-096`。正常推送并行执行 Flutter 检查、Android ARM64 APK 和 Windows AMD64 目录构建。提交信息含 `[android only]` 时只验证 Android。两种单项标记不要同时使用。含 `[test only]` 时仅跑 Flutter 检查。后者可另起一行用 `Tests: test/pages/home_test.dart` 指定一个或多个以空格分隔的文件，省略时运行完整回归。仅授予读取仓库的权限，Android 在无发布密钥时自动使用调试签名和 `.dev` 后缀。工作流不上传安装包，不创建标签。

- 检查子模块提交与 [pin.json](upstream/pin.json) 一致，再应用 [Windows 补丁](../../tool/nikki/windows-tun.patch)，核对 CA 摘要并生成本地化。不要直接提交改过的子模块指针。
- 正式开发线的四任务流程仍引用旧的 Go 核心路径。合回前须同步 Flutter、Concord、Go、NDK 和原生依赖准备步骤，迁移测试路径与核心补丁，核验 Android 签名和递增版本码、Windows 安装版及便携版、统一 SHA-256 清单和四段版本更新。先以关闭发布的方式验证。
- #9 验证了 Android ARM64 和 Windows AMD64 的 Release 构建。Android 运行 `common`、`service`、`app`、`core` 四个模块的单元测试。Windows 在临时托管环境验证 77 项 Helper 测试和 10 项插件测试，包含会写入并清理注册表的端口测试。不要在日常机器执行这项注册表测试。
- 运行 `dart run tool/test.dart` 时，若测试文件在首轮失败，工具会将它单独重跑。查看 [测试摘要](../../.github/scripts/flutter-failures.mjs) 的首轮结果和重跑文件名，不要把两轮数字相加。
