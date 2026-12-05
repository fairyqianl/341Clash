# 04 · 踩坑记录、防错清单与版本演进表

## 1. 已解决的典型坑点（切勿复犯）

### 坑 1：顶栏滚动出现一大块纯黑阴影
- **现象**：真机首页顶部状态栏与标题区发黑。
- **根因**：向 `ScaffoldBar` 传入 `Colors.transparent`（`0x00000000`，RGB 为纯黑），其顶部渐隐遮罩从 `0x00000000` 向半透明插值时呈现黑色。
- **解法**：在 [`lib/ui/scaffold/scaffold.dart`](../../lib/ui/scaffold/scaffold.dart) 中传 `palette.scrimBase`（浅色 `0x00FFF6FA`、深色 `0x001B122E`、纯黑 `0x000A0712`），`PrismScaffold(backgroundColor: Colors.transparent)` 保持透明。

### 坑 2：前台内存飙到 643.9 MB
- **现象**：切换几个页面后应用自身内存超过 600 MB。
- **根因**：4 个 `KeepScope` 保活页里叠加了 20+ 个 `BackdropFilter` 离屏模糊层。
- **解法**：仅在底部悬浮 `NikkiNavigationDock` 保留模糊；所有滚动卡片与按钮改用 `NikkiGlassSurface` 渐变+描边；所有图片加 `cacheWidth` 并由 `nikki_memory_guard.dart` 限制 `imageCache` 为 24 MB。

### 坑 3：改 Android TUN 私网地址导致「绕过私有路由地址」下 DNS 失效风险
- **根因**：`privateRouteAddress` 排除了 `192.168.0.0/16` 与 `fc00::/7`。原 `198.18.0.2` 恰好不在排除表里，改为 `192.168.174.102` 后若不单独放行路由，系统 DNS 请求不会进 TUN。
- **解法**：在 [`VpnService.kt`](../../android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt) 的 `addDnsServers()` 中显式 `addRoute(DNS, 32)` 和 `runCatching { addRoute(DNS6, 128) }`。

### 坑 4：企图用公网冷门 IP（如 `12.6.12.6`）做 TUN 地址
- **风险**：`12.0.0.0/8` 属于真实公网段（AT&T），WebRTC 吐出后会被 IP 检测站直接标红为「严重公网 IP 泄露 / 出口不一致」。TUN 必须使用冷门 RFC 1918 私网 `/30` + RFC 4193 ULA `/126`。

### 坑 5：无本地 Dart/Flutter 编译器时的云端编译报错案例
- `lib/ui/nikki/nikki_navigation_dock.dart` 曾漏导 `package:fl_clash/ui/icons/icons.dart`（`GlyphIcon` 未定义）→ 已修（`b4d525c`）。
- `Canvas.clipPath` 在 Flutter 中没有 `clipOp` 参数，镂空裁剪必须用 `PathFillType.evenOdd` → 已修（`b4d525c`）。
- `IconButtonData.isSelected` 类型是 `bool?` 而非 `bool`，必须写 `data.isSelected ?? false` → 已修（`b04aaec`）。
- `preferences.saveConfig(...)` 返回 `Future<bool>` 而非 `Future<void>`，切勿直接 `.catchError((_) {})`，应用 `try / catch (_) {}` 包裹 `await`。
- `async` 方法中 `await` 之后访问 `ModalRoute.of(context)` 前必须先判断 `if (!mounted)`。

### 坑 6：GitHub Actions Workflow 常见脚本坑
- Actions 表达式 `false || 'true'` 会求值为 `'true'`，布尔开关必须通过 `env` 传给 bash 判断。
- Windows 仓库的 `pubspec.yaml` 可能含 CRLF（`\r\n`），bash 提取版本前必须先 `tr -d '\r'`。
- bash 非引用 heredoc（`<<EOF`）中的反引号会被当作命令替换执行，生成 Markdown Release Notes 一律使用单引号 `printf '...'`。
- `set -euo pipefail` 下，`git tag -l ... | sed ... | sort -n | tail -n1` 需加 `|| true` 防止空匹配或 SIGPIPE 误退出。

