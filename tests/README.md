# 集成测试 / Integration Tests

`Invoke-IntegrationTests.ps1`：用合成目录树实跑 `scripts/clean.ps1` 与 `scripts/scan.ps1`，
并以 mock Appx/还原点 cmdlet 实跑 `scripts/debloat.ps1`、沙箱启动文件夹实跑
`scripts/startup.ps1`（纯逻辑函数以 AST 从出厂脚本提取单测）、合成/降级实跑
`scripts/benchmark.ps1` 只读诊断，
验证保留期、白名单、junction/符号链接跳过、逐类/逐项确认门、日志内容与释放量/分级统计正确性。

## 怎么跑（Linux + pwsh 7）

```bash
# 二选一，不要两条连跑
pwsh -NoProfile -File ./tests/Invoke-IntegrationTests.ps1
pwsh -NoProfile -File ./tests/Invoke-IntegrationTests.ps1 -KeepSandbox  # 保留沙箱排查
```

退出码 0 = 全部通过；任一断言失败退出码 1 并列出失败项；框架异常中断
（磁盘满、变换锚点漂移等）同样退出码 1，不凭已通过的断言报假绿。沙箱建在
系统临时目录，所有删除只发生在沙箱内，跑完自动清理。在 Windows 上本测试
主动 exit 2 拒绝运行（沙箱关不住注册表/已知文件夹/回收站/还原点/计划任务
等系统面）；CI 的 Windows 双壳（5.1 + 7）只跑解析 + 只读冒烟，并锁这条守卫。

## 原理（为什么 Linux 能测 Windows 脚本）

