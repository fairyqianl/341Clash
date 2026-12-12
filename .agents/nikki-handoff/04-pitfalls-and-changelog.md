# 04 · 双端踩坑记录、防错清单与完整演进表

## 1. 已踩过的坑点与铁律（切勿复犯）

### Android & UI 视觉/性能
1. **顶栏大片黑幕**：向 `ScaffoldBar` 传 `Colors.transparent`（`0x00000000`，RGB 为纯黑）会导致滚动顶栏渐隐发黑 → 必须传 `palette.scrimBase`（[`lib/ui/scaffold/scaffold.dart`](../../lib/ui/scaffold/scaffold.dart)），`PrismScaffold` 保持透明。
2. **前台显存飙到 643.9 MB**：4 个 `KeepScope` 标签页叠加 20+ 个 `BackdropFilter` 导致 Impeller 分配海量离屏纹理 → 仅在移动端底部悬浮 Dock 保留模糊，所有卡片/按钮用 `NikkiGlassSurface` 渐变+描边；所有图片设 `cacheWidth`。
3. **Android 后台释放 `FlutterEngine` 切勿误伤桌面端或子页面**：
   - `lib/pages/home.dart` 的 `_syncHibernate` 开头必须保留 `if (!system.isAndroid) return;`。
   - 仅在首页根路由（`ModalRoute.of(context)?.isCurrent != false`）、`initProvider == true`、配置落盘且代理 `RunState.STARTED` 时允许调用普通 `finish()`（绝不用 `finishAndRemoveTask()`）。
4. **改 Android TUN 为私网地址必须补 DNS 路由**：`privateRouteAddress` 排除 `192.168.0.0/16` 与 `fc00::/7`，因此 [`VpnService.kt`](../../android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt) 的 `addDnsServers()` 必须保留 `addRoute(DNS, 32)` 和 `runCatching { addRoute(DNS6, 128) }`；**严禁用公网 IP（如 `12.6.12.6`）做 TUN**，否则 WebRTC 会报严重公网泄露。

### Windows 桌面端
5. **Windows 共存隔离 8 处标识必须同步**：一旦改动 `NikkiClash` / `NikkiClashCore` / `NikkiClashHelperService` 中任何一项，必须同步检查 `build_config.yaml`、`lib/common/{constant,path}.dart`、`services/helper/{build.rs,src/service/{hub,peer,windows}.rs}`、`windows/{CMakeLists.txt,runner/*,packaging/exe/*}`，否则 Helper 权限鉴权、命名管道通信或安装覆盖杀进程会直接失败。
6. **Windows 桌面端首帧与全窗背景分层**：`AppSidebarContainer` 在无系统模糊（`backdropOpacity == null`）时由外层铺整窗 `NikkiBackdropCanvas`，`_HomeShell` 只在 `isMobile || backdropOpacity != null` 时渲染背景，避免侧边栏和内容区出现两层错位背景。
7. **`windows-latest` 长路径问题**：CI 在 Windows checkout 前必须保留 `git config --global core.longpaths true`，否则嵌套子模块可能检出失败。

### 无本地编译器时的 Dart / Kotlin / CI 防错
8. **曾出现的云端编译错误模式**：
   - `GlyphIcon` 需显式导入 `package:fl_clash/ui/icons/icons.dart`（`b4d525c`）。
   - `Canvas.clipPath` 无 `clipOp` 参数，镂空裁剪须用 `PathFillType.evenOdd`（`b4d525c`）。
   - `IconButtonData.isSelected` 是 `bool?`，须写 `data.isSelected ?? false`（`b04aaec`）。
   - `preferences.saveConfig(...)` 返回 `Future<bool>`，不要写 `.catchError((_) {})`，应用 `try / catch (_) {}` 包裹 `await`。
   - `await` 后访问 `ModalRoute.of(context)` 前必须检查 `if (!mounted)`。
   - 修改 `releaseFilePrefix` 或打包逻辑时同步检查 `test/common/app_update_test.dart` 与 `test/tool/package_test.dart`（已在 `7c18f03` 对齐）。
9. **GitHub Actions 脚本陷阱**：
   - 表达式 `false || 'true'` 在 Actions 里求值为 `'true'`，布尔判断应通过 `env` 交由 bash 处理。
   - `pubspec.yaml` 可能带 CRLF，提取版本前必须 `tr -d '\r'`。
   - 生成 Release Notes 优先用单引号 `printf`，避免非引用 heredoc 里的反引号被执行。
   - `set -euo pipefail` 下，`git tag -l ... | sed ... | sort -n | tail -n1` 必须包 `( ... ) || true`。
