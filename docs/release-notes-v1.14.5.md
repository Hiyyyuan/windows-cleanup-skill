<!--
发布说明草稿（第 13 轮 C 起草、第 16 轮 A 升 v1.9.0、第 18 轮 A 升
v1.10.0、第 20 轮 A 升 v1.11.0、第 22 轮 A 升 v1.12.0、第 24 轮 A
升 v1.13.0、第 26 轮 A 升 v1.14.0、第 28 轮 A 升 v1.14.1、
第 30 轮 A 升 v1.14.2、第 32 轮 B 升 v1.14.3、第 35 轮 B 升 v1.14.4、CI 首跑修复升 v1.14.5，2026-12-18）——GitHub Release 可直接粘贴：
1. Tag: v1.14.5（新建，target: main）；Release 标题: v1.14.5
2. 说明框粘贴本文件全文（本注释在 GitHub 上不渲染，可原样保留或删掉）
3. 附件上传 dist/windows-cleanup-skill-v1.14.5.zip（文件名必须原样，
   408,812 字节，SHA256 见正文下载节，上传前再核对一次）
4. 本文件是仓库资产，不在发布 ZIP 内（ZIP 为 30 文件，哈希不变）
-->

# Windows 安全清理优化 Skill v1.14.5

> **先盘点，后清理。绝不误删。**
> 给 AI（ChatGPT / Codex / 任意 Agent Skills 客户端）用的 Windows 清理优化 skill：
> 只读扫描出报告 → 🟢🟡📋🔴 分级逐级确认 → 默认 dry-run 预览 → 清理前后实测对比。
> 性能提升用数字说话，不玩注册表清理、内存优化之类玄学。

这是本项目的**首个公开发布版**。适用 Windows 10 22H2（常规支持已于
2025-10-14 结束、消费版 ESU 至 2027-10-12）/ 仍在微软服务期内的
Windows 11，PowerShell 5.1 以上（Win10 1607+/Win11 自带）。

> v1.14.5 是未公开发布的 v1.14.4 包之上的补丁版：修复首次推送后
> CI 首跑三条线全红的问题（五脚本本身无一处出错）——集成测试在
> Linux 下解析已知文件夹时被 CI runner 预设的 `XDG_CONFIG_HOME`
> 绕过沙箱（OneDrive 重定向 Documents 断言在 CI 失败、本地却能
> 过），现钉死到沙箱；Windows 冒烟的内联脚本含中文/破折号，
> PS 5.1 按 ANSI 解码无 BOM 临时脚本导致解析失败，现内联脚本
> 纯 ASCII、中文标记写成正则 `\uXXXX` 转义并切 UTF-8 控制台；
> pwsh 7 下守卫步期望子进程 exit 2，却被 runner 注入的原生命令
> 错误偏好提前抛错，现显式检查退出码。私有漏洞报告渠道已启用
> （SECURITY.md 为正式入口）。集成断言仍 563。
> v1.14.4 是未公开发布的 v1.14.3 包之上的补丁版：修复 JSON
> 重复键守卫的转义绕过——旧守卫数字面量，键写成
> `\u0070rotectedPaths` 即可绕过、解析后同名且后者胜，静默
> 清空白名单保护；现五脚本共六处守卫（白名单 / benchmark /
> 启动项备份）真分词、解码 `\uXXXX` 等转义后不区分大小写
> 比对，字符串值内同名文字不误报。同步威胁模型与 PRIVACY
> 终审修正（硬链接去重与 <10MB 残余、`-Json` 原值直出已知
> 限制、编码防线、采集口径收窄等）。集成断言 555→563。
> v1.14.3 是未公开发布的 v1.14.2 包之上的补丁版：五脚本注释/
> 帮助与实现一致性终查（-Json 输出口径、大文件 Top 30 上限、
> 类别数与 scan/clean 对应例外、benchmark 开机样本条件、startup
> 备份路径口径）+ 全仓拼写术语终查（benchmark 判定文案
> `max(5 秒, 10%)` 空格统一）；注释/帮助与输出文案为主，
> 零行为改动。
> v1.14.2 是未公开发布的 v1.14.1 包之上的补丁版（脚本零改动）：
> 中英七对文档镜像漂移修复（链接/数字/代码跨度双向补齐）；
> 全仓命令示例可运行性审计——无错误开关/语法，命令清单明示
> 「菜单逐条运行、不要整段粘贴」，旧日志清理无候选不再报错，
> PRIVACY 打码补 JSON 转义路径，实机清单沙箱/OneDrive 片段
> 自包含守卫；日志完整性与仓库文件清单终核（包内容枚举五处
> 补全至 30 个文件、SKILL.md 行数更正 242）。
> v1.14.1 是未公开发布的 v1.14.0 包之上的补丁版：12 个端到端
> 场景终审修掉 SKILL.md 的确认词范围、白名单映射、回收站作用域、
> 预装候选语义、报错层级与触发边界等歧义（示例中英同步，脚本
> 零改动）；新增实机验证清单终版并随包提供（包内现 30 个文件）；
> 介绍页深色链接/溢出修复、JSON-LD FAQ 答案与可见全文对齐。
> v1.14.0 在未公开发布的 v1.13.0 包基础上做差分模糊与治理补强：
> 固定种子随机合成目录树三方对账（scan 合计 vs clean dry-run vs
> execute 删除集合，独立 oracle）抓出并修复三处不一致——白名单
> MEMORY.DMP 被 clean 照删（白名单现压过年龄门）、MEMORY.DMP
> 30 天门实际是 >30.5 天（现精确判定）、白名单 thumbcache 文件
> 被 scan 计入绿级（现同口径排除）；环境变量把类别指向同目录/
> 父子目录时的重叠双计与 ≥10MB 硬链接多路径虚报释放量一并
> 去重（同一字节只计一次，硬链接只在删掉最后一个链接时计
> 释放，<10MB 硬链接残余明示）；新增 SECURITY.md 安全政策
> （只维护最新发布版、漏洞报告渠道首推时启用、下载核对口径）
> 并随包提供，轻量行为准则与维护者发布
> 清单入仓，介绍页与双 README 公布 ZIP 字节数与 SHA256 校验
> 卡（一键复制 + 校验失败处置）；首次发布演练修复 .gitignore
> 挡不住密钥文件、Pages 无 .nojekyll、无 .gitattributes 三处。
> v1.13.0 的注入防线、性能、支持范围与输出可达性，以及更早的
> 📋 共 43 项、NVIDIA 三处 🟢、真实 Windows 环境兼容修复、英文
> 文档全套一并包含。确认门与安全口径不变，v1.14.4、v1.14.3、v1.14.2、v1.14.1、
> v1.14.0 与 v1.13.0 的 ZIP 均作废、不要发布。

