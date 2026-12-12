# 05 · Windows 桌面端架构与共存隔离规范

本页整理自 `codex/nikki-clash` 分支提交 `7c18f03`（已随标签 **`v0.9.5.2`** 发布），汇总 Windows 桌面版 **NikkiClash** 的全链路隔离标识、桌面端 UI 改造、打包自更新机制以及真机验收注意事项。

---

## 1. Windows 共存隔离矩阵（可与上游 FlClash / 341Clash 并存）

所有 Windows 级系统标识已全部独立为 `NikkiClash` 命名空间，互不抢锁、不误杀进程、不覆盖配置与服务：

| 隔离项 | 现行值 | 涉及源码位置 |
| --- | --- | --- |
| 主程序可执行文件 | `NikkiClash.exe` | [`windows/CMakeLists.txt`](../../windows/CMakeLists.txt)、[`windows/runner/Runner.rc`](../../windows/runner/Runner.rc)、[`windows/packaging/exe/make_config.yaml`](../../windows/packaging/exe/make_config.yaml) |
| 窗口标题 | `NikkiClash` | [`windows/runner/main.cpp`](../../windows/runner/main.cpp) |
| 代理核心可执行文件 | `NikkiClashCore.exe` | [`build_config.yaml`](../../build_config.yaml)、[`lib/common/path.dart`](../../lib/common/path.dart)、[`services/helper/build.rs`](../../services/helper/build.rs)、[`windows/CMakeLists.txt`](../../windows/CMakeLists.txt) |
| Windows Helper 服务名 | `NikkiClashHelperService` | [`build_config.yaml`](../../build_config.yaml)、[`lib/common/constant.dart`](../../lib/common/constant.dart)、[`services/helper/src/service/windows.rs`](../../services/helper/src/service/windows.rs)、[`hub.rs`](../../services/helper/src/service/hub.rs)、[`windows/packaging/exe/inno_setup.iss`](../../windows/packaging/exe/inno_setup.iss) |
| Helper 运行时端口注册表键 | `SYSTEM\CurrentControlSet\Services\NikkiClashHelperService\Runtime`（值 `Port`） | [`lib/common/constant.dart`](../../lib/common/constant.dart)、[`services/helper/src/service/peer.rs`](../../services/helper/src/service/peer.rs) |
| Core 命名管道前缀 | `\\.\pipe\NikkiClashCore_` | [`lib/common/constant.dart`](../../lib/common/constant.dart)、[`services/helper/src/service/hub.rs`](../../services/helper/src/service/hub.rs) |
| 单实例锁文件 | `<homeDir>/NikkiClash.lock` | [`lib/common/path.dart`](../../lib/common/path.dart) |
| 用户数据与卸载清理目录 | `%APPDATA%\com.sqlpxc\NikkiClash` & `%LOCALAPPDATA%\com.sqlpxc\NikkiClash` | [`windows/runner/Runner.rc`](../../windows/runner/Runner.rc)（`CompanyName=com.sqlpxc`, `ProductName=NikkiClash`）、[`windows/packaging/exe/inno_setup.iss`](../../windows/packaging/exe/inno_setup.iss) |
| Inno Setup `app_id` | `9E4A2D18-7B3F-4C6E-A195-3D8F6B2E40C7` | [`windows/packaging/exe/make_config.yaml`](../../windows/packaging/exe/make_config.yaml) |
| 安装包版本号变量 | `APP_VERSION = context.version`（如 `0.9.5.2`） | [`tool/src/package/windows.dart`](../../tool/src/package/windows.dart) |

> **铁律**：上述任意标识如将来需要改动，必须成组核对本表所有文件，并确保 CI 中的 `cargo test --manifest-path services/helper/Cargo.toml --features windows-service` 全部通过。

---

## 2. Windows 桌面端 UI 与资源改造要点

1. **专属侧边导航栏**：[`lib/ui/nikki/nikki_sidebar.dart`](../../lib/ui/nikki/nikki_sidebar.dart) 实现 `NikkiNavigationSidebar`（收起 `72dp` / 展开 `204dp`），支持 `PageLabel.requests`（配新增矢量图标 `assets/images/nikki/icons/nav_requests.svg`），在 [`lib/manager/app_manager.dart`](../../lib/manager/app_manager.dart) 中替换原 `NavigationSidebar`。
2. **全窗横屏背景与毛玻璃协调**：
   - 当系统窗口模糊关闭（`windowBlurProvider == null`）时，由 `AppSidebarContainer` 在最底层渲染一张贯通侧边栏与内容区的横屏 `NikkiBackdropCanvas`（桌面 `cacheWidth = 1672`、`FilterQuality.high`），侧边栏盖半透明珠光层（浅色 `0.72` / 深色 `0.78`）。
   - 当系统窗口模糊开启时，由 [`lib/providers/state/theme.dart`](../../lib/providers/state/theme.dart) 提供 Nikki 主题 tint（浅色 `#FFF5FA` / 深色 `#211738` / 纯黑 `#120D1C`），内容区内部单独渲染背景。
