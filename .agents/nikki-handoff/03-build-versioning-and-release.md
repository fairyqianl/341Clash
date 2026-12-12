# 03 · 版本号体系、双端云端编译与统一 Pre-release 发布流程

## 1. 对齐主线的四段版本号规则（`vX.Y.Z.N`）

- **前三位 `X.Y.Z`**：严格锁死对齐 `pubspec.yaml` 的上游 FlClash 主线版本（当前 `0.9.5`），**不要私自修改前三位**。
- **第 4 位 `.N`**：NikkiClash 修订序号，CI 自动递推（`v0.9.5.1` → `v0.9.5.2` → `v0.9.5.3` ...）。
- **将来合并上游新版（如 `0.9.6`）时**：`pubspec.yaml` 更新为 `0.9.6+...` 后，CI 自动识别新基线并从 `v0.9.6.1` 起步。

### 代码侧支持清单
1. [`lib/common/release_version.dart`](../../lib/common/release_version.dart)：
   - `ReleaseVersion` 新增可选字段 `revision`（默认 `0`），正则支持 `(?:\.(\d+))?`。
   - 排序：`v0.9.5` < `v0.9.5.1` < `v0.9.5.2` < `v0.9.5.10` < `v0.9.6` < `v0.9.6.1`。
2. [`lib/common/release_asset.dart`](../../lib/common/release_asset.dart)：
   - `releaseFilePrefix = 'NikkiClash'`；`_version` 支持四段版本，同时用 `_stableRebuildTag` 保持拒绝 `v1.2.0+1`。
   - 统一文件名规范（以 `v0.9.5.2` 为例）：
     - Android ARM64：`NikkiClash-0.9.5.2-android-arm64.apk`
     - Windows 安装版：`NikkiClash-0.9.5.2-windows-amd64-setup.exe`（支持应用内自动校验更新）
     - Windows 便携版：`NikkiClash-0.9.5.2-windows-amd64-portable.zip`（解压即用，更新时跳转 Release 页）
     - 统一校验文件：`NikkiClash-0.9.5.2-SHA256SUMS`（Android 与 Windows 所有产物哈希合并在同一文件中）
3. [`lib/common/migration.dart`](../../lib/common/migration.dart)：
   - `upgradeVersion = 7`，新增 `_migrateNikkiPreReleaseChannel`，首次升级与全新安装均一次性默认将 `updateChannel` 设为 `UpdateChannel.pre`，之后尊重用户手动修改。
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

核心文件：[`.github/workflows/build-android-arm64.yml`](../../.github/workflows/build-android-arm64.yml)（文件名沿用旧名以保持链接稳定，工作流显示名为 **`Build NikkiClash (Android + Windows)`**，权限 `contents: write`，并发组 `nikkiclash-release-${{ github.ref }}`，`cancel-in-progress: false`）。

### 触发与忽略规则
- **`push` 到 `codex/nikki-clash`**：
  - 已配置 `paths-ignore: ['**.md', '.agents/**']` —— **纯文档或本交接目录的修改推送不会触发构建与发版**。
  - 代码/素材改动推送后自动同时编译 Android ARM64 与 Windows AMD64，递推下一版 `v<base>.<N>` 并发布 Pre-release。
- **`workflow_dispatch`（手动控制）**：
  - `source_tag`：留空自动递推；填写则覆盖 tag（自动补全前导 `v`）。
  - `publish_release`：布尔值，默认 `true`（取消勾选可用于纯试编验证）。
  - `platforms`：`all`（默认）/ `android` / `windows`（支持单平台重编并增量合并进已有 Release！）。
- **`push` 到 `main`**：仅编译产出 Artifact，`SHOULD_PUBLISH=false`，绝不误发 NikkiClash Pre-release。

### 4 个 Job 流程
1. **`meta`（`ubuntu-latest`）**：读取 `pubspec.yaml` 前三位、拉取远端 tag 计算 `RELEASE_TAG`、决定 `should_publish` / `build_android` / `build_windows`。
2. **`android-arm64`（`ubuntu-latest`）**：Flutter `3.50.1` + Go `1.27.1` + Java `17` + NDK `r28c` + 拉取固定 SHA-256 CA bundle + 解码 4 个 Android 签名 Secrets → `dart tool/package.dart android --targets apk --arch arm64 --env stable --tag ...` → 上传 `artifact-android-arm64`（含 `.apk`、`SHA256SUMS`、`manifest.json`）。
3. **`windows-amd64`（`windows-latest`）**：开启 `core.longpaths` + 安装 Inno Setup 6 + Rust cache + Go `1.27.1` + Flutter `3.50.1` + 固定 CA bundle + 运行 **`cargo test --manifest-path services/helper/Cargo.toml --features windows-service`** + `dart tool/package.dart windows --targets exe,zip --arch amd64 --env stable --tag ...` → 上传 `artifact-windows-amd64`（含 `setup.exe`、`portable.zip`、`SHA256SUMS`、`manifest.json`）。
4. **`publish`（`ubuntu-latest`）**：下载所有已构建平台 Artifact → 按 `manifest.json` 逐一复算校验 SHA-256 → 若同名 Release 已存在则先下载原有 `SHA256SUMS` 做按文件名去重合并（单平台重编不丢另一平台哈希）→ 通过 `gh release create/upload --prerelease` 自动发布（无浏览器 50 MiB 上传限制）。

---

## 4. 未来合并上游 FlClash 主线的参考步骤

1. 保持 `main`（原版 `341Clash`）不动，仅在 `codex/nikki-clash` 合并上游新版本 tag。
2. 重点核查以下定制冲突热点：
   - **版本与更新**：`lib/common/constant.dart`、`release_version.dart`、`release_asset.dart`、`migration.dart`（确保 `upgradeVersion` 高于上游）、`test/common/app_update_test.dart`、`test/tool/package_test.dart`。
   - **Android 定制**：`android/app/build.gradle.kts`、`MainActivity.kt`、`AppPlugin.kt`、`android/service/.../VpnService.kt`、`lib/pages/home.dart`、`lib/plugins/app.dart`。
   - **Windows 定制**：`build_config.yaml`、`lib/common/path.dart`、`windows/{CMakeLists.txt,runner/*,packaging/exe/*}`、`services/helper/{build.rs,src/service/{hub,peer,windows}.rs}`、`tool/src/package/windows.dart`。
   - **Nikki UI 与素材**：`lib/ui/nikki/*`、`lib/ui/scaffold/*`、`lib/manager/{app_manager,window_manager}.dart`、`lib/providers/state/theme.dart`、`lib/views/{about,tools,dashboard/*,proxies/*,profiles/profiles,connection/requests*}.dart`、`pubspec.yaml`。
   - **CI**：`.github/workflows/build-android-arm64.yml`（确认固定 `CA_BUNDLE`、Flutter/Go/NDK 版本与上游新要求一致）。
3. 核对 `lib/views/about.dart` 未被恢复上游 TG 群与旧图标贡献者，然后推送 `codex/nikki-clash` 触发自动双端编译与 `v<新主线>.1` Pre-release。
