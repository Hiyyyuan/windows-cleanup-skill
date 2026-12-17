# 安全清单与分级细则 / Safety Checklist

> English version: [safety-checklist.en.md](safety-checklist.en.md); if the two ever disagree, the Chinese original governs.

## 分级表

级别定义：🟢 可再生，`clean` 默认可清（逐类确认）；🟡 需显式开关/逐项确认才动；
📋 仅报告，`clean` 永远不碰，只给官方/软件内指引，合计不计入可释放；🔴 禁止触碰。

| 类别 | 级别 | 说明 |
|---|---|---|
| 用户临时文件 `%TEMP%`（>24h） | 🟢 | 可再生；被占用的跳过 |
| 系统临时文件 `C:\Windows\Temp`（>24h） | 🟢 | 同上 |
| 清空回收站 | 🟡 | 清空后不可恢复；显式 `-EmptyRecycleBin` + 清空前报告大小再确认 |
| Windows Update 下载缓存（>7天） | 🟢 | 只清 `SoftwareDistribution\Download`；不手删 WinSxS，组件清理走 DISM/cleanmgr |
| 缩略图/图标缓存（仅 `thumbcache*.db`/`iconcache*.db`，>7天） | 🟢 | 系统自动重建；不整清 Explorer 目录 |
| 字体缓存（>30天） | 🟢 | 系统自动重建；被服务占用的跳过 |
| DirectX（`D3DSCache`，Windows 自管）/ NVIDIA 三处（`NVIDIA\DXCache`、`NVIDIA\GLCache`、`NVIDIA Corporation\NV_Cache`，NVIDIA 官方支持文 a_id/5735 列明删内容后自动重建）/ AMD / Intel 着色器缓存（>7天） | 🟢 | 只动各缓存目录内容、不动同级其他目录；游戏/应用首次运行重建，短暂卡顿。日常回收只删 >7 天未修改的、被占用跳过；彻底排障重置按 NVIDIA 官方先关 Shader Cache Size+重启再删、恢复后重启，脚本不改驱动设置 |
| INetCache（>7天） | 🟢 | 系统网络缓存，可再生 |
| CBS 更新日志（>30天） | 🟢 | Windows Update 排障日志，保留近期 |
| LiveKernel 内存转储（>30天） | 🟢 | 内核事件转储，保留近期排障 |
| 崩溃转储、错误报告、日志（>30天） | 🟢 | 保留近期以便排障 |
| 传递优化缓存（>7天） | 🟢 | 官方 cleanmgr 同类项 |
| Steam 着色器缓存 `steamapps\shadercache`（>7天） | 🟢 | 可再生；只动 `shadercache`，不动 `common`（游戏本体）/`workshop`（模组）；清后各游戏首次启动重编译 |
| 完整内存转储 `MEMORY.DMP`（>30天） | 🟢 | 近期（≤30天）降为 📋 保留排障，年龄门脚本内强制 |
| 浏览器缓存（Cache + Code Cache，Chrome/Edge） | 🟡 | 显式 `-IncludeBrowserCache`；不动 Cookie/密码/历史 |
| Teams/Slack/VS Code 缓存、Steam 网页缓存 | 🟡 | 显式 `-IncludeAppCache`，先完全退出对应应用（脚本检测进程）；只清 Cache/Code Cache/GPUCache/CachedData 子目录，不动登录态/设置/数据库；新版 Teams 走微软官方 LocalCache 路径，清后可能需重新登录 |
| 预装应用卸载 | 🟡 | `debloat.ps1` 默认只列候选；`-Execute` 逐项确认、还原点核实后才卸，记录重装指引；克制清单精确包名，排除白名单/框架/资源/不可移除/系统签名/被依赖包；只卸当前用户，不动预配包 |
| 启动项禁用 | 🟡 | `startup.ps1` 默认只列（Run/RunOnce/启动文件夹/登录触发计划任务）；`-Disable` 逐项确认，只写 StartupApproved 禁用标记/官方禁用任务，原条目不删，动手前备份 JSON，`-Restore` 逐项恢复；勿禁用（白名单/杀毒/驱动/输入法/系统任务）脚本拒绝，RunOnce 只列不禁 |
| 休眠文件关闭 | 🟡 | 快速启动随之失效 |
| 大文件（>500MB，桌面/文档/下载/视频已知文件夹） | 🟡 | 只报告，用户决定；脚本不做重复文件检测 |
| Windows.old / `$WINDOWS.~BT` / `$Windows.~WS` | 📋 | 勿手删（权限/硬链接）；走 设置→系统→存储→临时文件→「以前版本的 Windows」；删除即放弃回滚旧版（官方约 10 天后自动删） |
| 页面文件 `pagefile.sys` / 交换文件 `swapfile.sys` | 📋 | 系统管理；调整走系统设置，勿删勿手改 |
| 聊天软件数据（微信 `xwechat_files`/`WeChat Files`、企业微信 `WXWork`、QQ `Tencent Files`、Telegram `tdata`） | 📋 | 含聊天记录数据库与收发文件（`tdata` 还含登录会话），绝不手删；清理走软件内存储管理；`scan` 只查默认位置 |
| Defender 扫描历史 `Scans\History` | 📋 | 有审计价值、受篡改保护；不手删，安全中心内查看，系统自行轮转 |
| Windows 搜索索引 `Windows.edb` | 📋 | 手删触发全量重建；异常走 索引选项→高级→重建 |
| `Windows\Installer` | 📋 | 删了软件无法卸载/修复，永远只报告 |
| WSL/Docker 虚拟磁盘 `.vhdx` | 📋 | 手删等于删整个 Linux 系统；Docker 先 `docker system df`/按类 prune（慎 `--volumes` 删卷数据），prune 只释放 vhdx 内部空间，还须 `wsl --shutdown` 后 Optimize-VHD/diskpart compact 才还给 Windows |
| Office 文档缓存 `Office\16.0\OfficeFileCache` / Adobe 媒体缓存 `Adobe\Common\Media Cache Files`+`Media Cache` / Outlook 数据 `Microsoft\Outlook` | 📋 | Office 缓存微软明示勿手删（未上传更改会丢），走 Office 文件→选项→保存→缓存设置；Adobe 走 Premiere 首选项→媒体缓存→删除（先关项目）；Outlook 含 `.ost` 绝不手删，走邮箱清理+数据文件压缩+调小离线保留月数（`.pst` 可能唯一副本）；只查默认路径 |
| Apple 设备本地备份 `Apple\MobileSync\Backup` + 旧版 `Apple Computer\MobileSync\Backup` | 📋 | iPhone/iPad 本地备份，删后不可恢复；逐个删/归档走 Apple Devices/iTunes「管理备份」，勿手删子文件夹 |
| 虚拟机镜像默认目录（Hyper-V `Hyper-V\Virtual Hard Disks` 默认+公共两处 / `VirtualBox VMs` / 文档 `Virtual Machines` / Android `.android\avd`） | 📋 | 镜像与快照/检查点文件绝不手删（断链/整机丢失）；删除走 Hyper-V 管理器/VirtualBox 管理器/VMware Delete from Disk/Android Studio Device Manager（先关机）；只查默认目录，改过以软件内为准；勿删整个 `.android`（含 debug.keystore） |
| Hugging Face 模型缓存 `.cache\huggingface\hub` | 📋 | 官方清理 `hf cache prune`/`hf cache rm <repo>`（旧版 `huggingface-cli delete-cache`）；勿手删 blobs（修订快照共享）；`HF_HOME`/`HF_HUB_CACHE` 改过以 `hf cache ls` 为准 |
| 开发缓存 17 项（NuGet 全局包/HTTP、npm、Yarn Classic/Berry 全局、pnpm store、Bun、pip、uv、Cargo registry/git、Gradle caches/wrapper、Maven 本地仓库、Go 模块/构建、Pub；只查默认路径） | 📋 | `clean` 无删除路径；只报占用 + 官方清理命令（`dotnet nuget locals … --clear`/`npm cache clean --force`/`yarn cache clean`/`pnpm store prune`/`bun pm cache rm`/`pip cache purge`/`uv cache prune`/`go clean -modcache`·`-cache`/`dart pub cache clean`），命令由用户本人执行。Cargo/Gradle/Maven 无官方清理命令（Cargo 1.88+、Gradle 定期自清理；Gradle 确需释放先 `gradle --stop`；Maven 含本地构件绝不整删）。勿删整个 `.cargo`/`.gradle`/`.bun`（含本体/配置/凭据）；pnpm/uv 硬链接入项目，占用≠可释放；改过位置以工具 config/dir/path 命令为准；项目内 `node_modules`/`target`/`.yarn/cache` 不扫 |
| Prefetch `Windows\Prefetch` | 🔴 | 不清：Windows 自行管理，删了反而拖慢启动（垃圾清理工具常见误区） |
| 注册表清理 | 🔴 | 不做，见 [never-delete.md](never-delete.md) |
| 系统服务禁用 | 🔴 | 只报告取舍 |
| AppData 未知文件夹 | 🔴 | 查明归属前不动 |