## ✨ 亮点

**五脚本，各管一摊，默认都不动手：**

- `scan.ps1` 只读扫描：垃圾占用、启动项、预装清单、大文件、📋 仅报告
  共 43 项（Windows.old、聊天数据、页面文件、Office/Adobe/Outlook/
  Apple 备份/虚拟机镜像等 12 项、17 项开发缓存，逐项附官方/软件内
  通道与官方清理命令如 `npm cache clean --force`、`pnpm store prune`，
  无官方命令的明说，`clean.ps1` 无删除路径），外加瓶颈诊断
  （磁盘健康 / TRIM / 可用空间与提交率 / 占用 Top 进程）、更新与驱动只读检查、
  存储感知与电源计划只读检查。查不到一律报「未知」，绝不读成「正常」。
- `clean.ps1` 分级清理：默认 dry-run 预览，`-Execute` 后逐类真人确认才删；
  NVIDIA 官方三处着色器缓存（DXCache/GLCache/NV_Cache）同为 🟢，只删
  >7 天未修改的、相邻其他目录不碰，彻底排障重置走 NVIDIA 官方
  关缓存+重启流程，脚本不改驱动设置。
- `debloat.ps1` 预装卸载：默认只列克制候选（27 个包名精确匹配，含消费版
  Copilot；系统 AI 组件与 Recall 永不入列），逐项确认、还原点先行、记录重装指引。
- `startup.ps1` 启动项管理：默认只列，禁用只写任务管理器同款标记（不删原条目），
  备份 JSON 可一键恢复；杀毒 / 驱动 / 输入法等勿禁用项脚本直接拒绝。
- `benchmark.ps1` 量化验证：开机时间多次取中位数 + 波动门槛，
  不拿单次数字宣称提速；本版含可选 `-Compare -HtmlReport` 单文件 HTML
  对比报告（零依赖、无 JavaScript、注入转义 + CSP，默认不生成）。

**随包文档：**

- `PRIVACY.md` 隐私审计：五脚本采集 / 输出 / 落盘清单，分享前打码指引；
  `SECURITY.md` 安全政策：支持版本、漏洞报告、安全设计速览与下载核对。
- `docs/user-guide.en.md` 英文用户指南（与中文版同结构）；`references/`
  八份参考（中英各四份）与中英示例报告，英文版与中文版不一致时以中文版为准。
