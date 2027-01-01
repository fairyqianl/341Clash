# 02 · Android 内存治理、后台自动释放与 TUN 防检测架构

> VPN 服务与引擎销毁仅适用于 **Android**。双端共用图标预取与 Core 订阅逻辑。桌面端（Windows）在 `lib/nikki/home_shell.dart` 中已通过 `if (!system.isAndroid) return;` 显式跳过后台休眠与 `FlutterEngine` 销毁逻辑。

## v0.9.8 预览试编的入口变更

本节只适用于 `codex/nikki-concord-098`。旧架构说明见 [v0.9.7.2 手册](https://github.com/fairyqianl/341Clash/blob/v0.9.7.2/.agents/nikki-handoff/02-android-memory-and-network.md)。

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

## 2. 后台释放的安全条件

在 [首页](../../lib/nikki/home_shell.dart) 核对前台状态、首页根路由、初始化和更新状态。Host 必须正在运行且就绪，无挂起、过期、应用中或待处理的启停请求，VPN 选项存在。[释放许可](../../lib/common/background_ui_release.dart) 要等待设置保存成功和启动记录确认。运行状态、VPN 选项或更新变化会撤销许可。界面释放不应影响独立 VPN 服务。

[MainActivity](../../android/app/src/main/kotlin/com/sqlpxc/clash341/MainActivity.kt) 仅在界面停止后安排 10 秒宽限。回到前台应取消释放。验证时覆盖切后台后立即返回、停留超过宽限、切网、快速启停以及有弹窗和未保存配置的情形。观察同一长连接和设置恢复，单凭内存曲线不能确认连接保持。

## 3. TUN 与 DNS

双栈参数由 [VPN 配方](../../services/host/src/recipe/vpn.rs) 下发，[服务](../../android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt) 落地。保留自定义参数、绕过私网及 IPv6 开关语义。不要把公网地址当作虚拟接口地址。检查网卡、DNS、路由时区分本地地址和代理出口，对比 [Host 测试](../../services/host/src/tests/vpn.rs) 与 [隧道样例](../../test/fixtures/tunnel_network.json)。
