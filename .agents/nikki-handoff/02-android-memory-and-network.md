# 02 · Android 内存治理、后台自动释放与 TUN 防检测架构

> VPN 服务与引擎销毁仅适用于 **Android**。双端共用图标预取与 Core 订阅逻辑。桌面端（Windows）在 `lib/nikki/home_shell.dart` 中已通过 `if (!system.isAndroid) return;` 显式跳过后台休眠与 `FlutterEngine` 销毁逻辑。

## v0.9.8 预览试编的入口变更

本节只适用于 `codex/nikki-concord-098`。下文旧路径保留供 v0.9.7 排查。

- VPN 配置由 `services/host/src/recipe/vpn.rs` 生成，Android 的 `VpnService.kt` 按隧道参数安装。双栈网卡分别为 `192.168.174.101/30`、`fd7a:3c91:e4b2::101/126`，相邻的 `.102`、`::102` 用于 DNS。绕过私网时保留 DNS 主机路由，不能把 Android 的路由策略带到桌面。
- Flutter 通过 `lib/common/nikki_android.dart` 与 `MainActivity` 通信。保留 1.5 秒清理和累计 11.5 秒释放界面的时序，释放前先保存设置，再核对 Host 运行状态。后台清理不应调用重置会话的 Core 接口。
- `com.sqlpxc.clash341` 是 Android 宿主及 JNI 命名空间，安装 ID 仍为 `com.sqlpxc.nikkiclash`。独立的 `plugins/system` 保留插件和生成绑定的命名空间，只有指向宿主 `common` 模块的导入随宿主改名。

## 1. 前台显存与图片内存治理

早期实机前台内存曾飙升至 `643.9 MB`，根因是主页 4 个 `KeepScope` 保活标签页中同时存在 **20+ 个 `BackdropFilter`** 离屏 GPU 模糊层，在 Impeller Vulkan 后端产生大量离屏纹理分配。

**现行约束（后续改动必须遵守）**：
1. **滚动列表、仪表盘卡片、按钮严禁使用 `BackdropFilter`**；卡片质感由 `NikkiGlassSurface` 的多层半透明渐变 + 双层香槟金描边 + 柔光阴影实现。
2. Android 端仅在底部悬浮导航栏 `NikkiNavigationDock` 保留一处轻量模糊。
3. 启动时由 [`lib/manager/app_manager.dart`](../../lib/manager/app_manager.dart) 调用 [`configureNikkiImageCacheLimits()`](../../lib/nikki/nikki_memory_guard.dart)，将 Android `imageCache` 上限锁定在 **24 MB / 80 张**（桌面端为 64 MB / 160 张），且所有位图资源均设置 `cacheWidth`。

---

[代理图标](../../lib/widgets/icon.dart) 的 Base64 与远程字节缓存各按 16 MiB 预算管理，失败的 Base64 按键的 UTF-16 长度计费，空远程响应不当成命中。清空时递增代次，旧请求可继续向仍在使用的组件交付图像，不再回填字节缓存或启动后续预解码。已经启动的解码不保证可取消。参见[异步回归](../../test/nikki/icon_cache_test.dart)。以上均为策略上限，不能作为实测内存。

双端 `appVisibleProvider` 为假时，组图标和封面变化只标记待预取。回前台只读最新集合，避免按历史变更逐次重放。[Core 订阅](../../lib/core/api/core_watch.dart) 暂停时若首次打开或重新同步，仍提交快照，恢复时再发初始事件额度。见[暂停与重同步测试](../../test/core/api/core_client_test.dart)。

## 2. 后台两段式低内存机制

### 架构前提
旧版实机记录中，Android 的 `MainActivity` 存活时，`FlutterEngine`（Dart VM + Impeller Vulkan 上下文）曾常驻约 220–380 MB。该历史记录不能推定当前版本占用，复测见[双端采样说明](../../tool/nikki/performance.md)。

自 `v0.9.6.1` 起使用 Concord。前台 VPN 服务可独立于 Flutter 引擎运行。
- `MainActivity.onDestroy()` 取消释放定时并调用 `ServiceState.detachFlutterEngine`，不主动停止 VPN。
- 再次打开应用时，`SetupAction._restoreStatus()` 核对恢复快照和最新运行请求。服务仍在线且期间没有新意图时可恢复已有会话。持续连接与恢复耗时须用真机复核。
- Android 服务通过 [CoreClient](../../android/core/src/main/java/com/sqlpxc/clash341/core/CoreClient.kt) 监听流量。已超时的请求可能仍在待处理表中，收到回复时先检查完成状态。每条事件交付前和返还额度前都检查订阅是否关闭。同步上游时保留[超时、批次内关闭和正常返还额度的回归](../../android/tests/core/CoreClientTest.kt)。

