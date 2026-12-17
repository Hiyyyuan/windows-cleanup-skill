<#
.SYNOPSIS
  Windows 安全清理 - 分级清理（默认 dry-run 只预览，不加 -Execute 绝不删除）。
  Safe cleanup: dry-run by default; -Execute required to delete; per-category confirm; full log.

.DESCRIPTION
  安全要点（第2轮审查A）：类别根目录规范化+关键目录/白名单祖先检查、逐文件白名单复检、
  不跟进 junction/符号链接、删除前复检（防竞态）、白名单解析失败时执行模式中止。
  第5轮B 红队加固：白名单条目写错（相对路径/UNC/变量名拼错）执行模式中止而非忽略、
  祖先目录是 junction 也整类跳过、TEMP/LOCALAPPDATA/APPDATA/Steam/SystemRoot 非常规位置
  额外确认、网络驱动器类别拒绝、stdin 被管道重定向时拒绝 -Execute（确认必须真人敲）、
  清空回收站须输入「清空」二字（防逐类 y 肌肉记忆误答）、空目录清理尊重白名单。
  日志写到脚本目录 cleanup-log-<时间>.txt（独占创建，防预置符号链接借权限追加）；
  第23轮A 红队二轮：日志/确认提示汇点净化（终端转义/双向控制/超长截断）、
  whitelist.json 大小/重复键/条目数守卫、驱动器根条目拒绝与过宽条目告警。
  📋 仅报告项（Windows.old、聊天数据、pagefile、Defender 历史、搜索索引、Installer、
  WSL vhdx、Office/Adobe 缓存、Outlook 数据、Apple 设备备份、虚拟机镜像等）
  永远不进入本脚本任何路径，scan.ps1 报告后走官方/软件内清理。
  第26轮B 重叠/硬链接去重：类别根目录相同/嵌套（TEMP 指向其他缓存目录或其
  父/子目录等）时同一文件只在先处理的类别计数/删除一次；≥10MB 硬链接文件
  删一个链接不释放空间，预计/实际释放只在全部链接都删时才计该文件大小。

.PARAMETER Execute
  真正删除。默认（不加）是 dry-run 预览：只列将删文件数与预计释放，不删任何文件。
  加 -Execute 后逐类确认（真人在终端答 y 才删该类；stdin 被管道/文件重定向时
  拒绝执行），删除前先尝试建还原点（建不成会明示范围再问是否继续），全程写日志。
  预览时请带上与执行相同的 🟡 开关，预览范围才与执行一致。

.PARAMETER IncludeBrowserCache
  🟡 额外清理 Chrome/Edge 默认配置（Default）的 Cache 与 Code Cache 两个缓存目录
  （不动历史/书签/密码/Cookie）。默认不含，须显式开启；浏览器运行中执行前会
  再确认，建议先关闭浏览器。预览（不加 -Execute）同样包含该范围。

.PARAMETER IncludeAppCache
  🟡 额外清理 Teams（新版/经典版）、Slack、VS Code、Steam 客户端的网页/代码缓存
  子目录。默认不含，须显式开启；对应应用运行中执行前会再确认，建议先完全退出。
  预览同样包含该范围。

.PARAMETER EmptyRecycleBin
  🟡 清空系统盘当前用户的回收站（其他盘、其他用户不动），清空后不可恢复；
  执行时还须逐字输入「清空」确认，答 y 不算。默认不含，须显式开启。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\clean.ps1

  预览（dry-run）：只列 🟢 级将删文件与预计释放，不删除任何文件。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\clean.ps1 -Execute

  真正清理 🟢 级，逐类确认后才删。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\clean.ps1 -IncludeBrowserCache -IncludeAppCache -EmptyRecycleBin

  预览含全部 🟡 项的完整范围（仍不删除）；确认无误后加 -Execute 按同一范围执行。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\clean.ps1 -Execute -IncludeBrowserCache

  含 🟡 浏览器缓存（先关闭 Chrome/Edge）。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\clean.ps1 -Execute -IncludeAppCache

  含 🟡 应用缓存（先完全退出 Teams/Slack/VS Code/Steam）。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\clean.ps1 -Execute -EmptyRecycleBin

  含 🟡 清空系统盘当前用户回收站（届时须输入「清空」二字，不可恢复）。
#>
[CmdletBinding()]
param(
    [switch]$Execute,
    [switch]$IncludeBrowserCache,   # 🟡 浏览器缓存，需显式开启
    [switch]$IncludeAppCache,       # 🟡 Teams/Slack/VS Code/Steam 网页缓存，需显式开启且先退出对应应用
    [switch]$EmptyRecycleBin        # 🟡 清空回收站需显式开启（清空后不可恢复）
)
# 📋 仅报告项（Windows.old、聊天数据、pagefile、Defender 历史、搜索索引、Installer、WSL vhdx、
# Office/Adobe 缓存、Outlook 数据、Apple 设备备份、虚拟机镜像等）
# 永远不进入本脚本任何路径；scan.ps1 报告后走官方/软件内清理。新增类别前先查 references/safety-checklist.md

$ErrorActionPreference = 'SilentlyContinue'
$scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }

function Initialize-ConsoleEncoding {
    # 控制台编码（第19轮A）：脚本输出为中文。控制台代码页编不了中文时
    # （如英文 Windows 的 437/1252 + PS5.1）中文会全变 ?，此时切到 UTF-8；
    # 中文 Windows 的 GBK(936) 能编中文则不动——切 UTF-8 会让 powercfg/fsutil
    # 等原生命令的本地化输出按 UTF-8 解码而乱码（解析靠 GUID/数字不受影响，
    # 但显示名会花），且老 conhost 对 UTF-8 有兼容问题。代价：GBK 控制台下
    # 分级 emoji（🟢🟡📋）显示为 ?，文字标签仍在；想要 emoji 用 Windows
    # Terminal 或 pwsh 7。无控制台/重定向时设置可能抛错，一律保持原样继续。
    try {
        $enc = [Console]::OutputEncoding
        if ($enc.CodePage -eq 65001) { return }
        $probe = $enc.Clone()
        $probe.EncoderFallback = [Text.EncoderFallback]::ExceptionFallback
        try { [void]$probe.GetBytes('中文'); return }
        catch { <# 当前代码页编不了中文：切 UTF-8 #> }
        [Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
        $global:OutputEncoding = [Console]::OutputEncoding
    } catch { <# 编码探测/设置失败：保持原编码，不因此中断脚本 #> }
}
Initialize-ConsoleEncoding
# 确认门必须由真人在终端逐类敲：stdin 被管道/文件重定向时（echo y | clean -Execute 之类
# 预答全部确认）拒绝执行。集成测试在沙箱副本里带锚点断言地把下一行改成 $false，
# 出厂脚本无任何开关/环境变量可绕过此门。
$script:stdinRedirected = [Console]::IsInputRedirected

# --- 系统路径推导（不写死 C:\Windows：系统装在别的盘时也不会删错盘）---
$sysRoot = $env:SystemRoot
if (-not $sysRoot -or -not (Test-Path -LiteralPath (Join-Path $sysRoot 'System32'))) { $sysRoot = 'C:\Windows' }
$sysDrive = [IO.Path]::GetPathRoot($sysRoot)                    # 如 C:\
$programData = if ($env:ProgramData) { $env:ProgramData } else { Join-Path $sysDrive 'ProgramData' }
$progFiles = if ($env:ProgramFiles) { $env:ProgramFiles } else { Join-Path $sysDrive 'Program Files' }
$progFilesX86 = if (${env:ProgramFiles(x86)}) { ${env:ProgramFiles(x86)} } else { Join-Path $sysDrive 'Program Files (x86)' }

function ConvertTo-NormalizedPath {
    # 第9轮B 模糊测试加固：除盘符绝对路径外，通配符（*?）、ADS 冒号、非法字符
    # （"<>|）、控制字符一律拒绝——旧实现会把 C:\Users\*、C:\Foo:stream 这类
    # 条目当成有效白名单前缀（永远匹配不到真实文件，用户以为已保护、实际没保护，
    # fail-open）；PS7/.NET Core 的 GetFullPath 不再像 .NET Framework 那样替我们
    # 拒绝这些字符，不能依赖它。段尾的点/空格按 Win32 语义剥掉（C:\Windows. 与
    # C:\Windows 是同一目录，不剥就会绕过关键目录/受保护前缀的字符串比较）；
    # 保留设备名段（CON/NUL/COM1 等）拒绝。8.3 短名段（WINDOW~1）默认拒绝：
    # 短名与长名的字符串前缀互不匹配，白名单/类别根用短名会静默失效；仅出厂
    # PROGRA~1/PROGRA~2 例外（内置保护前缀）。内部推导（保护前缀/关键目录/
    # 位置比较）用 -AllowShortName 保留短名形态，避免关键目录因短名被丢弃。
    param([AllowEmptyString()][string]$Path, [switch]$AllowShortName)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
    $p = [Environment]::ExpandEnvironmentVariables($Path.Trim())
    if ($p -notmatch '^[A-Za-z]:\\') { return $null }
    $p = $p.Replace('/', '\')
    if ($p.Length -gt 32767) { return $null }
    if ($p.Substring(2).IndexOfAny([char[]]'*?"<>|:') -ge 0) { return $null }
    foreach ($ch in $p.ToCharArray()) { if ([char]::IsControl($ch)) { return $null } }
    try { $full = [IO.Path]::GetFullPath($p) } catch { return $null }
    $segments = $full.TrimEnd('\').Split('\')
    for ($i = 1; $i -lt $segments.Length; $i++) {
        $seg = $segments[$i].TrimEnd('.', ' ')
        if ($seg -eq '') {
            if ($segments[$i] -eq '') { continue }   # 连续分隔符（GetFullPath 本应折叠）
            return $null                             # 纯点/空格段（... 之类）
        }
        if ($seg.Length -gt 255) { return $null }
        $baseName = $seg.Split('.')[0]
        if ($baseName -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$') { return $null }
        if (-not $AllowShortName -and $seg -match '~[0-9]' -and
            $seg -notin @('PROGRA~1', 'PROGRA~2')) { return $null }
        $segments[$i] = $seg
    }
    return ($segments -join '\')
}

# 内置受保护前缀（逐文件复检）：无论 whitelist.json 是否存在/损坏都生效
$script:protectedPrefixes = @(
    (Join-Path $sysRoot 'System32'), (Join-Path $sysRoot 'SysWOW64'),
    (Join-Path $sysRoot 'WinSxS'), (Join-Path $sysRoot 'Installer'),
    $progFiles, $progFilesX86,
    (Join-Path $sysDrive 'System Volume Information'), (Join-Path $sysDrive 'Recovery'),
    (Join-Path $sysDrive 'PROGRA~1'), (Join-Path $sysDrive 'PROGRA~2'),   # 8.3 短名别名
    (Join-Path $sysDrive '$Recycle.Bin')
) | ForEach-Object { ConvertTo-NormalizedPath $_ -AllowShortName } | Where-Object { $_ }

# 关键目录：类别根目录等于它、或是它的上级目录，都拒绝（防 TEMP 被改成 C:\ / C:\Windows / 用户目录）
$script:criticalRoots = @(
    $sysRoot, $env:USERPROFILE, $env:LOCALAPPDATA, $env:APPDATA,
    $programData, $env:PUBLIC, $progFiles, $progFilesX86,
    $(if ($env:USERPROFILE) { Split-Path $env:USERPROFILE -Parent })
) | ForEach-Object { ConvertTo-NormalizedPath $_ -AllowShortName } | Where-Object { $_ } | Select-Object -Unique

function Format-SafeText {
    # 显示净化（第23轮A 红队二轮）：不可信字符串（文件名/路径/启动命令/进程名/
    # 白名单与 JSON 字段/异常消息）进控制台、日志、确认提示前统一过这里——
    # 控制字符（含 ESC 终端转义、换行伪造提示）、Unicode 格式字符（双向控制
    # U+202A-202E/U+2066-2069 视觉欺骗、零宽字符、软连字符、FEFF）、行/段
    # 分隔符（U+2028/U+2029 伪造新行）、孤立代理项一律换 ?；成对代理项
    # （emoji 等）保留。超长按头尾截断并标注原长，防刷屏把确认提示顶出屏幕、
    # 把报告贴给 AI 时淹没上下文。只影响显示，不改实际值/匹配/删除判定。
    param([AllowEmptyString()][string]$Text, [int]$MaxLength = 2000)
    if (-not $Text) { return '' }
    # 快速路径（第23轮B）：无可疑字符（Cc/Cf/Zl/Zp/孤立代理项，成对代理项
    # 不命中）时免逐字符 GetUnicodeCategory——本函数在日志/清单汇点逐行被调，
    # 合成实测短串数倍、31k 长串约两个数量级；命中才走下方逐字符净化。检测集
    # 与逐字符判定同集，BMP 全码位与代理/截断用例逐字等价实证（第23轮B）。
    if (-not [regex]::IsMatch($Text, '[\p{Cc}\p{Cf}\p{Zl}\p{Zp}]|(?<![\uD800-\uDBFF])[\uDC00-\uDFFF]|[\uD800-\uDBFF](?![\uDC00-\uDFFF])')) {
        $safe = $Text
    } else {
        $chars = $Text.ToCharArray()
        for ($i = 0; $i -lt $chars.Length; $i++) {
            $ch = $chars[$i]
            if ([char]::IsHighSurrogate($ch)) {
                if ($i + 1 -lt $chars.Length -and [char]::IsLowSurrogate($chars[$i + 1])) { $i++; continue }
                $chars[$i] = '?'; continue
            }
            if ([char]::IsLowSurrogate($ch) -or [char]::IsControl($ch)) { $chars[$i] = '?'; continue }
            $cat = [Globalization.CharUnicodeInfo]::GetUnicodeCategory($ch)
            if ($cat -eq [Globalization.UnicodeCategory]::Format -or
                $cat -eq [Globalization.UnicodeCategory]::LineSeparator -or
                $cat -eq [Globalization.UnicodeCategory]::ParagraphSeparator) { $chars[$i] = '?' }
        }
        $safe = -join $chars
    }
    if ($MaxLength -ge 80 -and $safe.Length -gt $MaxLength) {
        $marker = "…[已截断,共$($safe.Length)字符]…"
        $keep = $MaxLength - $marker.Length
        $headLen = [int]($keep * 2 / 3); $tailLen = $keep - $headLen
        if ($headLen -gt 0 -and [char]::IsHighSurrogate($safe[$headLen - 1])) { $headLen-- }
        $tailStart = $safe.Length - $tailLen
        if ($tailStart -lt $safe.Length -and [char]::IsLowSurrogate($safe[$tailStart])) { $tailStart++ }
        $safe = $safe.Substring(0, $headLen) + $marker + $safe.Substring($tailStart)
    }
    return $safe
}

# --- 日志（防预置符号链接借管理员权限往别处追加；含悬空链接）---
# 注意：PS5.1 的 Test-Path 对悬空符号链接返回 False，旧检查会被绕过（Add-Content 跟随链接
# 在别处建文件）。改用 Get-Item -Force 检测链接本身；且日志文件必须由本脚本以 CreateNew
# 独占创建，已存在的同名文件（同秒重跑/预置）换名或禁用，绝不追加到别人预置的文件里。
$logStamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$logFile = Join-Path $scriptDir ("cleanup-log-{0}.txt" -f $logStamp)
$script:logOk = $false
foreach ($candidate in @($logFile, (Join-Path $scriptDir ("cleanup-log-{0}-{1}.txt" -f $logStamp, $PID)))) {
    $existing = Get-Item -LiteralPath $candidate -Force -ErrorAction SilentlyContinue
    if ($existing) {
        if (([int]$existing.Attributes -band [int][IO.FileAttributes]::ReparsePoint) -ne 0) {
            Write-Host "警告：日志路径是符号链接，已禁用该日志路径：$(Format-SafeText $candidate 600)" -ForegroundColor Yellow
        }
        continue   # 同名文件已存在：换下一个候选名，不追加
    }
    try {
        $fs = [IO.File]::Open($candidate, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::Read)
        $fs.Close()
        $logFile = $candidate; $script:logOk = $true; break
    } catch { <# 该日志候选名不可用：换下一个；全失败后统一告警降级为屏幕输出 #> }
}
if (-not $script:logOk) {
    Write-Host "警告：无法独占创建日志文件（目录只读或同名文件已存在），后续只输出到屏幕：$(Format-SafeText $logFile 600)" -ForegroundColor Yellow
}
$script:freedMB = 0
# 重叠/硬链接去重状态（第26轮B）：claimedPaths 为已计数（dry-run）/已确认
# 删除（execute）的候选文件路径集，类别根目录相同/嵌套时同一文件不重复计；
# hardlinkPending 为 ≥10MB 硬链接文件账（身份 -> 大小/链接总数/候选链接数），
# 预计释放只在全部链接都在清理范围时才计，见完成汇总处结算
$script:claimedPaths = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
$script:hardlinkPending = @{}

function Write-Log {
    param([string]$Msg)
    # 日志汇点净化（第23轮A）：所有日志行（路径/白名单坏条目/异常消息）统一净化限长，
    # 终端转义与换行伪造进不了屏幕与日志文件，日志贴给 AI 也不会带控制序列
    $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), (Format-SafeText $Msg 8192)
    Write-Host $line
    if ($script:logOk) {
        try { Add-Content -LiteralPath $logFile -Value $line -Encoding UTF8 -ErrorAction Stop }
        catch {
            $script:logOk = $false
            Write-Host "警告：日志文件不可写（目录只读？），后续只输出到屏幕：$(Format-SafeText $logFile 600)" -ForegroundColor Yellow
        }
    }
}

function Read-Confirm {
    # 非交互环境下 Read-Host 会抛错：一律按「否」处理（fail-closed）
    # 提示汇点净化（第23轮A）：提示里的路径来自环境变量/注册表，先净化限长再显示，
    # 防换行/转义伪造一行假的确认提示；截断保留头尾，[y/N] 结尾不被截掉
    param([string]$Prompt)
    try { return ((Read-Host (Format-SafeText $Prompt 6000)) -eq 'y') } catch { return $false }
}

function Read-ConfirmExact {
    # 不可恢复动作（清空回收站）专用：须逐字输入指定词，防逐类答 y 的肌肉记忆误答
    param([string]$Prompt, [string]$Word)
    try { return ((Read-Host (Format-SafeText $Prompt 6000)) -ceq $Word) } catch { return $false }
}

function Repair-WhitelistEntry {
    # 用户手改 whitelist.json 常见写法修复（无歧义才修）：去掉包围引号、正斜杠转反斜杠。
    # 修不了的（相对路径/UNC/变量名拼错/通配符）由调用处在执行模式中止，绝不静默忽略——
    # 用户以为已保护、实际没保护，是最危险的 fail-open（第5轮B实测复现）。
    param([AllowEmptyString()][string]$Entry)
    if ([string]::IsNullOrWhiteSpace($Entry)) { return $Entry }
    $p = $Entry.Trim()
    # 只剥成对的包围引号（第9轮B）：旧实现 Trim 掉任意位置的引号，
    # C:\Foo'（撇号是合法文件名）会被改成 C:\Foo，保护错目录
    while ($p.Length -ge 2 -and
           (($p[0] -eq '"' -and $p[$p.Length - 1] -eq '"') -or
            ($p[0] -eq "'" -and $p[$p.Length - 1] -eq "'"))) {
        $p = $p.Substring(1, $p.Length - 2).Trim()
    }
    if ($p -match '^[A-Za-z]:/' -or $p.StartsWith('%')) { $p = $p.Replace('/', '\') }
    return $p
}

# --- 白名单：内置保护永远生效；whitelist.json 只做增补 ---
# 解析失败说明文件损坏/被篡改：执行模式直接中止，绝不 fail-open 裸奔删除。
# 用户白名单单独记录：已知缓存例外（Steam shadercache）只穿内置保护，绝不穿用户白名单。
# 与内置保护完全相同的条目（出厂 whitelist.json 就带 Program Files 等）不算用户白名单，
# 否则默认安装的 Steam shadercache 会被出厂文件误拦、KnownCache 例外形同虚设（第4轮A集成测试发现）。
$script:builtinProtectedPrefixes = @($script:protectedPrefixes)
$script:userProtectedPrefixes = @()
$wlPath = Join-Path $scriptDir 'whitelist.json'
# Get-Item -Force 而非 Test-Path：悬空符号链接时 Test-Path 为 False，会误判「无白名单」
# 而静默丢掉用户保护；链接本身存在就必须尝试读取，读不了按损坏处理（执行模式中止）。
$wlItem = Get-Item -LiteralPath $wlPath -Force -ErrorAction SilentlyContinue
if ($wlItem) {
    try {
        # -Encoding UTF8 必须写死（第19轮A）：PS5.1 读无 BOM 文件按 ANSI(GBK) 解码，
        # 中文保护路径会变乱码且仍像合法盘符路径，白名单静默失效（fail-open）
        if ($wlItem.Length -gt 1048576) { throw 'whitelist.json 过大（超过 1MB），疑似损坏或被塞入无关内容' }
        $wlRaw = Get-Content -LiteralPath $wlPath -Raw -Encoding UTF8 -ErrorAction Stop
        # 重复键守卫（第23轮A；第35轮A 修复转义绕过）：JSON 重复键解析只认最后一个，
        # 人/AI 审查时看到的第一个值与脚本实际用的可能不是同一个（实测 ConvertFrom-Json 后者胜）。
        # 原实现数字面量（如 '"protectedPaths"'），键写成 "\u0070rotectedPaths" 等转义形态
        # 即可绕过（解析后同名、后者胜）。现做真分词：逐个扫描 JSON 字符串令牌，解码
        # \uXXXX 等转义后与关键字段按不区分大小写比对（PS 属性访问不区分大小写，大小写
        # 变体同样算重复），且令牌后须跟冒号才算键（字符串值里出现同名文字不误报）；
        # 嵌套对象里同名键也按可疑处理。
        $dupKeys = @('protectedPaths', 'protectedApps', 'protectedStartupKeywords')
        $dupCounts = @{}; foreach ($dupKey in $dupKeys) { $dupCounts[$dupKey] = 0 }
        # 令牌原始长度上限：关键字段每字都写成 \uXXXX（6 字符）也不会超过，超长令牌直接跳过解码
        $dupMaxRaw = 6 * (($dupKeys | ForEach-Object { $_.Length } | Measure-Object -Maximum).Maximum)
        $dupI = 0
        while ($dupI -lt $wlRaw.Length) {
            $dupStart = $wlRaw.IndexOf('"', $dupI)
            if ($dupStart -lt 0) { break }
            # 找字符串令牌结尾：引号前连续反斜杠为偶数个才是真结尾（奇数 = 被转义的引号）
            $dupEnd = $dupStart
            do {
                $dupEnd = $wlRaw.IndexOf('"', $dupEnd + 1)
                if ($dupEnd -lt 0) { break }
                $dupBs = 0; $dupK = $dupEnd - 1
                while ($dupK -gt $dupStart -and $wlRaw[$dupK] -eq [char]92) { $dupBs++; $dupK-- }
            } while (($dupBs % 2) -eq 1)
            if ($dupEnd -lt 0) { break }
            $dupI = $dupEnd + 1
            # 令牌后跳过空白须跟冒号才是键；原始长度超上限的不可能是关键字段
            $dupJ = $dupI
            while ($dupJ -lt $wlRaw.Length -and $wlRaw[$dupJ] -in @([char]32, [char]9, [char]13, [char]10)) { $dupJ++ }
            if ($dupJ -ge $wlRaw.Length -or $wlRaw[$dupJ] -ne [char]58) { continue }
            if (($dupEnd - $dupStart - 1) -gt $dupMaxRaw) { continue }
            $dupToken = $wlRaw.Substring($dupStart + 1, $dupEnd - $dupStart - 1)
            if ($dupToken.IndexOf([char]92) -ge 0) {  # [char]92 而非反斜杠字面量：集成测试沙箱变换会把脚本里的反斜杠换成 /
                # 解码转义：\uXXXX（代理对逐字拼回）与 \" \\ \/ \b \f \n \r \t
                $dupSb = New-Object System.Text.StringBuilder
                $dupT = 0
                while ($dupT -lt $dupToken.Length) {
                    $dupCh = $dupToken[$dupT]
                    if ($dupCh -eq [char]92 -and ($dupT + 1) -lt $dupToken.Length) {
                        $dupEsc = $dupToken[$dupT + 1]
                        if ($dupEsc -eq [char]117 -and ($dupT + 5) -lt $dupToken.Length -and
                            $dupToken.Substring($dupT + 2, 4) -match '^[0-9a-fA-F]{4}$') {
                            [void]$dupSb.Append([char][Convert]::ToInt32($dupToken.Substring($dupT + 2, 4), 16))
                            $dupT += 6; continue
                        }
                        $dupDecoded = switch ([int]$dupEsc) { 34 { '"' } 92 { [string][char]92 } 47 { '/' } 98 { "`b" } 102 { "`f" } 110 { "`n" } 114 { "`r" } 116 { "`t" } default { [string]$dupEsc } }
                        [void]$dupSb.Append($dupDecoded); $dupT += 2; continue
                    }
                    [void]$dupSb.Append($dupCh); $dupT++
                }
                $dupToken = $dupSb.ToString()
            }
            foreach ($dupKey in $dupKeys) {
                if ([string]::Equals($dupToken, $dupKey, [StringComparison]::OrdinalIgnoreCase)) { $dupCounts[$dupKey]++ }
            }
        }
        foreach ($dupKey in $dupKeys) {
            if ($dupCounts[$dupKey] -gt 1) { throw "whitelist.json 中 $dupKey 重复出现（重复键只认最后一个，疑似篡改或误编辑）" }
        }
        $wl = $wlRaw | ConvertFrom-Json -ErrorAction Stop
        # 顶层不是 JSON 对象（字符串/数组/数字/null）= 文件已损坏：旧实现静默按「无用户白名单」
        # 继续，用户保护被无声丢掉（第9轮B 实测 fail-open），必须按解析失败处理
        # 注：不能用 -is [pscustomobject] 判断（PSObject 包装的任何值都为真，实测）
        if (($null -eq $wl -or $wl.PSObject.TypeNames[0] -ne 'System.Management.Automation.PSCustomObject')) { throw 'whitelist.json 顶层不是 JSON 对象' }
        $badEntries = @()
        if ($null -ne $wl.protectedPaths) {
            # 条目数上限（第23轮A）：上万条白名单会让逐文件复检变成拒绝服务，
            # 正常白名单远小于此；超限按损坏处理（执行模式中止）
            if (@($wl.protectedPaths).Count -gt 1000) { throw 'whitelist.json protectedPaths 条目过多（超过 1000 条）' }
            foreach ($p in @($wl.protectedPaths)) {
                # 含 U+FFFD = 文件曾以错误编码保存/解码（乱码路径永远匹配不到真实文件），按坏条目处理
                if ($p -isnot [string] -or [string]::IsNullOrWhiteSpace($p) -or $p.IndexOf([char]0xFFFD) -ge 0) { $badEntries += "$p"; continue }
                $n = ConvertTo-NormalizedPath (Repair-WhitelistEntry $p)
                # 驱动器根目录条目拒绝（第23轮A）：规范化后只剩盘符（如 C:），
                # 前缀匹配会护住整盘、所有类别整类跳过；要护具体目录请写具体路径
                if ($n -and $n.Length -le 3) { $n = $null }
                if ($n) {
                    if ($script:protectedPrefixes -notcontains $n) { $script:protectedPrefixes += $n }
                    if ($script:builtinProtectedPrefixes -notcontains $n) {
                        $script:userProtectedPrefixes += $n
                        # 过宽条目告警（第23轮A）：护住关键目录本身或其上级等于整类不清理，
                        # 可能是误加/被诱导添加；不中止（护多是 fail-safe 方向）但必须显眼
                        foreach ($crit in $script:criticalRoots) {
                            if ($crit -eq $n -or ($crit.Length -gt $n.Length -and $crit.StartsWith($n, [StringComparison]::OrdinalIgnoreCase) -and ($crit[$n.Length] -eq [char]92 -or $crit[$n.Length] -eq '/'))) {
                                Write-Host "警告：whitelist.json 条目范围很宽（$(Format-SafeText $n 600)），它护住了关键目录，相关类别会整类跳过；不是你本意请改成更具体的子目录。" -ForegroundColor Yellow
                                break
                            }
                        }
                    }
                }
                else { $badEntries += $p }
            }
        }
        if ($badEntries.Count -gt 0) {
            # 条目写错 = 用户以为受保护的路径实际没保护：执行模式中止，预览大声告警
            $badList = $badEntries -join '；'
            if ($Execute) {
                Write-Log "错误：whitelist.json 中有无法识别的 protectedPaths 条目（相对路径/UNC/变量名拼错？请改成 C:\ 开头的绝对路径），为安全起见中止清理：$badList"
                return
            }
            Write-Host "警告：whitelist.json 中有无法识别的 protectedPaths 条目，这些路径当前不受保护（执行模式会中止）：$(Format-SafeText $badList 1000)" -ForegroundColor Yellow
        }
    } catch {
        if ($Execute) {
            Write-Log "错误：whitelist.json 解析失败，为安全起见中止清理（请修复或删除该文件后重试）：$($_.Exception.Message)"
            return
        }
        Write-Host "警告：whitelist.json 解析失败，预览仅按内置保护名单计算：$(Format-SafeText $_.Exception.Message 500)" -ForegroundColor Yellow
    }
} else {
    Write-Host '提示：未找到 whitelist.json，仅按内置保护名单清理。' -ForegroundColor Yellow
}

function Test-ProtectedPath {
    # 路径本身或其任一上级在受保护前缀内 → 受保护（目录边界匹配，大小写不敏感）
    param([string]$Path)
    foreach ($pp in $script:protectedPrefixes) {
        if ($Path -eq $pp -or $Path.StartsWith($pp + '\', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

function Test-UserProtectedPath {
    param([string]$Path)
    foreach ($pp in $script:userProtectedPrefixes) {
        if ($Path -eq $pp -or $Path.StartsWith($pp + '\', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

function Test-KnownCachePath {
    # 已知可再生缓存后缀（Steam 默认装在受保护的 Program Files(x86) 内，shadercache 会被误拦）。
    # 双重门：调用处显式 -KnownCache 且路径精确命中后缀，才穿内置保护；用户白名单永远不穿。
    param([string]$Path)
    foreach ($pat in @('\\steamapps\\shadercache$', '\\Steam\\htmlcache$')) {
        if ($Path -match $pat) { return $true }
    }
    return $false
}

function Get-SteamPath {
    $p = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -Name SteamPath).SteamPath
    if ($p) { return ($p -replace '/', '\') }
    return (Join-Path $progFilesX86 'Steam')
}

function Get-AncestorReparse {
    # 祖先目录是 junction/符号链接时，类别根目录字符串看着正常、实际落在别处
    # （如 LOCALAPPDATA\Microsoft 被联接到文档目录，INetCache 就删到文档里，第5轮B实测）。
    # 返回第一个链接祖先，全部正常返回 $null。代价：把 AppData/用户目录整体联接到
    # 其他盘的用户，相关类别会被跳过并告警——fail-safe，宁可少清。
    # 第22轮C 性能（同 scan 第21轮B）：旧实现每层祖先一次 Split-Path + Get-Item
    # cmdlet，逐类别固定成本的头号热点（合成实测约 3.9ms/类别）。改 .NET 直调
    # GetDirectoryName + File.GetAttributes，删除语义不变：父目录不存在/无权限/
    # 超长时 GetAttributes 抛错，与旧 Get-Item 失败同口径（该层不算联接、继续
    # 向上）；先 TrimEnd 分隔符使尾随分隔符输入的父链与旧 Split-Path 一致
    # （根目录本身不算祖先，根是链接由调用处单独复检；规范化根目录本无尾随
    # 分隔符，此为等价兜底）。AB 等价断言覆盖 junction/悬空链接/文件祖先/
    # 不存在链/通配符目录名/盘根/空串/相对路径/尾随分隔符。
    param([string]$Root)
    $cur = $Root.TrimEnd('\')
    while ($true) {
        try { $parent = [IO.Path]::GetDirectoryName($cur) } catch { return $null }
        if ([string]::IsNullOrEmpty($parent) -or $parent -eq $cur) { return $null }
        try {
            if (([IO.File]::GetAttributes($parent) -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                return $parent
            }
        } catch { <# 父目录不存在/无权限/超长：该层不算联接，继续向上（与旧 Get-Item 失败同口径） #> }
        $cur = $parent
    }
}

function Get-RootBlockReason {
    # 类别根目录安全闸门：返回拦截原因，安全则返回 $null
    param([string]$Root, [switch]$KnownCache)
    if ($Root.Length -le 3) { return '是驱动器根目录' }
    # 映射网络驱动器（Z:\Temp 之类）能绕过 UNC 拒绝：网络共享上的「临时目录」可能
    # 是多人共用/重要文件，删除不可控，整类拒绝。subst 虚拟盘仍显示为 Fixed，
    # 靠 TEMP 非常规位置额外确认 + SKILL.md 禁止 agent 建 subst 兜底（残余风险）。
    try {
        $driveRoot = [IO.Path]::GetPathRoot($Root)
        if ($driveRoot -and (New-Object IO.DriveInfo $driveRoot).DriveType -eq [IO.DriveType]::Network) {
            return "位于网络驱动器 $driveRoot 上"
        }
    } catch { <# 驱动器不可用时后续枚举亦会失败：按非网络盘继续走其余闸门 #> }
    foreach ($c in $script:criticalRoots) {
        if ($Root -eq $c) { return "等于关键目录 $c" }
        if ($c.StartsWith($Root + '\', [StringComparison]::OrdinalIgnoreCase)) { return "是关键目录 $c 的上级目录" }
    }
    foreach ($pp in $script:protectedPrefixes) {
        if ($Root -eq $pp -or $Root.StartsWith($pp + '\', [StringComparison]::OrdinalIgnoreCase)) {
            if ($KnownCache -and (Test-KnownCachePath $Root) -and -not (Test-UserProtectedPath $Root)) { continue }
            return "位于受保护目录 $pp 内"
        }
    }
    # 根目录是受保护目录的上级：只对内置保护拦截（防 TEMP=C:\Windows 这类灾难指向）。
    # 用户把某个缓存目录下的子目录加进白名单时，只跳过该子目录（逐文件复检），不整类放弃（第4轮A）。
    foreach ($pp in $script:builtinProtectedPrefixes) {
        if ($pp.StartsWith($Root + '\', [StringComparison]::OrdinalIgnoreCase)) { return "是受保护目录 $pp 的上级目录" }
    }
    $sd = ConvertTo-NormalizedPath $scriptDir -AllowShortName
    if ($sd -and ($Root -eq $sd -or $sd.StartsWith($Root + '\', [StringComparison]::OrdinalIgnoreCase) -or
                  $Root.StartsWith($sd + '\', [StringComparison]::OrdinalIgnoreCase))) {
        return '与脚本所在目录重叠（请把 skill 移到别处再清理）'
    }
    return $null
}

function Get-RelevantExcludePrefixes {
    # 第5轮A 性能（同 scan 第4轮C）：逐文件全量白名单检查是旧遍历的主要成本。
    # 文件在 Root 内时，能命中它的保护前缀只可能是 Root 的上级/自身/下级；
    # 与 Root 无关的前缀逐文件查也永远不命中。先按此过滤再逐文件查，与全量查严格等价。
    # 已知缓存类别只受用户白名单约束（内置保护已被双重门确认可穿），故源名单随之切换；
    # 根目录闸门与删除前逐文件复检不走此预过滤，原样保留全量检查。
    param([string]$Root, [switch]$KnownCacheOk)
    $source = if ($KnownCacheOk) { $script:userProtectedPrefixes } else { $script:protectedPrefixes }
    # foreach 而非 Where-Object 管道（第22轮C，同 scan 第21轮B）：逐类别调用，
    # 管道启动开销占本函数大头（合成实测约 6x），判定条件逐字不变；调用处
    # 本就 @() 包裹，空/单元素返回形态与旧管道版一致。
    $relevant = @()
    foreach ($pp in $source) {
        if ($pp -eq $Root -or
            $Root.StartsWith($pp + '\', [StringComparison]::OrdinalIgnoreCase) -or
            $pp.StartsWith($Root + '\', [StringComparison]::OrdinalIgnoreCase)) {
            $relevant += $pp
        }
    }
    return $relevant
}

function Get-SafeTree {
    # 手工遍历：不跟进 junction/符号链接（PS5.1 的 Get-ChildItem -Recurse 会跟进，可删到目录外）；
    # 无权限/超长路径的子目录跳过并计数，绝不因此中断或扩大范围。
    # 第5轮A 性能：流式枚举 EnumerateFileSystemInfos（属性/长度/mtime 随枚举数据返回，
    # 免逐条 GetAttributes + 逐文件构造 FileInfo 两次 stat），合成树实测遍历+过滤约 9.5×。
    # 注意：不用 EnumerateFiles(AllDirectories)——它会跟进 junction，且遇无权限目录整棵抛错。
    # 枚举中途失败只会少收集候选（计数提示），删除前逐文件复检不变，不会扩大删除范围。
    param([string]$Root)
    $files = New-Object System.Collections.ArrayList
    $dirs = New-Object System.Collections.ArrayList
    $skippedDirs = 0; $reparseSkipped = 0
    $reparseBit = [int][IO.FileAttributes]::ReparsePoint
    $dirBit = [int][IO.FileAttributes]::Directory
    $stack = New-Object System.Collections.Stack
    $stack.Push((New-Object IO.DirectoryInfo $Root))
    while ($stack.Count -gt 0) {
        $dir = $stack.Pop()
        # 无权限目录在创建枚举器时即抛错（scan 第4轮C 实测），必须只跳过该目录，
        # 否则整类候选归零（旧 GetFileSystemEntries 实现是逐目录跳过，行为不可退化）
        try { $en = $dir.EnumerateFileSystemInfos().GetEnumerator() }
        catch { $skippedDirs++; continue }
        try {
            while ($true) {
                try { if (-not $en.MoveNext()) { break } }
                catch { $skippedDirs++; break }   # 该目录剩余条目无法枚举，计数提示
                $e = $en.Current
                $attr = [int]$e.Attributes
                if (($attr -band $reparseBit) -ne 0) { $reparseSkipped++; continue }
                if (($attr -band $dirBit) -ne 0) {
                    # mtime 取枚举快照并存值：删完文件后目录 mtime 被刷新，事后读
                    # 拿到的是当前时间，变空的旧目录永远清不掉（第4轮A实测）
                    [void]$dirs.Add([pscustomobject]@{ FullName = $e.FullName; LastWriteTime = $e.LastWriteTime })
                    $stack.Push($e)
                } else {
                    [void]$files.Add($e)
                }
            }
        } finally { $en.Dispose() }
    }
    [pscustomobject]@{ Files = $files; Dirs = $dirs; SkippedDirs = $skippedDirs; ReparseSkipped = $reparseSkipped }
}

function Get-FileIdentity {
    # 硬链接身份 + 链接数（第26轮B，与 clean.ps1 同口径）：同一文件多个硬链接
    # 路径在不同类别/同类别多处出现时，占用只应计一次、删一个链接不释放空间。
    # .NET 无公开文件身份 API：Windows 走 kernel32 GetFileInformationByHandle
    # （卷序列号 + 文件索引 + 链接数），Add-Type 懒编译（实测约 1 秒，只在真要
    # 核实 ≥10MB 文件身份时才付）；非 Windows（pwsh 跨平台/集成测试）用
    # Get-Item 的 UnixStat（设备号 + inode + 硬链接数）。查不到返回 $null，
    # 调用处按独立文件计（身份不明不臆测去重，宁可多报不可少报占用）。
    param([string]$Path)
    try {
        if ($env:OS -eq 'Windows_NT') {
            if (-not ('WindowsCleanupFileId' -as [type])) {
                Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class WindowsCleanupFileId {
    [StructLayout(LayoutKind.Sequential)]
    struct ByHandleFileInformation {
        public uint FileAttributes;
        public uint CreationLow; public uint CreationHigh;
        public uint AccessLow; public uint AccessHigh;
        public uint WriteLow; public uint WriteHigh;
        public uint VolumeSerialNumber;
        public uint FileSizeHigh; public uint FileSizeLow;
        public uint NumberOfLinks;
        public uint FileIndexHigh; public uint FileIndexLow;
    }
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr CreateFile(string name, uint access, uint share, IntPtr security, uint disposition, uint flags, IntPtr template);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool GetFileInformationByHandle(IntPtr handle, out ByHandleFileInformation info);
    [DllImport("kernel32.dll")]
    static extern bool CloseHandle(IntPtr handle);
    public static string GetIdentity(string path, out int linkCount) {
        linkCount = 0;
        IntPtr handle = CreateFile(path, 0, 7, IntPtr.Zero, 3, 0x02200000, IntPtr.Zero);
        if (handle == new IntPtr(-1)) { return null; }
        try {
            ByHandleFileInformation info;
            if (!GetFileInformationByHandle(handle, out info)) { return null; }
            linkCount = (int)info.NumberOfLinks;
            return info.VolumeSerialNumber + ":" + info.FileIndexHigh + ":" + info.FileIndexLow;
        } finally { CloseHandle(handle); }
    }
}
'@ -ErrorAction Stop
            }
            $linkCount = 0
            $id = [WindowsCleanupFileId]::GetIdentity($Path, [ref]$linkCount)
            if ($id) { return [pscustomobject]@{ Id = $id; LinkCount = $linkCount } }
            return $null
        }
        $stat = (Get-Item -LiteralPath $Path -Force -ErrorAction Stop).UnixStat
        if ($stat) {
            return [pscustomobject]@{ Id = "$($stat.DeviceId):$($stat.Inode)"; LinkCount = [int]$stat.HardlinkCount }
        }
    } catch { <# 身份查不到（占用/权限/超长路径）：按独立文件计 #> }
    return $null
}

function Add-HardlinkCandidate {
    # ≥10MB 硬链接候选记账（第26轮B）：链接数 >1 时删除本路径不释放空间，
    # 大小先挂 pending 不计入本类别预计，全部链接都在清理范围时完成汇总才
    # 结算（dry-run）；execute 实际释放按删除前链接数判最后一个链接（见
    # Clear-Category 删除循环），pending 只影响确认提示的预计数字。
    # 返回 $true 表示大小已挂账（调用处不要再累加）。Backup 为本类别触碰
    # 前的 pending 快照，用户跳过本类别时 Restore-HardlinkPending 回滚，
    # 后续类别的另一个链接仍可正常计数/确认。身份查不到/链接数 1 按普通
    # 文件计数（<10MB 硬链接不核实，单对误差 <10MB）。
    param([string]$Path, [long]$Length, $Backup)
    if ($Length -lt 10485760) { return $false }
    $identity = Get-FileIdentity $Path
    if (-not $identity -or $identity.LinkCount -le 1) { return $false }
    if ($Backup -and -not $Backup.ContainsKey($identity.Id)) {
        $Backup[$identity.Id] = if ($script:hardlinkPending.ContainsKey($identity.Id)) {
            $script:hardlinkPending[$identity.Id].Clone()
        } else { $null }
    }
    if ($script:hardlinkPending.ContainsKey($identity.Id)) {
        $script:hardlinkPending[$identity.Id].Candidates++
    } else {
        $script:hardlinkPending[$identity.Id] = @{
            Size = $Length; LinkCount = $identity.LinkCount; Candidates = 1 }
    }
    return $true
}

function Restore-HardlinkPending {
    param($Backup)
    foreach ($id in @($Backup.Keys)) {
        if ($null -eq $Backup[$id]) { $script:hardlinkPending.Remove($id) }
        else { $script:hardlinkPending[$id] = $Backup[$id] }
    }
}

function Clear-Category {
    param(
        [string]$Name,
        [AllowEmptyString()][string]$Path,
        [ValidateRange(0, 3650)][int]$OlderThanDays = 1,   # 默认只删 24 小时前的文件；负数会让截止时间变未来=全删，必须拦
        [string]$FileNamePattern = '',                     # 非空时只删根目录下匹配该文件名的文件（不递归）
        [switch]$KnownCache,                               # 已知可再生缓存（见 Test-KnownCachePath 双重门）
        [string]$TierLabel = '绿级·安全可删'                # 分级文字标签（第24轮C）：确认/日志不只靠 emoji 区分绿黄
    )
    $root = ConvertTo-NormalizedPath $Path
    if (-not $root) {
        # 跳过原因说清（第19轮A）：8.3 短名/超长路径与真写错路径的处置完全不同
        $why = if ($Path -and $Path -match '~[0-9]') { '路径含 8.3 短名段（如 ADMINI~1），短名与白名单长名对不上，为安全整类跳过；把 TEMP 等环境变量改成长名形式后重跑' }
               elseif ($Path -and $Path.Length -gt 240) { '路径超长（>240 字符），Windows PowerShell 5.1 处理不了此类路径，改用 pwsh 7 重跑' }
               else { '路径为空/非本地绝对路径' }
        Write-Log "$Name : $why，跳过（$Path）"; return
    }
    $block = Get-RootBlockReason $root -KnownCache:$KnownCache
    if ($block) { Write-Log "警告：$Name 路径异常（$block），已跳过：$root"; return }
    if (-not (Test-Path -LiteralPath $root -PathType Container)) { Write-Log "$Name : 路径不存在，跳过"; return }
    try {
        if (([IO.File]::GetAttributes($root) -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
            Write-Log "警告：$Name 根目录是 junction/符号链接，已跳过：$root"; return
        }
    } catch { Write-Log "$Name : 无法读取目录属性，跳过"; return }
    $ancestorLink = Get-AncestorReparse $root
    if ($ancestorLink) {
        Write-Log "警告：$Name 的祖先目录是 junction/符号链接（$ancestorLink），实际位置不可信，已跳过：$root"; return
    }

    $cutoff = (Get-Date).AddDays(-$OlderThanDays)
    if ($FileNamePattern) {
        $tree = [pscustomobject]@{ Files = (New-Object System.Collections.ArrayList); Dirs = @(); SkippedDirs = 0; ReparseSkipped = 0 }
        try {
            # 流式枚举根目录一层（不递归）；枚举失败整类跳过，与旧实现一致（不删半截清单）
            foreach ($e in (New-Object IO.DirectoryInfo $root).EnumerateFileSystemInfos()) {
                $attr = [int]$e.Attributes
                if ((($attr -band [int][IO.FileAttributes]::ReparsePoint) -eq 0) -and
                    (($attr -band [int][IO.FileAttributes]::Directory) -eq 0) -and
                    ($e.Name -like $FileNamePattern)) {
                    [void]$tree.Files.Add($e)
                }
            }
        } catch { Write-Log "$Name : 无法枚举目录，跳过"; return }
    } else {
        $tree = Get-SafeTree $root
    }

    # 已知缓存类别：文件只受用户白名单约束（内置保护已被双重门确认可穿）；其余受全部保护约束。
    # 第5轮A：相关前缀预过滤 + 手动循环（免 Where-Object 管道与 Measure-Object 二次遍历），
    # 与旧全量逐文件检查等价：未超保留期不计白名单数，超期且命中排除前缀才计 protectedSkipped。
    $knownCacheOk = $KnownCache -and (Test-KnownCachePath $root)
    $excludePrefixes = @(Get-RelevantExcludePrefixes $root -KnownCacheOk:$knownCacheOk)
    # 第22轮C 性能（同 scan 第21轮B 提外预拼接）：排除前缀的「前缀+分隔符」
    # 预拼接、FullName 逐文件只取一次；等价性：旧判定「等于前缀 或 在前缀
    # 目录内」拆为 -contains 等值（与 -eq 同为大小写不敏感等值）+ 预拼接
    # 前缀 StartsWith，逐项一致（AB 合成树断言）。注意不用 scan 的并行数组
    # 索引形式：PowerShell 数组索引+.Count 逐文件开销实测反而更慢（约 0.7x），
    # foreach 遍历预拼接数组才是净收益。目录级剪枝（scan 第21轮B）不移植：
    # 会改变白名单内/跳过链接/无权限目录计数（用户可见安全日志），删除集合
    # 虽同但语义有差，按铁律不改（见 OPTIMIZATION_LOG 第22轮C）。
    $excludeSeps = @()
    foreach ($pp in $excludePrefixes) { $excludeSeps += ($pp + '\') }
    $protectedSkipped = 0
    $overlapSkipped = 0; $hardlinkPendingCount = 0
    $pendingBackup = @{}
    $files = New-Object System.Collections.ArrayList
    $sum = [long]0
    foreach ($f in $tree.Files) {
        if ($f.LastWriteTime -ge $cutoff) { continue }
        $full = $f.FullName
        $excluded = ($excludePrefixes -contains $full)
        if (-not $excluded) {
            foreach ($sep in $excludeSeps) {
                if ($full.StartsWith($sep, [StringComparison]::OrdinalIgnoreCase)) {
                    $excluded = $true; break
                }
            }
        }
        if ($excluded) { $protectedSkipped++; continue }
        # 类别重叠去重（第26轮B）：根目录相同/嵌套时同一文件已在先处理类别
        # 计数（dry-run）或确认删除（execute），本类别不重复计/不重复删；
        # 用户跳过先处理类别时其候选未登记，后续类别仍可清理（见确认处）
        if ($script:claimedPaths.Contains($full)) { $overlapSkipped++; continue }
        [void]$files.Add($f)
        if (Add-HardlinkCandidate $full $f.Length $pendingBackup) { $hardlinkPendingCount++ }
        else { $sum += $f.Length }
    }
    if ($files.Count -eq 0) {
        Write-Log "$Name : 无可清理文件（跳过链接 $($tree.ReparseSkipped) 个、无权限目录 $($tree.SkippedDirs) 个、白名单内 $protectedSkipped 个、与已处理类别重叠 $overlapSkipped 个）"
        return
    }
    $sizeMB = $sum / 1MB   # 累计不四舍五入（逐类取整会让小类别合计虚报为 0，第4轮A）；显示时 N1
    $skipNote = ''
    if ($tree.ReparseSkipped -gt 0) { $skipNote += "，跳过链接 $($tree.ReparseSkipped) 个" }
    if ($protectedSkipped -gt 0) { $skipNote += "，白名单内 $protectedSkipped 个" }
    if ($overlapSkipped -gt 0) { $skipNote += "，与已处理类别重叠 $overlapSkipped 个未重复计" }
    if ($hardlinkPendingCount -gt 0) { $skipNote += "，硬链接大文件 $hardlinkPendingCount 个未计入预计释放（全部链接都删才释放，见完成汇总）" }

    if (-not $Execute) {
        Write-Log ("[dry-run] {0} : 将删除 {1} 个文件，约 {2:N1} MB（{3}）{4} [{5}]" -f $Name, $files.Count, $sizeMB, $root, $skipNote, $TierLabel)
        $script:freedMB += $sizeMB
        foreach ($f in $files) { [void]$script:claimedPaths.Add($f.FullName) }
        return
    }

    $ageNote = if ($OlderThanDays -gt 0) { "只删超过 $OlderThanDays 天未修改的，递归含子目录" } else { '含刚生成的文件，递归含子目录' }
    if (-not (Read-Confirm ("[{0}] 确认清理 {1}？{2} 个文件约 {3:N1} MB，路径 {4}（{5}）{6} [y/N]" -f $TierLabel, $Name, $files.Count, $sizeMB, $root, $ageNote, $skipNote))) {
        # 用户跳过：候选不登记 claimed、硬链接账回滚，后续重叠类别仍可清理
        Restore-HardlinkPending $pendingBackup
        Write-Log "$Name : 用户跳过"; return
    }
    foreach ($f in $files) { [void]$script:claimedPaths.Add($f.FullName) }

    $deleted = 0; $skipped = 0; $changed = 0; $longPath = 0; $freedBytes = 0
    foreach ($f in $files) {
        # 删除前复检（防竞态：枚举/确认期间文件被替换、被改新、或路径被换成链接指向别处）
        try { $now = New-Object IO.FileInfo $f.FullName } catch { $skipped++; continue }
        if (-not $now.Exists) { $changed++; continue }
        $full = $now.FullName   # 第22轮C：FullName 只取一次（FileInfo 构造后不变，复检判定逐字不变）
        try { $attr = [IO.File]::GetAttributes($full) } catch { $skipped++; continue }
        if ((($attr -band [IO.FileAttributes]::ReparsePoint) -ne 0) -or
            (($attr -band [IO.FileAttributes]::Directory) -ne 0) -or
            ($now.LastWriteTime -ge $cutoff) -or
            ((Test-ProtectedPath $full) -and -not ($knownCacheOk -and -not (Test-UserProtectedPath $full))) -or
            (-not $full.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase)) -or
            ($FileNamePattern -and ($now.Name -notlike $FileNamePattern))) { $changed++; continue }
        # 硬链接实际释放（第26轮B）：≥10MB 文件删除前查链接数，只在删掉
        # 最后一个链接时才计释放；还有其他链接（清理范围外或后续类别）时
        # 本次删除释放 0，后续删最后链接的类别会计入。身份查不到按普通计。
        $lenBefore = $now.Length
        $linkCountBefore = 1
        if ($lenBefore -ge 10485760) {
            $identityBefore = Get-FileIdentity $full
            if ($identityBefore) { $linkCountBefore = $identityBefore.LinkCount }
        }
        try {
            Remove-Item -LiteralPath $full -Force -ErrorAction Stop
            $deleted++
            if ($linkCountBefore -le 1) { $freedBytes += $lenBefore }
        } catch {
            $skipped++   # 被占用就跳过，绝不强杀进程
            if ($full.Length -gt 240) { $longPath++ }
        }
    }
    # 清理空目录：用删除前记录的目录时间判断保留期（删文件会刷新父目录 mtime，事后判断永远不满足）；
    # 自底向上、删除前复检仍为空且不是链接。
    # 第5轮A：遍历时父目录必先于子目录入表，倒序即子先于父（免 Sort-Object 全表排序）；
    # 判空只枚举首条（免 GetFileSystemEntries 把剩余条目全量分配出来再数个数）。
    $removedDirs = 0
    for ($di = $tree.Dirs.Count - 1; $di -ge 0; $di--) {
        $d = $tree.Dirs[$di]
        if ($d.LastWriteTime -ge $cutoff) { continue }
        # 空目录清理同样尊重白名单：%TEMP%\keep 加进白名单时 keep 为空也不能删
        # （旧实现只查文件不查目录，第5轮B实测白名单空目录被删）
        $dirFull = $d.FullName   # 第22轮C：同文件过滤的预拼接形式，判定等价（见上）
        $dirExcluded = ($excludePrefixes -contains $dirFull)
        if (-not $dirExcluded) {
            foreach ($sep in $excludeSeps) {
                if ($dirFull.StartsWith($sep, [StringComparison]::OrdinalIgnoreCase)) {
                    $dirExcluded = $true; break
                }
            }
        }
        if ($dirExcluded) { continue }
        try {
            if (([IO.File]::GetAttributes($dirFull) -band [IO.FileAttributes]::ReparsePoint) -ne 0) { continue }
            $en = [IO.Directory]::EnumerateFileSystemEntries($dirFull).GetEnumerator()
            try { $isEmpty = -not $en.MoveNext() } finally { $en.Dispose() }
            if ($isEmpty) {
                Remove-Item -LiteralPath $dirFull -Force -ErrorAction Stop
                $removedDirs++
            }
        } catch { <# 空目录删不掉（占用/权限）：跳过且不计入已删数 #> }
    }
    $catFreedMB = $freedBytes / 1MB   # 勿命名 $freedMB：会遮蔽 $script:freedMB 总计（第3轮C）；累计不取整，显示 N1
    Write-Log ("{0} : 已删 {1} 个文件/{2} 个空目录，跳过 {3} 个（被占用{4}），状态变化跳过 {5} 个，实际释放 {6:N1} MB{7} [{8}]" -f `
        $Name, $deleted, $removedDirs, $skipped, $(if ($longPath) { "，其中 $longPath 个疑似超长路径" } else { '' }), $changed, $catFreedMB, $skipNote, $TierLabel)
    $script:freedMB += $catFreedMB   # 只统计真正删掉的，不把跳过的算成已释放
}

function Clear-MemoryDump {
    # 完整内存转储 MEMORY.DMP：路径写死为系统目录下该文件，年龄门 >30 天（近期保留排障），逐项确认+删除前复检
    $path = Join-Path $sysRoot 'MEMORY.DMP'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Write-Log '完整内存转储 MEMORY.DMP : 不存在，跳过'; return }
    try {
        if (([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
            Write-Log '警告：MEMORY.DMP 是符号链接，已跳过'; return
        }
        $item = New-Object IO.FileInfo $path
    } catch { Write-Log '完整内存转储 MEMORY.DMP : 无法读取，跳过'; return }
    if (Get-AncestorReparse $path) {
        Write-Log '警告：MEMORY.DMP 的祖先目录是 junction/符号链接，实际位置不可信，已跳过'; return
    }
    # 白名单压过年龄门（第25轮A 差分模糊实测：用户把 MEMORY.DMP 加进白名单后
    # scan 不计入、clean 却照删——白名单是「永远跳过」，单文件类别同样受约束）
    if (Test-ProtectedPath $path) {
        Write-Log '完整内存转储 MEMORY.DMP : 在白名单/受保护名单内，跳过'; return
    }
    # 年龄门按 TotalDays 精确判 >30（第25轮A：旧 [int] 四舍五入使实际门槛变成
    # >30.5 天，30.2 天的转储与文档「>30 天可清」不一致；显示天数取整向下）
    $ageDays = ((Get-Date) - $item.LastWriteTime).TotalDays
    $age = [int][math]::Floor($ageDays)
    $sizeMB = $item.Length / 1MB   # 累计不取整，显示 N1（与 Clear-Category 一致）
    if ($ageDays -le 30) { Write-Log "完整内存转储 MEMORY.DMP : 已存在 $age 天（≤30 天，保留排障），跳过"; return }
    # 重叠/硬链接去重同 Clear-Category 口径（第26轮B）
    if ($script:claimedPaths.Contains($path)) {
        Write-Log '完整内存转储 MEMORY.DMP : 与已处理类别重叠，未重复计'; return
    }
    $pendingBackup = @{}
    $hardlinkPending = Add-HardlinkCandidate $path $item.Length $pendingBackup
    $countedMB = if ($hardlinkPending) { 0 } else { $sizeMB }
    $hardlinkNote = if ($hardlinkPending) { '，硬链接大文件未计入预计释放（全部链接都删才释放，见完成汇总）' } else { '' }
    if (-not $Execute) {
        Write-Log ("[dry-run] 完整内存转储 MEMORY.DMP : 将删除，约 {0:N1} MB（已存在 {1} 天）{2} [黄级·需确认]" -f $countedMB, $age, $hardlinkNote)
        $script:freedMB += $countedMB
        [void]$script:claimedPaths.Add($path); return
    }
    if (-not (Read-Confirm ("确认删除完整内存转储 MEMORY.DMP？约 {0:N1} MB，已存在 {1} 天{2} [y/N]" -f $countedMB, $age, $hardlinkNote))) {
        Restore-HardlinkPending $pendingBackup
        Write-Log '完整内存转储 MEMORY.DMP : 用户跳过'; return
    }
    [void]$script:claimedPaths.Add($path)
    try {
        $now = New-Object IO.FileInfo $path
        if (-not $now.Exists -or $now.LastWriteTime -ne $item.LastWriteTime -or
            (([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReparsePoint) -ne 0)) {
            Write-Log '完整内存转储 MEMORY.DMP : 状态已变化，跳过'; return
        }
        $linkCountBefore = 1
        if ($now.Length -ge 10485760) {
            $identityBefore = Get-FileIdentity $path
            if ($identityBefore) { $linkCountBefore = $identityBefore.LinkCount }
        }
        Remove-Item -LiteralPath $path -Force -ErrorAction Stop
        $actualMB = if ($linkCountBefore -le 1) { $sizeMB } else { 0 }
        Write-Log ("完整内存转储 MEMORY.DMP : 已删除，实际释放 {0:N1} MB{1}" -f $actualMB,
            $(if ($linkCountBefore -gt 1) { '（仍有其他硬链接，删除本路径不释放空间）' } else { '' }))
        $script:freedMB += $actualMB
    } catch { Write-Log '完整内存转储 MEMORY.DMP : 删除失败（可能被占用），跳过' }
}

function Join-IfBase {
    # 环境变量为空时返回空串（由 Clear-Category 跳过），避免拼出 \D3DSCache 这种根相对路径
    param([AllowEmptyString()][string]$Base, [string]$Child)
    if ([string]::IsNullOrWhiteSpace($Base)) { return '' }
    return (Join-Path $Base $Child)
}

function Test-PathUnder {
    param([AllowEmptyString()][string]$Path, [AllowEmptyString()][string]$Base)
    if (-not $Path -or -not $Base) { return $false }
    $sep = [IO.Path]::DirectorySeparatorChar
    return ($Path -eq $Base -or $Path.StartsWith($Base + $sep, [StringComparison]::OrdinalIgnoreCase))
}
function Get-TempSuspicion {
    # TEMP 非常规位置判定（第5轮B）：叶子名是 temp 不够——Documents\Temp、桌面\Temp、
    # D:\照片\Temp 叶子都像临时目录，旧实现无任何额外确认就递归删其中旧文件。
    # 常规位置：LOCALAPPDATA 下、用户 AppData 下、SystemRoot 下、ProgramData 下、
    # 驱动器根下（C:\Temp / D:\Tmp / RAM 盘）。其余一律额外确认（不直接拦截：
    # 自定义 TEMP 本身合法，但必须让用户看清完整路径再点头）。
    param([AllowEmptyString()][string]$TempNorm)
    if (-not $TempNorm) { return $null }
    if ([IO.Path]::GetFileName($TempNorm) -notmatch '^(temp|tmp)$') { return '目录名不是 temp/tmp' }
    $localNorm = ConvertTo-NormalizedPath $env:LOCALAPPDATA -AllowShortName
    $profileNorm = ConvertTo-NormalizedPath $env:USERPROFILE -AllowShortName
    $appDataNorm = if ($profileNorm) { Join-Path $profileNorm 'AppData' } else { $null }
    if ((Test-PathUnder $TempNorm $localNorm) -or (Test-PathUnder $TempNorm $appDataNorm) -or
        (Test-PathUnder $TempNorm (ConvertTo-NormalizedPath $sysRoot -AllowShortName)) -or
        (Test-PathUnder $TempNorm (ConvertTo-NormalizedPath $programData -AllowShortName))) { return $null }
    try { $parent = Split-Path $TempNorm -Parent } catch { $parent = '' }
    if ($parent -and $parent.Length -le 3) { return $null }   # X:\Temp 驱动器根下
    return '不在常规临时目录位置（可能含非临时文件）'
}
function Test-AppDataForeign {
    # LOCALAPPDATA/APPDATA 叶子形态对但不在当前用户目录下（如 D:\重要资料\AppData\Local
    # 被环境变量指过去）：其下「缓存」子路径可能是用户数据，额外确认。
    param([AllowEmptyString()][string]$Value, [string]$LeafPattern)
    $norm = ConvertTo-NormalizedPath $Value -AllowShortName
    if (-not $norm) { return $false }
    if ($norm -notmatch $LeafPattern) { return $true }
    $profileNorm = ConvertTo-NormalizedPath $env:USERPROFILE -AllowShortName
    if ($profileNorm -and -not (Test-PathUnder $norm $profileNorm)) { return $true }
    return $false
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host '提示：当前非管理员运行，系统目录可能删不掉（会跳过并记日志）；建议以管理员身份运行。' -ForegroundColor Yellow }
# 环境变量异常提示（TEMP/LOCALAPPDATA 等被改到奇怪位置时先喊一声，根目录闸门还会再拦一道）
$tempNorm = ConvertTo-NormalizedPath $env:TEMP -AllowShortName
$tempSuspicion = Get-TempSuspicion $tempNorm
if ($tempSuspicion) {
    Write-Host "提示：TEMP 指向 $(Format-SafeText $tempNorm 600)（$tempSuspicion），请确认这是你预期的临时目录，其中旧文件会被递归删除。" -ForegroundColor Yellow
}
$localForeign = Test-AppDataForeign $env:LOCALAPPDATA '\\AppData\\Local$'
if ($localForeign) {
    Write-Host "提示：LOCALAPPDATA 指向 $(Format-SafeText $env:LOCALAPPDATA 600)（不是当前用户常规的 AppData\Local），相关缓存类别请仔细核对路径。" -ForegroundColor Yellow
}
$roamingForeign = Test-AppDataForeign $env:APPDATA '\\AppData\\Roaming$'
if ($roamingForeign) {
    Write-Host "提示：APPDATA 指向 $(Format-SafeText $env:APPDATA 600)（不是当前用户常规的 AppData\Roaming），相关应用缓存类别请仔细核对路径。" -ForegroundColor Yellow
}
# SystemRoot/ProgramData/ProgramFiles 被改指向时，系统类别与保护前缀推导都不可信
$sysRootLeaf = [IO.Path]::GetFileName((ConvertTo-NormalizedPath $sysRoot -AllowShortName))
if ($sysRootLeaf -ne 'Windows') {
    Write-Host "警告：SystemRoot 指向 $(Format-SafeText $sysRoot 600)（目录名不是 Windows），系统类别路径可能不是真正的系统目录。" -ForegroundColor Yellow
}
if ([IO.Path]::GetFileName((ConvertTo-NormalizedPath $programData -AllowShortName)) -ne 'ProgramData') {
    Write-Host "提示：ProgramData 指向 $(Format-SafeText $programData 600)（目录名不是 ProgramData），请核对。" -ForegroundColor Yellow
}
Write-Log ("==== Windows 安全清理 {0} ====" -f $(if ($Execute) { '执行模式' } else { 'dry-run 预览（不删除）' }))

if ($Execute -and $script:stdinRedirected) {
    # echo y | clean -Execute / 管道预答全部确认 = 绕过逐类确认门，直接拒绝（第5轮B）
    Write-Log '错误：stdin 被管道/文件重定向，逐类确认无法由真人逐项核对，已拒绝执行。请在 PowerShell 窗口里直接运行本脚本并逐类确认。'
    return
}
if ($Execute -and $sysRootLeaf -ne 'Windows') {
    if (-not (Read-Confirm "SystemRoot 指向 $sysRoot，不是常规的 Windows 目录。仍按此路径清理系统类别？[y/N]")) {
        Write-Log '用户取消（SystemRoot 非常规位置）'; return
    }
}

# TEMP/LOCALAPPDATA/APPDATA 非常规位置时执行模式额外确认（防环境变量被改/8.3 短名/
# 指向文档子目录等字符串闸门抓不住的情况）；拒绝只跳过相关类别。dry-run 只提示不拦截。
$script:tempOk = $true; $script:localOk = $true; $script:roamingOk = $true
if ($Execute -and $tempSuspicion) {
    $script:tempOk = Read-Confirm "TEMP 指向 $tempNorm（$tempSuspicion）。仍递归清理其中超过 1 天未修改的文件？[y/N]"
    if (-not $script:tempOk) { Write-Log '用户临时文件：TEMP 路径异常，用户跳过' }
}
if ($Execute -and $localForeign) {
    $script:localOk = Read-Confirm "LOCALAPPDATA 指向 $env:LOCALAPPDATA，不是当前用户常规位置。仍清理其下的缓存类别？[y/N]"
    if (-not $script:localOk) { Write-Log 'LOCALAPPDATA 路径异常，用户跳过相关缓存类别' }
}
function Get-LocalPath { param([string]$Child) if ($script:localOk) { Join-IfBase $env:LOCALAPPDATA $Child } else { '' } }
if ($Execute -and $roamingForeign) {
    $script:roamingOk = Read-Confirm "APPDATA 指向 $env:APPDATA，不是当前用户常规位置。仍清理其下的应用缓存类别？[y/N]"
    if (-not $script:roamingOk) { Write-Log 'APPDATA 路径异常，用户跳过相关应用缓存类别' }
}
function Get-RoamingPath { param([string]$Child) if ($script:roamingOk) { Join-IfBase $env:APPDATA $Child } else { '' } }
# SteamPath 来自注册表 HKCU（当前用户可改）：指向文档等非常规位置时 shadercache
# 子路径下可能是用户文件，叶子名不是 Steam 就额外确认（自定义安装目录名合法，故不拦截）
$steamPath = Get-SteamPath
$script:steamOk = $true
if ([IO.Path]::GetFileName((ConvertTo-NormalizedPath $steamPath -AllowShortName)) -ne 'Steam') {
    Write-Host "提示：Steam 安装路径为 $(Format-SafeText $steamPath 600)（目录名不是 Steam），请核对这是真正的 Steam 目录。" -ForegroundColor Yellow
    if ($Execute) {
        $script:steamOk = Read-Confirm "Steam 路径 $steamPath 非常规。仍清理其 steamapps\shadercache？[y/N]"
        if (-not $script:steamOk) { Write-Log 'Steam 着色器缓存：Steam 路径异常，用户跳过' }
    }
}

if ($Execute) {
    # 备份先行：尝试创建还原点，并核实真的创建了
    # （Win10/11 默认 24 小时内只建一个，Checkpoint-Computer 可能"成功"但实际没建）
    $restoreOk = $false
    try {
        Checkpoint-Computer -Description "Before cleanup $(Get-Date -Format yyyy-MM-dd)" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
        $rp = Get-ComputerRestorePoint -ErrorAction Stop |
            Sort-Object CreationTime -Descending | Select-Object -First 1
        if ($rp -and $rp.CreationTime.Length -ge 14) {
            $rpTime = [datetime]::ParseExact($rp.CreationTime.Substring(0, 14), 'yyyyMMddHHmmss',
                        [Globalization.CultureInfo]::InvariantCulture)
            if ($rpTime -gt (Get-Date).AddMinutes(-10)) { $restoreOk = $true }
        }
        if ($restoreOk) { Write-Log '系统还原点已创建并核实' }
        else { Write-Log '警告：还原点命令未报错，但未检测到新建的还原点（可能被 24 小时节流）' }
    } catch {
        Write-Log "警告：还原点创建失败（系统保护可能未开启/非管理员/非 Windows PowerShell 5.1）：$($_.Exception.Message)"
    }
    if (-not $restoreOk) {
        # 提示必须写清真实范围：带 🟡 开关时继续下去不只是 🟢（旧文案低估范围，第5轮B）
        $scopeNote = '🟢 绿级缓存类'
        if ($IncludeBrowserCache) { $scopeNote += ' + 浏览器缓存' }
        if ($IncludeAppCache) { $scopeNote += ' + 应用缓存' }
        if ($EmptyRecycleBin) { $scopeNote += ' + 清空回收站（不可恢复，届时还须输入「清空」）' }
        if (-not (Read-Confirm "没有新的还原点仍继续清理 $scopeNote？（逐类还会再确认）[y/N]")) { Write-Log '用户取消'; return }
    }
}

# 🟢 安全可删
if ($script:tempOk) { Clear-Category '用户临时文件' $env:TEMP }
Clear-Category '系统临时文件' (Join-Path $sysRoot 'Temp')
Clear-Category 'Windows Update 下载缓存' (Join-Path $sysRoot 'SoftwareDistribution\Download') -OlderThanDays 7
Clear-Category '崩溃转储' (Join-Path $sysRoot 'Minidump') -OlderThanDays 30
Clear-Category '错误报告' (Join-Path $programData 'Microsoft\Windows\WER') -OlderThanDays 30
Clear-Category 'DirectX 着色器缓存' (Get-LocalPath 'D3DSCache') -OlderThanDays 7
# NVIDIA 三处（官方 a_id/5735：DXCache/GLCache/NV_Cache 删内容后自动重建）：
# 日常回收只删 >7 天未修改的、被占用跳过、逐类确认；彻底排障重置按官方
# 先关 Shader Cache Size+重启再删，本脚本不改驱动设置、不重启（第22轮B）。
Clear-Category 'NVIDIA 着色器缓存 DXCache' (Get-LocalPath 'NVIDIA\DXCache') -OlderThanDays 7
Clear-Category 'NVIDIA 着色器缓存 GLCache' (Get-LocalPath 'NVIDIA\GLCache') -OlderThanDays 7
Clear-Category 'NVIDIA 着色器缓存 NV_Cache' (Get-LocalPath 'NVIDIA Corporation\NV_Cache') -OlderThanDays 7
Clear-Category 'AMD 着色器缓存' (Get-LocalPath 'AMD\DxCache') -OlderThanDays 7
Clear-Category 'Intel 着色器缓存' (Get-LocalPath 'Intel\ShaderCache') -OlderThanDays 7
Clear-Category '传递优化缓存' (Join-Path $sysRoot 'ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache') -OlderThanDays 7
Clear-Category '内存转储 LiveKernel' (Join-Path $sysRoot 'LiveKernelReports') -OlderThanDays 30
Clear-Category '字体缓存' (Join-Path $sysRoot 'ServiceProfiles\LocalService\AppData\Local\FontCache') -OlderThanDays 30
Clear-Category 'INetCache' (Get-LocalPath 'Microsoft\Windows\INetCache') -OlderThanDays 7
Clear-Category 'CBS 更新日志' (Join-Path $sysRoot 'Logs\CBS') -OlderThanDays 30
# 缩略图/图标缓存：只删 Explorer 目录下的 thumbcache*/iconcache* 文件（不递归、不动目录里其他文件）；
# Explorer 运行时多被占用会跳过，重启资源管理器/注销后再跑效果更好。
Clear-Category '缩略图缓存' (Get-LocalPath 'Microsoft\Windows\Explorer') -OlderThanDays 7 -FileNamePattern 'thumbcache*.db'
Clear-Category '图标缓存' (Get-LocalPath 'Microsoft\Windows\Explorer') -OlderThanDays 7 -FileNamePattern 'iconcache*.db'
# Steam 着色器缓存：可再生，只动 shadercache（不动 common 游戏本体/workshop 模组）；-KnownCache 双重门见 Test-KnownCachePath
if ($script:steamOk) { Clear-Category 'Steam 着色器缓存' (Join-Path $steamPath 'steamapps\shadercache') -OlderThanDays 7 -KnownCache }
Clear-MemoryDump

# 🟡 需显式开启
if ($IncludeBrowserCache) {
    # OlderThanDays=0 会删刚生成的缓存：浏览器运行中删除可能导致缓存损坏/页面异常，先确认
    $browserRunning = @(Get-Process -Name 'chrome', 'msedge' -ErrorAction SilentlyContinue).Count -gt 0
    $browserOk = $true
    if ($browserRunning) {
        if ($Execute) {
            $browserOk = Read-Confirm '检测到 Chrome/Edge 正在运行，清理其缓存可能导致页面异常。仍继续？（建议先关闭浏览器）[y/N]'
            if (-not $browserOk) { Write-Log '浏览器缓存：浏览器运行中，用户跳过' }
        } else {
            Write-Log '[dry-run] 提示：Chrome/Edge 正在运行，真正清理前建议先关闭浏览器'
        }
    }
    if ($browserOk) {
        Clear-Category 'Chrome 缓存' (Get-LocalPath 'Google\Chrome\User Data\Default\Cache') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'Chrome 代码缓存' (Get-LocalPath 'Google\Chrome\User Data\Default\Code Cache') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'Edge 缓存' (Get-LocalPath 'Microsoft\Edge\User Data\Default\Cache') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'Edge 代码缓存' (Get-LocalPath 'Microsoft\Edge\User Data\Default\Code Cache') -OlderThanDays 0 -TierLabel '黄级·需确认'
    }
}
if ($IncludeAppCache) {
    # 与浏览器缓存同理：应用运行中删缓存可能导致异常，先检测进程再确认；只清 Cache 类子目录
    $appRunning = @(Get-Process -Name 'ms-teams', 'Teams', 'Slack', 'Code', 'steam' -ErrorAction SilentlyContinue).Count -gt 0
    $appOk = $true
    if ($appRunning) {
        if ($Execute) {
            $appOk = Read-Confirm '检测到 Teams/Slack/VS Code/Steam 正在运行，清理其缓存可能导致异常。仍继续？（建议先完全退出对应应用）[y/N]'
            if (-not $appOk) { Write-Log '应用缓存：应用运行中，用户跳过' }
        } else {
            Write-Log '[dry-run] 提示：Teams/Slack/VS Code/Steam 正在运行，真正清理前建议先完全退出'
        }
    }
    if ($appOk) {
        Clear-Category 'Teams 新版缓存' (Get-LocalPath 'Packages\MSTeams_8wekyb3d8bbwe\LocalCache\Microsoft\MSTeams') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'Teams 经典版缓存' (Get-RoamingPath 'Microsoft\Teams\Cache') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'Teams 经典版代码缓存' (Get-RoamingPath 'Microsoft\Teams\Code Cache') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'Teams 经典版 GPU 缓存' (Get-RoamingPath 'Microsoft\Teams\GPUCache') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'Slack 缓存' (Get-RoamingPath 'Slack\Cache') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'Slack 代码缓存' (Get-RoamingPath 'Slack\Code Cache') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'Slack GPU 缓存' (Get-RoamingPath 'Slack\GPUCache') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'VS Code 缓存' (Get-RoamingPath 'Code\Cache') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'VS Code CachedData' (Get-RoamingPath 'Code\CachedData') -OlderThanDays 0 -TierLabel '黄级·需确认'
        Clear-Category 'Steam 客户端网页缓存' (Get-LocalPath 'Steam\htmlcache') -OlderThanDays 0 -TierLabel '黄级·需确认'
    }
}
if ($EmptyRecycleBin) {
    $driveLetter = $sysDrive.Substring(0, 1)
    if (-not $Execute) {
        Write-Log "[dry-run] 回收站（黄级·需确认）：将清空 $driveLetter`: 盘当前用户的回收站（清空后不可恢复）"
    } elseif (Read-ConfirmExact "确认清空 $driveLetter`: 盘当前用户的回收站？清空后不可恢复。请输入「清空」二字确认（答 y 不算）" '清空') {
        try {
            Clear-RecycleBin -DriveLetter $driveLetter -Force -ErrorAction Stop
            Write-Log "回收站（$driveLetter`: 盘）已清空"
        } catch { Write-Log "警告：回收站清空失败：$($_.Exception.Message)" }
    } else { Write-Log '回收站：用户跳过' }
}

# 硬链接预计释放结算（第26轮B）：dry-run 时全部链接都在清理范围的大文件
# 此时才把大小计入总计（各类别行未计，防双计）；仍有范围外链接的明示未计。
# execute 的实际释放已按「删最后一个链接才计」逐类结算，此处只作说明。
if ($script:hardlinkPending.Count -gt 0) {
    if (-not $Execute) {
        $pendingFreedBytes = [long]0; $pendingAllCount = 0; $pendingOutsideCount = 0
        foreach ($entry in $script:hardlinkPending.Values) {
            if ($entry.Candidates -ge $entry.LinkCount) {
                $pendingFreedBytes += $entry.Size; $pendingAllCount++
            } else { $pendingOutsideCount++ }
        }
        if ($pendingAllCount -gt 0) {
            $script:freedMB += $pendingFreedBytes / 1MB
            Write-Log ("硬链接汇总：{0} 个大文件全部链接都在清理范围，预计释放约 {1:N1} MB（已计入总计）" -f `
                $pendingAllCount, ($pendingFreedBytes / 1MB))
        }
        if ($pendingOutsideCount -gt 0) {
            Write-Log "硬链接汇总：$pendingOutsideCount 个大文件仍有清理范围外的链接，删除候选链接不释放空间，未计入预计释放"
        }
    } else {
        Write-Log '硬链接汇总：大文件按删掉最后一个链接时才计实际释放（见各类别实际释放数字）'
    }
}

Write-Log ("==== 完成：{0}约 {1:N1} MB，日志 {2} ====" -f `
    $(if ($Execute) { '实际已释放' } else { '预计可释放' }), $script:freedMB, $logFile)
if (-not $Execute) {
    Write-Host '这是预览，没有删除任何文件。确认无误后加 -Execute 真正清理。' -ForegroundColor Yellow
}
