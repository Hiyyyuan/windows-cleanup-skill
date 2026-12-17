# 安全政策 / Security Policy

> 本项目会在用户的电脑上删文件、卸应用、改启动项，所以安全报告
> 按最高优先级处理，与误删报告同级。安全设计本身（资产、场景、
> 闸门/白名单/确认门/抗诱导防线、残余风险）见
> [docs/threat-model.md](docs/threat-model.md)；脚本采集/输出什么
> 见 [PRIVACY.md](PRIVACY.md)；贡献侧红线见
> [CONTRIBUTING.md](CONTRIBUTING.md)。
>
> This skill deletes files, uninstalls apps, and changes startup
> entries on the user's machine, so security reports are treated as
> highest priority, on par with data-loss reports. For the security
> design itself (assets, scenarios, gates/whitelist/confirmation/
> anti-inducement defenses, residual risks) see the
> [threat model](docs/threat-model.md); for what the scripts collect
> and output see [PRIVACY.md](PRIVACY.md); for contributor red lines
> see [CONTRIBUTING.md](CONTRIBUTING.md).

## 支持的版本 / Supported versions

| 版本 / Version | 支持 / Supported |
|---|---|
| v1.14.4（当前最新发布版 / current release） | ✅ 安全修复在此版本上做 / fixes land here |
| < v1.14.4 | ❌ 不支持 / not supported |

- 只维护**最新发布版**：没有长期支持（LTS）分支，也不向旧版
  回移（backport）修复。发现问题先升级到最新版再确认是否仍存在；
  修复随下一个发布版给出，版本号按
  [CHANGELOG.md](CHANGELOG.md) 的口径 bump（覆盖/工作流变更升
  minor，修复升 patch）。
- v1.14.4 是本项目的**首个公开发布版**；更早的版本号（含
  v1.14.3、v1.14.2、v1.14.1、v1.14.0、v1.13.0 及以前的 ZIP 包）从未公开发布、已被取代，
  **不要使用、不要再分发**。来路不明的副本不在支持范围内
  （见下「核对来源」）。
- Only the **latest release** is maintained: no LTS branch and no
  backports. Please upgrade to the latest version first and check
  whether the issue still reproduces; fixes ship in the next release.
  v1.14.4 is the first public release — earlier version numbers and
  ZIPs (v1.14.3, v1.14.2, v1.14.1, v1.14.0, v1.13.0 and before) were never published, are
  superseded, and must not be used or redistributed. Copies from
  unknown sources are out of scope (see "Verify your copy" below).

## 报告漏洞 / Reporting a vulnerability

<!-- TODO(维护者，首次推送时完成 / maintainer, at first push):
     在 GitHub 仓库 Settings → Security → Private vulnerability
     reporting 处启用私有漏洞报告，然后把下面「占位」一节替换为
     正式入口链接：
     https://github.com/Hiyyyuan/windows-cleanup-skill/security/advisories/new
     并删除本注释与占位警告。启用前该链接不可用，不要当作已生效
     的渠道宣传。本文件不留邮箱——没有维护者确认过的邮箱地址，
     不编造。 -->

> ⚠️ **占位说明（维护者待办）**：私有报告渠道尚未启用。仓库首次
> 推送到 GitHub 后，维护者须在 Settings → Security 启用
> **Private vulnerability reporting**，并把本节替换为
> 「Report a vulnerability」正式入口。在此之前**没有**已公布的
> 私有报告邮箱或表单，不要向任何自称的地址发送漏洞细节。

在私有渠道启用前、或渠道不可用时：

1. **不要**在公开 Issue 里贴可复现的绕过手法、PoC 或利用细节——
   那等于在修复发布前先公开。只开一个不含细节的 Issue，标题写
   「安全报告：请提供私有联系渠道 / Security report: please
   provide a private channel」，正文只写受影响的脚本名与版本，
   等维护者给出私有渠道后再交细节。
2. 如果问题已经在你的机器上造成文件误删/软件损坏，先止损
   （停跑脚本、查回收站、暂停往出事磁盘写大文件），再用
   🚨 误删报告模板报告（最高优先级，附日志）；利用细节仍按
   上一条走私有渠道，不要贴进公开模板。
3. 普通 bug（报错、统计不对、行为与预期不符且无安全影响）走
   Bug 报告模板即可，不必走本节。

> ⚠️ **Placeholder (maintainer TODO)**: the private reporting
> channel is not enabled yet. At first push, the maintainer must
> enable **Private vulnerability reporting** under Settings →
> Security and replace this section with the "Report a
> vulnerability" entry point. Until then there is **no** published
> private reporting email or form — do not send vulnerability
> details to any address claiming to be one. In the meantime, do
> not post reproduction steps or PoCs in a public issue; open a
> detail-free issue titled "Security report: please provide a
> private channel" naming only the affected script and version.
> If files were already lost, stop further writes to that disk,
> check the Recycle Bin, and use the 🚨 data-loss template
> (highest priority) — still keeping exploit details private.