### 两段式完整时序

1. **阶段一（切后台 1.5s–1.8s，热恢复秒开）**：
   - [`MainActivity.kt`](../../android/app/src/main/kotlin/com/sqlpxc/clash341/MainActivity.kt) 在 `onStop()` 及 `onTrimMemory(>= TRIM_MEMORY_UI_HIDDEN)` 立即调用 `sendMemoryPressureWarning()`。
   - [`lib/nikki/home_shell.dart`](../../lib/nikki/home_shell.dart)（`_NikkiHomeShellState`）在 Android 后台持续 `1.5s` 且处于首页根路由时，卸载 4 个标签页子树改为纯色占位，并清理 `clearNonCoreUiCaches()` + `clearIconMemoryCaches()`。
   - [`lib/manager/app_manager.dart`](../../lib/manager/app_manager.dart) 在界面隐藏约 `1.8s` 后只清理 UI 及图标缓存。Concord `1a5fa60` 的手动释放会先重置出站会话。`75f4014` 的 [实现](../../concord/crates/engine/src/oom/host.rs) 已改为释放共享池和平台空闲内存。[上游回归](../../concord/crates/engine/tests/e2e/inbounds.rs) 覆盖使用中的连接。保留 `AppStateManager` 后台不调用 `core.releaseMemory` 的策略。保留[内存详情页手动释放](../../lib/views/dashboard/widgets/memory_detail.dart)和系统内存压力处理。参见[双端回归](../../test/nikki/background_trim_test.dart)。

2. **阶段二（切后台约 11.5s = 1.5s 休眠 + 10s 宽限，自动销毁 `FlutterEngine`）**：
   - 调用链路：[`lib/nikki/home_shell.dart`](../../lib/nikki/home_shell.dart) → [`lib/plugins/app.dart`](../../lib/plugins/app.dart)（`setBackgroundUiReleaseAllowed`）→ [`AppPlugin.kt`](../../android/app/src/main/kotlin/com/sqlpxc/clash341/plugins/AppPlugin.kt) → [`MainActivity.kt`](../../android/app/src/main/kotlin/com/sqlpxc/clash341/MainActivity.kt)。
   - **五重安全闸门（全部满足才执行 `finish()`）**：
     1. **启动已完成**。`initProvider` 先于 `bootGuard.markRunning()` 置位。保存配置后还要读取启动记录，确认 `BootStage.running`。
     2. **首页可安全释放**。仅允许当前首页路由，且没有下载中、待安装或正在交由系统安装的更新。已运行的 `VpnOptions.effective` 须与请求一致，未取得状态、正在加载、错误或等待用户重启 VPN 时保留引擎。
     3. **配置保存成功**。[释放许可](../../lib/common/background_ui_release.dart) 在保存前后检查条件。`saveConfig` 返回 `false` 或抛异常时不授权。前台恢复、组件销毁、配置或 VPN 变化、更新开始会取消当前许可，过期的保存结果也不能重新授权。
     4. **Activity 仍处后台且状态稳定**：`isActivityStopped && backgroundUiReleaseAllowed && !isFinishing && !isDestroyed && !isChangingConfigurations`；回到前台的 `onStart()` / `onResume()` 立即清空标志并取消定时。
     5. **代理核心稳定运行中**：`ServiceState.runState.value == RunState.STARTED && ServiceState.isRunRequested && ServiceState.machine.runtime != null`（代理未开启或处于 `STARTING`/`STOPPING` 过渡态时不销毁）。
   - **关键细节**：调用普通 `finish()`，**切勿改为 移除最近任务的 finishAndRemoveTask()**，以免国产 OEM ROM 误判为用户划卡强杀而连带杀掉后台 VPN 服务。
   - 此保护只约束应用主动释放引擎。系统强制回收、安装器终止进程及用户手动结束应用仍可中断内存中的任务。

---

## 3. Android TUN 冷门私网 IP（防 WebRTC 代理特征检测）

