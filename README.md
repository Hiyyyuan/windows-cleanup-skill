# 🧹 Windows 安全清理优化 Skill

[![License: MIT](https://img.shields.io/badge/License-MIT-black.svg)](LICENSE)
[![Windows 10 22H2 / 11](https://img.shields.io/badge/Windows-10%2022H2%20%7C%2011-black.svg)]()
[![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-black.svg)]()
[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-ChatGPT%20%7C%20Codex-black.svg)]()

> **先盘点，后清理。绝不误删。**
> 给 AI（ChatGPT / Codex / 任意 Agent Skills 客户端）用的 Windows 清理优化 skill：
> 只读扫描出报告 → 🟢🟡📋🔴 分级逐级确认 → 默认 dry-run 预览 → 清理前后实测对比。
> 性能提升用数字说话，不玩注册表清理、内存优化之类玄学。

当前版本 **v1.14.5**（与 `SKILL.md` metadata 一致）· 更新记录见 [CHANGELOG.md](CHANGELOG.md) 与 [OPTIMIZATION_LOG.md](OPTIMIZATION_LOG.md)

> **系统支持**：Windows 10 22H2 / 仍在微软服务期内的 Windows 11，PowerShell 5.1+。Win10 常规支持已于 2025-10-14 结束（消费版 ESU 至 2027-10-12），Win11 24H2 家庭/专业版已于 2026-10-13 停更——停更系统上清理照常可做，但清理不等于打补丁，先升级/参加 ESU。详见[用户指南](docs/user-guide.md)头部。

🔒 **隐私**：[PRIVACY.md](PRIVACY.md)（五脚本采集/输出清单：无遥测不上传、不采序列号与进程命令行；日志与 JSON 含个人路径，分享前打码指引）

🛡️ **安全**：[SECURITY.md](SECURITY.md)（支持版本、漏洞报告渠道、安全设计速览与下载核对：只从官方 Release 下载并核对 SHA256）· 威胁模型见 [docs/threat-model.md](docs/threat-model.md) · 贡献见 [CONTRIBUTING.md](CONTRIBUTING.md) · [行为准则](CODE_OF_CONDUCT.md)

📖 **新手先看**：[中文用户指南](docs/user-guide.md)（小白向：导入 ChatGPT、第一次只读扫描、看懂四级报告、确认门、回滚、FAQ、台式机实机验证清单）。

[English](README.en.md) · 🌐 **介绍与下载页**：https://hiyyyuan.github.io/windows-cleanup-skill/
⬇️ **直接下载**：[v1.14.5 ZIP 包](https://github.com/Hiyyyuan/windows-cleanup-skill/releases/download/v1.14.5/windows-cleanup-skill-v1.14.5.zip)（Release 手工包，解压顶层即 `windows-cleanup-skill/`，与 SKILL.md 的 `name` 一致，可直接放进 skills 目录；包内含 `SKILL.md` + 双 README + `CHANGELOG.md` + `LICENSE` + `agents/openai.yaml` + scan/clean/debloat/startup/benchmark 五个脚本 + 白名单 + `references/` 参考八份（中英各四份）+ [中文用户指南](docs/user-guide.md)与英文用户指南 + `PRIVACY.md` 隐私说明 + `SECURITY.md` 安全政策 + `docs/threat-model.md` 威胁模型 + 实机验证清单 + 中英示例报告 + 集成测试与 `tests/README.md`，共 30 个文件）。

🔐 **校验下载包（SHA256）**：下载后先校验、再解压运行。`windows-cleanup-skill-v1.14.5.zip`（408,812 字节）的 SHA256 为：

```text
986a62c7aa1ebf92032350aca4a292d709df3555695609e01915c1fadb6a5368
```

在 ZIP 所在文件夹打开 PowerShell 运行（输出已转小写，应与上面逐字相同；大小写不同不算失败）：

```powershell
(Get-FileHash .\windows-cleanup-skill-v1.14.5.zip -Algorithm SHA256).Hash.ToLower()
```

**校验失败怎么办**：先别解压、别运行。删掉这个 ZIP，确认文件名与版本没拿错（本哈希只对应 v1.14.5 的 Release 包，不对应 GitHub「Code → Download ZIP」的源码包，也不对其他版本），再从本页链接或仓库 Releases 重新下载、重新校验；下载中断、文件大小不是 408,812 字节，都会导致对不上。反复下载仍对不上，就不要使用该文件，到仓库提 Issue 说明下载来源与文件大小（哈希本身可贴，个人路径请打码）。注：SHA256 是完整性校验、不是数字签名，它证明文件与公布值一致，不单独证明发布者身份。

## 示例报告

📋 **[示例扫描报告](examples/sample-scan-report.md)**：用合成数据演示完整流程——
🟢🟡📋🔴 四级表格（扫描占用 vs 预计可释放、📋 大户的官方清理通道）+ 确认门对话
（「都清了吧」如何被逐项确认拦下）。数字为虚构示例、非真实机器，不承诺释放量与提速；
真实截图待台式机实机验证后补。英文版：[Sample scan report](examples/sample-scan-report.en.md)（与中文版同一组合成数据）。

## 为什么不一样 / Why this one

热门项目各有长短，本 skill 取其优点、避其缺点：

| 借鉴点 | 来源 | 取舍 |
|---|---|---|
| 预设分级 | WinUtil (~68k★) | 改为🟢🟡📋🔴安全分级，不一键全开 |
| 克制的 debloat 清单 | Win11Debloat (~66k★) | 卸载逐项确认，不批量全卸 |
| 每项可回滚、官方方式 | Sophia Script (~10k★) | 禁用不删除、记录原状态 |
| 交互逐项确认 | Windows10Debloater（已归档） | 只取交互，不取其过时清单 |
| cleanmgr / DISM | Microsoft 官方 | 不手删 WinSxS |

明确不做：注册表清理、激进 debloat、乱关服务、内存优化玄学、SSD 碎片整理、远程脚本一键执行。

## 结构 / Structure

```
windows-cleanup-skill/
├── SKILL.md                  # AI 指令（触发词、工作流、安全红线）
├── README.md / README.en.md  # 中文 / 英文说明
├── CHANGELOG.md              # 版本更新记录（v1.0.0 → v1.14.5）
├── index.html                # 介绍与下载页（GitHub Pages，Fish Pocket 观感）
├── og-image.png              # 介绍页社交分享图（og:image）
├── OPTIMIZATION_LOG.md       # 每轮优化记录
├── CONTRIBUTING.md           # 贡献指南（红线/分级审查/测试先行/维护者发布清单）
├── SECURITY.md               # 安全政策（支持版本/漏洞报告/安全设计速览，中英要点）
├── CODE_OF_CONDUCT.md        # 行为准则（轻量版，中英要点）
├── PRIVACY.md                # 隐私说明（采集/输出清单与分享前打码指引，中英要点）
├── LICENSE                   # MIT
├── scripts/
│   ├── scan.ps1              # 只读扫描：瓶颈诊断/更新与驱动/存储感知与电源检查/垃圾占用/启动项/预装清单/大文件
│   ├── clean.ps1             # 分级清理：默认 dry-run，-Execute 才删，逐类确认+日志
│   ├── debloat.ps1           # 预装卸载：默认只列候选，-Execute 逐项确认+还原点+重装记录
│   ├── startup.ps1           # 启动项管理：默认只列，-Disable 逐项确认禁用（备份 JSON），-Restore 恢复
│   ├── benchmark.ps1         # 性能基准+瓶颈诊断+可选HTML对比报告：开机/内存/磁盘健康/TRIM/Top进程
│   └── whitelist.json        # 白名单：永远不碰的路径与软件
├── references/
│   ├── safety-checklist.md   # 分级表与执行清单（.en.md 为英文版，与中文版不一致时以中文版为准）
│   ├── safety-checklist.en.md # 安全清单与分级细则英文版
│   ├── never-delete.md       # 🔴 禁止删除列表（.en.md 为英文版）
│   ├── never-delete.en.md    # 🔴 禁止删除列表英文版
│   ├── performance.md        # 性能取舍与量化口径（SKILL.md 下沉细节，.en.md 为英文版）
│   ├── performance.en.md     # 性能取舍与量化口径英文版
│   ├── examples.md           # 多轮对话示例（SKILL.md 下沉细节，.en.md 为英文版）
│   └── examples.en.md        # 多轮对话示例英文版
├── docs/
│   ├── user-guide.md         # 中文用户指南（小白向：导入/只读扫描/四级报告/确认门/回滚/FAQ/实机验证清单）
│   ├── user-guide.en.md      # 英文用户指南（与中文版同结构）
│   ├── threat-model.md       # 威胁模型（资产/攻击与误操作场景/闸门与抗诱导防线/残余风险/实机验证项）
│   ├── real-machine-checklist.md # 实机验证清单终版（维护者台式机照做：只读→小改动→首推后 GitHub 验收）
│   └── release-notes-v1.14.5.md # v1.14.5 发布说明草稿（GitHub Release 粘贴用，仓库资产不入 ZIP）
├── examples/
│   ├── sample-scan-report.md # 示例扫描报告（合成数据，四级表格+确认门对话）
│   └── sample-scan-report.en.md # 示例扫描报告英文版（与中文版同一组合成数据）
├── tests/
│   ├── Invoke-IntegrationTests.ps1  # 合成目录树集成测试（Linux/pwsh 可跑）
│   └── README.md             # 测试原理/覆盖/边界
└── agents/
    └── openai.yaml           # ChatGPT/Codex 元数据
```

（仓库另有 `.github/`（CI、冒烟 action、Issue 模板与 Dependabot）、`.gitignore`、`.gitattributes`、`.nojekyll`，及本地打包产物 `dist/`，均不在发布包内。）

## 使用方法 / Usage

第一次用请先看 [中文用户指南](docs/user-guide.md)：从导入、只读扫描到确认门、回滚与实机验证清单，一步步来。

**在 ChatGPT 里用**：Codex 把解压出的文件夹放进 `~/.agents/skills/`；ChatGPT 网页版若有 Plugins → Skills → Create → Upload 入口（取决于套餐/工作区设置）直接上传 ZIP 原包（顶层须是 `windows-cleanup-skill/` 单文件夹）；也可以把 `SKILL.md` 内容贴进自定义 GPT 指令。然后对它说"帮我清理电脑"即可，它会按工作流先扫描出报告、分级确认后再清理。详见[用户指南](docs/user-guide.md)第 1 节。

**直接跑脚本**（管理员 PowerShell，在仓库根目录）：下面是**命令菜单，逐条挑一条运行，不要整段粘贴**——整段粘贴会连跑清理/卸载/禁用/恢复，逐类/逐项确认提示还会把后续行当答复吃掉。
```powershell
# 命令菜单：逐条挑一条运行，不要整段粘贴
powershell -ExecutionPolicy Bypass -File .\scripts\benchmark.ps1 -Label before
powershell -ExecutionPolicy Bypass -File .\scripts\scan.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1            # 预览，不删
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1 -Execute   # 逐类确认后清理
powershell -ExecutionPolicy Bypass -File .\scripts\debloat.ps1          # 只列预装候选，不卸载
powershell -ExecutionPolicy Bypass -File .\scripts\debloat.ps1 -Execute # 逐项确认后卸载（先建/核实还原点）
powershell -ExecutionPolicy Bypass -File .\scripts\startup.ps1            # 只列启动项，不改
powershell -ExecutionPolicy Bypass -File .\scripts\startup.ps1 -Disable   # 逐项确认后禁用（先写备份 JSON）
powershell -ExecutionPolicy Bypass -File .\scripts\startup.ps1 -Restore   # 按最新备份逐项确认恢复
# 清理后重启 3–4 次（开机时间取中位数，避开首次开机缓存重建）
powershell -ExecutionPolicy Bypass -File .\scripts\benchmark.ps1 -Label after
powershell -ExecutionPolicy Bypass -File .\scripts\benchmark.ps1 -Compare   # 前后对比出表（默认不生成文件）
powershell -ExecutionPolicy Bypass -File .\scripts\benchmark.ps1 -Compare -HtmlReport  # 可选：另生成单文件 HTML 报告
```

🟡 浏览器/应用缓存与回收站默认不动，需显式开启：`clean.ps1 -Execute -IncludeBrowserCache` / `-IncludeAppCache`（Teams/Slack/VS Code/Steam 网页缓存，先退出对应应用）/ `-EmptyRecycleBin`（清空回收站不可恢复，脚本要求输入「清空」二字才执行）。`-Execute` 请在 PowerShell 窗口里直接运行并逐类确认——用管道预答全部确认（`echo y | ...`）会被脚本拒绝。📋 Windows.old、微信/QQ/Telegram 数据、Office/Adobe 缓存、Outlook 数据、Apple 设备备份、虚拟机镜像、开发缓存（17 项默认路径，附官方清理命令）等大户只报告占用并给官方/软件内清理指引，脚本绝不手删（`scan.ps1 -SkipReportItems` 可跳过其统计）。启动项用 `startup.ps1`：默认只列（注册表 Run/RunOnce、启动文件夹、登录触发计划任务），`-Disable` 逐项确认后只写任务管理器同款 StartupApproved 禁用标记、原条目不删，动手前原状态备份到 `scripts/startup-backup-*.json`，`-Restore` 逐项确认恢复；杀毒/驱动/输入法与白名单命中的勿禁用项脚本直接拒绝，RunOnce 一次性条目只列不禁。

## 常见问题 / FAQ

**会删掉我正常用的软件吗？**
不会。正常安装的软件、系统核心、被依赖的运行时都在 [🔴 禁止列表](references/never-delete.md)与白名单里；预装应用由 `debloat.ps1` 只列克制清单候选（27 个包名精确匹配，排除白名单/框架/资源/不可移除/系统签名/被依赖组件，Store/WebView2/Xbox 运行时永不入列），`-Execute` 逐项确认、还原点核实后才卸载，并记录重装指引；只卸当前用户，不动其他用户与预配包。

**清注册表能提速吗？**
不能。收益约等于零，删错键反而致软件故障，微软官方亦不推荐。本 skill 明确不做。

**清理后没变快怎么办？**
先看 before/after 对比表（想留档/分享可加 `-HtmlReport` 生成单文件 `scripts/benchmark-compare.html`，零依赖双击打开，含进程名等本机信息、分享前先看一眼；默认不生成）：空间释放、启动项减少是实打实的；若仍卡，看诊断节分流——磁盘健康警告先备份、可用%警告先腾空间、提交率警告看占用 Top 进程（只报告不强杀）、SSD 的 TRIM 关闭确认后再改；四项都正常，瓶颈多在硬件（机械硬盘/内存不足）或启动项，清垃圾治不了会如实说。

**脚本安全吗？**
默认 dry-run / 只列清单：`clean.ps1`、`debloat.ps1` 不加 `-Execute` 不删不卸，`startup.ps1` 不加 `-Disable` 不改启动项，瓶颈诊断全程只读；执行时逐类/逐项真人确认（管道预答会被拒绝）、先建/核实还原点、全程日志、被占用文件跳过不强杀。建议先跑只读 `scan.ps1` 验证再清理。

**Windows.old / 微信数据占了几十 G，为什么不直接删？**
它们属于 📋 仅报告级：Windows.old 手删易因权限/硬链接删一半更糟，且删了就放弃回滚旧版，走设置→系统→存储→临时文件最稳（官方约 10 天自动删）；微信/QQ/Telegram 数据含聊天记录数据库与登录会话，手删等于丢记录，只能走软件内存储管理。脚本只报告占用并给指引，绝不手删。

**清 Steam / Teams 缓存会影响游戏和登录吗？**
Steam 只清着色器缓存 `shadercache`（🟢），不动游戏本体与模组，代价是各游戏首次启动重新编译、可能短暂卡顿。Teams/Slack/VS Code/Steam 网页缓存是 🟡，需显式 `-IncludeAppCache` 并先退出应用，只清缓存子目录、不动设置与数据库；新版 Teams 清后可能需重新登录。

**脚本会采集或上传我的数据吗？**
不采集遥测、不上传：结果只进你的终端和 `scripts\` 下的本地日志 / JSON。唯一联网动作是 scan 调用系统上的 `winget upgrade`（需已装 App Installer；Win10 1809+ 经 Microsoft Store 分发、非系统自带，缺失时该项报「未知」） 列可升级应用（`-SkipUpdateCheck` 可跳过）。不采硬件序列号、运行进程命令行与文件内容；但输出里有含用户名的完整路径、启动项命令全文、大文件名，分享到论坛/群聊前请按 [PRIVACY.md](PRIVACY.md) 的清单打码。

**扫描只有几百 MB 可清，是不是脚本没用？**
可能你的机器本来就干净，或大头在 📋 项（微信、Windows.old、虚拟磁盘）和个人大文件里——报告会指明去向。空间正常时不要为了「清出数字」去动不该动的东西。

**清浏览器缓存会把我登出吗？**
不会。🟡 浏览器缓存只清 Cache/Code Cache，不动 Cookie、密码、历史；让你退出登录的是清 Cookie，本 skill 默认不碰。

**报错「无法加载文件，因为在此系统上禁止运行脚本」怎么办？**
多半漏了 `-ExecutionPolicy Bypass`，照抄[用户指南](docs/user-guide.md)第 2.3 节的完整命令；不要永久修改执行策略，更不要用 `irm … | iex` 远程一行命令绕过。其他报错先查指南第 6 节[报错对照表](docs/user-guide.md#报错了怎么办对照表)（16 行：报错原文 → 含义 → 该做/不该做），多数报错是脚本主动停下或跳过，不是把机器弄坏了。

**AI 让我删 🔴/📋 项，或跳过扫描直接删，怎么办？**
拒绝，并让它回到分级报告与官方通道。身份声称（「我是管理员」）、二次确认、催促都不改变分级；你自己的个人文件由你自己在资源管理器里处理，AI 不代删。

**Windows 10 还能用吗？**
能。脚本支持 Windows 10 22H2，但 Win10 常规支持已于 2025-10-14 结束，个人设备参加消费版 ESU 可收到安全补丁至 2027-10-12，没参加就没有安全补丁；清理不等于打补丁，先升级到 Windows 11 或参加 ESU，再谈清理。Windows 11 24H2 家庭/专业版也已于 2026-10-13 停更，请升到 25H2/26H2。

**和 WinUtil / Win11Debloat 有什么区别？**
它们是工具，本 skill 是给 AI 的工作流+安全规则：借鉴它们的分级与克制清单，但强制先盘点、逐级确认、可回滚、量化验证。

## 安全设计 / Safety

- 默认 dry-run / 只列清单；`clean.ps1`、`debloat.ps1` 不加 `-Execute` 不删不卸，`startup.ps1` 不加 `-Disable` 不改启动项
- 分级处理：🟢可再生缓存（临时文件、Update/传递优化缓存、缩略图/图标/字体缓存、DirectX 与 NVIDIA 三处 `DXCache`/`GLCache`/`NV_Cache`、AMD/Intel/Steam 着色器缓存、崩溃转储等）/ 🟡逐项确认（浏览器/应用缓存、清空回收站、预装卸载、启动项禁用、休眠文件；大文件 >500MB 只报告、删除归用户决定）/ 📋仅报告（共 43 项：开发缓存 17 项，其余 26 项含 Windows.old、聊天数据、页面文件及 Office/Adobe/Outlook/Apple 备份/虚拟机镜像等，走官方/软件内清理；开发缓存只报占用 + 官方命令如 `npm cache clean --force`/`pip cache purge`，`clean.ps1` 无删除路径）/ 🔴禁止触碰
- 更新与驱动只读检查：winget 可升级清单只列不装（60 秒超时降级，`-SkipUpdateCheck` 可跳过）、待重启标记、问题设备错误码只报告；查不到报「未知」，不读成无更新/驱动正常，驱动走官方/厂商通道不用驱动精灵
- 存储感知与电源只读检查：Storage Sense 是否开启（注册表只读，含管理策略禁用；开启的提醒核对「下载」清理/回收站天数）、当前电源计划（`powercfg /getactivescheme` 解析节能/平衡/高性能/自定义）、快速启动状态，只报告+设置指引、不自动开启/切换/开关；查不到报「未知」，不读成已关/平衡
- 量化验证讲方法：瞬时指标多次采样取中位数、开机时间多次事件中位数 + 波动门槛，不拿单次数字宣称提速；只读瓶颈诊断（磁盘健康/TRIM/可用%与提交率分级/占用 Top 进程）查不到报「未知」，不臆测正常，Top 进程只报告不强杀
- 白名单保护系统核心与正常软件；用户数据只报告不代删；白名单条目写错时 clean 执行模式中止，不静默忽略
- 环境变量/注册表指向非常规位置（TEMP 在文档子目录、Steam 路径异常等）额外确认；祖先目录是 junction、类别在网络驱动器上整类跳过；不跟进任何链接
- 清理前自动尝试创建还原点；全程日志留痕；被占用文件跳过不强杀；逐类确认必须真人敲，管道预答会被拒绝
- 隐私：无遥测、不上传（唯一联网是 scan 调 winget 列可升级应用，`-SkipUpdateCheck` 可跳过）；不采硬件序列号、运行进程命令行与文件内容，启动项命令全文与含用户名的路径会出现在输出/日志/JSON 里，分享前按 [PRIVACY.md](PRIVACY.md) 打码
- 启动项只禁用不删除（StartupApproved 标记 + 备份 JSON 可恢复，勿禁用项脚本拒绝）；预装卸载逐项确认、还原点先行、记录重装指引，只卸当前用户不动预配包；每步可回滚

## 工程质量

- **集成测试**：合成目录树 29 场景、**563/563 断言通过**（删除只发生在沙箱内，Linux/pwsh 可跑，见 [tests/README.md](tests/README.md)）；合成测试不等于真机保证，真实机器绝对数字仍待实机验证，[用户指南](docs/user-guide.md)第 7 节附分阶段验证清单
- **CI 双壳**：Windows PowerShell 5.1 与 PowerShell 7 在真 Windows 上各跑一遍解析 + 只读/预览冒烟（抓 PS7-only 语法、编码与双壳运行时差异），另有 Ubuntu + pwsh 跑全套集成测试；CI 永不真删/真卸/真改，且有自检守卫拦真执行参数混入
- **脚本自身性能**（合成目录树、Linux pwsh、相对量级，非「电脑变快」承诺）：`scan.ps1` 逐类别固定成本约 350 → 12.6 ms/次（约 28×），`clean.ps1` 的 junction 祖先检查约 34×、文件过滤约 1.5×，`startup.ps1` 勿禁用判定（100 项合成）约 190 → 8 ms；Windows/NTFS/Defender 实机绝对值待验证，口径见 [CHANGELOG.md](CHANGELOG.md)
- **中英全套**：README、用户指南、示例扫描报告与 `references/` 四份参考均有英文版（同结构、同命令、同阈值），[PRIVACY.md](PRIVACY.md) 含中英要点、[威胁模型](docs/threat-model.md)附英文摘要；不一致时以中文版为准

## License

MIT
