# 01 · 双端视觉规范、角色红线与素材清单

## 1. 设计语言：奇迹花庭 · 琉璃白金（Miraland Glass Conservatory v2）

Android 与 Windows 共用同一套**绘本卡通珠宝琉璃风**，不退回普通扁平 Material/iOS 卡片：

- **浅色模式（Light）**：半透明珠光粉白琉璃渐变底 + 135° 金属香槟金双层描边 + 顶部高光 + 暖梅棕色正文（`#342433`）与次级文字（`#725B70`）。
- **深色模式（Dark）**：暮光烟梅色半透明琉璃渐变底 + 玫瑰金/香槟金细描边 + 珠光象牙白文字（`#FAF4FF`）。
- **纯黑暗色（Pure Black Dark）**：深邃底色（`#0A0712`）配收敛柔金描边。
- **设计 Token 唯一源**：[`lib/ui/nikki/nikki_palette.dart`](../../lib/ui/nikki/nikki_palette.dart)（通过 `NikkiPalette.of(context)` 获取，所有新增组件优先复用这里的色板与渐变）。
- **默认主题色迁移**沿用樱花玫瑰粉 `0xFFE16A98`。色值由 [`lib/common/nikki_identity.dart`](../../lib/common/nikki_identity.dart) 提供，`defaultPrimaryColor` 保留原调用入口。[`lib/nikki/upgrades.dart`](../../lib/nikki/upgrades.dart) 的第 6 步只迁移已知旧版默认蓝，保留其他自选主色。

---

## 2. 角色唯一红线（后续出图/修图必读）

- **唯一允许角色**：花仙暖暖（Chibi 比例、樱花粉大波浪长发、白百合 + 浅绿薄荷叶 + 淡紫丁香花环头饰、开心果绿与奶油色蓬蓬花仙裙、柔和暖梅棕色描边、珍珠/四芒星点缀）。
- **严格禁止**：严禁出现大喵（Momo）、其他 NPC 或双人画面。
- **四态形象区分（避免重复感）**：
  1. `assets/images/nikki/hero/nikki_hero_running.png`：仪表盘「运行中」—— 微笑抬手、花瓣星光环绕。
  2. `assets/images/nikki/hero/nikki_hero_idle.png`：仪表盘「未运行」—— 恬静闭眼捧花待机。
  3. `assets/images/nikki/hero/nikki_hero_error.png`：仪表盘「挂起/异常」—— 轻托下巴/困惑提示态。
  4. `assets/images/nikki/hero/nikki_scene_profiles.png`：配置页底部伴随插画 —— 「星光配置手账」（坐姿捧读珠光星纹手账，与桌面图标和仪表盘三态彻底区分）。
- **应用与托盘图标**：
  - 公共源图：`assets/images/icon.png`（512×512 淡紫粉底 + 金色圆环 + 挥手花仙暖暖）。
  - Android：非 TV 各 DPI `ic_launcher.png` / `ic_launcher_round.png`（TV 图标保留不动）。
  - Windows：`assets/images/icon.ico`、`windows/runner/resources/app_icon.ico`，以及 4 态系统托盘图标 `assets/images/tray/windows/` 下的 `status_1.ico` 至 `status_4.ico`。

---

## 3. 核心 UI 组件与应用集成

- [窗口品牌](../../lib/nikki/window_brand.dart) 处理桌面标题栏。代理组按钮集中在 [ProxyGroupActions](../../lib/views/proxies/group_actions.dart)。配置页保留上游 `ArrivalCacheExtentBuilder`，先显示可见卡片，页面稳定后再打开预取。

在 v0.9.6 试编线，`StatusCard` 的两种布局共用 [花仙暖暖按钮](../../lib/views/dashboard/widgets/current_outbound_toggle.dart)。[出口地址](../../lib/views/dashboard/widgets/current_outbound_exit.dart) 保留花形印章、国旗、刷新和检测进度。今日流量复用统计素材。手机横竖屏切换后，底栏与内容页通过 `usesRootNavigator` 同步判断嵌套导航状态。

v0.9.7.1 后的试编在出口国旗上叠加薄金边和琉璃高光，国旗原图、切换时的球面动画和刷新区域沿用上游实现。服务详情的小国旗保留原有表情和地址语义。桌面右上角核心运行时使用 32 像素的玫瑰色花章和 16 像素的小勾，按钮仍为 44 像素。断开、连接中和其他告警的颜色与交互保持原样。

[`lib/ui/nikki/nikki.dart`](../../lib/ui/nikki/nikki.dart) 只导出色板、素材路径、边框和纯展示控件。依赖平台、业务枚举、导航模型或状态的组件由调用方从 `lib/nikki/` 显式引入。卡片、胶囊和图表统一采用 `AppShape`、`AppRadius` 与超椭圆绘制和裁剪，色板、描边宽度和素材沿用原设计。