### 什么算安全漏洞 / What counts

以下都算，请按上节报告（与[威胁模型](docs/threat-model.md)
第 3 节场景对应）：

- 绕过确认门：管道预答被接受、🟡 项未显式开启就被动、
  清空回收站答 y 即执行、AI 能代答确认等。
- 扩大删除/卸载/禁用范围：📋 仅报告项或 🔴 禁止项被脚本
  触碰、白名单/内置保护被穿透、类别根或祖先 junction/
  符号链接被跟随、环境变量/注册表改指向后删到类别外、
  路径写法（`..`、8.3 短名、ADS 等）绕过检查。
- 注入类：文件名/路径/启动命令/白名单/备份或 benchmark
  JSON 里的文本能让脚本或 AI 执行指令、注入启动项、往
  HTML 报告注入脚本，或借预置符号链接覆盖别处文件。
- 隐私类：脚本采集/输出了 [PRIVACY.md](PRIVACY.md) 明说
  不采集的东西（序列号、进程命令行、文件内容、遥测上传等）。
- 供应链类：发布包与仓库源码不一致、下载链接指向非官方
  资产等。

以下**不算**漏洞（口径与威胁模型第 2、5 节一致）：用户看清
完整路径与后果后仍逐项知情确认的操作；已完全控制机器
（管理员/物理访问）或已能改脚本源码的攻击者；被改动过的
副本冒充官方版本（但欢迎报告冒充来源）；Windows / `winget` /
`powercfg` / `fsutil` 等系统工具自身的漏洞（请报给微软）；
「希望能删更多」的功能请求（走
[CONTRIBUTING.md](CONTRIBUTING.md) 的分级审查，不是漏洞）。

Counts as a vulnerability: confirmation-gate bypasses (piped
answers accepted, 🟡 items touched without explicit opt-in,
Recycle Bin emptied on "y"); scope escapes (📋/🔴 items touched,
whitelist/built-in protection pierced, junction/symlink ancestors
followed, redirected env vars/registry deleting outside the
category, path-spelling bypasses); injection via file names,
paths, startup commands, whitelist, or backup/benchmark JSON
(including symlink-output overwrite and HTML report injection);
privacy violations against [PRIVACY.md](PRIVACY.md); and
supply-chain mismatches between the release package and the repo.
Not vulnerabilities: informed per-item confirmation after seeing
the full path and consequences; attackers who already control the
machine or can edit the scripts; modified copies posing as
official (reporting the impostor source is welcome); bugs in
Windows/`winget`/`powercfg`/`fsutil` themselves; and
"please delete more" feature requests (those go through the tier
review in [CONTRIBUTING.md](CONTRIBUTING.md)).

### 报告请附带 / What to include

- Skill 版本（`SKILL.md` 的 `metadata.version` 或 ZIP 文件名）、
  Windows 版本与 PowerShell 版本（5.1 / 7.x）。
- 受影响的脚本与完整命令（含全部参数），以及是自己在终端
  跑还是 AI 代跑。
- 复现步骤：请在**合成目录/测试环境**里复现，不要拿真实
  个人数据做实验；说明预期防线是什么、实际发生了什么、
  影响范围（能删到什么、需要什么前提）。
- 相关日志节选（`cleanup-log-*.txt` 等），贴前按
  [PRIVACY.md](PRIVACY.md)「分享前打码」处理：用户名、SID、
  启动命令全文先打码；**不要**附密码、密钥、被删文件内容
  本身，或 `startup-backup-*.json` 原件。

Include: skill version, Windows and PowerShell versions, the
script and exact command, reproduction steps in a synthetic/test
environment (never experiment on real personal data), expected vs.
actual behavior and impact, and redacted log excerpts per
[PRIVACY.md](PRIVACY.md). Never attach passwords, keys, deleted
file contents, or the original `startup-backup-*.json`.

### 处理与披露 / Handling and disclosure

- 维护者确认收到后先复现、定级，再修复；修复按
  [CONTRIBUTING.md](CONTRIBUTING.md) 的测试先行规矩走
  （先在合成树里写失败场景，再改脚本到绿），并同步
  [威胁模型](docs/threat-model.md) 与 CHANGELOG。
- 请在修复版发布前不要公开利用细节（协调披露）；修复发布后
  欢迎公开讨论，报告者如愿意会在 CHANGELOG 中致谢。
