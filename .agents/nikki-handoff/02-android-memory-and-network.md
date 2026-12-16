# 02 · Android 内存治理、后台自动释放与 TUN 防检测架构

> 本页机制仅针对 **Android** 平台；桌面端（Windows）在 `lib/nikki/home_shell.dart` 中已通过 `if (!system.isAndroid) return;` 显式跳过后台休眠与 `FlutterEngine` 销毁逻辑。

## 1. 前台显存与图片内存治理

早期实机前台内存曾飙升至 `643.9 MB`，根因是主页 4 个 `KeepScope` 保活标签页中同时存在 **20+ 个 `BackdropFilter`** 离屏 GPU 模糊层，在 Impeller Vulkan 后端产生大量离屏纹理分配。

**现行约束（后续改动必须遵守）**：
1. **滚动列表、仪表盘卡片、按钮严禁使用 `BackdropFilter`**；卡片质感由 `NikkiGlassSurface` 的多层半透明渐变 + 双层香槟金描边 + 柔光阴影实现。
2. Android 端仅在底部悬浮导航栏 `NikkiNavigationDock` 保留一处轻量模糊。
3. 启动时由 [`lib/manager/app_manager.dart`](../../lib/manager/app_manager.dart) 调用 [`configureNikkiImageCacheLimits()`](../../lib/nikki/nikki_memory_guard.dart)，将 Android `imageCache` 上限锁定在 **24 MB / 80 张**（桌面端为 64 MB / 160 张），且所有位图资源均设置 `cacheWidth`。

---

## 2. 后台两段式低内存机制（从 300–500 MB 压至 ~80–130 MB）

### 架构前提
Android 单进程（`com.sqlpxc.nikkiclash`）中，只要 `MainActivity` 存活，`FlutterEngine`（Dart VM + Impeller Vulkan 上下文）就会常驻约 220–380 MB。

而 `VpnService`、`ServiceController`、`ServiceState` 与 Go 内核 `libclash.so` 均归属于 `FlClashApplication` 单例，**与 `FlutterEngine` 生命周期完全解耦**：
- `MainActivity.onDestroy()` 仅注销 UI 事件监听（`ServiceController.setEventListener(null)`）并销毁 `FlutterEngine`，前台 `VpnService` 与 Go 代理核心 **100% 不断流**。
- 用户再次点开 App（桌面图标 / 最近任务 / 通知栏）时，`MainActivity` 重建 `FlutterEngine`（约 0.5–0.8s），`SetupAction._restoreStatus()` 读取 `service.getRunTime()` 发现服务在线，以 `resume: true` 无感续接，不重启内核也不中断 VPN。

### 两段式完整时序

1. **阶段一（切后台 1.5s–1.8s，热恢复秒开）**：
   - [`MainActivity.kt`](../../android/app/src/main/kotlin/com/sqlpxc/clash341/MainActivity.kt) 在 `onStop()` 及 `onTrimMemory(>= TRIM_MEMORY_UI_HIDDEN)` 立即调用 `sendMemoryPressureWarning()`。
   - [`lib/nikki/home_shell.dart`](../../lib/nikki/home_shell.dart)（`_NikkiHomeShellState`）在 Android 后台持续 `1.5s` 且处于首页根路由时，卸载 4 个标签页子树改为纯色占位，并清理 `clearNonCoreUiCaches()` + `clearIconMemoryCaches()`。
   - [`lib/manager/app_manager.dart`](../../lib/manager/app_manager.dart) 在后台 `1.8s` 后再次清缓存，并在核心已连接时触发 `coreHandlerProvider.forceGc()` 回收 Go 堆内存。

2. **阶段二（切后台约 11.5s = 1.5s 休眠 + 10s 宽限，自动销毁 `FlutterEngine`）**：
   - 调用链路：[`lib/nikki/home_shell.dart`](../../lib/nikki/home_shell.dart) → [`lib/plugins/app.dart`](../../lib/plugins/app.dart)（`setBackgroundUiReleaseAllowed`）→ [`AppPlugin.kt`](../../android/app/src/main/kotlin/com/sqlpxc/clash341/plugins/AppPlugin.kt) → [`MainActivity.kt`](../../android/app/src/main/kotlin/com/sqlpxc/clash341/MainActivity.kt)。
   - **五重安全闸门（全部满足才执行 `finish()`）**：
     1. **启动已完成**。`initProvider` 先于 `bootGuard.markRunning()` 置位。保存配置后还要读取启动记录，确认 `BootStage.running`。
     2. **首页可安全释放**。仅允许当前首页路由，且没有下载中、待安装或正在交由系统安装的更新。已运行的 `VpnOptions.effective` 须与请求一致，未取得状态、正在加载、错误或等待用户重启 VPN 时保留引擎。
     3. **配置保存成功**。[释放许可](../../lib/common/background_ui_release.dart) 在保存前后检查条件。`saveConfig` 返回 `false` 或抛异常时不授权。前台恢复、组件销毁、配置或 VPN 变化、更新开始会取消当前许可，过期的保存结果也不能重新授权。
     4. **Activity 仍处后台且状态稳定**：`isActivityStopped && backgroundUiReleaseAllowed && !isFinishing && !isDestroyed && !isChangingConfigurations`；回到前台的 `onStart()` / `onResume()` 立即清空标志并取消定时。
     5. **代理核心稳定运行中**：`ServiceState.runState.value == RunState.STARTED && ServiceState.isRunRequested && ServiceController.runtime != null`（代理未开启或处于 `STARTING`/`STOPPING` 过渡态时不销毁）。
   - **关键细节**：调用普通 `finish()`，**切勿改为 `finishAndRemoveTask()`**，以免国产 OEM ROM 误判为用户划卡强杀而连带杀掉后台 VPN 服务。
   - 此保护只约束应用主动释放引擎。系统强制回收、安装器终止进程及用户手动结束应用仍可中断内存中的任务。

