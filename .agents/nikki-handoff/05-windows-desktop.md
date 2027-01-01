# 05 · Windows 桌面端架构与共存隔离规范

本页记录 Windows 桌面版 **NikkiClash** 的共存标识、界面、打包更新与真机验收。`v0.9.6.1` 已切换到 Concord。更早版本的 Go 实现仅用于核对历史升级路径。

---

## v0.9.8 预览试编的 Windows 差异

以下只适用于 `codex/nikki-concord-098`。主程序和常驻 Host 都叫 `NikkiClash.exe`，后者位于 `host/`。安装器按安装目录内完整路径匹配进程。命令行程序为 `bin/flc.exe`，安装时不自动改写系统 PATH，用户仍可从应用内启用。与原版同时使用时可用各自完整路径调用。

服务、管道及协议归属检查分别见 `services/helper/names.txt`、`services/host/src/desktop/system/windows.rs` 和 `desktop/links/windows.rs`。便携锁名与数据清除保留清单统一为 `NikkiClash.lock`。WebDAV 子目录沿用 `NikkiClash`。常规停止只撤回仍匹配的系统代理。进程崩溃后的旧代理端口仍缺少跨进程归属证明，要单独验收。

## 1. Windows 共存隔离矩阵（可与上游 FlClash / 341Clash 并存）

Dart 的程序、核心、服务、管道前缀和锁文件名集中在 [`lib/common/nikki_identity.dart`](../../lib/common/nikki_identity.dart)。CMake 保留 Flutter 读取的 `BINARY_NAME`，据此派生核心、Helper 名称。Inno 模板使用 `APP_NAME`、`CORE_NAME` 和 `HELPER_NAME`，生成前核对应用名和可执行文件名，避免卸载目录指向错误位置。改标识时一起运行 [双端隔离测试](../../test/nikki/platform_contract_test.dart) 和 [打包测试](../../test/tool/package_test.dart)。

| 隔离项 | 现行值 | 涉及源码位置 |
| --- | --- | --- |
| 主程序可执行文件 | `NikkiClash.exe` | [`windows/CMakeLists.txt`](../../windows/CMakeLists.txt)、[`windows/runner/Runner.rc`](../../windows/runner/Runner.rc)、[`windows/packaging/exe/make_config.yaml`](../../windows/packaging/exe/make_config.yaml) |
| 窗口标题 | `NikkiClash` | [`windows/runner/main.cpp`](../../windows/runner/main.cpp) |
| 代理核心可执行文件 | `NikkiClashCore.exe` | [`build_config.yaml`](../../build_config.yaml)、[`lib/common/path.dart`](../../lib/common/path.dart)、[`services/helper/build.rs`](../../services/helper/build.rs)、[`windows/CMakeLists.txt`](../../windows/CMakeLists.txt) |
| Windows Helper 服务名 | `NikkiClashHelperService` | [`build_config.yaml`](../../build_config.yaml)、[`lib/common/constant.dart`](../../lib/common/constant.dart)、[`services/helper/src/service/windows.rs`](../../services/helper/src/service/windows.rs)、[`names.txt`](../../services/helper/names.txt)、[`windows/packaging/exe/inno_setup.iss`](../../windows/packaging/exe/inno_setup.iss) |
| Helper 运行时端口注册表键 | `SYSTEM\CurrentControlSet\Services\NikkiClashHelperService\Runtime`（值 `Port`） | [`names.txt`](../../services/helper/names.txt)、[`services/helper/src/service/peer.rs`](../../services/helper/src/service/peer.rs) |
| Core 命名管道前缀 | `\\.\pipe\NikkiClashCore_` | [`lib/common/constant.dart`](../../lib/common/constant.dart)、[`services/helper/src/service/protocol.rs`](../../services/helper/src/service/protocol.rs) |
| 单实例锁文件 | `<homeDir>/NikkiClash.lock` | [`lib/common/path.dart`](../../lib/common/path.dart) |
| 用户数据与卸载清理目录 | `%APPDATA%\com.sqlpxc\NikkiClash` & `%LOCALAPPDATA%\com.sqlpxc\NikkiClash` | [`windows/runner/Runner.rc`](../../windows/runner/Runner.rc)（`CompanyName=com.sqlpxc`, `ProductName=NikkiClash`）、[`windows/packaging/exe/inno_setup.iss`](../../windows/packaging/exe/inno_setup.iss) |
| Inno Setup `app_id` | `9E4A2D18-7B3F-4C6E-A195-3D8F6B2E40C7` | [`windows/packaging/exe/make_config.yaml`](../../windows/packaging/exe/make_config.yaml) |
| 安装包版本号变量 | `APP_VERSION = context.version`（如 `0.9.5.2`） | [`tool/src/package/windows.dart`](../../tool/src/package/windows.dart) |

