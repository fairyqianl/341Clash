# 04 · 双端踩坑记录、防错清单与完整演进表

## 1. 已踩过的坑点与铁律（切勿复犯）

### v0.9.8 预览同步

- 旧版 Dart 设置迁移已迁入 `services/host/src/settings/upgrades.rs`。6 只替换旧蓝色，7 迁入预发布通道，8 和 9 不改用户颜色。新安装通过 `fresh()` 使用预发布通道。测试稳定版 API 时显式设为 stable。
- `settings/every.json` 的主题与网卡名须同时对齐 Dart 默认值和 Host。配置样例须区分显式指定的设备名与缺省设备名。清理数据时还要核对 `database.rs` 的小写保留清单。
- Concord 的路由模块不再公开，兼容性工作流在一次性上游副本的 testing 模块导出探针需要的类型，不能改正式子模块。Tailscale 已编入 Rust 核心，不再安装独立 tsnet 动态库。
- 暖暖版保留自己的 Android 启动图。上游图标生成器的 XML 输出与实际随包 XML 分开校验，更新图标时须分别复核。
- Windows Host 测试使用独立的 Cargo 根目录，不能继承 Concord 的 Tokio 补丁。仅引用监听器标识的断言在非 Windows 上运行，VPN 监听失败后的停机行为保留跨平台测试。不要为测试改动发行版依赖锁。
- 同步 Android 包名时只重写系统插件导入宿主公共模块的路径，插件自己的命名空间和生成绑定沿用上游。

### v0.9.7 同步注意事项

- 设置迁移 6、7 保留暖暖版含义，8、9 保留用户颜色与通道。下次同步先核对两端各编号的行为。配置合成已转入 Concord，提供者路径回归放在临时核心副本。
- 订阅卡片使用共享的 `percentText`。国旗动画以花环内的实际旗面校验双倍纹理尺寸。工具页测试需按上游模拟证书查询，明暗主题分别核对导航栏、侧栏与缩放后的页面。
- 完整回归的两个用量记录开关测试在共享进程中失败，单独复测通过。插件、测试和复测工具与上游一致。后续如独立运行也失败，先核对 `Service` 的录制队列和方法通道调用顺序。

旧版签名、订阅入站策略和升级边界见[历史验证](CHANGELOG.md)。
- **Windows TUN 补丁统一入口。** `tool/nikki/windows-tun.mjs` 复用 `pin.json` 与 `windows-tun.patch`，区分未应用、完整应用、部分应用、版本不匹配和本地修改；CI 与 `tool/package.dart` 实际打包都调用它，路径经 stdin 传补丁并按目标文件换行符应用，命令级禁用 `core.autocrlf`，避免 Windows/Linux 换行差异。直接 `flutter build windows` 仍不经过该入口，须保留成品地址检查。

### Android & UI 视觉/性能
1. **顶栏大片黑幕**：向 `ScaffoldBar` 传 `Colors.transparent`（`0x00000000`，RGB 为纯黑）会导致滚动顶栏渐隐发黑 → 必须传 `palette.scrimBase`（[`lib/ui/scaffold/scaffold.dart`](../../lib/ui/scaffold/scaffold.dart)），`PrismScaffold` 保持透明。
2. **前台显存飙到 643.9 MB**：4 个 `KeepScope` 标签页叠加 20+ 个 `BackdropFilter` 导致 Impeller 分配海量离屏纹理 → 仅在移动端底部悬浮 Dock 保留模糊，所有卡片/按钮用 `NikkiGlassSurface` 渐变+描边；所有图片设 `cacheWidth`。
3. **Android 后台释放 `FlutterEngine` 切勿误伤桌面端或子页面**：
   - `lib/nikki/home_shell.dart` 的 `_NikkiHomeShellState.initState` 在注册监听前通过 `if (!system.isAndroid) return;` 隔离桌面端。
   - 仅在首页根路由（`ModalRoute.of(context)?.isCurrent == true`）、`initProvider == true`、启动完成、配置落盘、无更新和待重启 VPN 设置，且代理 `RunState.STARTED` 时允许调用普通 `finish()`（绝不用 移除最近任务的 finishAndRemoveTask()）。
4. **Android 私网 DNS 路由**。检查 [Host 的 VPN 参数](../../services/host/src/recipe/vpn.rs)。绕过私网仍需为隧道 DNS 保留主机路由。