Windows 试编使用 [独立补丁](../../tool/nikki/windows-tun.patch)。Android 的 [常量](../../android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt) 是两端地址和 DNS 的对照基准，见 [05 §4](05-windows-desktop.md)。

仪表盘内网地址和手机扫码导入都会枚举网卡。虚拟 IPv4 已在私网范围内，单靠私网筛选会误选它。[共享判断](../../lib/common/network.dart) 按接口名排除 `tun` 加数字及 `NikkiIdentity.name`，不排除整个子网。[扫码逻辑](../../lib/common/link_receiver.dart) 与[网络测试](../../test/common/network_test.dart) 覆盖只有虚拟网卡和另有同网段真实网卡两种情况。自定义网卡名需另行核对。

### 问题根因
- WebRTC `host` candidate 由浏览器在本地直接枚举系统网卡，**不发网络包、不经过 Clash 覆写/分流脚本**。
- 原版 Android [`VpnService.kt`](../../android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt) 硬编码了 `198.18.0.1/30`（Clash/Surge 强特征）与 `fdfe:dcba:9876::1/126`（FlClash 特征）。
- Clash YAML 中的 `tun.inet4-address` 在 Android 上**不生效**；Concord 的 `vpn_options` 解析 Kotlin 随文件描述符传入的地址和 DNS。

### 现行方案（[`NikkiDefaults.kt`](../../android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt) 与 [`VpnService.kt`](../../android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt)）
- **IPv4 TUN**：`192.168.174.101/30`（子网 `192.168.174.100/30`）+ **DNS**：`192.168.174.102`。外观与普通手机 Wi-Fi DHCP 地址一致，避开常见路由器高频段、容器/VPN 特征段以及 mihomo `198.18.0.1/16` fake-ip 池。
- **IPv6 TUN**：`fd7a:3c91:e4b2::101/126` + **DNS6**：`fd7a:3c91:e4b2::102`（普通 RFC 4193 ULA）。
- **DNS 路由兼容补丁（不可删除）**：
  - 开启「绕过私有路由地址（`bypassPrivateRoute`）」时，`privateRouteAddress` 会排除 `192.168.0.0/16` 与 `fc00::/7`。
  - `VpnService.kt` 调用 [configureTun](../../android/service/src/main/java/com/sqlpxc/clash341/service/models/TunAddresses.kt)。默认和自定义 DNS 都要检查已安装的路由。未覆盖时只补 IPv4 `/32` 和 IPv6 `/128`，不接管其余私网。若系统拒绝 IPv6 地址，不下发对应 DNS 和路由。[单测](../../android/tests/service/VpnOptionsTest.kt) 覆盖旧快照、已覆盖的路由、自定义地址和单栈回退。
- **严禁事项**：**绝不可改用公网 IP（如 `12.6.12.6`）**，否则检测站会直接报「严重 WebRTC 公网 IP 泄露 / 与代理出口不一致」。
- **彻底零泄露补充**：若个别严格检测站连普通 `192.168.x.x` 也标本地泄露，需在浏览器侧禁用或 mDNS 匿名化 WebRTC。

### FlClash v0.9.6 隔离试编

旧的 `ServiceController.runtime` 已停用。实际状态在 `ServiceState.machine.runtime`，`isRunRequested` 表示运行意图。Dart 在保存配置前后均核对服务状态，要求已知、稳定、未暂停且正在运行的有效 VPN 参数与请求一致。原生侧仍核对前后台、页面许可和运行状态。手动释放调用 `coreHandlerProvider` 返回对象的 `api.releaseMemory()`。

新链路由 `Mobile.kt`、`libcore_jni.so` 与 `libconcord.so` 组成，正式 APK 还带 `libconcord_tsnet.so`。映射命名空间时同步检查 `glue.rs` 的 JNI 类名、回调接口和 `consumer-rules.pro`。从 v0.9.7 起，`VpnService` 通过 `TunAddresses` 把实际启用的地址和 DNS 交给 Concord。保留现有双栈地址和精确 DNS 路由，实机测试 IPv6 开关、绕过私网及 VPN 重启。[FilesProvider](../../android/service/src/main/java/com/sqlpxc/clash341/service/FilesProvider.kt) 同时保护 `NikkiClash.lock` 和旧的 `FlClash.lock`。