10. **浏览器 50 MiB 上传限制**：手工网页上传 78 MB+ 产物会被沙盒拦截，现已统一由 GitHub Actions `publish` job 使用 `gh release create/upload` 云端直传。
11. **旧版 `v0.9.5`（`43f8b0f`）过渡**：该版本仍为上游三段正则，需手动覆装一次 `v0.9.5.1+`；自 `v0.9.5.1`（Android）与 `v0.9.5.2`（Android + Windows 安装版）起全面支持应用内自动检测与校验更新。

---

## 2. 完整里程碑演进表（`codex/nikki-clash`）

| 提交 SHA | 标签 / 构建 | 平台 | 里程碑内容 |
| --- | --- | --- | --- |
| `603aa66` (`main`) | Run #3 | Android | 原版 `341Clash v0.9.5` 冻结基线（`com.sqlpxc.clash341`） |
| `f47c390` ~ `9dd45a4` | — | Android | 初始 `NikkiClash` 独立包名分支（`com.sqlpxc.nikkiclash`）与早期背景/图标草图 |
| `dac5062` / `b4d525c` | Run #7 ✅ | Android | 首版奇迹花庭主题、54 素材、35 SVG、非 TV 启动图标、`upgradeVersion = 6` 玫瑰粉迁移 |
| `ced86e8` / `b04aaec` | Run #9 ✅ | Android | v2 绘本鎏金琉璃框重构、高清 9:20 背景与 640×640 三态 Hero、修复顶栏黑幕 |
| `1c15585` | Run #10 ✅ | Android | 代理展开组按钮琉璃化、移除 20+ 离屏 `BackdropFilter`、图片缓存上限与后台休眠/Go GC、清理「关于」页 |
| `43f8b0f` | Run #11 ✅ / `v0.9.5` | Android | 配置页换「星光配置手账」、精修「关于」圆形鎏金 Logo、Android 后台 11.5s 五重闸门释放 `FlutterEngine` |
| `04edfee` | Run #12 ✅ | Android | Android TUN 改冷门私网 `192.168.174.101/30` + ULA `fd7a:3c91:e4b2::101/126`，显式补全 DNS 路由 |
| `8f683d8` | Run #13 ✅ / `v0.9.5.1` | Android | 支持四段对齐版本号 `vX.Y.Z.N`、默认迁至 `UpdateChannel.pre`、打通推送自动发 Pre-release |
| `7c18f03` | **`v0.9.5.2`** | Android + Windows | 补齐 Windows 桌面端完整隔离、应用与 4 态托盘 `.ico`、`NikkiNavigationSidebar`、窗口标题栏、请求页琉璃化及双端统一 `SHA256SUMS` 4-Job 自动发版流水线 |

---

## 3. 本分支相对 `main` 的关键代码改动总索引

- **交接与维护入口**：`AGENTS.md`、`341CLASH_BUILD.md`、`.agents/nikki-handoff/*`
- **发布、版本与测试**：`.github/workflows/build-android-arm64.yml`、`lib/common/{constant,migration,path,release_asset,release_version}.dart`、`tool/src/package/windows.dart`、`test/common/app_update_test.dart`、`test/tool/package_test.dart`
- **Android 原生与内存/网络**：
  - `android/app/build.gradle.kts`、`android/app/src/main/AndroidManifest.xml`
  - `android/app/src/main/kotlin/com/sqlpxc/clash341/{MainActivity,plugins/AppPlugin}.kt`
  - `android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt`
  - `lib/plugins/app.dart`、`lib/pages/home.dart`、`lib/manager/app_manager.dart`
- **Windows 原生、Helper 与打包**：
  - `build_config.yaml`、`windows/{CMakeLists.txt,runner/Runner.rc,runner/main.cpp,runner/resources/app_icon.ico}`
  - `windows/packaging/exe/{make_config.yaml,inno_setup.iss}`
  - `services/helper/{build.rs,src/service/{hub,peer,windows}.rs}`
  - `assets/images/icon.ico`、`assets/images/tray/windows/status_{1..4}.ico`
- **双端 Nikki UI 体系**：
  - `lib/ui/nikki/*`（11 个文件，含 `nikki_sidebar.dart`）、`lib/ui/nikki_backdrop.dart`、`lib/ui/ui.dart`
  - `lib/ui/scaffold/{scaffold,scaffold_actions}.dart`
  - `lib/manager/{app_manager,window_manager}.dart`、`lib/providers/state/theme.dart`
  - `lib/views/{about,tools,profiles/profiles,dashboard/*,proxies/*,connection/requests*}.dart`、`lib/widgets/icon.dart`、`pubspec.yaml`
