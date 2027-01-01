# 04 · 双端踩坑记录、防错清单与完整演进表

## 1. 已踩过的坑点与铁律（切勿复犯）

### v0.9.8 预览同步

- 旧版 Dart 设置迁移已迁入 `services/host/src/settings/upgrades.rs`。6 只替换旧蓝色，7 迁入预发布通道，8 和 9 不改用户颜色。新安装通过 `fresh()` 使用预发布通道。测试稳定版 API 时显式设为 stable。
- `settings/every.json` 的主题与网卡名须同时对齐 Dart 默认值和 Host。配置样例须区分显式指定的设备名与缺省设备名。清理数据时还要核对 `database.rs` 的小写保留清单。
- Concord 的路由模块不再公开，兼容性工作流在一次性上游副本的 testing 模块导出探针需要的类型，不能改正式子模块。Tailscale 已编入 Rust 核心，不再安装独立 tsnet 动态库。
- 暖暖版保留自己的 Android 启动图。上游图标生成器的 XML 输出与实际随包 XML 分开校验，更新图标时须分别复核。

### v0.9.7 同步注意事项

- 设置迁移 6、7 保留暖暖版含义，8、9 保留用户颜色与通道。下次同步先核对两端各编号的行为。配置合成已转入 Concord，提供者路径回归放在临时核心副本。
- 订阅卡片使用共享的 `percentText`。国旗动画以花环内的实际旗面校验双倍纹理尺寸。工具页测试需按上游模拟证书查询，明暗主题分别核对导航栏、侧栏与缩放后的页面。
- 完整回归的两个用量记录开关测试在共享进程中失败，单独复测通过。插件、测试和复测工具与上游一致。后续如独立运行也失败，先核对 `Service` 的录制队列和方法通道调用顺序。

### v0.9.6 隔离试编

- 统一工作流 #28 按文本提取签名指纹时校验失败，日志不足以确定原因。#29 在打包前用 `keytool` 核对签名证书，打包后用 [apksigner](https://developer.android.com/tools/apksigner) 验证新旧 APK 并各导出唯一证书，对 DER 字节计算 SHA-256。三处均与固定指纹一致。不要依赖输出标签或跳过签名检查。
- `codex/nikki-concord-096` 的 #6 和 #9 都曾单独重跑 `test/providers/setup_action_test.dart`。#9 单跑 290 项通过，#10 首轮未复现。该文件在当前分组中独占入口，首次失败原因未确定。复发时查看摘要中的 `Before retry` 和 `First failure`。
- 上游第 6、7 步迁移与暖暖版重号。保留暖暖版玫瑰粉和更新通道迁移，不重跑上游重号迁移。第 7 步完成后保留手动选择的更新通道。
- **schema 26→27 与订阅信任**：上游 v0.9.6 将 schema 升到 27，只给 `profiles` 增加 `trust_inbounds`（默认 0，属于上游既有改动，不是暖暖迁移）。升级后旧 URL 订阅默认不信任，应用时移除 `listeners`、`tunnels`、`ss-config`、`vmess-config` 并关闭 `tuic-server`；`iptables`、`ntp.write-to-system` 和自定义 TLS 证书无论是否信任都会关闭或移除。需要保留入站时在订阅编辑页开启「信任此订阅」，该开关可逆；手动 `custom` 与本地 `file` 配置不经过该裁剪。恢复 26 备份会迁移并按 `false` 处理；27 备份仍被 0.9.5 当作未来 schema 拒绝。不要修改迁移 6/7、上游安全策略或备份恢复语义。回归见 `test/database/migration_v1_to_v2_test.dart`（v27 默认值与开关）、`test/views/subscription_trust_test.dart`（开关入口与提示）和 `test/common/recipe_test.dart`（配置合成输入）和 Concord 的配置合成测试。
- 资源目录按文件保留暖暖素材。整目录覆盖会丢掉上游新增的 `backup_rules.xml` 与 `data_extraction_rules.xml`。Android release 编译让 Flutter 刷新插件注册，避免残留 `integration_test` 引用。
- 两端试编都检查成品内的网卡地址。Android 另查 DNS、5 个 JNI 和 8 个 C 接口，Windows 核对 DLL → Core → Helper 摘要。Windows 云端覆盖安装和卸载已验证，Android 真机安装、应用内下载更新和双端路由仍待验收。
- **Windows TUN 补丁统一入口。** `tool/nikki/windows-tun.mjs` 复用 `pin.json` 与 `windows-tun.patch`，区分未应用、完整应用、部分应用、版本不匹配和本地修改；CI 与 `tool/package.dart` 实际打包都调用它，路径经 stdin 传补丁并按目标文件换行符应用，命令级禁用 `core.autocrlf`，避免 Windows/Linux 换行差异。直接 `flutter build windows` 仍不经过该入口，须保留成品地址检查。

