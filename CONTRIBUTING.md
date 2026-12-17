# 贡献指南 / Contributing

这个 skill 会在别人的电脑上**删文件**。所以这里的门槛和普通项目不一样：
**宁可少清，不可误删；新功能先证明安全，再谈覆盖面。**
任何让删除范围变大、确认变少、白名单变弱的改动，都会按最高标准审查。
动手前先读 [docs/threat-model.md](docs/threat-model.md)：资产、攻击者/
误操作场景、现有闸门/白名单/确认门/抗诱导防线与残余风险都在那里；
改动若触及其中任一防线或新增场景，同一 PR 内同步更新该文档。
数据采集/输出口径见 [PRIVACY.md](PRIVACY.md)。
发现可绕过闸门/确认门/白名单的安全漏洞，不要贴公开 Issue，
按 [SECURITY.md](SECURITY.md) 报告（私有渠道占位说明在该文件内）；
参与讨论请遵守 [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)（轻量版）。

## 红线（不接受的改动）

- 注册表清理、内存优化、关服务、激进 debloat（一键全卸）——本项目明确不做，见 README。
- 让 `clean.ps1` 触碰 📋 仅报告项（Windows.old、聊天软件数据、页面文件、WSL/Docker
  虚拟磁盘等）或 🔴 禁止项（见 `references/never-delete.md`）的任何改动。
- 削弱确认门：默认 `-Execute`、管道预答确认、把 🟡 开关打包成一键全清、
  清空回收站改回答 y 即可——全部不接受。
- 远程脚本一键执行（`irm ... | iex` 式安装/运行）、不明来源的二进制文件。
- 跟随 junction/符号链接删除、按通配符整目录删除（只许精确子目录或精确文件模式）。

## 新增清理类别：必须过分级审查

新增一个清理类别（或扩大已有类别的路径/模式/保留期）= 安全变更，PR 必须包含：

1. **分级论证**：按 `references/safety-checklist.md` 的口径说明它为什么是
   🟢（可再生、删了自动重建、无用户数据）/ 🟡（需显式开关 + 逐项确认）/
   📋（只报告、脚本不碰）。拿不准就往高一级定（🟢→🟡→📋），审查者可要求升级。
   论证要回答：删错了会怎样？应用正在运行时删会怎样？路径被用户移动/联接后会怎样？
   里面可能混入用户数据吗（登录态、设置、数据库、存档）？
2. **精确路径**：只删已知缓存子目录（如 `Cache`、`Code Cache`），不删应用整个目录；
   模式匹配只许窄模式（如 `thumbcache*.db`），并说明模式不会误伤同目录其他文件。
3. **保留期**：🟢 类默认带年龄门（参考现有 1–30 天口径），新类别要说明天数依据；
   0 天（立即删）只允许纯缓存子目录且需额外论证。
4. **闸门复用**：走现有的类别根规范化、关键目录/白名单祖先检查、祖先 junction
   检查、逐文件白名单复检——不许为新类别开后门绕过。scan 与 clean 口径必须一致
   （scan 报了 clean 不删、或 clean 删了 scan 没报，都是 bug）。
5. **文档同步**：`references/safety-checklist.md` 分级表、`SKILL.md` 工作流、
   `README.md` / `README.en.md` 参数与类别说明，同一 PR 内更新；新类别
   引入的新场景/残余风险同步 `docs/threat-model.md`，采集/输出变化
   同步 `PRIVACY.md`。

## 测试先行

- **先写失败的测试，再写实现。** 行为变更（新类别、闸门、统计、确认流程）
  必须在 `tests/Invoke-IntegrationTests.ps1` 里有对应场景：先在合成树里复现
  问题/验证新行为（红），再改脚本到绿。只改文档可免。
- 本地跑全套（Linux + pwsh 7 即可，删除只发生在沙箱内）：

  ```bash
  pwsh -NoProfile -File ./tests/Invoke-IntegrationTests.ps1
  ```

  退出码 0 = 全绿。新增断言后同步 `tests/README.md` 的场景/断言计数。