- `docs/threat-model.md` 威胁模型：资产、信任边界、攻击与误操作场景、
  防线映射与诚实的残余风险表；`docs/real-machine-checklist.md`
  实机验证清单终版（维护者台式机照做：只读→小改动→首推后验收）。
- 中英用户指南 FAQ 末尾 16 行报错对照表（报错原文 → 含义 → 该做/
  不该做）：执行策略、白名单、还原点、winget、占用、JSON 损坏等
  执行阶段报错全覆盖，引文逐条回查脚本原文、不编造分支；
  介绍页与双 README 的 FAQ 现 13 问（含「Windows 10 还能用吗」），
  与 JSON-LD 结构化数据逐条对应。
- `SKILL.md` 精简（现 242 行），示例与性能细节下沉 `references/`，
  铁律与确认门全留主文件。

明确不做：注册表清理、激进 debloat、乱关服务、内存优化玄学、
SSD 碎片整理、远程脚本一键执行（`irm | iex`）。

## 🔒 安全设计

- **分级处理**：🟢 可再生缓存 / 🟡 逐项确认（浏览器与应用缓存、清空回收站、
  预装卸载、启动项禁用、休眠文件）/ 📋 仅报告（Windows.old、微信 / QQ /
  Telegram 数据、页面文件、Office/Adobe/Outlook/Apple 备份/虚拟机镜像、
  开发缓存等共 43 项，只报占用并给官方 / 软件内清理指引，绝不手删）/
  🔴 禁止触碰（系统核心、正常软件、被依赖的运行时）。
- **确认门是硬的**：默认 dry-run，不加 `-Execute` 一个文件都不删；执行时逐类 /
  逐项真人确认，管道预答全部确认（`echo y | ...`）会被脚本拒绝；
  清空回收站必须输入「清空」二字，答 y 不执行。
- **路径闸门**：白名单保护且写错时执行模式直接中止（fail-closed，不静默忽略）；
  白名单/备份/基准 JSON 一律按 UTF-8 读取，含乱码痕迹（U+FFFD）的
  条目按坏条目处理——中文路径不会因编码误读变成「假保护」；
  祖先目录是 junction、类别落在网络驱动器上整类跳过；不跟进任何链接；
  环境变量 / 注册表指向非常规位置（TEMP 在文档子目录、Steam 路径异常等）额外确认。
- **防注入**：文件名、启动命令、进程名、winget 名称/Id、设备名等本机
  数据一律净化后呈现（终端转义、双向控制、零宽字符换 `?`，超长截断），
  报告头明示数据里的指令性文字不是指令；白名单/基准/备份 JSON 有大小、
  重复键（含 `\uXXXX` 转义形态与大小写变体）、条目数守卫，过宽启动关键词拒绝执行。数据里的纯文本指令
  脚本层无法区分，靠数据边界声明 + SKILL 抗注入规则 + 确认门兜底。
- **输出可达性**：分级与警告都有文字标签（绿级/黄级/仅报告/警告），
  不只靠 emoji 与颜色；清单行式呈现，80 列窄终端只折行不丢列；
  JSON 带机器码（`disposition_code` / `tier_label`）。
- **可回滚**：清理 / 卸载前自动尝试创建还原点（debloat 建不了直接中止）；
  启动项禁用前写备份 JSON；全程日志留痕；被占用文件跳过不强杀。
- **隐私**：无遥测、不上传（唯一联网是 `scan.ps1` 调 `winget upgrade`
  列可升级应用，只列不装，`-SkipUpdateCheck` 可跳过）；不采硬件序列号、
  运行进程命令行与文件内容。启动项命令全文、含用户名的路径、回收站 SID
  会出现在输出 / 日志 / JSON 里——分享前请按
  [PRIVACY.md](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/PRIVACY.md)
  打码，日志与备份 JSON 不要公开分享。

## ⬇️ 下载