### Android & UI 视觉/性能
1. **顶栏大片黑幕**：向 `ScaffoldBar` 传 `Colors.transparent`（`0x00000000`，RGB 为纯黑）会导致滚动顶栏渐隐发黑 → 必须传 `palette.scrimBase`（[`lib/ui/scaffold/scaffold.dart`](../../lib/ui/scaffold/scaffold.dart)），`PrismScaffold` 保持透明。
2. **前台显存飙到 643.9 MB**：4 个 `KeepScope` 标签页叠加 20+ 个 `BackdropFilter` 导致 Impeller 分配海量离屏纹理 → 仅在移动端底部悬浮 Dock 保留模糊，所有卡片/按钮用 `NikkiGlassSurface` 渐变+描边；所有图片设 `cacheWidth`。
3. **Android 后台释放 `FlutterEngine` 切勿误伤桌面端或子页面**：
   - `lib/nikki/home_shell.dart` 的 `_NikkiHomeShellState.initState` 在注册监听前通过 `if (!system.isAndroid) return;` 隔离桌面端。
   - 仅在首页根路由（`ModalRoute.of(context)?.isCurrent == true`）、`initProvider == true`、启动完成、配置落盘、无更新和待重启 VPN 设置，且代理 `RunState.STARTED` 时允许调用普通 `finish()`（绝不用 移除最近任务的 finishAndRemoveTask()）。
4. **Android 私网 DNS 路由**。`privateRouteAddress` 排除 `192.168.0.0/16` 和 `fc00::/7`。上游 v0.9.7 只为自定义地址检查 DNS 路由，暖暖版默认地址也在排除范围内。[TunAddresses.kt](../../android/service/src/main/java/com/sqlpxc/clash341/service/models/TunAddresses.kt) 对每个实际启用的地址族检查覆盖情况。遗漏时补精确主机路由，避免绕过私网后 DNS 不通。虚拟网卡使用约定的私网地址。

### Windows 桌面端
5. **Windows 共存隔离 8 处标识必须同步**：一旦改动 `NikkiClash` / `NikkiClashCore` / `NikkiClashHelperService` 中任何一项，必须同步检查 `build_config.yaml`、`lib/common/{constant,path}.dart`、`services/helper/{build.rs,names.txt,src/service/{hub,protocol,peer,windows}.rs}`、`windows/{CMakeLists.txt,runner/*,packaging/exe/*}`，否则 Helper 权限鉴权、命名管道通信或安装覆盖杀进程会直接失败。
6. **Windows 桌面端首帧与全窗背景分层**：`AppSidebarContainer` 在无系统模糊（`backdropOpacity == null`）时由外层铺整窗 `NikkiBackdropCanvas`，`NikkiHomeShell` 只在 `isMobile || backdropOpacity != null` 时渲染背景，避免侧边栏和内容区出现两层错位背景。
7. **`windows-latest` 长路径问题**：CI 在 Windows checkout 前必须保留 `git config --global core.longpaths true`，否则嵌套子模块可能检出失败。

