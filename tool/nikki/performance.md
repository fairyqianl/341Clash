# NikkiClash 双端性能复测

使用 [measure.ps1](measure.ps1) 采样已运行的应用。在独立测试设备上手动操作界面，脚本不启动或停止应用，也不修改代理。Windows 需要 PowerShell 7 和读取三个进程的权限。Android 需已授权的单一 adb 目标。无设备、无进程或权限不足时按失败处理，不把空值当作零。

## 记录一轮

使用自己的空白输出目录，每次换文件名。在 PowerShell 从仓库根运行，例如下面是两个样例负载。按实际情况替换数字，只提供确定的字段。版本、提交和 Core 来源不明就留空。

```powershell
$out = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $out | Out-Null
pwsh -NoProfile -File tool/nikki/measure.ps1 -Platform Windows -Scenario dashboard -Seconds 120 -Interval 2 -Mode profile -Groups 40 -Nodes 12000 -RefreshHz 60 > (Join-Path $out 'dashboard.json')
pwsh -NoProfile -File tool/nikki/measure.ps1 -Platform Android -Scenario background -Mode profile > (Join-Path $out 'background.json')
```

核对退出码为 0。可另传 `-Version` 四段版号、`-Commit` 和 `-Core` 的 7～40 位提交号、`-Rules` 和 `-Connections`。同一设备记录系统、刷新率、分辨率、电源/温度、构建模式、已知版本和负载。不要记录机器标识、真实节点、地址和使用历史。先跑 `pwsh -NoProfile -File tool/nikki/measure.test.ps1` 检查解析与差分。

## 可比较的操作

在相同环境交替采集基线和候选，先预热一轮，再各至少 3 轮。冷启动独立测，前提是确认进程原先已退出。保持窗口尺寸、明暗、动画设置和脚本间隔一致，切换动作按实际时间另记。

| 场景 | 操作与对照 |
| --- | --- |
| cold / resume | 从启动动作到首个有效界面和第一次响应各计一次。用录屏或受控设备上的 Flutter 帧时间线标记这两个时刻。热返回单列；进程出现时间不能代表可交互。 |
| dashboard / groups / speed | 仪表盘静置 120 秒。用合成数据先 40 组再 150 组，每组 300 节点，按同顺序展开、搜索、滚动。测速用相同模拟响应和并发，记录刷新、超时与误选。避免向真实节点发压测。 |
| Android background | 前台稳定后开始采样并切后台，固定约 0、2、15、60 秒，忽略 Seconds 和 Interval。手动记录切换偏差。60 秒采样结束再返回，另开 resume 一轮。记录 VPN、连续数据流和重连，区分 Activity 与服务。 |
| Windows minimized / tray | 前台、最小化、隐藏托盘、恢复各测 120 秒。检查托盘指令与流量统计，记录窗口是否真的不可见。 |
| pages / theme / soak | 同一路径来回切页、调整窗口和切换主题各 20 次。单独静置至少 30 分钟，每 10 秒一次。按 5 分钟窗口比较预热后和恢复后私有字节、句柄和 CPU，出现增长则重复同样周期确认。 |

## 读数

- 只在同角色、同一连续进程内比较。按实际 `second` 对齐；`offsets` 是计划时刻。查询慢于间隔时拉长间隔重测。跳过 `absent`、`unavailable` 和 `ambiguous`，在 `first`、`restarted` 处分段。丢样、进程重启和状态不明的区间单列。
- Windows 按 UI、Core 和 Helper 分列。私有字节与工作集除以 1048576 得 MiB，工作集可能共享。区间 CPU 为内核及用户 CPU 秒差除以实际经过秒数，100% 代表一个逻辑处理器，按整机口径再除以逻辑处理器数。整段用 CPU 秒差之和除以连续时长。
- Android 当前清单没有独立服务进程，Shared 的 PSS 以 KiB 记，Native Heap、Graphics 和 Java Heap 只在系统提供时记录，不再和总数相加。这里不分摊 Dart 与原生 Core，也未测 Android CPU。
- 各轮报告稳定期中位数、P95、峰值及跨轮范围。帧率与首帧需 Flutter profile 时间线，耗电需设备能耗记录，连接连续性需授权测试环境。比较重建次数与可见掉帧时分开报告。只有收益超过轮间波动且连接、数据、画质、功耗和恢复无回退才接受纯性能改动。