| 文件 | 职责说明 |
| --- | --- |
| `lib/ui/nikki/nikki_palette.dart` | Light / Dark / PureBlack 三套色板、玻璃渐变、金边渐变、阴影与顶栏 `scrimBase` |
| `lib/ui/nikki/nikki_ornate_frame.dart` | 核心卡通琉璃容器体系：`NikkiGlassSurface`、`NikkiOrnateFramePainter`、`NikkiJewelButton`、`NikkiJewelButtonGroup`、`NikkiWavyRibbon`、`NikkiFloralSeal`、`NikkiAppBarGlyph` |
| `lib/nikki/nikki_hero_medallion.dart` | 仪表盘顶部花仙暖暖三态徽章（手绘巴洛克金藤花环、连接时短暂转动、底部启停珠宝扣） |
| `lib/nikki/nikki_backdrop_canvas.dart` | 全屏背景画布（根据横竖屏与明暗模式切换 4 张高清背景图；桌面端横屏 `cacheWidth = 1672` 配 `FilterQuality.high`，移动端横屏 `960` / 竖屏 `720`） |
| `lib/nikki/nikki_navigation_dock.dart` | 移动端悬浮底部导航 Dock（**移动端唯一允许使用 `BackdropFilter` 模糊的组件**）与底栏模式 |
| `lib/nikki/nikki_sidebar.dart` | **桌面端侧边导航栏** `NikkiNavigationSidebar`（收起 `72dp` / 展开 `204dp`，含珠光香槟高亮胶囊、SVG 导航图标与折叠按钮） |
| `lib/nikki/nikki_group_badge.dart` | 代理策略组自动语义匹配徽章（按组名匹配 SVG 与花瓣粉/薄荷/紫丁香/香槟底色） |
| `lib/ui/nikki/nikki_widgets.dart` | `NikkiMicroIcon`（微缩 SVG）、`NikkiStickerBadge`（贴纸徽章）、`NikkiProfilesVignette`（配置页底部暖暖手账插画与铭牌） |
| `lib/ui/nikki/nikki_assets.dart` | `assets/images/nikki/` 的路径常量 |
| `lib/nikki/icons.dart` | `NikkiIcons` 按 `PageLabel` 和 `DashboardWidget` 映射图标与徽章 |
| `lib/nikki/nikki_memory_guard.dart` | 图片缓存上限配置（**移动端 24 MB / 80 张，桌面端 64 MB / 160 张**）与后台清理非核心图片/图标缓存 |

---

花环通过 `CustomPainter` 监听 `_orbit`，动画仅触发绘制。保持原有转幅、停转、悬停、焦点与明暗配色。[花环测试](../../test/nikki/wreath_test.dart) 检查动画期间画笔复用和停止条件。真实帧耗时按[性能复测](../../tool/nikki/performance.md)另测。

## 4. 已改造的业务页面与窗口壳层清单

### 跨端公共层
- **全局脚手架与顶栏**：
  - [`lib/ui/scaffold/scaffold.dart`](../../lib/ui/scaffold/scaffold.dart)：向 `ScaffoldBar` 传 `palette.scrimBase`（`0x00FFF6FA` / `0x001B122E` / `0x000A0712`），`PrismScaffold` 背景保持 `Colors.transparent`（根治顶栏滚动发黑）。
  - [`lib/ui/scaffold/scaffold_actions.dart`](../../lib/ui/scaffold/scaffold_actions.dart)：顶栏图标按钮统一为 `NikkiJewelButton`（`data.isSelected ?? false` 判空）。
- **主壳与背景分层**：
  - [`lib/pages/home.dart`](../../lib/pages/home.dart)：首帧占位色按 `NikkiPalette` 渲染防止闪白/闪黑；移动端由 [`lib/nikki/home_shell.dart`](../../lib/nikki/home_shell.dart) 中的 `NikkiHomeShell` 渲染 `NikkiBackdropCanvas`，桌面端关闭窗口模糊时由 `AppSidebarContainer` 铺满全窗（避免侧边栏与内容区背景错位）。
- **仪表盘（`lib/views/dashboard/`）**：
  - `dashboard.dart`、`edit.dart`、`style.dart` 及 `widgets/` 下全部卡片统一接入 `NikkiGlassSurface`；`traffic.dart` 无流量时渲染柔和 `_IdleSpeedWavePainter` 装饰曲线。
- **代理页（`lib/views/proxies/`）**：
  - `proxies.dart`、`list.dart`、`card.dart`、`group_tabs.dart` 全部琉璃金边化；展开策略组后的快速定位与全节点测速按钮改用 `NikkiJewelButtonGroup`。