- CI（`.github/workflows/ci.yml`，推送后自动跑）：Ubuntu 上跑全套集成测试；
  Windows runner 上 **Windows PowerShell 5.1 与 PowerShell 7 双壳矩阵**
  各跑一遍同一套解析检查 + 只读冒烟（`.github/actions/windows-smoke`）。
  PR 必须三条线都绿。集成测试不在 Windows 上跑（沙箱关不住注册表/已知
  文件夹/回收站/还原点等系统面，脚本在 Windows 上主动拒绝，CI 锁这条守卫）。
- **PS 5.1 兼容是硬要求**：不用 PS7-only 语法（`??`、`?.`、三元、`&&`/`||` 链等），
  不用 .NET Core 独有 API；`.ps1` 必须保留 **UTF-8 BOM**（无 BOM 时 5.1 按 ANSI
  解码中文会乱码）。CI 会拦这两项，但请本地先自查。
- CI 里永远不跑 `-Execute` 真删/真卸；真机验证只做 `scan.ps1` 只读 + `clean.ps1`/`debloat.ps1` dry-run，
  并在 PR 里说明验证环境（Windows 版本、PS 版本）与结果。

## 改脚本的通用要求

- **fail-safe 优先**：白名单解析失败、路径识别不了、环境变量异常时，
  执行模式宁可中止/跳过并告警，不许静默忽略后照删（历史教训见 OPTIMIZATION_LOG 第 5 轮 B）。
- 错误信息要能让用户自救：说清哪个路径、什么问题、该怎么办；不许只抛异常堆栈。
- 不新增绕过开关/环境变量；新增参数默认必须是最安全的一档（默认不动 🟡）。
- 日志完整：删了什么、跳过什么、为什么跳过，都进 `cleanup-log-<时间戳>.txt`（卸载进 `debloat-log-<时间戳>.txt` 含重装指引；启动项进 `startup-log-<时间戳>.txt`，禁用前备份 `startup-backup-<时间戳>.json`）。

## PR 流程

1. 一个 PR 一件事；安全变更与重构/格式化分开提，方便审查删除逻辑。
2. PR 描述写清：改了什么、为什么安全、测试证据（集成测试输出或新增场景名）、
   是否影响分级/参数/文档。
3. 改动记入 `CHANGELOG.md` 的 `[Unreleased]`；版本号由维护者在发版时统一 bump
   （`SKILL.md` metadata 与 README 标注需同步），贡献者不要自行改版本号。
4. 审查重点顺序：删除范围 > 确认门 > 白名单 > 统计正确性 > 性能 > 文案。
   涉及删除范围的 PR，维护者会逐行看路径构造与闸门调用。

## 报告问题

- 普通 bug：用 Bug 报告模板，**附日志 + 版本号**（无日志很难复现）。
- 文件被误删/软件损坏：用 🚨 误删报告模板（最高优先级），
  附出事那次的 `cleanup-log-<时间戳>.txt` 与完整命令；先查回收站、暂停往出事磁盘写大文件。
- 贴日志前打码用户名等个人信息；不要贴密码、密钥或文件内容本身。
- 安全漏洞（绕过确认门/白名单/分级、注入、隐私口径被破等）：
  按 [SECURITY.md](SECURITY.md) 走私有渠道；渠道启用前只开
  不含细节的 Issue 请维护者提供私有联系方式，不要在公开区贴
  可复现的绕过手法或 PoC。

## 维护者发布清单（升版 / 打包 / 首推 / Release / Pages）

以下按现有手工流程整理（历轮升版实操口径，见 OPTIMIZATION_LOG
各轮 A）；贡献者不用管，维护者每次发版逐项勾。顺序不能乱：
**同步版本 → 全套测试 → 打包并回填哈希 → 推仓库 → CI 首跑确认
→ 发 Release → 开/验 Pages**。Pages 若在 Release 前生效，下载
按钮会 404。

### 1. 升版同步点（漏一处就是口径不一致）

版本号口径：覆盖/工作流变更升 minor、修复升 patch（见
CHANGELOG 头部）。升版时逐处改，并全仓 grep 旧版本号复核——
残留只许是历史引用（未发布包、旧版条目、增量来源），下载 URL
必须全部指向新版并数清处数。

