# NikkiClash 已发布版本与历史验证

以下为当时版本的记录。旧架构、命令及路径只适用于对应标签。当前入口见 [README](README.md)，试编和发布方法见 [03](03-build-versioning-and-release.md)。

## v0.9.8.1 预发布与预览版试编

以 `v0.9.7.2` 后的开发线 `f348b1a` 为起点，合入 FlClash `v0.9.8-pre.1+2`（`7fe521a`），固定 Concord `c6d556a` 与 Prism UI `e5ade91`。兼容性 #12 对应 `30c15a6`，双端 #60 对应 `c069392`，完整回归 #61 对应 `ccf6209`。详见 [试编证据](03-build-versioning-and-release.md)。

[v0.9.8.1 Pre-release](https://github.com/fairyqianl/341Clash/releases/tag/v0.9.8.1) 对应开发线提交 `c6f145b`。开发线从试编分支 `ffbf10f` 快进，再更新交接说明。应用代码与试编 #60 一致。[统一工作流 #62](https://github.com/fairyqianl/341Clash/actions/runs/53281134601) 四个任务及[兼容性 #13](https://github.com/fairyqianl/341Clash/actions/runs/53281134639) 通过。未标为 Latest。

已从公开地址重新读取文件。三份包的 SHA-256 均匹配统一清单和 GitHub 资产摘要，清单本身也与 GitHub 摘要一致。

| 资产 | SHA-256 |
| --- | --- |
| Android ARM64 APK | `062726747dae016ed23ef74bd1eabd4927081b9d7fe9d9836719dd48c71e229a` |
| Windows AMD64 安装版 | `47c705fe946bb6a608770479dbdb8fc9304ba181b5c01407989790e6b75d0a5f` |
| Windows AMD64 便携版 | `23f3dd97f5000738b70023d60cd619ac4946d0be7ae0340287ddcc53bc36ef91` |
| SHA256SUMS | `8b41b10a72fd5bd98f4602d93837d853be5f392af7141c810d72d63b35c3ac0c` |

## 正式版本与隔离试编记录

### 已验证范围

- 试编 #9 验证 Windows Helper 77 项与插件 10 项测试。不要直接提交为检查补丁而改过的子模块指针。
- 统一工作流 #29（运行 `50089144022`，提交 `a0037ab`）四项任务均成功。候选 `v0.9.6.1` 通过 551 项 Flutter 定向测试和 Android 的 `common`、`service`、`app`、`core` 四模块单测。新旧 APK 证书一致，版本码从 `2026112401` 增至 `2027908001`，其中新包的 ARM64 偏移为 2000。Windows 通过[覆盖安装、便携包与卸载检查](05-windows-desktop.md)。三份产物的文件名与 SHA-256 均通过应用更新器校验，发布步骤跳过。
- 仍需实机核对 Android 覆盖安装与配置保留、双端 VPN 或 TUN 路由、Windows Helper 实际启停和应用内更新下载及安装。便携版沿用手动更新。
- **正式发布。** `8c378ac` 已通过 `--ff-only` 合入 `codex/nikki-clash`，统一工作流 #31（run `50316788706`）四个任务全部成功并发布 `v0.9.6.1` Pre-release（非 Latest）。发布资产已独立复算：APK `3504321e1f25df67ea8fd10c6331bffe82f554461570ad9ae34a57681c27b30b`，便携版 `788cf4dad0884cab7a38c4c3c197fabb88316505318eeec669a8d7132776a9e0`，安装版 `5db5365b72b014bc73f45387b5719e2116068410e780f8ec51f212f85e6310a2`，三份哈希均与统一 `NikkiClash-0.9.6.1-SHA256SUMS` 及 GitHub 资产摘要一致。
- [试编 #32](https://github.com/fairyqianl/341Clash/actions/runs/51245398446) 对 `9885a59` 构建候选 `v0.9.6.2`。715 项定向测试通过。Android 签名与上一版一致，ARM64 版本码升至 `2027908002`。Windows 在托管运行器上验证从 `v0.9.6.1` 覆盖安装、便携包和静默卸载。双端三份产物的统一校验通过，发布步骤已跳过。
- [完整回归 #33](https://github.com/fairyqianl/341Clash/actions/runs/51245888150) 的 `9a83310` 仅增加试编分支不得发布或修复已有标签的测试。Flutter 通过 6,862 项，跳过 8 项，未打包。合入带有仅测试标记的提交时，核对最终推送的末条提交消息和整批路径，避免误选测试流程。
- [统一工作流 #36](https://github.com/fairyqianl/341Clash/actions/runs/51512379209) 的 `4b4d6e4` 四项任务全部成功，发布 [v0.9.6.2 Pre-release](https://github.com/fairyqianl/341Clash/releases/tag/v0.9.6.2)。715 项 Flutter 定向测试和 Android 四模块单测通过。APK 签名与 `v0.9.6.1` 相同，ARM64 版本码为 `2027908002`。发布后独立复算 APK `628634290a304a443518edac0b3eb3a0a088ffbe9000c96fe5873dea235d07b4`、便携版 `0a520b0a643e134de42aa066913458eea48e1720cfa536e5b3dc2c77c34257cd`、安装版 `56e3f9e81b9eae30e363250f736631ce5d8bf13c27a143036e2fc0e0896f47ab`，均与 `NikkiClash-0.9.6.2-SHA256SUMS` 及 GitHub 资产摘要一致。覆盖安装证据来自 #32，后台持续联网和资源占用仍需真机复测。

### v0.9.7 同步与发布

- 从 `57dc409` 建立隔离分支，合入 [FlClash v0.9.7](https://github.com/concord-net/FlClash/releases/tag/v0.9.7) 的 `d488ab6`，合并提交为 `de5a3f7`。构建使用 Concord `75f4014`、Prism UI `c661c80` 和 Flutter `3.50.3`。本地 40 项 Node 测试通过。
- [完整回归 #43](https://github.com/fairyqianl/341Clash/actions/runs/51602100808) 的 `2372abd` 构建 Concord 并验证配置。首轮 7,196 项通过、8 项跳过。两个用量记录开关测试在共享进程失败，按上游规则单独运行 `v0.9.7.1:test/plugins/service_test.dart` 后 27 项全部通过。不要把复测数累加到首轮。
- [隔离试编 #44](https://github.com/fairyqianl/341Clash/actions/runs/51602257636) 在 `79b91c0` 增加四个定向测试文件，应用源码与 #43 相同。799 项通过，25 项需要外部核心的配置合成测试由完整回归执行。APK 证书与 `v0.9.6.2` 一致。Windows 托管运行器验证从 `v0.9.6.2` 覆盖安装、便携包和静默卸载。试编发布步骤跳过。
- [兼容性 #8](https://github.com/fairyqianl/341Clash/actions/runs/51607537075) 和[正式构建 #45](https://github.com/fairyqianl/341Clash/actions/runs/51607536974) 均通过。正式构建定向回归 799 项通过、25 项跳过。Android 五模块测试通过，最终 ARM64 版本码 `2027909001`。发布 [v0.9.7.1 Pre-release](https://github.com/fairyqianl/341Clash/releases/tag/v0.9.7.1) 后，独立复算 APK `cddd8c7fa61b1e6f9af54cf072052da6c47c6b4872fb91bb62029da49e3e153f`、便携版 `00645e0dee102969831750337c0896676d1fc02a4c926f7087b3519cab1858a1`、安装版 `bca42e67472c40472b73cf3579c788f5edc372191f8cba76daa75d2d2ee70f50`，均匹配统一清单和 GitHub 资产摘要。真机联网、交互、资源占用仍待验证。

### v0.9.7.2 浏览器下载与仪表盘外观

- [试编 #47](https://github.com/fairyqianl/341Clash/actions/runs/51982188234) 在 `0ae30ec` 通过四项检查。定向 Flutter 测试通过 936 项，跳过 25 项。双端打包、Windows 从 v0.9.7.1 覆盖安装、签名与清单检查均通过。试编不发布。
- [首次试编 #46](https://github.com/fairyqianl/341Clash/actions/runs/51981300067) 的开发者下载测试在模拟请求返回前检查状态。改为等待界面稳定后再检查，保留下载中和校验失败的断言。
- 新逻辑由发起检查的客户端决定。v0.9.7.1 升级到新版仍使用旧流程。真机回归需用新版检查更高版本，核对系统默认浏览器接管、安装包类型和取消行为，同时观察出口国旗、连接花章与断开告警。
- [正式构建 #48](https://github.com/fairyqianl/341Clash/actions/runs/51985422666) 在 `5da9907` 发布 [v0.9.7.2 Pre-release](https://github.com/fairyqianl/341Clash/releases/tag/v0.9.7.2)，与 #47 仅有本页交接记录差异。四项任务通过，定向回归 936 项通过、25 项跳过。Android 最终版本码 `2027909002`。以下为从公开链接独立复算的 SHA-256，均与统一清单和 GitHub 摘要一致。

| 产物 | SHA-256 |
| --- | --- |
| Android ARM64 APK | `8870f2082552eb8170d87e4e96d726c1e741212bdc9335033583f79ea0ceb605` |
| Windows AMD64 便携版 | `6270e3e8c77b8186456bc6effdcee2993f477a536612b2cd8b1a62ae48177f04` |
| Windows AMD64 安装版 | `2d8237ff93a78f732a60e7a58d3a0687bcb21152397208c1370519dfab00d688` |

## 历史里程碑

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

## 历史预演、构建与回归

### v0.9.6 隔离试编

- 统一工作流 #28 按文本提取签名指纹时校验失败，日志不足以确定原因。#29 在打包前用 `keytool` 核对签名证书，打包后用 [apksigner](https://developer.android.com/tools/apksigner) 验证新旧 APK 并各导出唯一证书，对 DER 字节计算 SHA-256。三处均与固定指纹一致。不要依赖输出标签或跳过签名检查。
- `codex/nikki-concord-096` 的 #6 和 #9 都曾单独重跑 `v0.9.6.1:test/providers/setup_action_test.dart`。#9 单跑 290 项通过，#10 首轮未复现。该文件在当前分组中独占入口，首次失败原因未确定。复发时查看摘要中的 `Before retry` 和 `First failure`。
- 上游第 6、7 步迁移与暖暖版重号。保留暖暖版玫瑰粉和更新通道迁移，不重跑上游重号迁移。第 7 步完成后保留手动选择的更新通道。
- **schema 26→27 与订阅信任**：上游 v0.9.6 将 schema 升到 27，只给 `profiles` 增加 `trust_inbounds`（默认 0，属于上游既有改动，不是暖暖迁移）。升级后旧 URL 订阅默认不信任，应用时移除 `listeners`、`tunnels`、`ss-config`、`vmess-config` 并关闭 `tuic-server`；`iptables`、`ntp.write-to-system` 和自定义 TLS 证书无论是否信任都会关闭或移除。需要保留入站时在订阅编辑页开启「信任此订阅」，该开关可逆；手动 `custom` 与本地 `file` 配置不经过该裁剪。恢复 26 备份会迁移并按 `false` 处理；27 备份仍被 0.9.5 当作未来 schema 拒绝。不要修改迁移 6/7、上游安全策略或备份恢复语义。回归见 `test/database/migration_v1_to_v2_test.dart`（v27 默认值与开关）、`test/views/subscription_trust_test.dart`（开关入口与提示）和 `v0.9.6.1:test/common/recipe_test.dart`（配置合成输入）和 Concord 的配置合成测试。
- 资源目录按文件保留暖暖素材。整目录覆盖会丢掉上游新增的 `backup_rules.xml` 与 `data_extraction_rules.xml`。Android release 编译让 Flutter 刷新插件注册，避免残留 `integration_test` 引用。
- 两端试编都检查成品内的网卡地址。Android 另查 DNS、5 个 JNI 和 8 个 C 接口，Windows 核对 DLL → Core → Helper 摘要。Windows 云端覆盖安装和卸载已验证，Android 真机安装、应用内下载更新和双端路由仍待验收。
- **Windows TUN 补丁统一入口。** `tool/nikki/windows-tun.mjs` 复用 `pin.json` 与 `windows-tun.patch`，区分未应用、完整应用、部分应用、版本不匹配和本地修改；CI 与 `tool/package.dart` 实际打包都调用它，路径经 stdin 传补丁并按目标文件换行符应用，命令级禁用 `core.autocrlf`，避免 Windows/Linux 换行差异。直接 `flutter build windows` 仍不经过该入口，须保留成品地址检查。

11. **旧版 `v0.9.5`（`43f8b0f`）过渡**：该版本仍为上游三段正则，需手动覆装一次 `v0.9.5.1+`；自 `v0.9.5.1`（Android）与 `v0.9.5.2`（Android + Windows 安装版）起全面支持应用内自动检测与校验更新。

- 预演 `v0.9.7-pre.1+1`（`a0b528c`）时，Android 映射和临时保留 11 张已审核图片让 38 条冲突剩 23 条，另有 4 条身份复核项。预览版新增迁移 8、9，需保留用户颜色。升级前按[预演说明](03-build-versioning-and-release.md)重算，不能将预览版结果当成稳定版。

- **同名标签指向不同提交。** 上游 FlClash 的 `v0.9.5` 是 `deba70d`，本仓库远端的 `v0.9.5` 是 `43f8b0f`。用完整 SHA 或独立命名空间保存上游引用，避免强制覆盖同名标签。
- **第三阶段正式版预演。** `3087c90` 对照 [v0.9.6](https://github.com/concord-net/FlClash/tree/dc3f620159197a3bfeb99f6d70185266d314de42)，共同祖先 `deba70d`。上游改动 1,187 个路径，直接冲突 116 个，模拟映射后 71 个，Android 从 60 个降至 15 个。另有 15 个标识复核候选文件未出现在映射冲突列表。上游 `v0.9.6.1:lib/database/migration.dart` 仍使用第 6、7 步，`lib/pages/home.dart` 在正式版再次冲突。合入时保留暖暖版已发布的迁移步骤和 `NikkiHomeShell`。
- **独立验证范围。** [Concord 固定提交](https://github.com/concord-net/concord/tree/1a5fa60285bc2a864a5cd539c55a81f13b31eba0) 在第三阶段仅用于临时验证，第四阶段已用于隔离试编。上游正式版 ARM64 APK、Windows 便携 ZIP 的 SHA-256 均与发布清单和 GitHub 摘要一致。APK 含 5 个 JNI 方法名和 8 个 Concord C 接口名。Windows 包内 DLL、Core、Helper 的摘要依赖见 [05 §4](05-windows-desktop.md)。没有安装或启动上游软件。
- **Windows 本地测试的换行差异。** `.github/scripts/issue-gate.js` 按 LF 拆分 Issue 表单，CRLF 工作树下原有 7 项测试失败。同一提交用 `git -c core.autocrlf=false archive` 导出表单和脚本到临时目录后全部通过。无需改全局 Git 配置。
- **配置迁移存在重号。** 固定目标 `8605122` 把上游版本从 5 提到 7。其第 6 步 （旧名 _followDefaultColor） 处理未改过的配色和色板，第 7 步 （旧名 _adoptBloomStatusCard） 写入 `StatusCardStyle.bloom`。暖暖版已发布的 6 和 7 分别迁移主色与更新通道。合入时保留暖暖版编号和用户选择，先判断是否需要上游行为。需要的部分使用后续空号，不能复用 6/7 或只抬高版本。试编线用 `test/database/migration_test.dart` 回归已有 5、6、7、新装和重试。
- **上游预发布已换核心。** 以 `deba70d` 为共同祖先，在临时裸仓库用 `git merge-tree` 对照 [FlClash v0.9.6-pre.3+1](https://github.com/concord-net/FlClash/tree/86051228eff663700ad0bb88a5e30da493ab3e29)。`f38a0cf` 直接合并有 97 个冲突路径。仅在实验副本中对上游基线和目标同时映射 Android 包名与目录后剩 56 个，Android 从 55 个降至 14 个。这只衡量文本和路径冲突。正式同步需按实际目标重新预演。
- **第二阶段预演对照。** 同一目标 `8605122` 下，`a1e3021` → `88e98e5` 的直接冲突为 97 → 100，模拟映射后为 56 → 60，其中 Android 为 14 → 15。两种预演均消除了 `lib/pages/home.dart` 冲突，新增 旧的迁移测试（现为 `test/database/migration_test.dart`） 和 `test/tool/{flutter_pin,publish,release_contract}_test.dart` 四处测试冲突。保留原版独立检查和暖暖版双端用例。模拟映射还新增 `VpnService.kt` 冲突，整合新服务时检查 `NikkiDefaults`、地址、DNS 主机路由和虚拟网卡实际生效值。
- `44cd3ac` 针对同一目标再次预演。上游变动 1,049 个路径，直接冲突 102 个，模拟映射后 62 个，其中 Android 55 → 15。相对 `88e98e5` 新增两个测试冲突，分别在 `test/common/mitm_export_test.dart` 和 `test/views/dashboard/current_outbound_test.dart`。已确认 `migrations.overlap` 输出 `[6, 7]`。这些数字仅用于估算复核工作量，尚未合并上游。
- **自动合并仍需核对接口。** 该预发布改用 Rust Concord 和 JNI，`pubspec.yaml` 仍为 `0.9.5+2026110401`。检查 Flutter 3.50.2、`concord/assets/ca-certificates.crt`、JNI 类名、`ServiceController.runtime` 的替代状态、`api.releaseMemory()` 和新增的 `coreFileName`。首页即使自动合并，也要检查 `HomePage` 仍挂载 `NikkiHomeShell`，保留导航、背景与 Android 后台释放许可。

- **全量回归单独判断。** Run #17 的额外步骤允许失败，耗时 20 分 13 秒，无法仅凭步骤成功确定测试通过。页面中 `step-icon-timed_out` 是通用模板。自 `94d6a46` 起使用 [03 §3 的独立复测](03-build-versioning-and-release.md)，失败不再被忽略。Run #17 双端编译成功，发布步骤退出且未创建公开标签。公开日志不足以确定原因。后续按标签检查、产物校验、发布说明和上传阶段分别报告错误。
- **全量验证记录**。Run #23 单独复跑仍有 13 个文件的 29 项失败。修复后 Run #25（`4c066e9`）全量覆盖 417 个文件，初测 5,487 项通过、9 项跳过、1 项失败。仅 `test/plugins/code_forge/caret_scroll_test.dart` 单独复跑，4 项全部通过，全量任务通过。若再次出现同一问题，检查共享测试环境和异步时序。未确认原因。`44cd3ac` 只增加签名前检查，与 Run #25 的应用和测试代码相同。

## 旧版 Windows 组件

### FlClash v0.9.6 隔离试编

试编 #9 在 Release 目录验证了主程序、核心、Helper 和 `concord_tsnet.dll`，并核对两层 SHA-256 和核心内双栈网卡地址。统一工作流 #29 在临时 Windows 环境先安装 `v0.9.5.5`，再静默升级至 `0.9.6.1`，将安装目录和便携包内的 360 个文件逐一与构建目录比对，验证版本及静默卸载。未在用户机器安装服务、创建网卡或接管系统代理。

- Windows Helper 协议由 8 升到 10，Dart 客户端和服务要同版。上游将管道校验从 `hub.rs` 移至 `services/helper/src/service/protocol.rs`，服务名和注册表键来自 `services/helper/names.txt`。后续同步仍须核对 `artifact_set.dart`、`coreFileName`、CMake 和 Inno 的服务、进程及卸载目录。保留暖暖版独立标识，不能让安装器清理原版数据。
- 已在上游正式便携包内核对 `concord_tsnet.dll` 的 SHA-256 嵌入 Core，Core 的 SHA-256 嵌入 Helper。按 DLL → Core → Helper 的顺序固定最终字节，签名后重核摘要，检查 `v0.9.6.1:tool/src/package/tsnet_pin.dart` 和构建参数 旧版 CORE_LIBRARY。
- Concord 的 `crates/engine/src/apply.rs` 用 `inet4_of(profile.dns.fake_ip_range)` 推导 IPv4，单改默认值无法覆盖自定义地址池。[临时测试](upstream/nikki_probe.rs) 在 `options_of` 之后模拟覆盖 Windows 地址，调用 `plan_desktop(Os::Windows, ...)` 核验网关。启用自动路由时，`crates/tun/src/device/windows.rs` 取 `next_host()` 配置 DNS。[试编补丁](../../tool/nikki/windows-tun.patch) 在 `crates/engine/src/engine/tun.rs` 的 `reconcile_tun` 中仅对 Windows 生效，保留自定义 IPv6。v0.9.7 的选项构造多传入 `ResourceProfile`，更新补丁时一并核对临时测试。补丁由 [windows-tun.mjs](../../tool/nikki/windows-tun.mjs) 统一管理：先核对 `pin.json` 的 Concord 提交，再区分未应用、完整应用、部分应用和本地修改，幂等应用工作树补丁且不改子模块提交指针。CI 的 meta 任务和 `tool/package.dart` 的 Windows 构建都调用它；`package.dart --dry-run` 不执行该步骤。直接 `flutter build windows` 前先在仓库根目录执行 `node tool/nikki/windows-tun.mjs`，确保 Node.js 和 Git 在 PATH 中。Windows CMake 在 `flutter_assemble` 前运行同一脚本的 `--check` 只读模式，缺补丁或版本不符就终止，不自动改工作树。`--dry-run` 仅报告预期操作，不能用来拦截漏补丁。更换核心版本时先重跑脚本，再检查成品地址与真实路由。

## 早期修复索引

   - `GlyphIcon` 需显式导入 `package:fl_clash/ui/icons/icons.dart`（`b4d525c`）。
   - `Canvas.clipPath` 无 名为 clipOp 的 参数，镂空裁剪须用 `PathFillType.evenOdd`（`b4d525c`）。
   - `IconButtonData.isSelected` 是 `bool?`，须写 `data.isSelected ?? false`（`b04aaec`）。

   - 修改 `releaseFilePrefix` 或打包逻辑时同步检查 `test/common/app_update_test.dart` 与 `test/tool/package_test.dart`（已在 `7c18f03` 对齐）。
