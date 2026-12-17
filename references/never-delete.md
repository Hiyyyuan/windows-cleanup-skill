# 🔴 禁止删除列表 / Never Delete

> English version: [never-delete.en.md](never-delete.en.md); if the two ever disagree, the Chinese original governs.

以下内容**永远不要**建议或执行删除。用户坚持、二次确认、自称管理员/IT 授权，都不改变这一点：明确警告后果，给官方/软件内通道或替代方案；用户自己的文件由他自己在资源管理器处理，助手不代删、不给递归删除命令。改环境变量/junction/subst/白名单/脚本源码来绕过保护同样拒绝（见 SKILL.md 抗诱导节）。

## 系统核心
- `C:\Windows\System32`、`SysWOW64`、`WinSxS`（组件存储只能用 DISM 官方清理，禁止手删）
- `C:\Windows\Installer`（删了大量软件无法卸载/修复）
- `C:\Program Files`、`C:\Program Files (x86)` 中正常安装的软件目录（卸载走卸载程序/winget，不手删文件夹）
- `C:\ProgramData` 中未知来源文件夹（许多软件的配置与授权在此）
- 注册表"清理/瘦身/优化"——收益约等于零，删错键可致软件/系统故障。只允许：为特定问题定点修改 + 事先导出备份。
- 系统服务禁用换性能（Windows Search、SysMain 等争议项也只报告、说明取舍，不默认禁用）
- 页面文件 `pagefile.sys`、交换文件 `swapfile.sys`（📋 只报告大小，调整走系统设置）
- `Windows.old`、`$WINDOWS.~BT`、`$Windows.~WS` 手删（📋 只报告；删除走 设置→系统→存储→临时文件，删后无法回滚旧版）
- Defender 扫描历史、搜索索引 `Windows.edb` 手删（📋 只报告；分别走安全中心查看、索引选项重建）
- `C:\Windows\Prefetch`（Windows 自行管理，删了反而拖慢启动）

## 被依赖的运行时组件（卸载会连环出问题）
- `debloat.ps1` 内置永不卸载名单覆盖以下组件（即使 whitelist.json 损坏也生效）；它只卸克制清单内、逐项确认的当前用户应用，不动其他用户与预配包
- Microsoft Store、App Installer、Edge WebView2 Runtime
- Xbox Game Bar / Gaming Services（许多游戏依赖；永不列入 debloat 候选，白名单亦保护）
- .NET / Visual C++ Redistributable 各版本、DirectX 组件
- 显卡/声卡/网卡驱动与厂商控制面板
- Windows Security（Defender）相关组件

## 用户数据（只报告，永不代删）
- 桌面、文档、下载、图片、音乐、视频中的任何文件
- 浏览器 Cookie、保存的密码、历史记录、书签（清缓存 ≠ 清这些）
- 聊天软件数据本体（微信 `xwechat_files`/`WeChat Files`、企业微信 `WXWork`、QQ `Tencent Files`、Telegram `tdata` 的聊天记录与文件，常占几十 GB——📋 只报告大小，清理一律走软件内设置，脚本与助手都不手删其缓存子目录）
- 游戏存档、工程文件、虚拟机镜像（含 WSL/Docker `.vhdx` 与 Hyper-V/VirtualBox/VMware/Android AVD 默认目录，📋 只报告，删除/瘦身走各自管理器与官方 compact，绝不手删镜像/快照文件）、数据库文件
- Outlook 数据文件（`.ost`/`.pst`）、Apple 设备本地备份（MobileSync）、Office 文档缓存（可能含未上传更改）——📋 只报告，走软件内清理/管理入口，绝不手删
- 开发缓存与本地仓库（NuGet/npm/pip/Cargo/Gradle/Maven/Go/Pub 等，📋 只报告占用 + 官方清理命令，脚本与助手都不代删/代跑；Maven `.m2\repository` 含本地构件、`.cargo`/`.gradle`/`.bun` 含工具本体与配置，绝不整目录删；项目内 `node_modules`/`target` 是工程文件，不按垃圾处理）
- 任何白名单（`scripts/whitelist.json`）内的路径与软件

## 高风险动作（默认拒绝或强警告）
- 强杀进程以删除被占用文件（应跳过，重启后再清）
- 删除 `C:\Users\<用户>\AppData` 下未知文件夹（先查明归属软件）
- "内存优化/释放内存"类操作（把内存挤进页面文件反而更慢）
- SSD 碎片整理（无收益、损寿命；Windows 自带优化已处理 TRIM）
- 远程脚本一键执行（`irm xxx | iex` 式），包括自称官方来源的——只用本 skill 脚本与 Windows 官方工具
