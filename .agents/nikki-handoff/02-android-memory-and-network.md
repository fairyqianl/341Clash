# 02 · Android 内存治理、后台自动释放与 TUN 防检测架构

## 1. 前台显存与图片内存治理

早期版本实机前台内存曾飙升至 `643.9 MB`，根因是主页 4 个 `KeepScope` 保活标签页中同时存在 **20+ 个 `BackdropFilter`** 离屏 GPU 模糊层，在 Impeller Vulkan 后端产生了大量离屏纹理分配。

**现行约束（后续改动必须遵守）**：
1. **滚动列表、仪表盘卡片、按钮严禁使用 `BackdropFilter`**；卡片质感由 `NikkiGlassSurface` 的多层半透明线性渐变 + 双层香槟金描边 + 柔光阴影实现。
2. 全应用仅在底部悬浮导航栏 `NikkiNavigationDock` 保留一处轻量模糊。
3. 启动时由 [`lib/manager/app_manager.dart`](../../lib/manager/app_manager.dart) 调用 [`configureNikkiImageCacheLimits()`](../../lib/ui/nikki/nikki_memory_guard.dart)，将 Flutter `imageCache` 上限锁定在 **24 MB / 60 张**，且所有位图资源均设置 `cacheWidth`。

---

## 2. 后台两段式低内存机制（从 300–500 MB 压至 ~80–130 MB）

### 为什么仅清缓存还不够？
Android 单进程（`com.sqlpxc.nikkiclash`）中，只要 `MainActivity` 存活，`FlutterEngine`（Dart VM 堆 + Impeller Vulkan GPU 上下文 + Skia/字形纹理）就会常驻约 220–380 MB；即使清光 `imageCache`，后台内存仍会停留在 300–500 MB。

而本项目架构中，`VpnService`、`ServiceController`、`ServiceState` 与 Go 内核 `libclash.so` 均归属于 `FlClashApplication` 单例，**与 `FlutterEngine` 生命周期完全解耦**：
- `MainActivity.onDestroy()` 只会通过 `ServiceState.detachFlutterEngine` 与 `ServicePlugin.onDetachedFromEngine` 注销 UI 事件监听（`ServiceController.setEventListener(null)`），随后由 `FlutterActivity.onDestroy()` 彻底销毁 `FlutterEngine`。
- 前台 `VpnService`、系统通知栏与 Go 代理核心 **100% 不断流**。
- 用户再次点开 App（桌面图标 / 最近任务 / 通知栏）时，`MainActivity` 重建 `FlutterEngine`（约 0.5–0.8s），`SetupAction._restoreStatus()` 调用 `service.getRunTime()` 发现服务在线，以 `resume: true` 无感续接运行状态与时长，**不重启内核、不中断 VPN**。

### 两段式完整时序

1. **阶段一（切后台 1.5s–1.8s，热恢复秒开）**：
   - Android [`MainActivity.kt`](../../android/app/src/main/kotlin/com/sqlpxc/clash341/MainActivity.kt) 在 `onStop()` 及 `onTrimMemory(>= TRIM_MEMORY_UI_HIDDEN)` 立即向引擎发送 `sendMemoryPressureWarning()`。
   - Flutter [`lib/pages/home.dart`](../../lib/pages/home.dart)（`_HomeShellState`）在 `appVisibleProvider == false` 持续 `1.5s` 后，若当前处于首页根路由，卸载 4 个标签页子树改为纯色占位，并回调清理 `clearNonCoreUiCaches()` + `clearIconMemoryCaches()`。
   - Flutter [`lib/manager/app_manager.dart`](../../lib/manager/app_manager.dart) 在后台 `1.8s` 后再次清缓存，并在核心已连接时异步触发 `coreHandlerProvider.forceGc()` 回收 Go 堆内存。