- [ ] `SKILL.md` metadata `version`
- [ ] `README.md` / `README.en.md`：当前版本、ZIP 下载链接、
      结构图里 CHANGELOG 版本范围与 release-notes 文件名；
      测试场景/断言计数、FAQ 条数、ZIP 内容描述如有变化一并同步；
      「校验下载包」节的字节数/SHA256 打包后回填（见第 3 节）
- [ ] `docs/user-guide.md` / `docs/user-guide.en.md`：适用版本、
      下载链接（英文版 ZIP 说明行一并）
- [ ] `index.html`：全部版本标注、JSON-LD 的 `softwareVersion`
      与 `downloadUrl`、下载按钮链接、fineprint/页脚/卡片；
      FAQ 增删时可见区 = JSON-LD = 双 README 三处同序同数；
      下载区校验卡的字节数/SHA256 打包后回填（见第 3 节）
- [ ] `og-image.png`：黑胶囊版本号重绘（1200×630 版式不变，
      目检通过；不在 ZIP 内，推送后 Pages 生效）
- [ ] `PRIVACY.md`、`docs/threat-model.md`：审计/适用对象版本
- [ ] `SECURITY.md`：支持版本表（只维护最新发布版）
- [ ] `.github/ISSUE_TEMPLATE/` 两模板：版本示例与 placeholder
- [ ] `CHANGELOG.md`：`[Unreleased]` 归入 `## [x.y.z] - 日期`
      并补齐本轮条目；被取代的未发布 ZIP 明示「作废勿发布」
- [ ] `docs/release-notes-vx.y.z.md`：改名/新建，头部注释
      （Tag/标题/附件名/字节/哈希）、中英标题与正文、下载节
      链接/字节/文件数/SHA256（哈希等打包后回填，见第 3 节）；
      本文件是仓库资产，不入 ZIP
- [ ] 测试计数如有变化：`tests/README.md`、双 README 工程质量节、
      index 测试卡、threat-model 中英计数、CHANGELOG 与
      release-notes 中英，全处同一数字

### 2. 打包前门禁

- [ ] 确认没有并行改动还在落地（打包是最后一道；历轮做法是等
      仓库静默约 90 秒再动手，避免包内副本与仓库不一致）
- [ ] 全套集成测试绿：`pwsh -NoProfile -File
      ./tests/Invoke-IntegrationTests.ps1` 退出码 0，记下
      场景/断言数与第 1 节各处口径对齐；`scripts/` 无测试残留
- [ ] 五脚本 + 测试脚本 UTF-8 BOM 完好；`SKILL.md` frontmatter
      与 `agents/openai.yaml` 可解析（`name` 与 ZIP 顶层文件夹名
      一致）；index JSON-LD 可解析

### 3. 打包与哈希（手工 ZIP，`dist/` 不入库）

- [ ] 包清单：顶层唯一文件夹 `windows-cleanup-skill/`、恰一个
      `SKILL.md`。现行清单 30 文件（v1.14.4）：SKILL、双 README、
      CHANGELOG、LICENSE、PRIVACY、SECURITY（用户向安全政策，
      与 PRIVACY/threat-model 同理入包）、五脚本 +
      `whitelist.json`、references 八份（中英各四）、
      `agents/openai.yaml`、集成测试 + `tests/README.md`、中英
      示例报告、中英用户指南、threat-model、real-machine-checklist。文件数或内容描述
      变化时同步双 README/index/release-notes。不入包：`index.html`、`og-image.png`、
      `.nojekyll`、`OPTIMIZATION_LOG.md`、`CONTRIBUTING.md`、
      `CODE_OF_CONDUCT.md`、`.github/`、`.gitignore`、
      `.gitattributes`、
      release-notes、一切运行产物（cleanup/debloat/startup 日志、
      startup 备份、benchmark JSON/HTML、scan 导出）
- [ ] 文件名原样 `dist/windows-cleanup-skill-vx.y.z.zip`
      （全仓下载链接按此名写死）；旧版 ZIP 删除，`dist/` 只留
      当前一包