### 无本地编译器时的 Dart / Kotlin / CI 防错
8. **曾出现的云端编译错误模式**：
   - `GlyphIcon` 需显式导入 `package:fl_clash/ui/icons/icons.dart`（`b4d525c`）。
   - `Canvas.clipPath` 无 名为 clipOp 的 参数，镂空裁剪须用 `PathFillType.evenOdd`（`b4d525c`）。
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

### 上游同步与回归检查

- Windows 上跨文件 lint 的豁免和阈值按[相对仓库路径](../../test/lint/repo_path.dart)比对。源文件含 CRLF 时先统一 Xcode 工程文本换行。更新测试使用独立目录。只解压源码会缺失依赖 `git ls-files` 的覆盖检查，使用有索引的副本复测，保留原断言。
- 预演 `v0.9.7-pre.1+1`（`a0b528c`）时，Android 映射和临时保留 11 张已审核图片让 38 条冲突剩 23 条，另有 4 条身份复核项。预览版新增迁移 8、9，需保留用户颜色。升级前按[预演说明](03-build-versioning-and-release.md)重算，不能将预览版结果当成稳定版。

- **同名标签指向不同提交。** 上游 FlClash 的 `v0.9.5` 是 `deba70d`，本仓库远端的 `v0.9.5` 是 `43f8b0f`。用完整 SHA 或独立命名空间保存上游引用，避免强制覆盖同名标签。
- **第三阶段正式版预演。** `3087c90` 对照 [v0.9.6](https://github.com/concord-net/FlClash/tree/dc3f620159197a3bfeb99f6d70185266d314de42)，共同祖先 `deba70d`。上游改动 1,187 个路径，直接冲突 116 个，模拟映射后 71 个，Android 从 60 个降至 15 个。另有 15 个标识复核候选文件未出现在映射冲突列表。上游 `lib/database/migration.dart` 仍使用第 6、7 步，`lib/pages/home.dart` 在正式版再次冲突。合入时保留暖暖版已发布的迁移步骤和 `NikkiHomeShell`。
- **独立验证范围。** [Concord 固定提交](https://github.com/concord-net/concord/tree/1a5fa60285bc2a864a5cd539c55a81f13b31eba0) 在第三阶段仅用于临时验证，第四阶段已用于隔离试编。上游正式版 ARM64 APK、Windows 便携 ZIP 的 SHA-256 均与发布清单和 GitHub 摘要一致。APK 含 5 个 JNI 方法名和 8 个 Concord C 接口名。Windows 包内 DLL、Core、Helper 的摘要依赖见 [05 §4](05-windows-desktop.md)。没有安装或启动上游软件。
- **Windows 本地测试的换行差异。** `.github/scripts/issue-gate.js` 按 LF 拆分 Issue 表单，CRLF 工作树下原有 7 项测试失败。同一提交用 `git -c core.autocrlf=false archive` 导出表单和脚本到临时目录后全部通过。无需改全局 Git 配置。
- **配置迁移存在重号。** 固定目标 `8605122` 把上游版本从 5 提到 7。其第 6 步 （旧名 _followDefaultColor） 处理未改过的配色和色板，第 7 步 （旧名 _adoptBloomStatusCard） 写入 `StatusCardStyle.bloom`。暖暖版已发布的 6 和 7 分别迁移主色与更新通道。合入时保留暖暖版编号和用户选择，先判断是否需要上游行为。需要的部分使用后续空号，不能复用 6/7 或只抬高版本。试编线用 `test/database/migration_test.dart` 回归已有 5、6、7、新装和重试。
- **上游预发布已换核心。** 以 `deba70d` 为共同祖先，在临时裸仓库用 `git merge-tree` 对照 [FlClash v0.9.6-pre.3+1](https://github.com/concord-net/FlClash/tree/86051228eff663700ad0bb88a5e30da493ab3e29)。`f38a0cf` 直接合并有 97 个冲突路径。仅在实验副本中对上游基线和目标同时映射 Android 包名与目录后剩 56 个，Android 从 55 个降至 14 个。这只衡量文本和路径冲突。正式同步需按实际目标重新预演。
- **第二阶段预演对照。** 同一目标 `8605122` 下，`a1e3021` → `88e98e5` 的直接冲突为 97 → 100，模拟映射后为 56 → 60，其中 Android 为 14 → 15。两种预演均消除了 `lib/pages/home.dart` 冲突，新增 旧的迁移测试（现为 `test/database/migration_test.dart`） 和 `test/tool/{flutter_pin,publish,release_contract}_test.dart` 四处测试冲突。保留原版独立检查和暖暖版双端用例。模拟映射还新增 `VpnService.kt` 冲突，整合新服务时检查 `NikkiDefaults`、地址、DNS 主机路由和虚拟网卡实际生效值。
- `44cd3ac` 针对同一目标再次预演。上游变动 1,049 个路径，直接冲突 102 个，模拟映射后 62 个，其中 Android 55 → 15。相对 `88e98e5` 新增两个测试冲突，分别在 `test/common/mitm_export_test.dart` 和 `test/views/dashboard/current_outbound_test.dart`。已确认 `migrations.overlap` 输出 `[6, 7]`。这些数字仅用于估算复核工作量，尚未合并上游。
- **自动合并仍需核对接口。** 该预发布改用 Rust Concord 和 JNI，`pubspec.yaml` 仍为 `0.9.5+2026110401`。检查 Flutter 3.50.2、`concord/assets/ca-certificates.crt`、JNI 类名、`ServiceController.runtime` 的替代状态、`api.releaseMemory()` 和新增的 `coreFileName`。首页即使自动合并，也要检查 `HomePage` 仍挂载 `NikkiHomeShell`，保留导航、背景与 Android 后台释放许可。
- **单端补发须保留另一端校验。** 旧流程先创建 `existing_sums.txt` 再用 `gh release download --output` 写同名文件，失败后可能覆盖旧清单。[新流程](03-build-versioning-and-release.md) 直接校验留存资产的摘要，禁止缺端的新预发布。应用的预览通道仍按清单名查找版本，手工发布也应保持三个产物齐全。
- **后台与共存边界。** [Android 释放许可](02-android-memory-and-network.md) 处理保存失败和失效，Windows 退出只处理本次设置且仍相符的系统代理。核对地址时参考 [05 §4](05-windows-desktop.md)，修改 `fake-ip-range` 会同时改变 DNS 分配池，不能拿它替代网卡设置。
- **全量回归单独判断。** Run #17 的额外步骤允许失败，耗时 20 分 13 秒，无法仅凭步骤成功确定测试通过。页面中 `step-icon-timed_out` 是通用模板。自 `94d6a46` 起使用 [03 §3 的独立复测](03-build-versioning-and-release.md)，失败不再被忽略。Run #17 双端编译成功，发布步骤退出且未创建公开标签。公开日志不足以确定原因。后续按标签检查、产物校验、发布说明和上传阶段分别报告错误。
- **全量验证记录**。Run #23 单独复跑仍有 13 个文件的 29 项失败。修复后 Run #25（`4c066e9`）全量覆盖 417 个文件，初测 5,487 项通过、9 项跳过、1 项失败。仅 `test/plugins/code_forge/caret_scroll_test.dart` 单独复跑，4 项全部通过，全量任务通过。若再次出现同一问题，检查共享测试环境和异步时序。未确认原因。`44cd3ac` 只增加签名前检查，与 Run #25 的应用和测试代码相同。
- **从失败日志区分用例过时和实际回归**。旧用例查找原版图标、更新包名和导出标识，暖暖版改查导航语义、实际 SVG 和本分支名称。配置卡溢出、侧栏跨断点丢状态、连接表负内边距和放大字体裁切均修正布局，保留溢出与对齐断言。相关测试见 [01](01-design-system-and-assets.md)。
- **应用与上游网站的颜色分开核对**。`site/assets/style.css` 保留上游站点色（v0.9.6 为 `0xFFF04D13`）。应用主色通过 `NikkiIdentity.primaryColor` 和迁移用例验证。不要为通过上游网站调色板测试重写站点样式。
- **Cargo 测试筛选**。`cargo test` 在 `--` 前只传一个测试过滤串。两个独立筛选参数会在编译前退出，Windows 任务用 `--lib windows::tests` 同时覆盖协议和代理测试。
- **Android 流量监听超时与迟到回复。** #34 的 Android 单测失败，公开注解仅给出退出码。`0931159` 保留 Gradle 失败状态并提取错误位置，#35 定位到 `CoreClientTest.kt:372`。请求已超时，清理回调可能还没从待处理表移除它。迟到回复会交付快照并注册订阅，丢失回调与清理之间仍可能收到事件。见 [02 §2](02-android-memory-and-network.md)。本地 JVM 上原断言在旧版和修复版各跑 100 次均通过。在 `onLost` 内模拟接收事件后，旧版在原断言失败，修复后通过。新增快照检查与批次中途关闭回归各重复 100 次通过，Android Core 模块 37 项 JVM 单测通过。

---

## 2. 完整里程碑演进表（开发线与隔离试编线）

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
| `f38a0cf` | **`v0.9.5.3`** | Android + Windows | `46ffee5` 后台释放保护，`70394e5` 协议及代理共存，`e6d75a3` 重复背景去重，`549753a` 三份产物校验，`a2d7c77` Windows TUN 与 Android 对齐，云端 Flutter、Go、Rust 定向检查及双端打包通过 |
| `de1ffe5` | **`v0.9.5.4`** | Android + Windows | `8d775c3` 品牌与平台参数、`25cfa70` 新装一次写入、`befd714` 组件分层、`ace324d` 上游与双端发布检查分离。Run #19 的 4 个任务、15 个定向测试文件及 Go、Rust、Node 检查通过。独立复算 APK、安装版与便携版的 SHA-256，均与清单和 GitHub 摘要相符。APK 含 ARM64 核心，便携包含主程序、核心和 Helper，均含 55 项主题引用 |
| `44cd3ac` | **`v0.9.5.5`** | Android + Windows | 修复窗口切换、代理分组焦点、配置与仪表盘溢出、局域网选卡。Run #26 四个任务通过，签名前定向检查 29 个测试文件。APK、安装版、便携包的 SHA-256 与统一清单及 GitHub 摘要相符。APK 和便携包均含 55 项主题资源。双端地址前缀见 [05 §4](05-windows-desktop.md) |
| `2eb9ceb` ~ `3087c90` | 仅验证 | Android + Windows | Run #27 暖暖版 25 项定向测试通过，未打包或发版。独立兼容验证 #2 和 #3 均通过 Android ARM64 JNI 检查、28 项 Concord 测试、7 项 Windows Helper 测试。预演报告增列无冲突的标识复核候选文件 |
| `5c3ed83` ~ `29891f8` | 试编 #9 | Android + Windows | 以 `d09c9b2` 与 FlClash `dc3f620` 为父提交，处理 116 个冲突路径。双端编译、成品检查、原生测试和 Flutter 回归均通过。未签发正式包 |
| `47256ed` | 试编 #10 | Flutter | 仅改测试摘要。58 项定向检查通过，完整回归 6,852 项通过、8 项跳过，无重跑。未更改应用代码 |
| `a852538` 至 `a0037ab` | 打包 #29 | 双端 | 统一签名打包和更新校验，551 项定向测试通过。试编分支跳过发布，见 [03 §5](03-build-versioning-and-release.md) |
| `134b3d0` / `8c378ac` | 统一工作流 #31 / **`v0.9.6.1`** | Android + Windows | `134b3d0` 记录签名与覆盖检查，`8c378ac` 统一 Windows TUN 补丁管理；经 `--ff-only` 合入 `codex/nikki-clash` 后四个任务全部成功，发布 Pre-release（非 Latest），三份产物与统一 `SHA256SUMS` 已独立复算 |
| `9a83310` / `4b4d6e4` | 统一工作流 #36 / **`v0.9.6.2`** | Android + Windows | 试编分支快进合入，保留后台出站会话，调整图标缓存、事件流控制和花环重绘，收紧 Windows 清理范围。Android 流量监听竞态修复后四项任务通过，三份预发布资产已独立复核 |
| `de5a3f7` 至 `79b91c0` | 统一工作流 #45 / **`v0.9.7.1`** | Android + Windows | 同步 FlClash v0.9.7，保留主题和私网 DNS 路由，适配新版订阅刷新、焦点指示与原生插件。完整回归、覆盖试编和产物校验见 [03 §5](03-build-versioning-and-release.md) |
| `0d546ba` 至 `5da9907` | 统一工作流 #48 / **`v0.9.7.2`** | Android + Windows | 出口国旗增加琉璃和金边，桌面核心运行状态改用小勾花章。更新确认后由浏览器下载 APK、安装包或便携包。验证和旧客户端行为见 [03 §5](03-build-versioning-and-release.md)。 |

---

## 3. 本分支相对 `main` 的关键代码改动总索引

- **交接与维护入口**：`AGENTS.md`、`341CLASH_BUILD.md`、`.agents/nikki-handoff/*`
- **发布、版本与测试**：`.github/workflows/build-android-arm64.yml`、`lib/common/{constant,path,release_asset,release_version}.dart`、`lib/database/migration.dart`、`lib/common/nikki_identity.dart`、`lib/nikki/upgrades.dart`、`tool/src/package/{windows,release_contract}.dart`、`test/nikki/platform_contract_test.dart`、`test/common/app_update_test.dart`、`test/database/migration_test.dart`、`test/tool/{package,release_contract}_test.dart`
- **Android 原生与内存/网络**：
  - `android/app/build.gradle.kts`、`android/app/src/main/AndroidManifest.xml`
  - `android/app/src/main/kotlin/com/sqlpxc/clash341/{MainActivity,plugins/AppPlugin}.kt`
  - [`NikkiDefaults.kt`](../../android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt)、`android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt`
  - `lib/plugins/app.dart`、`lib/nikki/home_shell.dart`、`lib/pages/home.dart`、`lib/manager/app_manager.dart`
  - `lib/common/background_ui_release.dart`、`lib/providers/actions/common.dart`、`test/common/background_ui_release_test.dart`
- **Windows 原生、Helper 与打包**：
  - `tool/nikki/windows-tun.patch`、`plugins/native/rust/src/{launch,proxy}/windows.rs`
  - `build_config.yaml`、`windows/{CMakeLists.txt,runner/Runner.rc,runner/main.cpp,runner/resources/app_icon.ico}`
  - `windows/packaging/exe/{make_config.yaml,inno_setup.iss}`
  - `services/helper/{build.rs,names.txt,src/service/{hub,protocol,peer,windows}.rs}`
  - `assets/images/icon.ico`、`assets/images/tray/windows/status_{1..4}.ico`
- **双端 Nikki UI 体系**：
  - `lib/ui/nikki/*`（纯展示层）、`lib/nikki/*`（业务接入）、`lib/ui/ui.dart`
  - `lib/ui/scaffold/{scaffold,scaffold_actions}.dart`
  - `lib/manager/{app_manager,window_manager}.dart`、`lib/providers/state/theme.dart`
  - `lib/views/{about,tools,profiles/profiles,dashboard/*,proxies/*,connection/requests*}.dart`、`lib/widgets/icon.dart`、`pubspec.yaml`