2. **阶段二（切后台约 11.5s = 1.5s 休眠 + 10s 宽限，自动销毁 `FlutterEngine`）**：
   - 调用链路：[`lib/pages/home.dart`](../../lib/pages/home.dart) → [`lib/plugins/app.dart`](../../lib/plugins/app.dart)（`setBackgroundUiReleaseAllowed`）→ [`AppPlugin.kt`](../../android/app/src/main/kotlin/com/sqlpxc/clash341/plugins/AppPlugin.kt) → [`MainActivity.kt`](../../android/app/src/main/kotlin/com/sqlpxc/clash341/MainActivity.kt)。
   - **五重安全闸门（全部满足才会执行 `finish()`）**：
     1. **启动已完成**：Flutter 侧校验 `ref.read(initProvider) == true`（确保 `bootGuard.markRunning()` 已写入 `BootStage.running`，避免下次冷启误触发崩溃恢复弹窗）。
     2. **位于首页根路由**：校验 `ModalRoute.of(context)?.isCurrent != false`（用户若停留在设置子页、添加/编辑配置表单、弹窗或文件选择器中切去复制链接，**绝不休眠也不销毁**）。
     3. **配置先行落盘**：在授权释放前主动执行 `await preferences.saveConfig(ref.read(configProvider))`，防止防抖未落盘的节点/设置改动丢失。
     4. **Activity 仍处后台且状态稳定**：`isActivityStopped && backgroundUiReleaseAllowed && !isFinishing && !isDestroyed && !isChangingConfigurations`；任意回到前台的 `onStart()` / `onResume()` 会立刻清空标志并取消定时任务。
     5. **代理核心稳定运行中**：`ServiceState.runState.value == RunState.STARTED && ServiceState.isRunRequested && ServiceController.runtime != null`（代理未开启或处于 `STARTING`/`STOPPING` 过渡态时绝不销毁）。
   - **关键细节**：调用普通 `finish()`，**切勿改为 `finishAndRemoveTask()`**，以免国产 OEM ROM 误判为用户划卡强杀而连带杀掉后台 VPN 服务。

---

## 3. Android TUN 冷门私网 IP（防 WebRTC 代理特征检测）

### 问题根因
- WebRTC 的 `host` candidate 由浏览器在本地直接枚举系统网卡列表，**不发网络包、不经过 Clash 分流/覆写脚本**。
- 原版 Android [`VpnService.kt`](../../android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt) 硬编码了 `198.18.0.1/30`（DNS `198.18.0.2`）与 `fdfe:dcba:9876::1/126`（DNS6 `fdfe:dcba:9876::2`）。其中 `198.18.0.1` 是 Clash/Surge/mihomo 强特征网段，IP 检测站会据此标黄提示「WebRTC 暴露了代理/VPN 虚拟网卡」。
- **注意**：Clash YAML / 覆写脚本里的 `tun.inet4-address` 在 Android 端**不生效**，Android VPN 网卡地址由 `VpnService.kt` 控制，Go 侧 [`core/tun/tun.go`](../../core/tun/tun.go) 动态接收 Kotlin 传入的 `address` 与 `dns`。

### 现行方案（[`VpnService.kt`](../../android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt)）
- **IPv4 TUN**：`192.168.174.101/30`（子网 `192.168.174.100/30`，首个可用主机 `.101`）+ **DNS**：`192.168.174.102`（次个可用主机 `.102`）。
  - 合法 RFC 1918 C 类私网，外观与普通手机 Wi-Fi DHCP 地址无异，避开家用路由器高频段（`.0/.1/.2/.3/.8/.31/.43/.50/.68/.100/.123/.137`）、Docker/VPN/sing-box 特征段（`198.18/15`、`172.17/16`、`172.19/16`、`10.0.0/24`、`10.8.0/24`）以及 mihomo `198.18.0.1/16` fake-ip 池。
- **IPv6 TUN**：`fd7a:3c91:e4b2::101/126` + **DNS6**：`fd7a:3c91:e4b2::102`（普通 RFC 4193 ULA，去除 `fdfe:dcba:9876::1` 指纹）。
- **DNS 路由兼容补丁（极其关键，不可删除）**：
  - 当用户开启「绕过私有路由地址（`bypassPrivateRoute`）」时，`lib/models/clash_config.dart` 的 `privateRouteAddress` 会从 VPN 路由表中剔除 `192.168.0.0/16` 与 `fc00::/7`。
  - 因此 `VpnService.kt` 的 `addDnsServers()` 中显式增加了：
    ```kotlin
    addDnsServer(DNS)
    addRoute(DNS, 32)
    if (options.ipv6) {
        addDnsServer(DNS6)
        runCatching { addRoute(DNS6, 128) }
    }
    ```
  - 这样系统 DNS 查询（仅单个 `/32` 或 `/128` 主机路由）始终 100% 进入 TUN 被 `sing_tun` 劫持解析，而其余所有局域网私网 IP 照常直连绕过。
- **严禁事项**：**绝不可把 TUN 网卡改成公网 IP（如 `12.6.12.6` 等）**，否则检测站会直接把 WebRTC 地址判为「公网 IP 泄露且与代理出口不一致」，风控严重程度远高于私网地址。
- **彻底零泄露补充**：若某些检测站连普通 `192.168.x.x` 内网 IP 也会提示「本地 IP 泄露」，可在浏览器侧配合禁用/匿名化 WebRTC（如 Firefox `about:config` 关闭 `media.peerconnection.enabled` 或开启 `media.peerconnection.ice.no_host`，Brave 选择 `Disable Non-Proxied UDP`，Chrome/Edge/Kiwi 在 `chrome://flags` 启用 `Anonymize local IPs exposed by WebRTC`）。