- **配置页（`lib/views/profiles/profiles.dart`）**：
  - 顶部添加按钮改用 `NikkiJewelButton`；配置项 `<= 4` 时底部展示 `NikkiProfilesVignette`（星光配置手账）。
- **工具页与关于页**：
  - [`lib/views/tools.dart`](../../lib/views/tools.dart)：保持透明透出花庭画布。
  - [`lib/views/about.dart`](../../lib/views/about.dart)：`_AboutHero` Logo 改为 `104×104` 圆形香槟金外框 + 柔光晕 + `ClipOval` 全铺显示 `assets/images/icon.png`（保留连点 5 次开开发者模式）；移除了上游 Telegram 群与原图标贡献者。

### Windows / 桌面端专属视觉层
- **尺寸切换**。`AppSidebarContainer` 和 `NikkiHomeShell` 在桌面、移动和窗口模糊模式下保持同一层级，切换背景时保留内容和导航状态。侧栏退场时宽度不超过 72 dp，图标须能放进扣除边框的空间。配置行高度包含加载指示器、标题间距和用量条。仪表盘状态徽章跟随 `DashboardDensityScope.scaleOf`，连接表内边距不能为负。出站模式选择器在窄屏大字号下换行，代理分组固定标题的背景单独切换，展开和收起后保留操作按钮焦点。
- **回归入口**。[首页](../../test/pages/home_test.dart) 覆盖窗口恢复和连续缩放。[导航](../../test/widgets/navigation_dock_test.dart) 在真实首页检查暖暖底栏点击，原版镜片手势在独立的 `NavigationDock` 组件上验证。[仪表盘](../../test/views/dashboard/layout_test.dart) 用 `NikkiAssets.iconStatus` 核对列对齐，并检查字体放大后有无裁切。试编线在连接时短暂转动花环，随后停止逐帧刷新。键盘动画的边距计算放在 `_SidePaddingRemoved` 内，避免连带重建侧栏。
- **桌面侧边栏与窗体背景**：[`lib/manager/app_manager.dart`](../../lib/manager/app_manager.dart) 接入 `NikkiNavigationSidebar`，并在无系统模糊时在最底层铺设贯穿侧边栏与内容区的 `NikkiBackdropCanvas`。
- **窗口标题栏与品牌徽标**：[`lib/manager/window_manager.dart`](../../lib/manager/window_manager.dart) 新增 `NikkiWindowBrand`（19×19 金边圆形暖暖头像 + `NikkiClash` 标题）及与琉璃风格协调的窗口栏装饰。
- **桌面窗口模糊着色**：[`lib/providers/state/theme.dart`](../../lib/providers/state/theme.dart) 的 `windowBlurRequest` 改为 Nikki 浅粉/暮紫/纯黑染色。
- **桌面连接/请求页**：[`lib/views/connection/requests.dart`](../../lib/views/connection/requests.dart) 非移动端且非 Sheet 时背景透明透出花庭画布；[`lib/views/connection/requests_detail_pane.dart`](../../lib/views/connection/requests_detail_pane.dart) 详情面板改用 `NikkiGlassSurface`（`blurSigma: 0.0`, `ornateCorners: true`）。

---

## 5. 素材目录与制作约束

- `assets/images/nikki/backdrops/`：4 张（竖屏 9:20 明/暗 + 横屏明/暗），无边框、无杂字、留出卡片可读区。
- `pubspec.yaml` 只登记 `backdrops/`、`hero/`、`badges/`、`icons/` 四个子目录。根目录两张 `nikki_backdrop_*.png` 与横屏背景逐字节相同，保留源图，不再打包。 `v0.9.5.3` 的 APK 和便携 ZIP 均含全部 55 项引用，较 `v0.9.5.2` 分别减少 3,781,931 和 3,491,366 字节。
- `assets/images/nikki/hero/`：4 张 640×640 透明背景 PNG（3 态仪表盘 + 1 张配置页手账）；新生成人物素材抠图后需去白边/溢色再缩放至 640×640。
- `assets/images/nikki/badges/`：11 张小贴纸 PNG。
- `assets/images/nikki/icons/`：**36 枚**矢量 SVG（导航 5 含 `nav_requests.svg` + 策略组 19 + 仪表盘小组件 11 + 编辑按钮 1）。
- `assets/images/tray/windows/`：4 枚多尺寸 Windows 托盘 `.ico`（`status_1..4.ico`）。
- `assets/images/nikki/design/`：早期草图留档，**未被 `pubspec.yaml` 打包**。
- **性能铁律**：`Image.asset(...)` 展示位图时必须设置合理 `cacheWidth`；滚动卡片与列表严禁叠加 `BackdropFilter`。