> **铁律**：上述任意标识如将来需要改动，必须成组核对本表所有文件，并确保 CI 中的 `cargo test --manifest-path services/helper/Cargo.toml --features windows-service` 全部通过。

---

## 2. Windows 桌面端 UI 与资源改造要点

1. **专属侧边导航栏**：[`lib/nikki/nikki_sidebar.dart`](../../lib/nikki/nikki_sidebar.dart) 实现 `NikkiNavigationSidebar`（收起 `72dp` / 展开 `204dp`），支持 `PageLabel.requests`（配新增矢量图标 `assets/images/nikki/icons/nav_requests.svg`），在 [`lib/manager/app_manager.dart`](../../lib/manager/app_manager.dart) 中替换原 `NavigationSidebar`。
2. **全窗横屏背景与毛玻璃协调**：
   - 当系统窗口模糊关闭（`windowBlurProvider == null`）时，由 `AppSidebarContainer` 在最底层渲染一张贯通侧边栏与内容区的横屏 `NikkiBackdropCanvas`（桌面 `cacheWidth = 1672`、`FilterQuality.high`），侧边栏盖半透明珠光层（浅色 `0.72` / 深色 `0.78`）。
   - 当系统窗口模糊开启时，由 [`lib/providers/state/theme.dart`](../../lib/providers/state/theme.dart) 提供 Nikki 主题 tint（浅色 `#FFF5FA` / 深色 `#211738` / 纯黑 `#120D1C`），内容区内部单独渲染背景。
3. **窗口标题栏品牌区**：[`lib/manager/window_manager.dart`](../../lib/manager/window_manager.dart) 新增 `NikkiWindowBrand`（19×19 金边圆形花仙暖暖头像 + `NikkiClash` 标题）并匹配琉璃色板。
4. **请求页与仪表盘细节**：
   - [`lib/views/connection/requests.dart`](../../lib/views/connection/requests.dart)：桌面非弹窗模式背景透明，透出横屏花庭画布。
   - [`lib/views/connection/requests_detail_pane.dart`](../../lib/views/connection/requests_detail_pane.dart)：详情卡片改用 `NikkiGlassSurface`（`blurSigma: 0.0`, `ornateCorners: true`）。
   - [`lib/views/dashboard/widgets/traffic.dart`](../../lib/views/dashboard/widgets/traffic.dart)：无流量时渲染柔和 `_IdleSpeedWavePainter`。
5. **图标资产**：
   - 应用图标：`assets/images/icon.ico`、`windows/runner/resources/app_icon.ico`（约 183 KB 多分辨率 `.ico`）。
   - 4 态系统托盘图标：`assets/images/tray/windows/status_1.ico` ~ `status_4.ico`（约 25–27 KB 多分辨率 `.ico`）。
6. **桌面端内存行为**：
   - `configureNikkiImageCacheLimits()` 桌面端上限放宽至 **64 MB / 160 张**（见 [`lib/nikki/nikki_memory_guard.dart`](../../lib/nikki/nikki_memory_guard.dart)）。
   - [`lib/nikki/home_shell.dart`](../../lib/nikki/home_shell.dart) 中 `initState` 注册监听前显式限制 `if (!system.isAndroid) return;`，Windows 切后台或最小化到托盘**不会**触发休眠或销毁 UI。公共 `AppStateManager` 在收到隐藏事件且仍不可见时只清理界面缓存，保留代理会话。详见 [02 §2](02-android-memory-and-network.md)。

---

## 3. 安装版与便携版的更新方式

从 v0.9.7.2 起，确认更新后打开系统默认浏览器。[更新逻辑](../../lib/common/app_update.dart) 根据程序同目录是否存在 `unins000.exe` 区分两类包。

