# 隐私说明 / Privacy

> 审计对象：v1.14.5 的五个脚本（`scripts/scan.ps1`、`clean.ps1`、
> `debloat.ps1`、`startup.ps1`、`benchmark.ps1`，含 benchmark HTML 对比报告），2026-12-17 静态审计
> （逐脚本核对采集源、输出与落盘文件）；含第 34 轮 B 隐私终审
> 差异同步与第 35 轮 A 重复键守卫修复（随 v1.14.5 发布）。脚本行为变化时本文应同步更新。
>
> Audited: the five v1.14.5 scripts (2026-12-17, static review of data
> sources, outputs, and files written; includes the round-34B privacy
> audit corrections and the round-35A duplicate-key guard
> fix, shipped in v1.14.5). Update this file when script behavior changes.
>
> 本文只管「采集/输出了什么」；误删、诱导与路径攻击等安全威胁
> 见 [docs/threat-model.md](docs/threat-model.md)（资产、场景、
> 闸门/白名单/确认门/抗诱导防线、残余风险与实机验证项）。
> For deletion/inducement/path-attack threats, see the
> [threat model](docs/threat-model.md).

## 一句话结论 / TL;DR

- 脚本**不含遥测、不上传数据**：源码里没有任何 HTTP 请求、上传或
  分析统计代码，采集结果只显示在你的终端，或写进 `scripts\` 目录下
  的本地日志 / JSON。
- 唯一会联网的动作是 `scan.ps1` 调用系统上的 `winget upgrade --accept-source-agreements`（如已装 App Installer；Win10 上经 Microsoft Store 分发、非系统自带，缺失时跳过该项）
  列可升级应用：winget 会联系它配置的软件源（默认微软 / 社区源）
  查询清单，`--accept-source-agreements` 会代你接受 winget 源
  协议（副作用仅此，联网范围不变）；脚本不把扫描结果发给
  winget。加 `-SkipUpdateCheck` 可完全跳过这一步。
- 但输出里**确实有个人信息**：含用户名的完整路径、装了什么软件、
  启动项命令、大文件名等。发给 AI、论坛或群聊之前请按本文
  「分享前打码」一节处理。
- No telemetry, no uploads: the scripts contain no HTTP/upload/analytics
  code. Results go to your terminal or to local log/JSON files under
  `scripts\`. The only network activity is `scan.ps1` invoking the
  system's `winget upgrade --accept-source-agreements` (list-only, if App Installer is installed; on Windows 10 it is Store-delivered, not built in), which contacts its configured
  sources and accepts the winget source agreements on your behalf;
  `-SkipUpdateCheck` skips it entirely. Outputs do contain
  personal details (paths with your username, installed apps, startup
  commands, large-file names) — redact before sharing (see below).

## 明确不采集什么 / What is never collected

以下逐项核对过源码，五脚本均**不提取、不输出**（口径说明：
个别 CIM/ cmdlet 调用未加 `-Property` 过滤、整对象取回内存——
如 scan 的 `Win32_OperatingSystem`/`Win32_PnPEntity`/
`Win32_StartupCommand`、`Get-PhysicalDisk`、`Get-Process`/
`Get-AppxPackage`/`Get-ScheduledTask`/`Get-Service`——对象里
可能含序列号/`DeviceID` 等字段，但代码只提取下文披露的字段，
敏感字段从不输出或落盘；故下文「不读」应理解为「不提取/
不输出」，不是 API 层从未触及）：

- **硬件序列号与唯一标识**：不提取/不输出 BIOS / 主板 / 磁盘
  序列号、整机 UUID、MAC 地址、IP 地址、Windows 产品密钥。
  问题设备只取名称、类别、厂商与错误码，明确不带 `DeviceID`
  （可能含设备序列号）；物理磁盘只取型号名（FriendlyName）、
  介质、总线与健康状态，磁盘编号仅在内存里用于对准系统盘
  分区，不输出。例外（仅内存、从不输出/落盘）：scan/clean 为
  硬链接去重读取卷序列号 + 文件索引（非 Windows 走 UnixStat
  设备号 + inode）与文件创建时间（CreationTime 亦用于
  Windows.old 年龄判定）。
- **运行中进程的命令行**：占用 Top 只按进程**名**聚合数量与内存 /
  CPU，不读进程命令行、可执行文件路径、窗口标题或进程所有者。
  （启动项命令是例外，见下——那是启动项管理本身的对象。）
- **文件内容**：只读文件元数据（路径、大小、创建时间、修改
  时间、属性，及上条硬链接身份标识）做占用统计与删除判定，
  不打开你的文档、聊天记录或缓存内容。脚本用 `Get-Content`
  读的只有自己的配置文件：`whitelist.json`、`benchmark-*.json`、
  启动项备份 JSON（`-BackupFile` 为用户显式指定路径）。两处
  例外：startup 经 WScript.Shell 解析启动文件夹 `.lnk` 快捷
  方式的目标与参数（披露见 startup 节）；微信 / QQ / Telegram
  等数据目录只统计总大小，不读内容。
- **账号与凭据**：不读浏览器历史、Cookie、密码、剪贴板、按键、
  截图或地理位置。`clean.ps1` 只检测 Chrome / Edge 等进程**是否在
  运行**（数个数），不读其数据。

Never extracted or output: hardware serials/UUIDs, MAC/IP addresses,
product keys, running-process command lines or executable paths
(top-process lists use process names + counts + memory/CPU only),
file contents (metadata only — plus in-memory hard-link identity,
volume serial + file index, never output; `Get-Content` reads only
the skill's own config/JSON, and startup parses `.lnk` targets via
WScript.Shell), browser history/cookies/passwords, clipboard,
keystrokes, screenshots, or location. Note some CIM/cmdlet calls
fetch whole objects into memory without `-Property` filtering; only
the disclosed fields are extracted, sensitive fields are never
output or written to disk.

## 每个脚本采集与输出什么 / Per-script data inventory

### scan.ps1（只读扫描，输出到终端；`-Json` 输出 JSON 到终端，不自动落盘）

- 系统版本（`Win32_OperatingSystem` 名称 + Build 号）、系统盘容量 /
  可用空间、物理磁盘型号名 / 介质 / 总线 / 健康状态、TRIM 状态、
  内存总量与提交率、占用 Top 进程名（内存 / CPU 按名聚合）。
- 各清理类别的**完整路径与占用大小**：用户目录下的路径含你的
  Windows 用户名（如 `C:\Users\<用户名>\AppData\...`）；回收站路径
  含当前用户的 **SID**（`$Recycle.Bin\S-1-5-21-...`）；WSL/Docker
  虚拟磁盘列出 `.vhdx` 完整路径（含应用包名）。
- 更新与驱动：winget 可升级应用的名称 / 包 ID / 当前与可用版本 /
  源；待重启标记（布尔）；问题设备的名称 / 类别 / 厂商 / 错误码。
- 设置检查：Storage Sense 开关与策略值、当前电源计划 GUID 与名称
  （自定义方案名是你自己起的，可能含个人信息）、快速启动状态。
- 启动项清单：名称、位置（Location）与**完整启动命令**（含路径与
  参数，见下方警告）；预装候选应用名与版本。
- 大文件清单：桌面 / 文档 / 下载 / 视频目录下超阈值文件的**完整
  路径（含文件名）与大小**（默认 >500 MB，最多列 30 个）。
- 非常规位置警告会原样打印 `TEMP` / `LOCALAPPDATA` / `APPDATA` /
  Steam 安装路径；白名单坏条目会原样回显。`-Json` 另含
  `scanned_at` 时间戳；启动项/大文件/预装候选清单只在终端
  报告、不进 `-Json`。

### clean.ps1（默认 dry-run；日志 `scripts\cleanup-log-<时间戳>.txt`）

- 环境变量推导的类别根路径（用户临时目录、AppData 等，含用户名）、
  注册表里的 Steam 安装路径、白名单条目（坏条目原样回显）。
- 日志只记每类的**根路径、文件个数、释放 MB、跳过个数**与警告，
  **不逐个记录被删文件名**；异常信息（Exception.Message）可能含路径。
- 检测浏览器 / Teams / Slack / VS Code / Steam 进程是否运行（仅计数，
  用于提示先退出）。终端另有 `TEMP`/`LOCALAPPDATA`/`APPDATA`/
  Steam 非常规路径警告（同 scan 节披露）。执行模式经
  `Checkpoint-Computer` 向系统还原存储写入带日期的描述
  （如 "Before cleanup <日期>"），并读最近还原点创建时间核实
  （不写入日志）。

### debloat.ps1（默认只列候选；日志 `scripts\debloat-log-<时间戳>.txt`）

- 已安装 Appx 包的名称、版本、依赖关系（仅用于排除候选）；日志记
  候选应用名 / 版本、排除原因（含依赖它的应用名）、卸载结果。
- 卸载前记录重装指引，其中含包全名（PackageFullName，含版本 /
  架构 / 发布者哈希）与安装路径（InstallLocation）拼成的
  `Add-AppxPackage -Register` 命令。
- 最近系统还原点的时间；执行模式经 `Checkpoint-Computer` 向
  系统还原存储写入带日期的描述（如 "Before debloat <日期>"）。
  白名单坏条目会回显至日志/终端。

### startup.ps1（默认只列；日志 `startup-log-*.txt`，禁用前写备份 `startup-backup-*.json`）

这是五脚本里**最敏感**的一个，因为它的工作对象就是启动命令本身：

- 采集注册表 Run / RunOnce 的值名与**完整命令字符串**、启动文件夹
  快捷方式的目标路径与**参数**、登录触发计划任务的名称 / 路径 /
  执行命令与参数；清单、日志与 `-Json` 输出都含这些命令全文。
- 备份 JSON 含每项的名称、来源、范围、命令、文件路径、原状态，
  以及**计算机名与用户名**（`computer` / `user` 字段，用于恢复时
  核对是不是同一台机器 / 同一用户）；`approvedBase64` 是禁用标记
  字节（含变更时间戳）。备份另含 `kind`/`valueKind`/
  `approvedPresent`/`tool`/`version`/`created_at` 等结构字段；
  恢复时机器/用户不一致，日志另记 `computer\user`；`-Name`
  过滤词会写入日志；白名单命中关键词出现在保护原因中；
  `-Json` 含 `generated_at` 时间戳。改动模式经
  `Checkpoint-Computer` 向系统还原存储写入带日期的描述
  （如 "Before startup change <日期>"），并读最近还原点
  创建时间核实（不写入日志）。
- ⚠️ 启动命令参数里偶尔会被某些软件塞进令牌、密钥或带查询串的
  URL。分享前务必逐行检查命令全文，拿不准就整行打码。

### benchmark.ps1（写 `scripts\benchmark-<label>.json`，并打印到终端）

- 时间戳、最近几次**开机事件的时间与耗时**、开机时长（uptime）、
  快速启动开关、电源计划原始字符串（GUID + 名称）。
- 内存 / CPU / 进程数 / 服务数采样中位数、系统盘容量与可用、
  磁盘型号名 / 介质 / 健康 / TRIM、占用 Top 进程名、启动项**数量**
  （只数个数，不记名称与命令）。
- 保存成功时打印 JSON 的完整路径（含脚本所在目录，可能含用户名）。
  JSON 另含 label、采样数、内存/CPU min-max、磁盘总线与运行
  状态等指标字段。
- `-Compare -HtmlReport`（显式开关，默认不生成）另写单文件
  `scripts\benchmark-compare.html`：内容为上述对比指标（含时间、
  Top 进程名），无 JS、无外部资源；分享该 HTML 前同样先看一遍。

## 数据存在哪里、留多久 / Where data lives

- 日志与 JSON 都写在脚本同目录（`scripts\`）：`cleanup-log-*.txt`、
  `debloat-log-*.txt`、`startup-log-*.txt`、`startup-backup-*.json`、
  `benchmark-*.json`、`benchmark-compare.html`（显式生成时）。`scan.ps1 -Json` / `startup.ps1 -Json` 只打到
  终端，你自己重定向到文件才会落盘。
- 此外 clean/debloat/startup 执行/改动模式会向**系统还原存储**
  写入还原点（带日期描述，见各脚本节），不属于 `scripts\`
  文件、由 Windows 自行管理。日志行带时分秒前缀、文件名带
  时间戳，非管理员运行时有相应提示。
- 脚本**不自动删除或轮转**这些文件；不需要了请手动删除（备份 JSON
  在确认启动项恢复无误前别删、永不按年龄/数量清）。建议保留期
  （日志 90 天且每类留最新 10 份等）与手动清理命令见
  `docs/user-guide.md` 第 5 节。仓库 `.gitignore` 已忽略这些运行
  产物，但手动打包整个文件夹分享时它们会被一起带走，注意检查。
- `scripts\whitelist.json` 若你加过个人路径，分享仓库副本前同样
  检查一遍。
- 把报告贴给云端 AI，等于把内容发给该 AI 服务商；介意的话先打码，
  或只贴必要的节选。

Logs/JSON live next to the scripts under `scripts\` and are never
auto-deleted or rotated; delete them manually when done (keep the
startup backup until restore is verified — never prune it by age or
count). Suggested retention (logs: 90 days and the newest 10 of each
kind, etc.) and a manual prune command are in section 5 of
`docs/user-guide.en.md`. `.gitignore` covers these
artifacts, but zipping the whole folder by hand includes them — check
before sharing. Pasting a report into a cloud AI sends it to that
provider; redact first if that matters to you.

## 分享前打码指引 / Redaction checklist before sharing

发到论坛、群聊、Issue，或贴给不完全信任的 AI 之前，逐项处理
（自己的 AI 私聊可按你的信任程度取舍）：

1. **用户名与个人路径**：把 `C:\Users\<你的用户名>\` 换成
   `C:\Users\<user>\`；脚本所在目录、Steam 路径、文档 / 下载目录
   里的个人文件夹名一并检查。
2. **计算机名 / 用户名 / SID**：`startup-backup-*.json` 的
   `computer`、`user` 字段；回收站路径里的 `S-1-5-21-...` 整段打码。
3. **启动项命令全文**：路径、参数、URL 查询串逐行看；含
   token / key / password 字样或看不懂的长串，整行打码只留程序名。
   备份 JSON 本身**不要公开分享**（它为恢复而生、含命令全文；
   打码后的副本也不能用于恢复，恢复请用本地原件）。
4. **大文件名与应用清单**：大文件清单的文件名、winget 可升级清单、
   预装候选、占用 Top 进程名会暴露你装了什么、存了什么，按需删行。
5. **设备与时间**：磁盘型号、问题设备名称、电源计划自定义名、
   开机时间 / 日志时间戳、还原点时间，一般无害，介意可删。
6. **异常信息与白名单回显**：报错原文和坏白名单条目可能含完整路径，
   贴之前扫一眼。
7. 优先**节选**相关几行，而不是整份日志 / JSON；截图同样适用
   （先打码再发）。

快速批量替换示例（对**副本**操作，不要改备份原件；把
`report-copy.txt` 换成你的副本文件名。普通路径与 JSON 转义
路径 `C:\\Users\\<name>\\` 都覆盖；用户名单出现、计算机名等
仍需手动检查）：

```powershell
(Get-Content .\report-copy.txt -Raw) `
  -replace 'C:\\\\Users\\\\[^\\\\]+', 'C:\\Users\\<user>' `
  -replace 'C:\\Users\\[^\\]+', 'C:\Users\<user>' `
  -replace 'S-1-5-21-[0-9-]+', 'S-1-5-21-<redacted>' |
  Set-Content .\report-redacted.txt -Encoding UTF8
```