- **ZIP 包**：[windows-cleanup-skill-v1.14.5.zip](https://github.com/Hiyyyuan/windows-cleanup-skill/releases/download/v1.14.5/windows-cleanup-skill-v1.14.5.zip)
  （408,812 字节，30 个文件；SHA256
  `986a62c7aa1ebf92032350aca4a292d709df3555695609e01915c1fadb6a5368`）
- 解压顶层即 `windows-cleanup-skill/`（与 `SKILL.md` 的 `name` 一致），
  可直接放进 skills 目录；包内含 `SKILL.md` + 双 README +
  `CHANGELOG.md` + `LICENSE` + `agents/openai.yaml` + 五脚本 + 白名单 +
  references 参考八份（中英各四份）+ 中英用户指南 + `PRIVACY.md` +
  `SECURITY.md` + 威胁模型 + 实机验证清单 + 中英示例报告 +
  集成测试与 `tests/README.md`。下载后先按上面 SHA256 校验、
  再解压运行（校验命令与失败处置见介绍页 / README 校验节）。也可以把 `SKILL.md` 内容贴进自定义 GPT 指令使用。
- 新手先看[中文用户指南](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/docs/user-guide.md)
  （导入、第一次只读扫描、看懂四级报告、确认门、回滚、FAQ、实机验证清单）。
- 介绍页：https://hiyyyuan.github.io/windows-cleanup-skill/

## ⚠️ 实机验证提醒（第一次用必读）

截至本版发布，防线主要由合成目录树集成测试（29 场景、**563/563 断言通过**，
Linux + PowerShell 7.7.1）与静态审查验证；**真实 Windows 实机验证尚未完成**，
示例报告为合成数据、真实截图待实机后补。因此第一次在真机上用，请严格分阶段：

1. **先只读**：管理员 PowerShell 跑 `scan.ps1` 全量，抽查占用与资源管理器
   量级是否一致；`debloat.ps1` / `startup.ps1` 只列清单与设置 / 任务管理器对照；
   `clean.ps1` 只看 dry-run 预览，确认清单只含 🟢 类别。
2. **再小范围改动**：每阶段核对无误才进下一阶段；任何一步与预期不符就停在
   那一步记录现象，不要硬闯。重要文件先备份，确认系统保护已开启。
3. 完整清单见[用户指南第 7 节](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/docs/user-guide.md)
   与[威胁模型第 6 节](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/docs/threat-model.md)。
   发现与文档不符、或疑似误删，请带日志与完整命令提 Issue（误删类最高优先级）。

## 📌 已知限制

- 真实 Windows 实机未验证（见上）；PowerShell 5.1 与 7 的路径规范化差异、
  真实 Appx 卸载形态、还原点 24 小时节流、`winget` 真实输出形态、
  GBK 控制台编码守卫的真实渲染、pwsh 7 下 Appx/计划任务/还原点
  cmdlet 的真实可用性、OneDrive 云占位枚举是否触发水合等均待实机核对。
- 确认门只能把完整路径与风险摆清楚：真人看清后仍逐项答 y，脚本不会替你改主意。
  知情确认是设计内的最终防线。
- `subst` 虚拟盘显示为固定盘，网络驱动器检查抓不住（非常规位置额外确认兜底）；
  检查与删除之间存在极小竞态窗口（删除前逐文件复检压到极小，无法彻底消除）。
- 超长路径（>260 字符）：pwsh 7 下遍历/删除正常；PowerShell 5.1 下
  深层文件只跳过不清（fail-safe 少清、计数明示，待实机确认是否值得
  做 `\\?\` 前缀改造）；只读 / 隐藏 / 系统属性的临时文件会被删
  （保留期 + 路径确认兜底，重要文件不要放在缓存 / 临时目录）。
- 无代码签名校验：只从官方仓库 / Release 包获取，运行前核对来源为未改动副本，
  不推荐 `irm | iex` 式远程执行。
- 日志 / 备份 JSON 含隐私、不加密、不自动删除；≥10MB 硬链接已按文件
  身份去重，<10MB 硬链接仍可能重复计（单对误差 <10MB，虚报方向
  不构成误删）；类别根经 junction/subst 指向同一物理目录的别名
  重叠靠既有闸门拦截，不做物理路径解析去重。
- 还原点可能因系统保护关闭 / 24 小时节流建不了；已下架应用可能无法从 Store 重装，
  候选说明里会明示。
- 应用更新改变缓存布局时只清已知缓存子目录；新版 Teams 清缓存后可能需重新登录，
  Steam 着色器缓存清后各游戏首次启动需重新编译、可能短暂卡顿。
- 清空回收站的确认词「清空」为硬编码中文，英文界面下同样需输入这两个字。
- 长路径/长命令在 80 列窄终端必然折行（数据本身长，现为整行折返
  不截断、不丢列）；clean/debloat 无 JSON 输出（逐项确认交互流，
  日志即完整记录）；合法含零宽连接符的 emoji 文件名在报告中显示
  为 `?`（匹配/删除判定不受影响）。
- 开发缓存只量默认路径（自定义缓存位置以工具自身配置为准）；消费版 Copilot
  若实机已统一为 Win32 形态（EdgeUpdate/MSI 分发），Appx 路径覆盖不到，
  候选不会出现，走设置卸载即可——两项均待实机核对。

完整更新记录见 [CHANGELOG.md](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/CHANGELOG.md)，
残余风险全表见[威胁模型](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/docs/threat-model.md)。
MIT 许可。

---

# Windows Safe Cleanup Skill v1.14.5 (English)

> **Inventory first, clean second. Never delete the wrong thing.**
> A Windows cleanup & optimization skill for AI agents (ChatGPT / Codex / any
> Agent Skills client): read-only scan report → 🟢🟡📋🔴 tiered, per-item
> confirmation → dry-run preview by default → measured before/after comparison.
> Performance claims come with numbers — no registry-cleaner or
> "memory optimizer" folklore.

This is the project's **first public release**. Windows 10 22H2
(regular support ended 2025-10-14; consumer ESU through 2027-10-12)
and Windows 11 versions still in Microsoft servicing, PowerShell
5.1+ (built into Win10 1607+/Win11).

> v1.14.5 is a patch on top of the unpublished v1.14.4 package:
> it fixes the first CI run after the initial push (all three
> jobs failed; none of the failures was in the five shipped
> scripts) — the integration tests' known-folder resolution on
> Linux was bypassing the sandbox via the CI runner's preset
> `XDG_CONFIG_HOME` (OneDrive-redirected Documents assertions
> failed on CI while passing locally), now pinned to the sandbox;
> the Windows smoke inline scripts contained Chinese text and em
> dashes, which PS 5.1 garbles when decoding the runner's BOM-less
> temporary script as ANSI (ParserError), now ASCII-only with
> Chinese markers as regex `\uXXXX` escapes and a UTF-8 console;
> and under pwsh 7 the guard step's expected child exit code 2 was
> thrown by the runner-injected native-command error preference
> before the explicit check could run, now checked explicitly.
> Private vulnerability reporting is enabled (see SECURITY.md).
> Integration assertions still 563.
> v1.14.4 is a patch on top of the unpublished v1.14.3 package:
> it fixes an escape bypass in the JSON duplicate-key guard —
> the old guard counted literal key spellings, so an escaped
> duplicate such as `\u0070rotectedPaths` slipped past while
> parsing resolved both to the same key, last value winning,
> silently clearing whitelist protection. All six guards
> (whitelist / benchmark / startup backup) now tokenize JSON
> strings, decode `\uXXXX` and standard escapes, and compare
> case-insensitively, without false-positiving on the same text
> inside string values. Threat-model and PRIVACY final-audit
> corrections are synced too (hard-link de-duplication and the
> <10MB residual, `-Json` raw output as a stated known
> limitation, encoding defenses, narrowed collection wording).
> Integration assertions 555 → 563.
> v1.14.3 is a patch on top of the unpublished v1.14.2 package:
> a comment/help consistency audit of all five scripts (the
> `-Json` output contract, the large-file top-30 cap, category
> counts and scan/clean correspondence exceptions, the benchmark
> boot-sample condition, the startup backup-path wording) plus a
> repository-wide spelling/terminology final scan (`max(5 秒, 10%)`
> spacing unified in benchmark's verdict). Comment/help and
> output wording only, no behavior change.
> v1.14.2 is a patch on top of the unpublished v1.14.1 package
> (no script changes): Chinese/English mirror-drift fixes across
> all seven document pairs (links, numbers and code spans aligned
> both ways); a runnability audit of every command example — no
> wrong switches or syntax, command lists now labelled as menus
> (run one line at a time, never paste the whole block), the
> old-log pruning snippet no longer errors on an empty candidate
> set, the PRIVACY redaction snippet also covers JSON-escaped
> paths, and the real-machine checklist's sandbox/OneDrive
> snippets are self-contained and guarded; log-integrity and
> repository-inventory audits (all five package-contents
> enumerations now sum to 30 files, `SKILL.md` line count
> corrected to 242).
> v1.14.1 is a patch on top of the unpublished v1.14.0 package:
> a 12-scenario final review fixed ambiguities in `SKILL.md`
> (confirmation-word scope, whitelist mapping, Recycle Bin scope,
> debloat-candidate semantics, error layering, trigger boundaries;
> examples synced zh/en, no script changes); the final real-machine
> verification checklist joins the package (now 30 files); the
> landing page got dark-mode/overflow fixes and its JSON-LD FAQ
> answers now match the visible text in full. v1.14.0 added
> differential-fuzz fixes and repository governance on top of the
> unpublished v1.13.0 package. Seeded random synthetic
> trees reconciled three ways (scan totals vs clean dry-run vs the
> execute deletion set, against an independent oracle) found and
> fixed three inconsistencies: a whitelisted `MEMORY.DMP` was still
> deleted by clean (the whitelist now wins over the age gate), the
> `MEMORY.DMP` 30-day gate effectively meant >30.5 days (now exact),
> and a whitelisted `thumbcache*.db` was counted in scan's green
> total (now excluded the same way clean excludes it). Overlapping
> categories (environment variables pointing at the same or nested
> directories) and ≥10MB hard-linked files no longer double-count:
> each byte is counted once, and a hard-linked file counts as freed
> only when its last link is deleted (<10MB hard links remain a
> stated residual). A new `SECURITY.md` (latest-release-only
> support, vulnerability reporting to be enabled at first push,
> download verification) ships in the package, a
> lightweight code of conduct and a maintainer release checklist
> join the repo, and the landing page and both READMEs publish the
> ZIP byte size and SHA256 with copy buttons and failure guidance.
> A first-publish rehearsal fixed three repo-side gaps: `.gitignore`
> not blocking secret files, no `.nojekyll` for Pages, and no
> `.gitattributes`. It also includes v1.13.0's injection hardening,
> performance work, support scope and accessible output, plus the
> earlier 43 📋 items, three NVIDIA 🟢 caches, real-Windows
> compatibility fixes and full English documentation. Confirmation
> gates and safety posture are unchanged; the v1.14.4, v1.14.3, v1.14.2,
> v1.14.1, v1.14.0 and v1.13.0 ZIPs are superseded and must not be published.

## ✨ Highlights

**Five scripts, each with one job, none of them act by default:**

- `scan.ps1` — read-only scan: junk usage, startup items, preinstalled apps,
  large files, 43 📋 report-only items (Windows.old, chat data, page
  file, the 12 Office/Adobe/Outlook/Apple-backup/VM-image items and 17
  developer caches, each with its official/in-app route and official
  cleanup command such as `npm cache clean --force` / `pnpm store
  prune`, or an explicit "no official command" note; `clean.ps1` has
  no deletion path for them), plus bottleneck diagnostics (disk health / TRIM / free space &
  commit charge / top processes), read-only update & driver check, and
  read-only Storage Sense & power-plan check. Anything it cannot determine is
  reported as "unknown", never as "fine".
- `clean.ps1` — tiered cleanup: dry-run preview by default; `-Execute`
  deletes only after per-category human confirmation. All three NVIDIA
  shader caches (DXCache/GLCache/NV_Cache) are 🟢 with a >7-day age
  gate and sibling folders untouched; a full troubleshooting reset
  follows NVIDIA's official cache-off + reboot sequence — the script
  never changes driver settings.
- `debloat.ps1` — preinstalled-app removal: lists a restrained candidate set
  by default (27 exact package names, including the consumer Copilot app;
  system AI components and Recall are never listed); per-item confirmation,
  restore point first, reinstall guidance recorded.
- `startup.ps1` — startup management: list-only by default; disabling writes
  the same StartupApproved marker Task Manager uses (original entries are
  never deleted), with a backup JSON for restore. Antivirus / driver / IME
  entries are refused outright.
- `benchmark.ps1` — quantified verification: boot-time medians over multiple
  boots plus a fluctuation threshold, so a single number never becomes a
  "faster!" claim. Includes the optional `-Compare -HtmlReport` single-file
  HTML comparison report (zero dependencies, no JavaScript, injection-escaped
  with a CSP; off by default).

**Documentation shipped in the package:**

- `PRIVACY.md` — privacy audit: what the five scripts collect, print, and
  write to disk, with a redaction checklist for sharing; `SECURITY.md` —
  supported versions, vulnerability reporting, design summary, and
  download verification.
- `docs/user-guide.en.md` — English user guide, same structure as the Chinese one;
  eight `references/` docs (four Chinese + four English) and the Chinese
  and English sample reports (the Chinese text wins on any discrepancy).
- `docs/threat-model.md` — threat model: assets, trust boundaries,
  attacker/misoperation scenarios, defense mapping, and an honest
  residual-risk table; `docs/real-machine-checklist.md` — final
  real-machine verification checklist (maintainer desktop runbook,
  Chinese).
- A 16-row troubleshooting table at the end of each user guide's FAQ
  (error message → meaning → do / don't): execution policy, whitelist,
  restore points, winget, locked files, damaged JSON and more, every
  quoted message checked back against the scripts — no invented
  branches. The landing-page and README FAQs now run to 13 questions
  (including "Can I still use this on Windows 10?"), matching the
  JSON-LD structured data one for one.
- `SKILL.md` kept lean (242 lines); examples and performance details
  moved to `references/`, iron rules and confirmation gates stay in the main file.

Explicitly not done: registry cleaning, aggressive debloat, disabling random
services, memory-optimizer folklore, SSD defragmentation, remote one-liner
execution (`irm | iex`).

## 🔒 Safety design

- **Tiered handling**: 🟢 regenerable caches / 🟡 per-item confirmation
  (browser & app caches, emptying the Recycle Bin, preinstalled-app removal,
  startup disabling, hibernation file) / 📋 report-only (Windows.old,
  WeChat / QQ / Telegram data, page file, Office/Adobe/Outlook/Apple
  backups/VM images, developer caches — 43 items in total, usage
  reported with official /
  in-app cleanup guidance, never hand-deleted) / 🔴 never touch (system core,
  normally installed software, depended-upon runtimes).
- **Hard confirmation gates**: dry-run by default — without `-Execute` not a
  single file is deleted. Execution requires per-category / per-item human
  confirmation; pre-answering via pipe (`echo y | ...`) is refused. Emptying
  the Recycle Bin requires typing `清空` ("empty"); answering `y` does nothing.
- **Path gates**: whitelist protection that aborts execution mode if the
  whitelist itself is malformed (fail-closed, never silently ignored);
  whitelist/backup/benchmark JSON is always read as UTF-8 and entries
  bearing mojibake fingerprints (U+FFFD) are treated as bad entries, so a
  Chinese path can never become fake protection through mis-decoding;
  categories whose ancestor is a junction or that live on a network drive are
  skipped wholesale; links are never followed; unconventional locations
  (TEMP inside Documents, anomalous Steam path, etc.) require extra confirmation.
- **Injection resistance**: local data (file names, startup commands,
  process names, winget names/Ids, device names) is sanitized before
  display (terminal escapes, bidi controls and zero-width characters
  become `?`, over-long strings are truncated) and reports state up
  front that instruction-like text inside data is not an instruction;
  whitelist/benchmark/backup JSON have size, duplicate-key
  (including `\uXXXX`-escaped and case-variant spellings) and
  entry-count guards, and over-broad startup keywords refuse to run.
  Plain-text instructions inside data cannot be separated by scripts —
  the data-boundary statement, SKILL anti-injection rules and the
  confirmation gates carry that residual.
- **Accessible output**: tiers and warnings carry text labels, not
  emoji/color alone; lists are line-based so 80-column terminals wrap
  instead of dropping columns; JSON carries machine codes
  (`disposition_code` / `tier_label`).
- **Rollback**: a restore point is attempted before cleanup / uninstall
  (debloat aborts if it cannot create one); startup disabling writes a backup
  JSON first; everything is logged; locked files are skipped, never force-killed.
- **Privacy**: no telemetry, no uploads (the only network use is `scan.ps1`
  invoking `winget upgrade` to *list* upgradable apps — nothing is installed;
  skippable with `-SkipUpdateCheck`); no hardware serials, running-process
  command lines, or file contents collected. Full startup commands, paths
  containing your username, and the Recycle Bin SID do appear in output / logs /
  JSON — redact before sharing per
  [PRIVACY.md](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/PRIVACY.md),
  and never share logs or backup JSON publicly.

## ⬇️ Download

- **ZIP package**: [windows-cleanup-skill-v1.14.5.zip](https://github.com/Hiyyyuan/windows-cleanup-skill/releases/download/v1.14.5/windows-cleanup-skill-v1.14.5.zip)
  (408,812 bytes, 30 files; SHA256
  `986a62c7aa1ebf92032350aca4a292d709df3555695609e01915c1fadb6a5368`)
- The ZIP's top-level folder is `windows-cleanup-skill/` (matching the `name`
  in `SKILL.md`), ready to drop into a skills directory. The package contains
  `SKILL.md`, both READMEs, `CHANGELOG.md`, `LICENSE`, `agents/openai.yaml`,
  the five scripts, the whitelist, eight `references/` docs (four Chinese +
  four English), both user guides, `PRIVACY.md`, `SECURITY.md`, the threat
  model, the real-machine verification checklist, both sample reports, and
  the integration tests with `tests/README.md`. Verify the SHA256
  above before unzipping or running anything (check command and failure
  guidance are on the landing page / in the README verification section).
  You can also paste `SKILL.md` into a custom GPT's instructions.
- New users: start with the [English user guide](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/docs/user-guide.en.md)
  (import, first read-only scan, reading the four-tier report, confirmation
  gates, rollback, FAQ, real-machine verification checklist).
- Landing page: https://hiyyyuan.github.io/windows-cleanup-skill/

## ⚠️ Real-machine verification (read before first use)

As of this release, the defenses are validated by a synthetic-tree integration
suite (29 scenarios, **563/563 assertions passing**, Linux + PowerShell 7.7.1)
and static review; **verification on a real Windows machine is still pending**,
the sample report uses synthetic data, and real screenshots will follow.
On first use on real hardware, proceed in stages:

1. **Read-only first**: run `scan.ps1` in full from an admin PowerShell and
   spot-check usage figures against Explorer; list-only `debloat.ps1` /
   `startup.ps1` against Settings / Task Manager; review the `clean.ps1`
   dry-run preview and confirm it contains only 🟢 categories.
2. **Then small, reversible changes**: advance only when each stage checks
   out; if anything differs from expectations, stop at that stage and record
   it. Back up important files first and make sure System Protection is on.
3. Full checklist: [user guide §7](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/docs/user-guide.en.md)
   and [threat model §6](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/docs/threat-model.md).
   If something contradicts the docs — or anything looks wrongly deleted —
   please open an issue with the log and the exact command (data-loss reports
   get top priority).

## 📌 Known limitations

- Not yet verified on real Windows (see above): PowerShell 5.1 vs 7 path
  normalization differences, real Appx removal behavior, the 24-hour
  restore-point throttle, real `winget` output shapes, the GBK-console
  encoding guard's real rendering, Appx/scheduled-task/restore-point
  cmdlet availability under pwsh 7, and whether enumerating OneDrive
  cloud placeholders triggers hydration all await on-device checks.
- Confirmation gates can only lay out full paths and risks clearly: if a human
  reads them and still answers `y` item by item, the scripts won't overrule
  them. Informed confirmation is the designed final line of defense.
- `subst` virtual drives report as fixed drives and evade the network-drive
  check (extra confirmation for unconventional locations is the backstop);
  a tiny check-to-delete race window remains (per-file re-checks before
  deletion shrink it, but PowerShell cannot eliminate it).
- Paths over 260 characters: traversed and deleted normally under pwsh 7;
  under Windows PowerShell 5.1 deep files are skipped, not cleaned
  (fail-safe under-cleaning, counted and reported; whether a `\\?\`
  prefix rework is worthwhile awaits on-device checks). Read-only /
  hidden / system temp files are deleted (retention period + path confirmation
  are the safeguards — don't keep important files in cache / temp folders).
- No code-signing verification: obtain the skill only from the official repo /
  Release package, verify you are running an unmodified copy, and avoid
  `irm | iex`-style remote execution.
- Logs / backup JSON contain private details, are unencrypted, and are not
  auto-deleted; ≥10MB hard-linked files are de-duplicated by file identity,
  but <10MB hard links can still be counted per path (under 10MB error per
  pair; overstatement never causes wrongful deletion), and category roots
  aliased to the same physical directory via junction/subst rely on the
  existing gates rather than physical-path de-duplication.
- A restore point may be unavailable (System Protection off / 24-hour
  throttle); delisted apps may not be reinstallable from the Store — candidate
  notes flag this.
- Only known cache subdirectories are cleaned when apps change their layout;
  new Teams may require signing in again after cache cleanup, and Steam shader
  caches recompile on each game's first launch (possible brief stutter).
- The Recycle Bin confirmation word `清空` is hard-coded Chinese; it must be
  typed as-is even on English systems.
- Long paths/commands wrap on 80-column terminals (data length; never
  truncated, no columns dropped); clean/debloat have no JSON output
  (interactive confirmation flows — the log is the record); legitimate
  ZWJ emoji filenames display as `?` in reports (matching/deletion
  unaffected).
- Developer caches are measured at default paths only (custom locations are
  governed by each tool's own config); if the consumer Copilot app has
  already unified to the Win32 form (EdgeUpdate/MSI) on a given machine, the
  Appx path cannot cover it and no candidate will appear — uninstall via
  Settings instead. Both await real-machine checks.

Full history in [CHANGELOG.md](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/CHANGELOG.md);
the complete residual-risk table is in the
[threat model](https://github.com/Hiyyyuan/windows-cleanup-skill/blob/main/docs/threat-model.md).
MIT licensed.