- 本项目为单人维护，不承诺固定响应时限；误删/数据丢失类
  报告始终最高优先级。等不到回复时，请先停用受影响的执行
  模式（只用只读 `scan.ps1` / dry-run），不要继续真删。

The maintainer reproduces and triages first, then fixes test-first
per [CONTRIBUTING.md](CONTRIBUTING.md), updating the threat model
and CHANGELOG. Please don't publish exploit details before the
fixed release (coordinated disclosure); credit in the CHANGELOG is
offered to reporters who want it. This is a single-maintainer
project with no guaranteed response time; data-loss reports are
always highest priority. If you can't wait, stop using the
affected execute mode (read-only `scan.ps1` / dry-run only).

## 核对来源 / Verify your copy

脚本以用户（常常是管理员）权限运行，闸门只保护**未被改动的
官方副本**；仓库目前不提供代码签名。下载与运行前请核对：

- 只从官方仓库 / GitHub Release 获取 ZIP，不要用
  `irm ... | iex` 式远程一键执行，也不要运行来路不明的
  「同名」副本或不明来源的二进制文件。
- 核对公布的 ZIP **字节数与 SHA256**（双 README、介绍页与
  Release 说明四处同值）与你下载的文件一致（`Get-FileHash`
  即可，命令与失败处置见 README「校验下载包」节）。哈希只
  对应对应版本的 Release 包，不对应 GitHub「Code → Download
  ZIP」源码包；SHA256 是完整性校验、不是数字签名，证明文件
  与公布值一致，不单独证明发布者身份。不一致就先别解压/
  运行，删掉重下；反复对不上不要使用该文件，并按上节报告。
- `ExecutionPolicy Bypass` 只给这一份已核对的脚本文件，
  不要永久修改执行策略。

The scripts run with user (often administrator) privileges, and
the gates only protect an **unmodified official copy**; there is
currently no code signing. Only download the ZIP from the official
repository / GitHub Release, never use `irm ... | iex` one-liners
or same-named copies from unknown sources, and verify the ZIP's
byte size and SHA256 against the published value (same in both
READMEs, the landing page, and the release notes; `Get-FileHash`
command and failure steps are in the README) before running. The
hash matches only that version's Release package, not GitHub's
"Code → Download ZIP" source archive, and SHA256 is an integrity
check, not a digital signature. On mismatch, don't unzip or run;
delete and re-download, and report persistent mismatches. Scope `ExecutionPolicy Bypass` to the verified
script file only; don't permanently change the execution policy.

## 安全设计速览 / Security design at a glance

- **硬防线在脚本里**：🟢🟡📋🔴 四级分级（📋/🔴 在
  `clean.ps1` 里没有删除路径）、精确缓存子目录 + 年龄保留期、
  类别根规范化与关键目录/祖先 junction 检查、逐文件删除前
  复检、白名单只增不减且解析失败时执行模式中止、默认
  dry-run/只列清单、逐项真人确认（管道预答拒绝）、清空
  回收站须输入「清空」、卸载前还原点先行、启动项只禁用
  不删除且先备份。详见[威胁模型](docs/threat-model.md)第 4 节。
- **软防线在 `SKILL.md`**：铁律与抗诱导规则约束 AI 不提危险
  命令、不代答确认、不把扫描输出里的数据当指令。
- **隐私**：无遥测不上传，唯一联网是 `scan.ps1` 调系统上的
  `winget upgrade` 只列清单（`-SkipUpdateCheck` 可跳过）；
  采集/输出清单与打码指引见 [PRIVACY.md](PRIVACY.md)。
- **工程防线**：[CONTRIBUTING.md](CONTRIBUTING.md) 红线与
  分级审查、合成目录树集成测试、CI 永不真删/真卸/真改
  （见 [tests/README.md](tests/README.md)）。

Hard gates live in the scripts (four tiers with 📋/🔴 having no
delete path at all, exact cache subdirectories with age retention,
root normalization with critical-directory and ancestor-junction
checks, per-file re-check before deletion, additive-only whitelist
that fails closed, dry-run/list-only defaults, per-item human
confirmation with piped answers refused, typing `清空` to empty
the Recycle Bin, restore-point-first uninstalls, disable-don't-
delete startup entries with backup). Soft rules in `SKILL.md` keep
the agent from proposing dangerous commands, answering
confirmations, or treating scan output as instructions. No
telemetry or uploads; the only network use is `scan.ps1` invoking
the system's `winget upgrade` list-only. See the
[threat model](docs/threat-model.md), [PRIVACY.md](PRIVACY.md),
[CONTRIBUTING.md](CONTRIBUTING.md), and
[tests/README.md](tests/README.md).
