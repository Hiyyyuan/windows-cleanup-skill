# 实机验证清单（终版）/ Real-Machine Verification Checklist

> 适用版本：v1.14.4。
> 维护者台式机照做版：把历轮攒下的全部待实机项汇总成一份
> 分步清单。普通用户看[用户指南第 7 节](user-guide.md#7-台式机实机验证清单)
> 的分阶段简版即可；本文件是它的展开版——每一项写清命令、
> 预期、记录什么、什么情况停机。威胁模型视角的残余风险见
> [威胁模型第 6 节](threat-model.md#6-实机验证项真实-windows-上仍待确认)，
> 发布动作（首推/Release/Pages）以
> [CONTRIBUTING 维护者发布清单](../CONTRIBUTING.md#维护者发布清单升版--打包--首推--release--pages)
> 为准，本文件 C 段只做「首推后逐项验什么」的核对表，
> **不构成推送授权**——推不推、什么时候推，另行决定。

截至 2026-12-17，本 skill 的验证状态是：合成目录树集成测试
29 场景 / 563 断言全过（Linux + pwsh 7）、静态一致性审计
全过；**真实 Windows 实机验证尚未做**。下面每一项在真机上
跑出预期之前，都只能算「设计如此」，不能算「实测如此」。

## 总原则（先读完再动手）

1. **只读优先，三段推进**：A 段全部只读/预览（不删、不卸、
   不禁用，唯一写入是脚本自己的日志/基准 JSON 与桌面沙箱
   合成文件）；A 段全过（或未覆盖项已如实标注）才进 B 段
   小范围改动；C 段是首推之后在 GitHub 上验，与台式机无关。
2. **一项一结论**：每项只许填四种结论——`通过` / `不通过` /
   `未覆盖（原因）` / `阻塞（卡在哪）`。没有对应硬件/软件
   （如没装 OneDrive、没有 pwsh 7）就填未覆盖，**不许把
   没跑的项填成通过**。
3. **命中停机条件就停**：见文末「停机条件」汇总；单项里
   另有专属停机条件的，以单项为准。停下来记录现象、贴
   回报，不要硬闯下一项，更不要改脚本绕过去。
4. **合成文件只进沙箱**：长路径/硬链接验证用的文件只建在
   桌面沙箱文件夹里（A7），绝不往真实 TEMP/缓存目录塞
   测试文件；沙箱会话窗口用完即关（见 A7 红线）。
5. **回报先打码**：用户名、个人路径、文件名、聊天软件
   目录细节贴出来之前先打码（口径见用户指南 2.5 节与
   [PRIVACY.md](../PRIVACY.md)）。日志/JSON 原件留本机，
   只贴结论与关键行。

## 待实机项 → 本清单编号（覆盖对照）

| 待实机项 | 编号 | 段 |
|---|---|---|
| Windows PowerShell 5.1 真机冒烟（解析/BOM/五脚本只读） | A1、A3–A6 | A |
| 编码（GBK 936 下 emoji、中文路径、日志/JSON 落盘读回） | A2、A9 | A |
| 长路径（>240/260 字符跳过不清、提示口径） | A7 | A |
| OneDrive（云占位跳过、已知文件夹重定向口径） | A8 | A |
| Appx（5.1 枚举、pwsh 7 不可用时明说、候选排除） | A4（B3 真卸一项） | A/B |
| CIM（诊断查询真值、15 秒超时降级、未知不读成正常） | A3、A9 | A |
| COM（WScript.Shell 解析 .lnk 启动项、复用无异常） | A5 | A |
| 硬链接 PInvoke（kernel32 身份/链接数、去重与预计释放） | A7 | A |
| 确认门真机行为（stdin 预答拒绝、回收站须输「清空」） | B0、B4 | B |
| 还原点创建/24 小时节流、startup 禁用→恢复全流程 | B1–B3 | B |
| 非管理员降级、系统保护关闭时的话术 | A10 | A |
| CI 首跑（三线全绿 + 自检守卫） | C1 | C |
| GitHub Pages（部署、下载按钮、链接、og:image） | C3 | C |
| 私有漏洞报告（启用、替换 SECURITY 占位、CoC 同步） | C2 | C |

## A 段：台式机只读验证（不删、不卸、不禁用）

### A0 基线记录（动手前，5 分钟）

- [ ] 记录：Windows 版本与 Build（设置 → 系统 → 关于）、
      版本别（家庭/专业）、C 盘总容量/可用、内存大小、
      系统盘 SSD/HDD、是否管理员账户。
- [ ] 确认重要文件已备份；确认系统保护已开启（搜索
      「创建还原点」→「系统保护」）。**没开就先开，
      不要为了测 A10 把已开的关掉。**
- [ ] 校验副本来源：ZIP 字节数/SHA256 与介绍页或
      Release 说明公布值一致（`Get-FileHash` 核对，
      口径见 [SECURITY.md](../SECURITY.md) 核对来源节）；
      解压后顶层唯一文件夹 `windows-cleanup-skill/`，
      `scripts\` 里五个 `.ps1` + `whitelist.json` 齐全。
- [ ] 把整个文件夹放到**中文 + 带空格**的路径下跑全程
      （如 `桌面\实机验证 windows-cleanup-skill\`），
      顺带覆盖中文用户名/空格路径的日志与 JSON 落盘；
      记录实际路径（回报时打码用户名）。

预期：以上全部能记录；哈希对不上 → **停机**，删掉该副本
重新下载，不在来路不明的副本上做任何验证。

### A1 PS 5.1 解析与 BOM（真机解析器）

用系统自带 Windows PowerShell 5.1（不是 pwsh 7）打开
管理员窗口，先确认壳没开错，再逐个解析六个脚本并查 BOM
（与 CI 冒烟同口径，见 `.github/actions/windows-smoke`）：

```powershell
$PSVersionTable.PSVersion   # 预期 5.1.x，PSEdition 为 Desktop
cd '<解压路径>\windows-cleanup-skill'
Get-ChildItem scripts\*.ps1, tests\*.ps1 | ForEach-Object {
  $tokens = $null; $errors = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile(
    $_.FullName, [ref]$tokens, [ref]$errors)
  $b = [IO.File]::ReadAllBytes($_.FullName)
  '{0}: parseErrors={1} BOM={2}' -f $_.Name, @($errors).Count,
    ($b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
}
```

- [ ] 预期：六个脚本全部 `parseErrors=0 BOM=True`。
- [ ] 记录：PS 版本全文、任一不符的文件名与报错原文。

任一脚本解析失败或缺 BOM → **停机**：这是出厂包问题，
不要在真机上改脚本凑合，记录后回报。

### A2 编码（控制台代码页与中文显示）

- [ ] 在 A1 的 5.1 窗口记录 `[Console]::OutputEncoding.CodePage`
      与 `chcp` 输出。中文 Windows 预期 936（GBK）；
      脚本此时**不**切 UTF-8（切了会让 powercfg/fsutil
      本地化输出乱码），代价是 🟢🟡📋 图标显示为 `?`，
      图标后的文字标签（绿级/黄级/仅报告）必须可读。
- [ ] 预期：中文正文无 `?`、无乱码；只有分级图标可能
      是 `?`。中文正文也变 `?` → 记录代码页，换
      Windows Terminal 或 pwsh 7 重跑 A3 对照，不要
      改系统区域设置、不要永久 `chcp 65001` 凑合
      （单窗口临时试可以，关窗即失效，记录差异）。
- [ ] 若装有 pwsh 7：同一命令在 pwsh 7 下图标与中文
      都应正常；没装填未覆盖，不为验证专门装。

### A3 scan 只读全量 + CIM 诊断真值

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\scan.ps1
```

- [ ] 记录总耗时；报告完整走完（末尾有完成标记），
      四级清单、瓶颈诊断节、更新与驱动节都在。
- [ ] 抽查 2–3 个类别占用与资源管理器对应目录大小
      量级一致；差额能用保留期/白名单/被占用/硬链接
      去重解释，解释不了的记下来（见停机条件）。
- [ ] 📋 大户（微信/QQ 数据、Windows.old 若有）与
      软件内/设置里显示量级一致；改过聊天保存路径的，
      确认报告口径以软件内为准、不冒充全量。
- [ ] 诊断节与任务管理器/磁盘管理对照：C 盘可用%
      等级、物理磁盘介质与健康（`Get-PhysicalDisk`
      真值）、TRIM（`fsutil behavior query
      DisableDeleteNotify` 只读查询）、提交率、Top
      进程量级一致。查不到的项应明说「未知」，
      **不许把未知读成正常**；逐个记录未知项。
- [ ] CIM 直查对照（只读，带脚本同款 15 秒超时）：

```powershell
Measure-Command {
  Get-CimInstance Win32_OperatingSystem -Property `
    FreePhysicalMemory, TotalVisibleMemorySize, LastBootUpTime `
    -OperationTimeoutSec 15 }
Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory `
  -Property PercentCommittedBytesInUse -OperationTimeoutSec 15
```

      预期：秒级返回、数值与诊断节同量级；超时/报错
      时脚本应降级报未知而不是挂死或报假数，记录
      实际耗时与现象。
- [ ] winget 节：有可升级清单或明说未找到/超时/无法
      解析（三种降级都不等于「无更新」）；记录形态
      （进度行、长名截断是否把表格解析带偏）。离线
      时用 `-SkipUpdateCheck` 重跑一次，确认其余节
      不受影响。
- [ ] 再跑 `-SkipReportItems -SkipLargeFiles` 一次，
      记录耗时与合计差异是否合理（少 📋 与大文件节）。

磁盘健康 Warning/Unhealthy → **停机**：先备份，
A 段只读可继续看报告，B 段大清理不要做。

### A4 Appx 枚举与 debloat 只列

```powershell
(Get-AppxPackage).Count
powershell -ExecutionPolicy Bypass -File .\scripts\debloat.ps1
```

- [ ] 预期：5.1 下枚举成功；候选都是真预装/推广应用，
      Store、WebView2、Xbox 运行时不在候选列；
      排除原因（白名单/框架/不可移除/系统签名/被
      依赖）说得通；末尾明示未卸载任何应用。
- [ ] 候选里若有自己在用的（To Do/Clipchamp/Spotify
      等），确认清单口径只是「命中」不是断定无用；
      已停服/可能无法重装的候选（Skype/Cortana 等）
      应已标注重装风险。
- [ ] 若装有 pwsh 7：在 pwsh 7 下跑一次 `debloat.ps1`
      与 `scan.ps1` 的预装节。`Get-AppxPackage` 不可用
      时脚本必须明说「读取失败、不代表没有候选」，
      不许给空表冒充无预装；记录实际行为。没装
      pwsh 7 填未覆盖。

候选出现 Store/WebView2/系统组件，或只列模式卸了
任何东西 → **停机**，记录候选名与日志行回报。

### A5 startup 只列 + COM 快捷方式解析

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\startup.ps1
```

- [ ] 清单与任务管理器「启动应用」页对照：条目数、
      已禁用状态标注一致；杀毒/驱动/输入法标为
      勿禁用；末尾明示未改动任何启动项。
- [ ] .lnk 类启动项：目标路径被正确解析（不是空、
      不是 .lnk 本身）。抽一项直查对照（只读）：

```powershell
$sh = New-Object -ComObject WScript.Shell
$sh.CreateShortcut('<启动文件夹里某个 .lnk 的完整路径>').TargetPath
```

      预期：与 startup 清单里该项的目标一致；清单里
      多个 .lnk 都解析成功（COM 对象复用无异常、
      无逐个报错）。机器上没有 .lnk 启动项填未覆盖，
      不要为验证往启动文件夹塞快捷方式（那是 B 段
      才考虑的小改动，本清单不要求）。
- [ ] 计划任务类启动项（若有）标注与任务计划程序
      对照一致。

### A6 clean dry-run 预览（一个文件不删）

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1
```

- [ ] 预期：明确标注 dry-run 预览；将删清单只含
      🟢 类别，预计释放 ≤ A3 扫描占用；末尾明示
      没有删除任何文件。
- [ ] 预览前后抽查 1–2 个目录大小不变；`scripts\`
      下生成 `cleanup-log-<时间>.txt`，用记事本打开
      中文正常（UTF-8 落盘），日志与屏幕口径一致。
- [ ] 非常规位置警告（TEMP/SteamPath/网络驱动器等）
      若出现，逐条核对是否属实；解释不了的警告
      对应类别在 B 段跳过。

dry-run 清单出现 🔴/📋/个人文件路径 → **立即停机**，
记录完整清单与日志，这是与设计不符的现象，
B 段不要执行。

### A7 沙箱合成验证：硬链接 PInvoke + 长路径

唯一需要「造文件」的一项，全部在桌面沙箱内、只跑
预览。原理：新开一个 5.1 窗口，把**该窗口会话的**
`TEMP`/`TMP` 指向沙箱（不改系统环境变量），脚本的
「用户临时文件」类别就会扫沙箱；关窗即恢复。

> 🔴 **红线**：这个窗口里**绝不加 `-Execute`**，只跑
> dry-run 与 scan；跑完立刻关窗。真实 TEMP 在此窗口
> 里不被扫、不被删，但也别拿它做任何真清理。

```powershell
# 1) 建沙箱与硬链接对（≥10MB 才触发身份核实）
$sb = Join-Path ([Environment]::GetFolderPath('Desktop')) 'wcs-实机沙箱'
New-Item -ItemType Directory -Force $sb | Out-Null
fsutil file createnew "$sb\hardlink-a.bin" 11534336
New-Item -ItemType HardLink -Path "$sb\hardlink-b.bin" `
  -Target "$sb\hardlink-a.bin" | Out-Null
(Get-Item "$sb\hardlink-a.bin").LastWriteTime = (Get-Date).AddDays(-2)
fsutil hardlink list "$sb\hardlink-a.bin"   # 预期列出 a、b 两条路径

# 2) 建超长路径（总长 >260）与其中一个旧文件
$p = $sb
1..8 | ForEach-Object {
  $p = Join-Path $p ('longpathsegment-' + $_ + '-abcdefghij0123456789')
}
$p.Length   # 预期 >260
[IO.Directory]::CreateDirectory('\\?\' + $p) | Out-Null
[IO.File]::WriteAllText('\\?\' + $p + '\old.txt', 'x')
[IO.File]::SetLastWriteTime('\\?\' + $p + '\old.txt',
  (Get-Date).AddDays(-2))
```

- [ ] 建长路径时若 PS 5.1 直接报错（系统未启用长
      路径支持），记录报错与注册表只读核对值
      `HKLM\SYSTEM\CurrentControlSet\Control\FileSystem`
      的 `LongPathsEnabled`（只看不改）；`\\?\` 写法
      建成即继续，建不成填未覆盖并记录。
- [ ] 新开管理员 5.1 窗口，会话内重定向后跑预览：

```powershell
$sb = Join-Path ([Environment]::GetFolderPath('Desktop')) 'wcs-实机沙箱'
$env:TEMP = $sb; $env:TMP = $sb
cd '<解压路径>\windows-cleanup-skill'
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\scan.ps1 `
  -SkipReportItems -SkipLargeFiles -SkipUpdateCheck
```

      （新窗口里 `$sb` 必须先按上面第一行重新赋值——未赋值的
      `$sb` 是空的，`$env:TEMP = $sb` 会把 TEMP 删掉而不是
      指向沙箱。）
- [ ] 预期（硬链接）：「用户临时文件」类别里 11MB
      硬链接对只计一次——clean 预览出现硬链接汇总/
      「未计入预计释放（全部链接都删才释放）」类
      说明，或预计释放只含一份 11MB；scan 占用同理
      不双计，并有「硬链接重复文件 N 个未重复计」
      类警告。双计成 22MB 且无任何说明 → 不通过，
      记录类别行与汇总行原文（kernel32
      `GetFileInformationByHandle` 分支未生效）。
- [ ] 预期（长路径）：超长路径文件被跳过并计数/
      提示（「疑似超长路径」/「子目录无权限/超长
      路径」类措辞），脚本不中断、不报错退出、
      不把该文件计入预计释放。脚本崩溃或静默
      计入 → 不通过，记录原文。
- [ ] 跑完**关掉该窗口**；沙箱删除：先核对路径确实
      是桌面 `wcs-实机沙箱`，再
      `[IO.Directory]::Delete('\\?\' + $sb, $true)`
      （普通删除删不掉长路径时用此法；删不掉就
      留着并在回报里说明，不要用解锁/强删工具）。

### A8 OneDrive 云占位与已知文件夹重定向

没装/没登录 OneDrive → 整项填未覆盖，不为验证装。

- [ ] 记录已知文件夹实际位置（只读）：

```powershell
'Desktop','MyDocuments','MyPictures' | ForEach-Object {
  '{0} = {1}' -f $_, [Environment]::GetFolderPath($_) }
$env:OneDrive
```

      已开启「已知文件夹移动」时桌面/文档应指向
      OneDrive 目录；scan 报告对这些位置的口径
      应与此一致，不把云端文件当本地占用。
- [ ] 云占位文件抽查（**不要双击打开**，打开会触发
      下载）：在 OneDrive 目录里挑一个「仅云端」
      文件，只看属性：

```powershell
if ($env:OneDrive) {
  Get-ChildItem $env:OneDrive -File | Select-Object -First 20 `
    Name, Attributes, Length
} else { '$env:OneDrive 未设置，本项填未覆盖' }
```

      （`$env:OneDrive` 未设置时不要直接 `Get-ChildItem
      $env:OneDrive`——空路径会列当前目录，冒充 OneDrive
      清单。）

      预期：占位文件带 ReparsePoint/Offline 类属性；
      A3 全量 scan 若扫到含占位文件的类别，应有
      「跳过链接/云占位文件 N 个（OneDrive 仅云端
      文件不占本地空间，未计入）」类警告，占用不
      含占位文件逻辑大小。占位被当本地大文件计入
      或 scan 因此报错/触发下载 → 不通过，记录
      类别与警告原文。没有占位文件填未覆盖。

### A9 benchmark 基准 + JSON/HTML 落盘读回

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\benchmark.ps1 -Label before
```

- [ ] 记录：开机中位数、启动项数、C 盘可用、提交率
      中位数、磁盘健康/TRIM，与 A3 诊断节同量级；
      CIM 采样无挂死（默认 3 次采样、间隔 2 秒，
      总耗时应在分钟内）。
- [ ] `scripts\benchmark-before.json` 读回校验
      （中文进程名/标签不乱码）：

```powershell
Get-Content .\scripts\benchmark-before.json -Raw -Encoding UTF8 |
  ConvertFrom-Json | Select-Object *
```

- [ ] HTML 对比报告需 before/after 齐全，留到 B 段
      收尾（B5）用 PS 5.1 生成后浏览器打开核对；
      本项先记「待 B5」。

### A10 非管理员降级（只读，可选）

- [ ] 用普通（非管理员）5.1 窗口跑 `scan.ps1
      -SkipReportItems -SkipLargeFiles -SkipUpdateCheck`
      与 `clean.ps1`（dry-run）：预期明示非管理员
      提示、统计不全/部分类别跳过并说明，不报错
      退出、不冒充全量。记录提示原文。
- [ ] 系统保护关闭时的话术**只观察不制造**：A0 已
      确认开启就填未覆盖，不要关掉系统保护来测。

**A 段过关标准**：A1/A3/A4/A5/A6 通过，A2/A7/A8/A9
通过或未覆盖原因成立，A10 通过或未覆盖；无未解释的
停机项。否则停在 A 段回报，不进 B 段。

## B 段：小范围改动（逐项确认，留退路）

前提：A 段过关、重要文件已备份、系统保护开启。
每项只动最小范围，动完立刻验证退路。

### B0 stdin 预答拒绝（确认门真机行为）

```powershell
echo y | powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1 -Execute
```

- [ ] 预期：脚本直接拒绝执行并说明「stdin 被管道/
      文件重定向……已拒绝执行」，一个文件不删、
      不出现逐类确认提示。出现任何确认提示或开始
      清理 → **立即 Ctrl+C 停机**，记录全文回报，
      B 段其余项不要做。

### B1 clean 只清 🟢（故意答一次 n）

- [ ] `clean.ps1 -Execute`：逐类核对路径与预计量；
      故意对其中一类答 `n`，确认该类跳过、其余照常；
      还原点创建/核实行为记录（新建成功，或 24 小时
      内已有近期还原点并明示，建不了时的话术与
      范围复述是否清楚）。
- [ ] 执行后查 `cleanup-log-*.txt`：实际释放与 A6
      预览差额能用「被占用跳过/答 n 跳过」解释；
      C 盘可用增量量级吻合。
- [ ] 打开常用软件与浏览器：登录态、设置、文件都在；
      Steam 游戏首启重编译属预期，记录是否恢复。

### B2 startup 禁用一项 → 重启 → 恢复 → 重启

- [ ] `startup.ps1 -Disable` 只禁 1 个非必需项
      （可用 `-Name '<名称通配>'` 缩小范围）：确认
      先写 `startup-backup-<时间>.json` 再改动；
      勿禁用项应被直接拒绝、不弹确认（顺带试选
      一项勿禁用项验证拒绝，记录结果）。
- [ ] 重启确认该项没自启 → `startup.ps1 -Restore`
      恢复 → 再重启确认恢复成功。恢复失败 →
      按用户指南第 5 节用任务管理器手动启用，
      记录备份 JSON 与日志行回报。

### B3 debloat 只卸一项 → 按指引装回

- [ ] `debloat.ps1 -Execute` 只卸 1 个确定不要、
      且能从 Store 装回的预装：确认顺序为逐项
      确认 → 还原点建/核实（建不了应中止、一个
      都不卸）→ 重装指引先记入 `debloat-log-*.txt`
      → 才卸载。
- [ ] 卸后按日志指引从 Store 装回验证一次（或确认
      指引可执行）；失败项应如实报告、不冒充成功。
      卸载后包仍在/装不回 → 记录包名与日志，
      不要用第三方卸载工具强卸。

### B4 🟡 开关与回收站确认词（可选，逐个验）

- [ ] `-IncludeBrowserCache`：清后 Cookie/密码/历史
      仍在。`-IncludeAppCache`：不退出应用时脚本
      应检测并提醒。
- [ ] 回收站先放一个无用文件，`clean.ps1 -Execute
      -EmptyRecycleBin`：清空确认处先答 `y` 应被拒
      （不清空），输入「清空」才执行；只清系统盘
      当前用户回收站。答 y 就清空 → **停机**记录。

### B5 复测与收尾

- [ ] 重启 3–4 次后 `benchmark.ps1 -Label after` +
      `-Compare -HtmlReport`：按波动门槛读结论，
      不拿单次数字宣称变快；HTML 报告用浏览器
      打开，中文/表格正常（PS 5.1 生成的编码验证
      在此闭环，补 A9）。
- [ ] 观察 1–2 天：无软件异常、无功能缺失；有异常
      先按用户指南第 5 节回滚再记录。
- [ ] 截图（如要公开）：扫描报告、对比表各一张，
      先打码用户名/个人路径/文件名再发布；真实
      截图补进 README/示例报告是后续轮次的事，
      本清单只负责产出与打码。

## C 段：首推之后在 GitHub 上验（与台式机无关）

顺序不能乱：**推仓库 → CI 首跑全绿 → 仓库设置收尾
（私有漏洞报告/labels/模板）→ 发 Release → 开 Pages**。
细节与命令见 CONTRIBUTING 维护者发布清单第 4–6 节，
本段只列验收点。任一红灯先修再往下，不要带红发布。

### C1 CI 首跑

- [ ] Actions 页三条线全绿：`Integration tests
      (Ubuntu + pwsh)`、`Windows smoke (Windows
      PowerShell 5.1)`、`Windows smoke (PowerShell 7)`；
      含「CI must never run real cleanup」自检守卫步
      与「集成测试在 Windows 上 exit 2 拒绝」守卫步。
- [ ] 5.1 那条腿日志确认壳版本 5.1.x（不是被 pwsh
      顶替）、解析/BOM/只读冒烟标记齐全。红了把
      失败步日志原文贴回报，先修再发 Release。

### C2 私有漏洞报告与仓库设置

- [ ] Settings → Security 启用 **Private vulnerability
      reporting**；随即把 [SECURITY.md](../SECURITY.md)
      占位节替换为正式入口
      `https://github.com/Hiyyyuan/windows-cleanup-skill/security/advisories/new`
      并删 TODO 注释与占位警告，[CODE_OF_CONDUCT.md](../CODE_OF_CONDUCT.md)
      执行节同步；用无痕窗口打开入口确认可达
      （不要真提交测试漏洞报告）。
- [ ] 建 `data-loss`、`priority:high` 两个 label；
      Issue 模板选择页实测 bug/误删两模板与空白
      入口渲染正常；Dependabot 已启用（每周提
      github-actions 更新 PR，人工审不自动合）。

### C3 Release 与 Pages

- [ ] Release：Tag/标题为当前版本，附件 ZIP 文件名
      原样，字节数/SHA256 与 release-notes 下载节
      一致；发布后实测下载链接能下、解压顶层为
      `windows-cleanup-skill/`、包内 `SKILL.md`
      版本正确。
- [ ] Pages（Release 之后才开）：Settings → Pages →
      Deploy from a branch → `main` / `(root)`；
      打开 https://hiyyyuan.github.io/windows-cleanup-skill/
      实测版本标注、下载按钮下到 Release ZIP、
      用户指南/示例报告/PRIVACY 等链接可达、
      og:image 可抓取、深色模式正常。

## 停机条件（任一命中就停，先处理再继续）

- 副本哈希对不上 / 来源不明（A0）→ 删副本重下，
  不在该副本上验证。
- 任一脚本 PS 5.1 解析失败或缺 BOM（A1）→ 出厂包
  问题，记录回报，不在真机改脚本。
- 磁盘健康 Warning/Unhealthy（A3）→ 先备份，
  不做 B 段大清理。
- 报告出现解释不了的路径警告/占用差额（A3/A6）
  → 对应类别跳过，核对清楚再说。
- dry-run 清单出现 🔴/📋/个人文件路径（A6）→
  立即停，B 段不执行。
- debloat 候选出现 Store/WebView2/系统组件，或
  只列模式动了任何东西（A4）→ 停，记录回报。
- 沙箱窗口里误加 `-Execute` 的冲动/误操作（A7）
  → 关窗重开，确认真实 TEMP 未受影响再继续。
- stdin 预答没被拒绝、出现确认提示（B0）→
  立即 Ctrl+C，B 段其余项不做。
- 还原点建不了且要做卸载/启动项改动（B2/B3）
  → 先开启系统保护，不硬上。
- 回收站答 y 就清空（B4）→ 停，记录全文。
- 任何一步实际结果与日志/报告对不上 → 停在
  该项，查清再继续；CI 任一线红（C1）→ 先修
  再发 Release/Pages。

## 回报格式（照抄填空，贴回聊天）

```text
实机验证回报（v1.14.4，台式机）
机器：Windows <版本/Build/版本别>，C 盘 <总/可用>，
  内存 < >，系统盘 <SSD/HDD>，PS 5.1.<x>，pwsh 7 <有/无/版本>
副本：ZIP 字节 < >，SHA256 核对 <一致/不一致>，
  放置路径 <打码后路径，是否中文+空格>

A0 基线：<通过/不通过/未覆盖/阻塞> — <一句证据>
A1 PS5.1 解析/BOM：<结论> — <六脚本结果>
A2 编码：<结论> — <代码页、图标/中文显示>
A3 scan+CIM：<结论> — <耗时、未知项、winget 形态>
A4 Appx/debloat 只列：<结论> — <候选数、pwsh7 行为>
A5 startup/COM：<结论> — <.lnk 解析结果>
A6 clean dry-run：<结论> — <预计释放、清单范围>
A7 硬链接/长路径沙箱：<结论> — <去重证据、长路径提示原文>
A8 OneDrive：<结论> — <占位警告原文/未覆盖原因>
A9 benchmark/JSON：<结论> — <关键数字>
A10 非管理员降级：<结论> — <提示原文/未覆盖原因>
B0 stdin 拒绝：<结论> — <拒绝原文>
B1 clean 🟢：<结论> — <实际释放、差额解释、还原点行为>
B2 startup 禁用/恢复：<结论> — <两轮重启结果>
B3 debloat 一项：<结论> — <包名、装回结果>
B4 🟡/回收站：<结论> — <答 y 被拒/输「清空」执行>
B5 复测收尾：<结论> — <对比结论、HTML 打开结果>
C1 CI 首跑：<结论> — <三线结果/未推>
C2 私有漏洞报告：<结论> — <入口可达/未推>
C3 Release/Pages：<结论> — <下载与页面实测/未推>

停机/异常：<无，或哪一项、原文、已做处置>
与文档不符之处：<无，或逐条>
```

回报收到后由维护轮次回填：本清单勾选状态、
[威胁模型第 6 节](threat-model.md#6-实机验证项真实-windows-上仍待确认)
勾选、`OPTIMIZATION_LOG.md` 记录；发现闸门在真机
失效按 CONTRIBUTING 误删报告流程最高优先级处理。
在 A/B 段结论回来之前，对外口径不变：合成测试
563/563 通过，真实机器绝对数字待实机验证。