> 注：🟢/🟡 类别 `scan`/`clean` 一一对应（预装卸载由 `debloat.ps1` 执行，候选清单与 `scan` 一致）；📋 类别只出现在 `scan` 报告中，`clean` 无任何对应删除路径。Steam 着色器缓存位于受保护的 Program Files(x86) 内，脚本以「已知缓存后缀 + 显式标记」双重门穿内置保护，用户白名单永远不穿。

## 执行前检查
- [ ] 已出扫描报告并分级；已看瓶颈诊断（磁盘健康警告/严重时先备份并停大清理，清理修不好坏盘；健康/TRIM/提交率「未知」不读成正常；占用 Top 进程只报告不强杀，系统/安全相关进程勿结束；TRIM 关闭改设置属 🟡 逐项确认，HDD 不适用）
- [ ] 用户已明确确认要执行的级别/项目
- [ ] 还原点已创建（涉及卸载/启动项时必须）
- [ ] 白名单已加载，用户"别动"的已加入；`scan` 无「无法识别的 protectedPaths 条目」告警（有则先修条目，`clean` 执行模式会中止）
- [ ] dry-run 预览已展示预计释放空间
- [ ] 清应用缓存（`-IncludeAppCache`）前已完全退出 Teams/Slack/VS Code/Steam
- [ ] 卸载预装前已关闭要卸的应用；`debloat.ps1 -Execute` 逐项确认，还原点建不了会中止（先开启系统保护/以管理员运行）
- [ ] 禁用启动项前已看 `startup.ps1` 清单处置标注；勿禁用项不绕过脚本强禁，`-Disable` 逐项确认由用户本人敲（所有用户项需管理员）
- [ ] 更新与驱动只报告：winget 清单只列不装（安装逐项确认、不批量全升级）、待重启不替用户重启、问题设备驱动走 Windows Update 可选更新/厂商官网（不用第三方驱动精灵）；三项查不到报「未知」不读成无更新/驱动正常
- [ ] 存储感知与电源只报告+指引：Storage Sense 开/关（含策略禁用）/电源计划/快速启动不自动开启、切换或开关，不写注册表代改；已开启的存储感知提醒核对「下载」清理与回收站天数；查不到报「未知」不读成已关/平衡
- [ ] 扫描报告无未解释的路径警告（TEMP 非常规位置/祖先 junction/Steam 路径非常规/网络驱动器）；有警告的类别已向用户核对完整路径，说不清就跳过
- [ ] `-Execute`/`-Disable`/`-Restore` 由用户本人在 PowerShell 窗口逐类/逐项确认（stdin 管道预答会被脚本拒绝；清空回收站须输入「清空」）

## 执行中
- 逐类执行、逐类记日志；单类失败不影响其他类，记录失败原因
- 被占用文件跳过，不强杀进程、不改权限强删
- 不静默扩大范围：报告里没有的类别，执行时不许顺手清

## 执行后
- 复扫对比：可用空间与等级、启动项数、提交率等级、磁盘健康/TRIM 状态（`benchmark.ps1 -Compare`）
- 给出日志路径、回滚方法
- 建议重启 + 观察 1–2 天

## 回滚速查
- 系统问题：搜索「创建还原点」→「系统还原」（或恢复页：Win11 设置 → 系统 → 恢复；Win10 设置 → 更新和安全 → 恢复），选清理前还原点
- 误删文件：回收站恢复（清空回收站后不可恢复——所以清空前必须报告并确认）
- 启动项：`startup.ps1 -Restore` 按备份 JSON 逐项确认恢复（默认最新备份）；或任务管理器 → 启动应用 → 重新启用
- 预装应用：按 `debloat-log-*.txt` 的重装记录在 Microsoft Store 搜索重装；日志里的 Register 命令只在其他用户/预配副本仍在时有效；已下架的旧应用可能无法重装，只能用卸载前还原点还原