---

## 3. Android TUN 冷门私网 IP（防 WebRTC 代理特征检测）

Windows 默认地址与下文一致，入口在 [05 §4](05-windows-desktop.md)。[双端测试](../../core/nikki_tun_test.go) 从 [`NikkiDefaults.kt`](../../android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt) 读取 Android 地址和 DNS，与 Windows 实际生成的 TUN 选项对照。移动常量文件时同步维护测试路径。

仪表盘内网地址和手机扫码导入都会枚举网卡。虚拟 IPv4 已在私网范围内，单靠私网筛选会误选它。[共享判断](../../lib/common/network.dart) 按接口名排除 `tun` 加数字及 `NikkiIdentity.name`，不排除整个子网。[扫码逻辑](../../lib/common/link_receiver.dart) 与[网络测试](../../test/common/network_test.dart) 覆盖只有虚拟网卡和另有同网段真实网卡两种情况。自定义网卡名需另行核对。

### 问题根因
- WebRTC `host` candidate 由浏览器在本地直接枚举系统网卡，**不发网络包、不经过 Clash 覆写/分流脚本**。
- 原版 Android [`VpnService.kt`](../../android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt) 硬编码了 `198.18.0.1/30`（Clash/Surge 强特征）与 `fdfe:dcba:9876::1/126`（FlClash 特征）。
- Clash YAML 中的 `tun.inet4-address` 在 Android 上**不生效**；Go 侧 [`core/tun/tun.go`](../../core/tun/tun.go) 动态接收 Kotlin 传入的 `address` 与 `dns`。

### 现行方案（[`NikkiDefaults.kt`](../../android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt) 与 [`VpnService.kt`](../../android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt)）
- **IPv4 TUN**：`192.168.174.101/30`（子网 `192.168.174.100/30`）+ **DNS**：`192.168.174.102`。外观与普通手机 Wi-Fi DHCP 地址一致，避开常见路由器高频段、容器/VPN 特征段以及 mihomo `198.18.0.1/16` fake-ip 池。
- **IPv6 TUN**：`fd7a:3c91:e4b2::101/126` + **DNS6**：`fd7a:3c91:e4b2::102`（普通 RFC 4193 ULA）。
- **DNS 路由兼容补丁（不可删除）**：
  - 开启「绕过私有路由地址（`bypassPrivateRoute`）」时，`privateRouteAddress` 会排除 `192.168.0.0/16` 与 `fc00::/7`。
  - `VpnService.kt` 的 `addDnsServers()` 中显式补加 `addRoute(DNS, 32)` 与 `runCatching { addRoute(DNS6, 128) }`，为虚拟 DNS 地址添加精确路由，其余局域网私网照常直连。
- **严禁事项**：**绝不可改用公网 IP（如 `12.6.12.6`）**，否则检测站会直接报「严重 WebRTC 公网 IP 泄露 / 与代理出口不一致」。
- **彻底零泄露补充**：若个别严格检测站连普通 `192.168.x.x` 也标本地泄露，需在浏览器侧禁用或 mDNS 匿名化 WebRTC。

### 同步 FlClash v0.9.6 时复核

上游 `ServiceController` 不再持有 `runtime`。实际状态在 `ServiceState.machine.runtime`，`isRunRequested` 表示运行意图。移植延迟释放时须保留前后台、页面许可和实际运行状态检查。Dart 释放内存的入口已变成 `coreHandlerProvider` 返回对象的 `api.releaseMemory()`。

新链路由 `Mobile.kt`、`libcore_jni.so` 与 `libconcord.so` 组成，正式 APK 还带 `libconcord_tsnet.so`。映射命名空间时同步检查 `glue.rs` 的 JNI 类名、回调接口和 `consumer-rules.pro`。上游 `VpnService` 通过 `tunAddress` 和 `tunDns` 把参数交给 Concord。保留现有双栈地址和精确 DNS 路由，实机测试 IPv6 开关、绕过私网及 VPN 重启。独立测试仅覆盖核心解析传入参数和 JNI 检查。