3. **窗口标题栏品牌区**：[`lib/manager/window_manager.dart`](../../lib/manager/window_manager.dart) 新增 `_NikkiWindowBrand`（19×19 金边圆形花仙暖暖头像 + `NikkiClash` 标题）并匹配琉璃色板。
4. **请求页与仪表盘细节**：
   - [`lib/views/connection/requests.dart`](../../lib/views/connection/requests.dart)：桌面非弹窗模式背景透明，透出横屏花庭画布。
   - [`lib/views/connection/requests_detail_pane.dart`](../../lib/views/connection/requests_detail_pane.dart)：详情卡片改用 `NikkiGlassSurface`（`blurSigma: 0.0`, `ornateCorners: true`）。
   - [`lib/views/dashboard/widgets/traffic.dart`](../../lib/views/dashboard/widgets/traffic.dart)：无流量时渲染柔和 `_IdleSpeedWave`。
5. **图标资产**：
   - 应用图标：`assets/images/icon.ico`、`windows/runner/resources/app_icon.ico`（约 183 KB 多分辨率 `.ico`）。
   - 4 态系统托盘图标：`assets/images/tray/windows/status_1.ico` ~ `status_4.ico`（约 25–27 KB 多分辨率 `.ico`）。
6. **桌面端内存行为**：
   - `configureNikkiImageCacheLimits()` 桌面端上限放宽至 **64 MB / 160 张**（见 [`lib/ui/nikki/nikki_memory_guard.dart`](../../lib/ui/nikki/nikki_memory_guard.dart)）。
   - [`lib/pages/home.dart`](../../lib/pages/home.dart) 中 `_syncHibernate` 显式限制 `if (!system.isAndroid) return;`，Windows 切后台或最小化到托盘**不会**触发休眠或销毁 UI。

---

## 3. 安装版 vs 便携版自更新机制

由 [`lib/common/app_update.dart`](../../lib/common/app_update.dart) 控制：
- **安装版（`NikkiClash-<ver>-windows-amd64-setup.exe`）**：安装目录同级存在 `unins000.exe`（`isInstalledWindowsBuild == true`），软件内检测到新 Pre-release 后直接下载 `setup.exe`、校验 `NikkiClash-<ver>-SHA256SUMS`，并调用 `/SILENT /SUPPRESSMSGBOXES /NORESTART /SP- /updatefrom=<pid>` 静默覆盖升级后自动重启。
- **便携版（`NikkiClash-<ver>-windows-amd64-portable.zip`）**：无 `unins000.exe`，软件内检测到新版本后点击按钮直接打开对应 GitHub Release 页面手动下载覆盖。

---

## 4. 边界说明与 Windows 真机待核验清单

> 本交接整理基于仓库提交 `7c18f03` 与远端标签 `v0.9.5.2` 的代码/工作流事实编写，**未在本会话中直接运行 Windows 真机实测**。后续助手若收到 Windows 相关反馈，优先按以下清单排查：
1. 安装版首次安装、卸载清理及与原版 `FlClash` / `341Clash` 同时运行是否完全独立无冲突。
2. 开启 TUN 模式时 `NikkiClashHelperService` 的安装、提权启动、命名管道 `\\.\pipe\NikkiClashCore_*` 握手及卸载服务是否正常。
3. 明暗切换、纯黑模式、开启/关闭「侧边栏模糊」以及 1280×720 / 高 DPI 缩放下侧边栏、标题栏、请求页与 4 态托盘图标显示是否清晰协调。
4. 安装版在「关于 → 检查更新（预览版通道）」下能否正确识别后续 `v0.9.5.3+` 并完成 `SHA256SUMS` 校验与静默升级。
5. 若需给 Windows 桌面端也做类似 Android 的冷门私网 TUN IP 规避 WebRTC 特征，注意桌面端 TUN 地址来自 Clash/mihomo 配置的 `tun.inet4-address`（与 Android `VpnService.kt` 不同，需分别评估）。
