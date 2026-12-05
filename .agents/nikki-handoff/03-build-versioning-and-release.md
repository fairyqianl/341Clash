# 03 · 版本号体系、云端编译与全自动 Pre-release 发布流程

## 1. 对齐主线的四段版本号规则（`vX.Y.Z.N`）

为了在长期自用更新的同时，一眼看出当前对应的上游 FlClash 主线版本：

- **前三位 `X.Y.Z`**：严格锁死对齐 `pubspec.yaml` 中的上游主线版本（当前为 `0.9.5`），**不要私自递增前三位**。
- **第 4 位 `.N`**：NikkiClash 自己的修订序号，自动从 `.1` 递增（`v0.9.5.1` → `v0.9.5.2` → `v0.9.5.3` ...）。
- **将来合并上游新版（例如 `0.9.6`）时**：`pubspec.yaml` 更新为 `0.9.6+...` 后，CI 自动识别主线基线变为 `0.9.6`，下一版自动从 `v0.9.6.1` 起步。

### 代码侧支持清单
1. [`lib/common/release_version.dart`](../../lib/common/release_version.dart)：
   - `ReleaseVersion` 新增可选字段 `revision`（默认 `0`），正则支持可选第 4 段 `(?:\.(\d+))?`。
   - 比较顺序：`major` → `minor` → `patch` → `revision` → `prerelease` → `build`。
   - 排序关系：`v0.9.5` < `v0.9.5.1` < `v0.9.5.2` < `v0.9.5.10` < `v0.9.6` < `v0.9.6.1`。
   - `toString()` 当 `revision == 0` 时保持 `v0.9.5`，非 0 时输出 `v0.9.5.1`（直接用于「关于」页面版本标签与更新卡片）。
2. [`lib/common/release_asset.dart`](../../lib/common/release_asset.dart)：
   - `releaseFilePrefix = 'NikkiClash'`。
   - `_version` 正则扩展支持 `^\d+\.\d+\.\d+(?:\.\d+)?(-[0-9A-Za-z.]+)?$`，因此 `v0.9.5.1` 自动生成并校验：
     - 安装包：`NikkiClash-0.9.5.1-android-arm64.apk`
     - 校验文件：`NikkiClash-0.9.5.1-SHA256SUMS`（格式 `<64位小写sha256>  <文件名>\n`，中间严格两个空格）
   - `namesReleaseFiles(tag)` 额外用 `_stableRebuildTag` 保持拒绝 `v1.2.0+1` 这类非预发布 `+` 形态，兼容原有契约。
3. [`lib/common/migration.dart`](../../lib/common/migration.dart)：
   - `upgradeVersion` 升至 `7`，新增 `_migrateNikkiPreReleaseChannel`，**无论是从旧版升级还是朋友全新安装，都会一次性将 `updateChannel` 默认设为 `UpdateChannel.pre`**，之后允许用户自由修改且不再覆盖。

---

## 2. 与原版 `341Clash` 的更新隔离原理

两个变体共用同一个 Public 仓库 `fairyqianl/341Clash`（`lib/common/constant.dart`），但更新互不干扰：

| 维度 | 原版 `341Clash`（`main` 分支） | `NikkiClash`（`codex/nikki-clash` 分支） |
| --- | --- | --- |
| 包名 `applicationId` | `com.sqlpxc.clash341` | `com.sqlpxc.nikkiclash` |
| 更新通道 | `UpdateChannel.stable`（查 `releases/latest`） | `UpdateChannel.pre`（遍历 `releases` 列表） |
| Release 类型 | 若将来需要发版，走正式版 `Latest` | **永远标记为 `Pre-release`**（从不设为 `Latest`） |
| 校验文件过滤 | 仅匹配 `341Clash-<ver>-SHA256SUMS` | 仅匹配 `NikkiClash-<ver>-SHA256SUMS` |

- 因为 `releases/latest` 永不返回 Pre-release，原版 `341Clash` 用户永远不会被 NikkiClash 弹窗打扰。
- 又因为 `UpdateChannel.pre` 在 [`lib/common/request.dart`](../../lib/common/request.dart) 中严格核对 `updateChecksumsName(tag)`，NikkiClash 只会认带 `NikkiClash-*-SHA256SUMS` 的 Release，并先校验 SHA-256 再调用系统 `PackageInstaller` 安装。