Before posting to a forum, group chat, issue tracker, or an AI you
don't fully trust: replace `C:\Users\<name>\` with `C:\Users\<user>\`;
redact the `computer`/`user` fields and any `S-1-5-21-...` SID;
review every startup-command line (arguments may contain tokens or
URLs — when in doubt redact the whole line, and never publish
`startup-backup-*.json` itself); trim large-file names and app/process
lists; check exception messages and whitelist echoes for paths.
Prefer sharing an excerpt over the whole log/JSON. The PowerShell
snippet above batch-replaces user paths (plain and JSON-escaped
`C:\\Users\\<name>\\` forms; rename `report-copy.txt` to your copy)
and SIDs — still eyeball the result.

## 审计方法与边界 / Method and limits

- 方法：逐脚本静态审查数据源（CIM 类、注册表键、环境变量、文件
  枚举）、输出语句与落盘文件，并全仓搜索序列号 / 命令行 / 文件
  内容 / 网络相关调用核对。问题设备不带 `DeviceID`、Top 进程不读
  命令行与路径，在源码注释与集成测试中均有断言。
- 边界：`powercfg`、`fsutil` 是 Windows 自带工具，`winget` 随 App Installer 提供（Win10 经 Microsoft Store 分发），其自身
  行为（如 winget 联系软件源时发送的请求）不在本 skill 控制内；
  本 skill 只以只读参数调用它们。开机耗时读自 Windows 诊断性能
  事件日志，只提取 `BootTime` 与事件时间两个字段。
- 已知取舍：回收站路径含 SID、备份 JSON 含计算机名 / 用户名、
  启动项输出命令全文，都是功能所需（核对清理对象、恢复校验、
  逐项确认）；本文选择如实披露 + 打码指引，而不是悄悄采集。
  若后续版本改为默认掩码显示，会在 CHANGELOG 中注明。

Method: static review of every data source, output statement, and
file written, plus repo-wide searches for serial-number, command-line,
file-content, and network calls. Limits: `powercfg`/`fsutil` are built-in Windows tools and `winget` ships with App Installer (Store-delivered on Windows 10); their own behavior is outside this skill's control, and they are invoked read-only. Known trade-offs (SID in the Recycle Bin
path, computer/user in the startup backup, full startup commands in
output) are required for verification/restore/confirmation and are
disclosed here rather than hidden.