### Windows 桌面端
5. **Windows 共存隔离 8 处标识必须同步**：一旦改动 `NikkiClash` / `NikkiClashCore` / `NikkiClashHelperService` 中任何一项，必须同步检查 `build_config.yaml`、`lib/common/{constant,path}.dart`、`services/helper/{build.rs,names.txt,src/service/{hub,protocol,peer,windows}.rs}`、`windows/{CMakeLists.txt,runner/*,packaging/exe/*}`，否则 Helper 权限鉴权、命名管道通信或安装覆盖杀进程会直接失败。
6. **Windows 桌面端首帧与全窗背景分层**：`AppSidebarContainer` 在无系统模糊（`backdropOpacity == null`）时由外层铺整窗 `NikkiBackdropCanvas`，`NikkiHomeShell` 只在 `isMobile || backdropOpacity != null` 时渲染背景，避免侧边栏和内容区出现两层错位背景。
7. **`windows-latest` 长路径问题**：CI 在 Windows checkout 前必须保留 `git config --global core.longpaths true`，否则嵌套子模块可能检出失败。

### 无本地编译器时的 Dart / Kotlin / CI 防错
8. **曾出现的云端编译错误模式**：
   - `GlyphIcon` 需显式导入 `package:fl_clash/ui/icons/icons.dart`。
   - `Canvas.clipPath` 没有名为 clipOp 的参数，镂空裁剪须用 `PathFillType.evenOdd`。
   - `IconButtonData.isSelected` 是 `bool?`，须写 `data.isSelected ?? false`。
   - 后台释放的设置保存是异步操作，必须检查保存结果和最新运行状态。
   - `await` 后访问 `ModalRoute.of(context)` 前必须检查 `if (!mounted)`。
   - 修改 `releaseFilePrefix` 或打包逻辑时同步检查 `test/common/app_update_test.dart` 与 `test/tool/package_test.dart`。
9. **GitHub Actions 脚本陷阱**：
   - 表达式 `false || 'true'` 在 Actions 里求值为 `'true'`，布尔判断应通过 `env` 交由 bash 处理。
   - `pubspec.yaml` 可能带 CRLF，提取版本前必须 `tr -d '\r'`。
   - 生成 Release Notes 优先用单引号 `printf`，避免非引用 heredoc 里的反引号被执行。
   - `set -euo pipefail` 下，`git tag -l ... | sed ... | sort -n | tail -n1` 必须包 `( ... ) || true`。
10. **浏览器 50 MiB 上传限制**：手工网页上传 78 MB+ 产物会被沙盒拦截，现已统一由 GitHub Actions `publish` job 使用 `gh release create/upload` 云端直传。


### 上游同步与回归检查

- Windows 上跨文件 lint 的豁免和阈值按[相对仓库路径](../../test/lint/repo_path.dart)比对。源文件含 CRLF 时先统一 Xcode 工程文本换行。更新测试使用独立目录。只解压源码会缺失依赖 `git ls-files` 的覆盖检查，使用有索引的副本复测，保留原断言。
- 包名映射须覆盖 Android 的源码、测试、JNI 与系统插件的公共模块导入。

- 上游与本仓库有同名标签。按来源核对提交和子模块，独立预演后再适配。设置迁移不能只抬版本号，必须核对步骤内容。历次对比和冲突数见[历史预演](CHANGELOG.md)。
- **单端补发须保留另一端校验。** 旧流程先创建 `existing_sums.txt` 再用 `gh release download --output` 写同名文件，失败后可能覆盖旧清单。[新流程](03-build-versioning-and-release.md) 直接校验留存资产的摘要，禁止缺端的新预发布。应用的预览通道仍按清单名查找版本，手工发布也应保持三个产物齐全。
- **后台与共存边界。** [Android 释放许可](02-android-memory-and-network.md) 处理保存失败和失效，Windows 退出只处理本次设置且仍相符的系统代理。核对地址时参考 [05 §4](05-windows-desktop.md)，修改 `fake-ip-range` 会同时改变 DNS 分配池，不能拿它替代网卡设置。
- 以完整回归退出码为准，分别记录首次和单独复测结果，不能合计两次的通过数。
- **从失败日志区分用例过时和实际回归**。旧用例查找原版图标、更新包名和导出标识，暖暖版改查导航语义、实际 SVG 和本分支名称。配置卡溢出、侧栏跨断点丢状态、连接表负内边距和放大字体裁切均修正布局，保留溢出与对齐断言。相关测试见 [01](01-design-system-and-assets.md)。
- **应用与上游网站的颜色分开核对**。`site/assets/style.css` 保留上游站点色（v0.9.6 为 `0xFFF04D13`）。应用主色通过 `NikkiIdentity.primaryColor` 和迁移用例验证。不要为通过上游网站调色板测试重写站点样式。
- **Cargo 测试筛选**。`cargo test` 在 `--` 前只传一个测试过滤串。两个独立筛选参数会在编译前退出，Windows 任务用 `--lib windows::tests` 同时覆盖协议和代理测试。
- **Android 流量监听超时与迟到回复。** #34 的 Android 单测失败，公开注解仅给出退出码。`0931159` 保留 Gradle 失败状态并提取错误位置，#35 定位到 `CoreClientTest.kt:372`。请求已超时，清理回调可能还没从待处理表移除它。迟到回复会交付快照并注册订阅，丢失回调与清理之间仍可能收到事件。见 [02 §2](02-android-memory-and-network.md)。本地 JVM 上原断言在旧版和修复版各跑 100 次均通过。在 `onLost` 内模拟接收事件后，旧版在原断言失败，修复后通过。新增快照检查与批次中途关闭回归各重复 100 次通过，Android Core 模块 37 项 JVM 单测通过。