脚本本体是 Windows 专用（`C:\...` 路径、`\` 分隔符）。测试把脚本复制进沙箱，
做最小、带锚点断言的文本变换后实跑：

1. 路径分隔符 `\` → `/`（含正则里的 `\\` → `/`）；
2. `ConvertTo-NormalizedPath` 的盘符正则 `'^[A-Za-z]:\\'` → `'^/'`；
3. `$sysDrive` 改为 `SystemRoot` 的父目录（合成 C 盘根）。

变换锚点缺失或变换后仍残留 `\` 时测试直接失败，提醒同步更新——绝不静默测一个
与出厂脚本逻辑不一致的副本。环境变量（`SystemRoot`/`TEMP`/`LOCALAPPDATA`/`APPDATA`/
`USERPROFILE`/`ProgramData`/`ProgramFiles`/`ProgramFiles(x86)`/`PUBLIC`/`HOME`）
全部指向沙箱合成树；出厂 `whitelist.json` 的 `C:\` 条目翻译成等价沙箱路径，
忠实复现真实 Windows 行为；`-Execute` 的逐类确认用管道 stdin 模拟输入
（含 `y`/`n`/`Y`/`yes`/EOF）。以 root 运行时，「删不掉的文件」场景会把 pwsh
复制进沙箱并用 `setpriv` 降权到 `nobody` 执行（无 `setpriv` 则跳过该场景）。

## 覆盖（29 个场景，563 项断言）

- clean dry-run：不删任何文件；保留期/白名单子目录/链接/缩略图模式/Steam/MEMORY.DMP/
  🟡 开关预览；预计释放合计与日志内容。
- clean `-Execute`：逐类确认（含大写 `Y` 通过、`yes` 按否）、空目录清理、
  白名单与链接目标保护、实际释放只算真正删掉的。
- 确认门 fail-closed：无还原点答 `n` 取消；输入 EOF 逐类按否。
- 保留期边界（23h 保留 / 25h 删除）；thumbcache 模式非递归。
- `whitelist.json` 损坏：执行模式中止、预览告警。
- 环境变量异常：`TEMP` 指向用户目录被闸门拦截；目录名异常额外确认。
- 类别根目录本身是符号链接 → 整类跳过。
- 删除失败（只读目录）跳过计数且不计入释放量。
- 统计精度：两类各 0.04 MB 合计 0.1（不逐类四舍五入丢失）。
- scan：🟢/🟡/📋 分级合计、白名单排除、链接不跟进、缩略图模式、微信/vhdx/
  MEMORY.DMP 动态分级、大文件清单、`-Json` 解析、`-SkipReportItems`。
- clean 流式遍历 + 相关前缀预过滤等价性（第 5 轮 A）：白名单下级/精确文件/
  目录边界/年轻文件不计数、KnownCache 内用户白名单、模式命名的符号链接、
  三层嵌套空目录一轮清完、无权限子目录不中断整类、600 文件枚举无遗漏。
- 红队对抗回归（第 5 轮 B）：白名单条目写错执行模式中止、scan 逐条告警、
  白名单空目录保留、TEMP 非常规位置额外确认、祖先链接整类跳过、
  回收站须输入「清空」、stdin 重定向拒绝门（出厂源码断言）。
- debloat 预装卸载（第 7 轮 B，mock Appx/还原点）：候选精确匹配、排除
  白名单/框架/资源/不可移除/系统签名/状态异常/被依赖包、scan 与 debloat
  候选集合一致、dry-run 不卸不建还原点、逐项确认 y/n、还原点在首次卸载
  之前、重装 Register 命令记日志、卸载失败如实报告、无还原点/白名单
  损坏时中止且一个都不卸。
- startup 启动项管理（第 7 轮 A）：纯逻辑 AST 单测（勿禁用匹配含
  `ProgramData` 不误判 AMD 的短词词边界——scan 标注同口径，第 8 轮 A 补齐、
  StartupApproved 标记编解码、
  处置分级、备份条目来源白名单校验）；沙箱启动文件夹清单/`-Json`/
  勿禁用拒绝/禁用备份 JSON 先行/`-Restore` 流程（Linux 无注册表，标记
  写入失败如实报告不虚报成功）；篡改备份与非本脚本备份拒绝；出厂副本
  stdin 管道预答拒绝门实跑；白名单损坏改动模式中止。
- 只读瓶颈诊断（第 7 轮 C）：scan/benchmark 诊断块逐字一致断言；合成输入
  验证可用%（含绝对量兜底）/提交率/磁盘健康（含 Degraded 升级）/TRIM
  解析与判定（SSD/HDD/介质未知）分级边界、内存/CPU Top 按名聚合；
  Linux 降级路径（健康/TRIM/提交率/CPU Top 报未知、内存 Top 有真实数据）；
  benchmark `-Compare` 新版 JSON 等级/健康警告/TRIM/Top1 对比与旧版
  JSON 重算等级 + 未记录标注。
- 更新与驱动检查（第 9 轮 A）：winget 清单解析合成验证（英文/中文表头、
  中文双宽名不切碎 Id、无更新文案、垃圾输出报 unknown 不读成无更新）、
  待重启标记判定（pending/none/unknown）、驱动错误码释义分级与问题设备
  汇总（滤错误码 0、警告在前、不带 DeviceID）；出厂源码断言 winget 参数
  写死只列不装、无重启/禁用设备命令；Linux 降级（winget unavailable、
  待重启/驱动 unknown、count 为 null 不冒充 0）与 `-SkipUpdateCheck` 实跑。
- 存储感知与电源设置检查（第 10 轮 B）：Storage Sense 注册表判定合成验证
  （1 开/0 关/策略禁用优先/策略=1 只是允许/缺失与字符串等类型蒙混报 unknown）、
  powercfg 电源计划解析（中文平衡/英文节能/高性能/卓越性能 GUID 分类、未知 GUID
  为自定义保留原名、垃圾输出报 unknown 不读成平衡）、快速启动判定（1/0/缺失/
  非 0·1）；出厂源码断言 powercfg 只查 `/getactivescheme`、无注册表写命令；
  Linux 降级（存储感知/快速启动 unknown、电源 unavailable）实跑。
- benchmark HTML 对比报告（第 11 轮 C）：合成 before/after JSON（含
  `<script>`/`<img onerror>`/`<svg onload>` 注入字符串埋在健康状态/Top
  进程名/时间里）验证默认 `-Compare` 不生成、`-HtmlReport` 显式才生成
  单文件零依赖报告（CSP `default-src 'none'`、无脚本无外链）、注入全转义、
  波动门槛标注且波动内不说「确实变快」、超出门槛才下结论、单独
  `-HtmlReport` 不跑快照、预置符号链接拒绝覆盖、损坏/缺失 JSON 不生成。
- 开发缓存仅报告（第 15 轮 A）：scan 17 项开发缓存全 `Tier=report`、每项注记含
  官方清理命令或明说无官方命令、出厂源码断言 `clean.ps1` 无任何开发缓存路径；
  合成占用（NuGet/npm/pip/Cargo/Gradle/Maven/Go）计入 `report_total` 且不计可释放、
  项目内 `node_modules`/`target` 不扫、`-SkipReportItems` 一并跳过。
- 模糊/边界测试（第 9 轮 B，固定种子）：路径规范化随机变体（通配符/ADS/保留名/
  8.3 短名/尾随点不绕过保护比较）、白名单顶层非对象四脚本按损坏处理、确认输入
  变体（仅 `y`/`Y`、清空须逐字）、benchmark 损坏 JSON（存储等级撒谎按数值重算、
  开机秒数缺失不算 0 秒）、startup 备份篡改变体（类型蒙混/双反斜杠绕过系统任务/
  命令换行伪造确认）、非法参数绑定失败。

- 环境兼容（第 19 轮 A）：五脚本 BOM/无 PS7-only 语法节点（AST 断言）、控制台
  编码守卫五脚本逐字一致且 UTF-8 环境 no-op、JSON 读取写死 UTF8（防 PS5.1 按
  ANSI 解码中文路径/命令乱码）、乱码（U+FFFD）白名单条目预览告警/执行中止、
  中文+空格用户名 TEMP 清理与中文白名单子目录、超长路径（>260）遍历计入、
  OneDrive 重定向 Documents 大文件只报一次 + 云占位跳过明示、8.3 短名 TEMP
  整类跳过并明说、benchmark 系统盘以 SystemRoot 为准。
- 常见大占用仅报告（第 21 轮 A）：Office 文档缓存/Adobe 媒体缓存×2/Outlook
  数据/Apple 设备备份×2/Hyper-V×2/VirtualBox/VMware/Android AVD/Hugging Face
  共 12 项全 `Tier=report`、注记含官方/软件内通道、出厂源码断言 `clean.ps1`
  无任何大占用路径；合成占用计入 `report_total` 且不计可释放、相邻非缓存
  目录（Adobe Common 其他子目录、`.android` 根文件）不误计、`-SkipReportItems`
  一并跳过。
- NVIDIA 着色器缓存三处（第 22 轮 B）：官方 DXCache/GLCache/NV_Cache 全 🟢、
  与 Windows 自管 D3DSCache 分开计不重复、相邻 NVIDIA 其他目录不误计不误删、
  只删 >7 天（年轻文件保留）、逐类确认可单独跳过一处。
- 攻击面复审（第 23 轮 A 红队二轮）：五脚本 `Format-SafeText` 逐字一致；
  ESC/OSC/换行/双向/零宽/行分隔符净化、emoji 保留、超长头尾截断；
  过宽启动关键词拒绝与具体软件名放行；winget 伪造 Id/版本令牌校验、
  设备名与 HTML 双向净化限长；恶意大文件名/启动文件夹换行伪造 e2e；
  whitelist 重复键（含 `\u0070rotectedPaths` 转义形态与大小写变体，
  第 35 轮 A）/过大/过宽路径/过宽关键词/无效条目告警；
  benchmark 篡改字符串控制台与 HTML 双净化、重复键（含转义形态）拒绝；
  备份重复键（含转义形态）/条目过多拒绝；SKILL 抗注入覆盖断言。
- Windows 版本支持口径（第 24 轮 B）：SKILL compatibility/支持范围明示
  Win10 22H2 停服与 ESU、Win11 24H2 家庭/专业停更；scan 设置指引含
  Win10 双路径；README/index/PRIVACY 不称 winget 系统自带（源码断言）。
- 输出可达性（第 24 轮 C）：分级文字标签（绿级/黄级/仅报告/警告，
  不只靠 emoji/颜色）、benchmark 警告文字前缀、五脚本无 DarkGray/
  Format-Table（行式清单窄终端不丢列）、clean 黄级 TierLabel 计数、
  scan 人类行标签与 JSON `tier_label` 对应、startup JSON
  `disposition_code` 机器码。
- 随机差分模糊（第 25 轮 A，种子 20261217/42/7/12345）：随机合成树
  （31 类绿/黄类别随机年龄/大小/嵌套、白名单子目录+精确文件+缩略图文件、
  junction/符号链接、只读文件、只读目录占用模拟、MEMORY.DMP 跨 30 天门、
  hiberfil、📋/🔴 文件）三方对账独立 oracle：scan 绿/黄/仅报告合计、
  clean dry-run 预计释放、差分恒等式（scan 绿黄 − dry-run = 未超保留期绿 +
  未来时间黄 + hiberfil）、execute 删除集合 ⊆ dry-run 候选集合且除占用外
  全删、🔴/📋/白名单/链接/未超期全存活、实际释放 = 预计 − 占用文件。
- 重叠/硬链接去重（第 26 轮 B）：TEMP 指向 D3DSCache 同目录/父目录
  （含缩略图）/子目录、跨绿黄（VS Code 缓存）、与 📋 Outlook/vhdx 重叠时
  scan 合计与 clean dry-run 不双计且明示未重复计；≥10MB 硬链接三路径
  （含范围外链接）scan 只计一次、预计/实际释放为 0 且范围外链接存活，
  全部链接在范围内时预计/实际只计一次大小；同类别硬链接、同大小同时刻
  独立文件不误去重；用户跳过先处理类别后后续重叠类别仍可清理；
  默认 TEMP=LOCALAPPDATA\Temp 不误去重。

## 边界

这验证的是脚本逻辑，不能替代真实 Windows 实机验证：PS 5.1、注册表（Steam 路径、
Run/StartupApproved、Storage Sense/快速启动）、回收站、系统还原点、CIM/计划任务/物理磁盘健康/TRIM/待重启标记/问题设备/winget 清单/powercfg 电源计划
在 Linux 下走降级路径（诊断报「未知」而非臆测正常，startup 禁用/恢复的标记
写入如实失败），预装应用（Appx）以 mock cmdlet 验证流程而非真实包。实机仍应
先跑只读 `scan.ps1` + `clean.ps1`/`debloat.ps1`/`startup.ps1` 只列/dry-run 核对，
再逐项确认改动。