- [ ] 校验：`testzip` 无损坏、逐文件与仓库字节一致、文件数与
      清单一致、无运行产物混入
- [ ] 记录字节数与 SHA256，回填**四处**：index 校验卡、双
      README「校验下载包」节、release-notes 头部注释与中英
      下载节，程序化抽取全比对与 dist 现包逐字一致；上传前再
      核对一次（哈希/字节对不上就不发）

### 4. 推送与 CI 首跑（首次发布全做，后续发版做增量）

- [ ] （首次）GitHub 建公开仓库 `Hiyyyuan/windows-cleanup-skill`，
      **不要**勾选自动生成 README / .gitignore / LICENSE
      （本地已有，勾了会冲突）
- [ ] （首次）本地 `git init -b main` → `git add -A` →
      `git status` 复核暂存清单（不应含 `dist/`、运行产物与
      `.env`/私钥类文件，均已被 `.gitignore` 挡住；应含根目录
      `index.html`、`og-image.png`、`.nojekyll`）→ commit →
      `git remote add origin
      https://github.com/Hiyyyuan/windows-cleanup-skill.git` →
      `git push -u origin main`
- [ ] CI 首跑三条线全绿（Actions 页确认）：Ubuntu + pwsh 全套
      集成测试、Windows PowerShell 5.1 冒烟、PowerShell 7 冒烟，
      含「CI 永不真删」自检守卫步；红了先修再发 Release，
      不要带红发布。后续每次推送同样确认三线绿
- [ ] （首次）仓库设置收尾：Settings → Security 启用
      **Private vulnerability reporting**，随即把
      `SECURITY.md` 的占位节替换为正式「Report a vulnerability」
      入口并删 TODO 注释（`CODE_OF_CONDUCT.md` 执行节同步）；
      建 `data-loss`、`priority:high` 两个 label（误删模板在用，
      `bug` 为默认 label）；打开 Issue 模板选择页实测两模板与
      空白入口渲染正常。Dependabot 每周提 github-actions 更新
      PR，人工看过再合（不自动合）

### 5. 发 Release

- [ ] Releases → Draft a new release：Tag `vx.y.z`（新建，
      target `main`）、标题 `vx.y.z`、说明粘贴
      `docs/release-notes-vx.y.z.md` 全文（头部注释可原样保留
      或删掉）
- [ ] 附件上传 `dist/windows-cleanup-skill-vx.y.z.zip`，
      **文件名必须原样**；上传后核对字节数/SHA256 与
      release-notes 下载节一致
- [ ] Publish 后实测下载链接
      `https://github.com/Hiyyyuan/windows-cleanup-skill/releases/download/vx.y.z/windows-cleanup-skill-vx.y.z.zip`
      能下载、解压顶层为 `windows-cleanup-skill/`、包内
      `SKILL.md` 版本正确

### 6. Pages

- [ ] （首次，须在 Release 发布后）Settings → Pages → Source
      选 Deploy from a branch → Branch `main` / `(root)` → Save
      （根目录已有 `.nojekyll`，Pages 原样托管静态文件、不跑
      Jekyll 全仓构建；`index.html` 的文档链接均指向 GitHub
      blob 页，不依赖 Jekyll 把 .md 转成页面）
- [ ] 等部署完成打开 https://hiyyyuan.github.io/windows-cleanup-skill/
      实测：页面版本与当前版一致、下载按钮能下到 Release ZIP、
      用户指南/示例报告/PRIVACY 等链接可达、og:image 可抓取、
      深色模式正常。后续推送 Pages 自动更新，每次发版复验一遍
      版本与下载按钮

### 7. 发布后

- [ ] 实机验证状态如实维护：真实 Windows 验证未完成前，
      release-notes 与威胁模型第 6 节的「待实机验证」口径不
      撤；首次实机按用户指南第 7 节分阶段（先只读 scan +
      dry-run），结果回填 OPTIMIZATION_LOG 与威胁模型勾选
- [ ] 收到安全/误删报告按 [SECURITY.md](SECURITY.md) 处理：
      复现 → 测试先行修复 → 同步威胁模型/CHANGELOG →
      走本清单发修复版，发布前不公开利用细节