---

## 2. 完整里程碑演进表（开发线与隔离试编线）

已发布版本的提交、构建记录、迁移风险和产物摘要集中在 [CHANGELOG.md](CHANGELOG.md)。本轮同步及发布见 [03 §5](03-build-versioning-and-release.md)。

| 版本 | 双端里程碑 |
| --- | --- |
| [v0.9.8.1](https://github.com/fairyqianl/341Clash/releases/tag/v0.9.8.1) | 同步 FlClash v0.9.8-pre.1+2，适配新版 Host，修复窄屏订阅卡片和路径提示。发布 #62 及公开资产摘要核对通过。 |

---

## 3. 本分支相对 `main` 的关键代码改动总索引

- **交接与维护入口**：`AGENTS.md`、`341CLASH_BUILD.md`、`.agents/nikki-handoff/*`
- **发布、版本与测试**：`.github/workflows/build-android-arm64.yml`、`lib/common/{constant,path,release_asset,release_version}.dart`、`services/host/src/settings/upgrades.rs`、`lib/common/nikki_identity.dart`、`tool/src/package/{windows,release_contract}.dart`、`test/nikki/platform_contract_test.dart`、`test/common/app_update_test.dart`、`test/database/migration_test.dart`、`test/tool/{package,release_contract}_test.dart`
- **Android 原生与内存/网络**：
  - `android/app/build.gradle.kts`、`android/app/src/main/AndroidManifest.xml`
  - `android/app/src/main/kotlin/com/sqlpxc/clash341/{MainActivity,HostLink}.kt`
  - [`NikkiDefaults.kt`](../../android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt)、`android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt`
  - `lib/common/nikki_android.dart`、`lib/nikki/home_shell.dart`、`lib/pages/home.dart`、`lib/manager/app_manager.dart`
  - `lib/common/background_ui_release.dart`、`lib/providers/actions/common.dart`、`test/common/background_ui_release_test.dart`
- **Windows 原生、Helper 与打包**：
  - `tool/nikki/windows-tun.patch`、`services/host/src/desktop/`、`services/door/`、`plugins/bridge/rust/`
  - `build_config.yaml`、`windows/{CMakeLists.txt,runner/Runner.rc,runner/main.cpp,runner/resources/app_icon.ico}`
  - `windows/packaging/exe/{make_config.yaml,inno_setup.iss}`
  - `services/helper/{build.rs,names.txt,src/service/{hub,protocol,peer,windows}.rs}`
  - `assets/images/icon.ico`、`assets/images/tray/windows/status_{1..4}.ico`
- **双端 Nikki UI 体系**：
  - `lib/ui/nikki/*`（纯展示层）、`lib/nikki/*`（业务接入）、`lib/ui/ui.dart`
  - `lib/ui/scaffold/{scaffold,scaffold_actions}.dart`
  - `lib/manager/{app_manager,window_manager}.dart`、`lib/providers/state/theme.dart`
  - `lib/views/{about,tools,profiles/profiles,dashboard/*,proxies/*,connection/requests*}.dart`、`lib/widgets/icon.dart`、`pubspec.yaml`