- 安装版下载对应版本的 `setup.exe`，用户手动运行安装包。
- 便携版下载对应版本的 `portable.zip`，退出应用后再解压替换。缺少对应资产时仅打开发布页，便携版不会自动选择安装包。
- 旧客户端仍可能传入 `/updatefrom` 进行静默升级，安装器需保持兼容。

---

## 4. TUN、系统代理与协议共存

Windows 的 `Tun.device` 默认取 `appName`。修改网卡名时同步检查[内网地址和扫码选卡](02-android-memory-and-network.md)，避免把虚拟 IP 显示给局域网中的其他设备。

- 已发布的 v0.9.5.5 在 Go 层覆盖 Windows 网卡地址。自 v0.9.6.1 起改用下面的 Concord 补丁，保留原 Fake-IP 池和路由排除项。
- IPv4 使用 `192.168.174.101/30`。仅将单个上游默认 IPv6 地址替换为 `fd7a:3c91:e4b2::101/126`。IPv6 关闭、空列表和其他自定义地址不动。v0.9.5.5 启用默认 DNS 时 [sing-tun](https://github.com/MetaCubeX/sing-tun/blob/v0.4.29/tun.go#L163-L193) 取相邻地址 `192.168.174.102` 和 `fd7a:3c91:e4b2::102`。Windows 通过虚拟网卡直连子网到达 DNS，不套用 Android 的 VPN 路由 API。
- [协议注册](../../services/host/src/desktop/links/windows.rs) 尊重已有 `clash`、`clashmeta`、`flclash` 处理程序，只注册空缺项或修复已失效的本程序路径。[系统代理](../../services/host/src/desktop/proxy/windows.rs) 按 LAN 和拨号连接分别记录写入成功的设置，退出及注销时核对模式、服务器及绕过列表或 PAC URL。两程序写入完全一致的值时无法区分所有者。安装器另起进程判断失效代理，缺少进程内记录，不能凭本机端口无监听判定归属。强退残留与误清其他客户端仍需隔离实测。
- 安装和卸载按安装目录、启动命令及协议归属识别本程序。其他程序的参数含安装目录、子目录有便携副本或自定义参数时不应改写。旧版静默升级只在提权启动失败时可直接提示，安装器已经启动不代表后续安装成功。

- [地址集合](../../services/host/src/desktop/network/facts.rs) 忽略 `2001:0::/32` 的 Teredo 刷新，局域网地址或有效默认路由变化仍需上报。

旧版使用独立 tsnet 动态库的核验过程见[历史记录](CHANGELOG.md)。本轮试编需要验证旧 DLL 已清除、Core 与 Helper 摘要匹配。

## 5. Windows 真机待核验清单

> [试编 #44](https://github.com/fairyqianl/341Clash/actions/runs/51602257636) 已在托管环境验证从 `v0.9.6.2` 覆盖安装、便携包与静默卸载。已检查双栈默认地址和 Windows 路由规划。未创建真实虚拟网卡或切换宿主机系统代理，实机仍须核验 DNS、路由、停用清理和与原版共存。
1. 安装版首次安装、卸载清理及与原版 `FlClash` / `341Clash` 同时运行是否完全独立无冲突。
2. 开启 TUN 模式时 `NikkiClashHelperService` 的安装、提权启动、命名管道 `\\.\pipe\NikkiClashCore_*` 握手及卸载服务是否正常。
3. 明暗切换、纯黑模式、开启/关闭「侧边栏模糊」以及 1280×720 / 高 DPI 缩放下侧边栏、标题栏、请求页与 4 态托盘图标显示是否清晰协调。
4. 在「关于 → 检查更新」使用预览版通道，核对安装版和便携版分别在默认浏览器打开对应安装包和压缩包。确认取消不下载，打开浏览器时应用继续运行。
5. 开启 TUN，分别检查绕过私网开关两种状态。使用 `Get-NetIPAddress -InterfaceAlias NikkiClash`、`Get-DnsClientServerAddress -InterfaceAlias NikkiClash`、`Find-NetRoute -RemoteIPAddress 192.168.174.102` 和 `Resolve-DnsName example.org -Server 192.168.174.102` 核对默认网卡地址、DNS 和实际解析。自定义设备名时替换别名，IPv6 启用时也检查对应地址。遇到 LAN 使用相同子网时核对路由冲突。
6. 其他客户端先注册协议、后接管代理两种顺序分别核对。退出 NikkiClash 后其链接处理程序和新代理应仍然有效。