---

## 3. 全自动云端编译与发版 Workflow

核心文件：[`.github/workflows/build-android-arm64.yml`](../../.github/workflows/build-android-arm64.yml)（权限 `contents: write`，并发组 `android-arm64-${{ github.ref }}`，`cancel-in-progress: false`）。

### 触发与行为
1. **`push` 到 `codex/nikki-clash`（日常主力流程）**：
   - 自动解析 `pubspec.yaml` 前三位得到 `BASE_VERSION`（`0.9.5`）。
   - 执行 `git fetch --tags --force origin`，扫描已有 `v${BASE_VERSION}.*` 标签并按数值排序加 1，得到 `RELEASE_TAG`（例如下一版自动变成 `v0.9.5.2`）。
   - 调用 `dart tool/package.dart android --targets apk --arch arm64 --env stable --tag "$RELEASE_TAG" -v`，自动在 `dist/` 同时生成签名 APK 与 `SHA256SUMS`。
   - 上传 14 天 Actions Artifact（`NikkiClash-android-arm64`，含 APK 与 `SHA256SUMS`）。
   - 调用 GitHub Runner 内置 `gh release create`（使用 `GH_TOKEN: ${{ github.token }}`，**无浏览器 50 MiB 上传限制**）自动发布 **Pre-release**，附带中文发布说明、APK 及 `SHA256SUMS`（若同名 tag 已存在则自动 `--clobber` 覆盖上传并更新说明）。
2. **`workflow_dispatch`（手动精细控制）**：
   - `source_tag`：留空则自动递推 `v<pubspec>.<N>`；填值则按指定 tag 构建（自动补全前导 `v`）。
   - `publish_release`：布尔开关，默认 `true`；若只想试编验证而不发 Release，取消勾选即可。
3. **`push` 到 `main`**：
   - 仅执行编译与 Artifact 上传，`SHOULD_PUBLISH=false`，绝不误发 NikkiClash Pre-release。

### 纯文档 / 非发版提交注意事项
- 当前 workflow 未配置 `paths-ignore`。**如果只想提交文档/注释且不希望触发一次新的 APK 编译与 `v0.9.5.N` 发版，请在 commit message 中包含 `[skip ci]`**（GitHub Actions 会自动跳过该次 `push` 触发）。

---

## 4. 未来合并上游 FlClash 主线的参考步骤

当上游 `FlClash` 发布重要新版本（如 `v0.9.6`）且需要同步到 `codex/nikki-clash` 时：
1. **不要动 `main`**（除非用户明确要求同步更新原版 `341Clash`）。
2. 在 `codex/nikki-clash` 上合并上游 tag，重点检查以下定制冲突热点文件：
   - 品牌与包名：`android/app/build.gradle.kts`、`lib/common/constant.dart`、`lib/common/release_asset.dart`、`lib/common/release_version.dart`、`lib/common/migration.dart`、`android/common/src/main/res/values/strings.xml`。
   - 后台内存释放：`lib/pages/home.dart`、`lib/plugins/app.dart`、`lib/manager/app_manager.dart`、`android/app/src/main/kotlin/com/sqlpxc/clash341/MainActivity.kt`、`AppPlugin.kt`。
   - TUN 冷门私网与 DNS 路由：`android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt`。
   - UI 主题层：`lib/ui/nikki/*`、`lib/ui/scaffold/*`、`lib/views/about.dart`、`lib/views/dashboard/*`、`lib/views/proxies/*`、`lib/views/profiles/profiles.dart`、`lib/views/tools.dart`、`pubspec.yaml`。
3. 核对 `pubspec.yaml` 的新版本号（如 `0.9.6+...`），确认 `lib/views/about.dart` 未被恢复上游 TG 群/图标贡献者，确认 `lib/common/migration.dart` 的 `upgradeVersion` 高于上游值。
4. 推送到 `codex/nikki-clash` 后，Actions 会自动产出 `v0.9.6.1` Pre-release，旧版 `v0.9.5.x` 手机端自动收到更新推送。