### 坑 7：浏览器上传 APK 触发 50 MiB 沙盒上限
- 签名后的 ARM64 APK 约 77.9 MB，通过浏览器自动化工具手动上传 GitHub Release 附件会被 50 MiB 限制拦截。
- **解法**：已改为在 `.github/workflows/build-android-arm64.yml` 中由 GitHub Cloud Runner 通过 `gh release create` 直接上传 APK 与 `SHA256SUMS`，彻底免手工。

### 坑 8：升级通道与旧版 `v0.9.5` 过渡
- 旧版 `v0.9.5`（提交 `43f8b0f`）内仍是上游三段正则，不识别 `v0.9.5.1`；从 `v0.9.5.1`（提交 `8f683d8`）开始内置四段版本号解析并默认迁移至 `UpdateChannel.pre`，后续 `v0.9.5.2+` 可全程应用内一键更新。

---

## 2. 完整里程碑演进表（`codex/nikki-clash`）

| 提交 SHA | Run | 里程碑内容 |
| --- | --- | --- |
| `603aa66` (`main`) | Run #3 | 原版 `341Clash v0.9.5` 冻结基线（`com.sqlpxc.clash341`） |
| `f47c390` ~ `9dd45a4` | — | 初始 NikkiClash 独立包名分支（`com.sqlpxc.nikkiclash`）与早期背景/图标探索 |
| `dac5062` / `b4d525c` | Run #7 ✅ | 首版 Miraland Glass Conservatory 主题、54 个素材、35 枚 SVG、非 TV 启动图标、`upgradeVersion = 6` 主色迁移 |
| `ced86e8` / `b04aaec` | Run #9 ✅ | v2 绘本鎏金琉璃框重构、高清 9:20 背景与三态 640×640 Hero 重制、修复顶栏黑幕 |
| `1c15585` | Run #10 ✅ | 代理展开组按钮琉璃化、移除 20+ 离屏 `BackdropFilter`、图片缓存上限与后台 1.5s 休眠/Go GC、清理「关于」页 TG 群与旧图标贡献者 |
| `43f8b0f` | Run #11 ✅ (`v0.9.5`) | 配置页插画换「星光配置手账」、精修「关于」圆形鎏金 Logo、实现 Android 后台 11.5s 五重闸门自动释放 `FlutterEngine` |
| `04edfee` | Run #12 ✅ | Android TUN 改为冷门私网 `192.168.174.101/30` + ULA `fd7a:3c91:e4b2::101/126`，显式补全 DNS `/32` & `/128` 路由 |
| `8f683d8` | Run #13 ✅ (**`v0.9.5.1`**) | 支持四段对齐版本号 `vX.Y.Z.N`、默认迁至 `UpdateChannel.pre`、打通推送自动递推版本并自动发布 Pre-release（含 APK + `SHA256SUMS`） |

---

## 3. 本分支相对 `main` 的关键代码改动索引

- **发布与版本**：`.github/workflows/build-android-arm64.yml`、`lib/common/release_version.dart`、`lib/common/release_asset.dart`、`lib/common/migration.dart`、`lib/common/constant.dart`、`341CLASH_BUILD.md`
- **Android 原生与内存/网络**：
  - `android/app/build.gradle.kts`、`android/app/src/main/AndroidManifest.xml`
  - `android/app/src/main/kotlin/com/sqlpxc/clash341/MainActivity.kt`
  - `android/app/src/main/kotlin/com/sqlpxc/clash341/plugins/AppPlugin.kt`
  - `android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt`
  - `lib/plugins/app.dart`、`lib/pages/home.dart`、`lib/manager/app_manager.dart`
- **Nikki UI 体系与页面**：
  - `lib/ui/nikki/*`（10 个文件）、`lib/ui/nikki_backdrop.dart`、`lib/ui/ui.dart`
  - `lib/ui/scaffold/scaffold.dart`、`lib/ui/scaffold/scaffold_actions.dart`
  - `lib/views/about.dart`、`lib/views/tools.dart`、`lib/views/profiles/profiles.dart`
  - `lib/views/dashboard/*`、`lib/views/proxies/*`、`lib/widgets/icon.dart`、`pubspec.yaml`
