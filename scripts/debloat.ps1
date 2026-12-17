<#
.SYNOPSIS
  Windows 安全清理 - 预装应用逐项卸载（默认只列候选不卸载，-Execute 才卸）。
  Debloat: list-only by default; -Execute required; per-app confirmation.

.DESCRIPTION
  安全要点（与 clean.ps1 同一闸门模式）：克制候选清单按包名精确匹配（不用模糊正则）、
  排除 whitelist.json protectedApps / 内置被依赖组件 / 框架包 / 资源包 / 不可移除包 /
  系统签名包 / 被其他应用依赖的包；stdin 被管道重定向时拒绝 -Execute（逐项确认必须
  真人敲）；白名单解析失败时执行模式中止；卸载前还原点建好并核实（或已有 24 小时内
  的近期还原点），否则一个都不卸；只卸当前用户应用，不动其他用户与预配包（新建账户
  仍可能带这些应用，功能更新也可能装回部分应用）；失败如实报告，不冒充成功。
  日志写到脚本目录 debloat-log-<时间>.txt，逐项记录重装方式。
  第23轮A 红队二轮：日志/确认提示汇点净化、whitelist.json 大小/重复键/条目数守卫。

.PARAMETER Execute
  真正卸载。默认（不加）只列候选，不卸载任何应用。加 -Execute 后逐项确认
  （答 y 才卸该项，没有「全部卸载」开关；stdin 被管道/文件重定向时拒绝执行），
  确认完先建并核实还原点（或已有 24 小时内近期还原点）才动手，无可用还原点
  一个都不卸。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\debloat.ps1

  只列可卸载的预装候选与被排除项及原因，不卸载。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\debloat.ps1 -Execute

  逐项确认后卸载（先核实还原点，日志记录每项重装方式）。
#>
[CmdletBinding()]
param(
    [switch]$Execute   # 真正卸载（逐项确认 + 还原点 + 日志）；不加只列候选
)

$ErrorActionPreference = 'Continue'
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
# 确认门必须由真人在终端逐项敲：stdin 被管道/文件重定向时（echo y | debloat -Execute
# 之类预答全部确认）拒绝执行，与 clean.ps1 同口径。集成测试在沙箱副本里带锚点断言地
# 把下一行改成 $false，出厂脚本无任何开关/环境变量可绕过此门。
$script:stdinRedirected = [Console]::IsInputRedirected

# --- 克制候选清单：包名精确匹配（scan.ps1 同名清单保持一致，集成测试断言集合相等）---
# 只收常见预装/推广应用；Store、Edge/WebView2、Xbox 运行时、终端/记事本/计算器等
# 工具与被依赖组件永不入列。已停服/下架应用在 Note 里明示可能无法从 Store 重装。
# debloat-candidates-begin
$script:candidates = @(
    [pscustomobject]@{ Name = 'Microsoft.BingNews'; Label = '新闻（Microsoft Start）'; Note = '新闻资讯应用；不用可卸' }
    [pscustomobject]@{ Name = 'Microsoft.BingWeather'; Label = '天气（MSN Weather）'; Note = '天气应用；小组件天气卡片可能受影响' }
    [pscustomobject]@{ Name = 'Microsoft.GetHelp'; Label = '获取帮助'; Note = '微软帮助应用；不用可卸' }
    [pscustomobject]@{ Name = 'Microsoft.Getstarted'; Label = '提示（入门）'; Note = 'Windows 使用提示；不用可卸' }
    [pscustomobject]@{ Name = 'Microsoft.MicrosoftSolitaireCollection'; Label = '纸牌合集'; Note = '预装游戏；不玩可卸' }
    [pscustomobject]@{ Name = 'Microsoft.People'; Label = '人脉（旧版）'; Note = '旧版联系人应用；不用可卸' }
    [pscustomobject]@{ Name = 'Microsoft.WindowsMaps'; Label = '地图'; Note = '微软地图应用；不用可卸' }
    [pscustomobject]@{ Name = 'Microsoft.Todos'; Label = 'Microsoft To Do'; Note = '待办应用；若在用它记待办请保留' }
    [pscustomobject]@{ Name = 'Microsoft.Clipchamp'; Label = 'Clipchamp 视频编辑'; Note = '视频编辑应用；不用可卸' }
    [pscustomobject]@{ Name = 'Clipchamp.Clipchamp'; Label = 'Clipchamp 视频编辑'; Note = '视频编辑应用；不用可卸' }
    [pscustomobject]@{ Name = 'Microsoft.Copilot'; Label = 'Microsoft Copilot（消费者版）'; Note = 'AI 助手应用；不用可卸，Store 可重装；不影响 Edge/Microsoft 365 内的 Copilot，卸后 Copilot 键/Win+C 无此应用可开' }
    [pscustomobject]@{ Name = 'Microsoft.MicrosoftOfficeHub'; Label = 'Microsoft 365 Copilot（原 Office 中枢）'; Note = 'Office 入口/Copilot Chat 应用，与消费者版 Copilot 是两个包；不影响已安装的 Office 桌面版' }
    [pscustomobject]@{ Name = 'Microsoft.SkypeApp'; Label = 'Skype（消费者版）'; Note = 'Skype 消费者版已停服，可能无法从 Store 重装' }
    [pscustomobject]@{ Name = 'Microsoft.ZuneMusic'; Label = 'Groove 音乐（旧版）'; Note = '旧版音乐应用，可能无法从 Store 重装' }
    [pscustomobject]@{ Name = 'Microsoft.ZuneVideo'; Label = '电影和电视（旧版）'; Note = '旧版影音应用，可能无法从 Store 重装' }
    [pscustomobject]@{ Name = 'Microsoft.MixedReality.Portal'; Label = '混合现实门户'; Note = '已停产，可能无法从 Store 重装' }
    [pscustomobject]@{ Name = 'Microsoft.WindowsCommunicationsApps'; Label = '邮件/日历（旧版）'; Note = '旧版邮件日历；若仍在用请保留' }
    [pscustomobject]@{ Name = 'Microsoft.WindowsFeedbackHub'; Label = '反馈中心'; Note = '向微软提交反馈的应用；卸后无法用它反馈' }
    [pscustomobject]@{ Name = 'Microsoft.549981C3F5F10'; Label = 'Cortana（旧版）'; Note = 'Cortana 已停服，可能无法从 Store 重装' }
    [pscustomobject]@{ Name = 'Microsoft.Print3D'; Label = 'Print 3D（旧版）'; Note = '旧版 3D 打印应用，可能无法从 Store 重装' }
    [pscustomobject]@{ Name = 'SpotifyAB.SpotifyMusic'; Label = 'Spotify（预装推广）'; Note = '预装推广；不用可卸，Store 可重装' }
    [pscustomobject]@{ Name = 'Disney.37853FC22B2CE'; Label = 'Disney+（预装推广）'; Note = '预装推广；不用可卸，Store 可重装' }
    [pscustomobject]@{ Name = '4DF9C0F8.Netflix'; Label = 'Netflix（预装推广）'; Note = '预装推广；不用可卸，Store 可重装' }
    [pscustomobject]@{ Name = 'king.com.CandyCrushSaga'; Label = 'Candy Crush Saga（预装游戏）'; Note = '预装游戏；不玩可卸' }
    [pscustomobject]@{ Name = 'king.com.CandyCrushSodaSaga'; Label = 'Candy Crush Soda Saga（预装游戏）'; Note = '预装游戏；不玩可卸' }
    [pscustomobject]@{ Name = 'BytedancePte.Ltd.TikTok'; Label = 'TikTok（预装推广）'; Note = '预装推广；不用可卸，Store 可重装' }
    [pscustomobject]@{ Name = 'AmazonVideo.PrimeVideo'; Label = 'Prime Video（预装推广）'; Note = '预装推广；不用可卸，Store 可重装' }
)
# debloat-candidates-end
$script:candidateByName = @{}
foreach ($c in $script:candidates) { $script:candidateByName[$c.Name.ToLowerInvariant()] = $c }

# 内置永不卸载名单（无论 whitelist.json 是否存在/损坏都生效）：被依赖运行时、商店、
# 安全与 Shell 组件、编解码扩展。候选清单本不含它们，这里是防清单被改错的第二道闸。
$script:builtinProtectedNames = @(
    'Microsoft.WindowsStore', 'Microsoft.StorePurchaseApp', 'Microsoft.DesktopAppInstaller',
    'Microsoft.EdgeWebView2Runtime', 'Microsoft.MicrosoftEdge', 'Microsoft.MicrosoftEdge.Stable',
    'Microsoft.Win32WebViewHost', 'Microsoft.SecHealthUI', 'Microsoft.Windows.SecHealthUI',
    'Microsoft.AAD.BrokerPlugin', 'Microsoft.AccountsControl', 'Microsoft.BioEnrollment',
    'Microsoft.CredDialogHost', 'Microsoft.LockApp', 'Microsoft.AsyncTextService',
    'Microsoft.ECApp', 'Microsoft.PPIProjection', 'Microsoft.StartExperiencesApp',
    'Microsoft.WidgetsPlatformRuntime', 'Microsoft.Windows.ShellExperienceHost',
    'Microsoft.Windows.StartMenuExperienceHost', 'Microsoft.Windows.Search',
    'Microsoft.Windows.CloudExperienceHost'
)
$script:builtinProtectedPrefixes = @(
    'Microsoft.UI.Xaml', 'Microsoft.VCLibs', 'Microsoft.NET.Native',
    'Microsoft.WindowsAppRuntime', 'Microsoft.Advertising', 'Microsoft.Services.Store',
    'Microsoft.Xbox', 'Microsoft.GamingServices', 'Microsoft.Edge',
    'Microsoft.HEIF', 'Microsoft.HEVC', 'Microsoft.VP9', 'Microsoft.Webp',
    'Microsoft.RawImage', 'Microsoft.AV1', 'Microsoft.MPEG2', 'Microsoft.DirectX',
    'MicrosoftWindows.Client'
)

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

# --- 日志（与 clean.ps1 同模式：独占创建，防预置符号链接借权限往别处追加）---
$logStamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$logFile = Join-Path $scriptDir ("debloat-log-{0}.txt" -f $logStamp)
$script:logOk = $false
foreach ($candidate in @($logFile, (Join-Path $scriptDir ("debloat-log-{0}-{1}.txt" -f $logStamp, $PID)))) {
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

function Write-Log {
    param([string]$Msg)
    # 日志汇点净化（第23轮A，与 clean 同口径）：包名/版本/重装路径/异常消息统一净化限长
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
    # 非交互环境下 Read-Host 会抛错：一律按「否」处理（fail-closed，与 clean.ps1 一致）
    param([string]$Prompt)
    try { return ((Read-Host (Format-SafeText $Prompt 6000)) -eq 'y') } catch { return $false }
}

# --- 白名单 protectedApps：用户说「这个别动」的应用永不列为候选 ---
# 解析失败/条目写错说明用户以为受保护的应用实际没保护：执行模式中止，预览大声告警
# （与 clean.ps1 对 protectedPaths 的 fail-closed 口径一致）。
$script:protectedApps = @()
$script:whitelistBad = $null
$wlPath = Join-Path $scriptDir 'whitelist.json'
$wlItem = Get-Item -LiteralPath $wlPath -Force -ErrorAction SilentlyContinue
if ($wlItem) {
    try {
        # -Encoding UTF8 写死（第19轮A，与 clean 同口径）：防 PS5.1 按 ANSI 解码乱码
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
        if (($null -eq $wl -or $wl.PSObject.TypeNames[0] -ne 'System.Management.Automation.PSCustomObject')) { throw 'whitelist.json 顶层不是 JSON 对象' }   # 第9轮B：非对象顶层旧实现静默丢弃用户保护
        if ($null -ne $wl.protectedApps) {
            if (@($wl.protectedApps).Count -gt 1000) { throw 'whitelist.json protectedApps 条目过多（超过 1000 条）' }
            $bad = @()
            foreach ($a in @($wl.protectedApps)) {
                # 包名只含字母/数字/点/下划线/连字符：写错（含通配符/控制字符）永远匹配不到，
                # 用户以为已保护实际没保护，按坏条目处理（执行模式中止，第9轮B）
                if ($a -is [string] -and $a.Trim().Length -le 256 -and $a.Trim() -match '^[A-Za-z0-9][A-Za-z0-9._-]*$') { $script:protectedApps += $a.Trim() }
                else { $bad += "$a" }
            }
            if ($bad.Count -gt 0) { $script:whitelistBad = "whitelist.json 中有无法识别的 protectedApps 条目：$($bad -join '；')" }
        }
    } catch { $script:whitelistBad = "whitelist.json 解析失败：$($_.Exception.Message)" }
} else {
    Write-Host '提示：未找到 whitelist.json，仅按内置永不卸载名单列候选。' -ForegroundColor Yellow
}

function Test-BuiltinProtected {
    param([string]$Name)
    if ($script:builtinProtectedNames -contains $Name) { return $true }
    foreach ($p in $script:builtinProtectedPrefixes) {
        if ($Name.StartsWith($p, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

function Get-DependentMap {
    # 被依赖关系：包名（小写）-> 依赖它的其他应用名。框架包通常是被依赖方，
    # 候选应用若被其他应用依赖（罕见），同样排除，防连环故障。
    param([object[]]$Packages)
    $map = @{}
    foreach ($pkg in $Packages) {
        foreach ($dep in @($pkg.Dependencies)) {
            if ($null -eq $dep) { continue }
            $depName = $null
            if ($dep -is [string]) { $depName = $dep }
            elseif ($dep.Name) { $depName = [string]$dep.Name }
            elseif ($dep.PackageFamilyName) { $depName = ([string]$dep.PackageFamilyName -split '_')[0] }
            if (-not $depName -or $depName -eq $pkg.Name) { continue }
            $key = $depName.ToLowerInvariant()
            if (-not $map.ContainsKey($key)) { $map[$key] = New-Object System.Collections.ArrayList }
            if (-not $map[$key].Contains([string]$pkg.Name)) { [void]$map[$key].Add([string]$pkg.Name) }
        }
    }
    return $map
}

function Get-ExcludeReason {
    # 返回排除原因；可列为候选返回 $null。调用处已按候选清单精确匹配包名。
    param([object]$Package, [hashtable]$DependentMap)
    $name = [string]$Package.Name
    if ($script:protectedApps -contains $name) { return '白名单 protectedApps 保护' }
    if (Test-BuiltinProtected $name) { return '内置永不卸载名单（被依赖组件）' }
    if ($Package.IsFramework) { return '框架包（其他应用依赖）' }
    if ($Package.IsResourcePackage) { return '资源包' }
    if ($Package.NonRemovable) { return '系统标记不可移除' }
    if ([string]$Package.SignatureKind -eq 'System') { return '系统签名包' }
    if ($Package.Status -and [string]$Package.Status -ne 'Ok') { return "包状态异常（$($Package.Status)）" }
    $key = $name.ToLowerInvariant()
    if ($DependentMap.ContainsKey($key) -and $DependentMap[$key].Count -gt 0) {
        return "被其他应用依赖（$($DependentMap[$key] -join '、')）"
    }
    return $null
}

function Get-ReinstallHint {
    # 重装指引如实写清前提：Store 搜索最可靠（已下架应用可能搜不到，见候选 Note）；
    # Register 命令只在其他用户/预配副本仍在时有效。绝不编造 winget 包 id。
    param([object]$Package, [object]$Def)
    $hint = "Microsoft Store 搜索「$($Def.Label)」重装"
    if ($Package.InstallLocation) {
        $manifest = ([string]$Package.InstallLocation).TrimEnd('\') + '\AppXManifest.xml'
        $hint += "；或在其他用户/预配副本仍在时运行 Add-AppxPackage -DisableDevelopmentMode -Register '$($manifest -replace "'", "''")'"
    }
    return $hint
}

function Get-LatestRestorePointTime {
    try {
        $rp = Get-ComputerRestorePoint -ErrorAction Stop |
            Sort-Object CreationTime -Descending | Select-Object -First 1
        if ($rp -and $rp.CreationTime -and $rp.CreationTime.Length -ge 14) {
            return [datetime]::ParseExact($rp.CreationTime.Substring(0, 14), 'yyyyMMddHHmmss',
                        [Globalization.CultureInfo]::InvariantCulture)
        }
    } catch { <# 还原点时间读不到：按无还原点处理（fail-closed） #> }
    return $null
}

function Ensure-RestorePoint {
    # 卸载前还原点（SKILL 铁律：涉及卸载没有还原点不执行）。已有 24 小时内近期还原点
    # 可用；否则创建并核实真的建了（Win10/11 24 小时节流时命令可能不报错却没建）。
    $latest = Get-LatestRestorePointTime
    if ($latest -and $latest -gt (Get-Date).AddHours(-24)) {
        Write-Log "已有近期系统还原点（$($latest.ToString('yyyy-MM-dd HH:mm'))，24 小时内），卸载前备份就绪"
        return $true
    }
    try {
        Checkpoint-Computer -Description "Before debloat $(Get-Date -Format yyyy-MM-dd)" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
    } catch {
        Write-Log "警告：还原点创建失败（系统保护可能未开启/非管理员/非 Windows PowerShell 5.1）：$($_.Exception.Message)"
        return $false
    }
    $latest = Get-LatestRestorePointTime
    if ($latest -and $latest -gt (Get-Date).AddMinutes(-10)) {
        Write-Log '系统还原点已创建并核实'
        return $true
    }
    if ($latest -and $latest -gt (Get-Date).AddHours(-24)) {
        Write-Log "还原点命令未新建（可能被 24 小时节流），但已有近期还原点（$($latest.ToString('yyyy-MM-dd HH:mm'))），卸载前备份就绪"
        return $true
    }
    Write-Log '警告：还原点命令未报错，但未检测到新建的还原点（可能被 24 小时节流或系统保护未开启）'
    return $false
}

$isAdmin = $false
try {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
} catch { <# 管理员判断失败：按非管理员处理 #> }
if (-not $isAdmin) {
    Write-Host '提示：当前非管理员运行。卸载当前用户应用不需要管理员，但创建系统还原点需要；若无近期还原点，-Execute 会中止。请以管理员身份运行，或先手动创建还原点。' -ForegroundColor Yellow
}
Write-Log ("==== 预装应用卸载 {0} ====" -f $(if ($Execute) { '执行模式（逐项确认）' } else { '只列候选，不卸载' }))

if ($Execute -and $script:stdinRedirected) {
    Write-Log '错误：stdin 被管道/文件重定向，逐项确认无法由真人逐项核对，已拒绝执行。请在 PowerShell 窗口里直接运行本脚本并逐项确认。'
    return
}
if ($script:whitelistBad) {
    if ($Execute) {
        Write-Log "错误：$($script:whitelistBad)，为安全起见中止卸载（请修复 whitelist.json 后重试）"
        return
    }
    Write-Host "警告：$(Format-SafeText $script:whitelistBad 1000)，预览仅按内置永不卸载名单列候选（执行模式会中止）。" -ForegroundColor Yellow
}
if (-not (Get-Command Get-AppxPackage -ErrorAction SilentlyContinue)) {
    Write-Log '错误：Get-AppxPackage 不可用（非 Windows 或应用包组件异常），无法列候选，未卸载任何应用。'
    return
}
if ($Execute -and -not (Get-Command Remove-AppxPackage -ErrorAction SilentlyContinue)) {
    Write-Log '错误：Remove-AppxPackage 不可用，无法卸载，未卸载任何应用。'
    return
}

try { $packages = @(Get-AppxPackage -ErrorAction Stop) }
catch {
    Write-Log "错误：读取已安装应用失败，未卸载任何应用：$($_.Exception.Message)"
    return
}
$dependentMap = Get-DependentMap $packages
$eligible = @{}    # 包名小写 -> @{ Def; Packages }
$excluded = @()
foreach ($pkg in $packages) {
    $key = ([string]$pkg.Name).ToLowerInvariant()
    if (-not $script:candidateByName.ContainsKey($key)) { continue }
    $reason = Get-ExcludeReason $pkg $dependentMap
    if ($reason) { $excluded += [pscustomobject]@{ Name = [string]$pkg.Name; Reason = $reason }; continue }
    if (-not $eligible.ContainsKey($key)) {
        $eligible[$key] = [pscustomobject]@{ Def = $script:candidateByName[$key]; Packages = (New-Object System.Collections.ArrayList) }
    }
    [void]$eligible[$key].Packages.Add($pkg)
}
$groups = @($eligible.Values | Sort-Object { $_.Def.Name })

if ($groups.Count -eq 0) {
    Write-Log '未发现可卸载的预装候选（克制清单内应用均未安装，或已被白名单/依赖关系排除）。'
} else {
    Write-Log "预装候选 $($groups.Count) 个（黄级·需逐项确认；仅当前用户；Store/WebView2/Xbox 运行时等被依赖组件不在候选内）："
    $i = 0
    foreach ($g in $groups) {
        $i++
        $versions = @($g.Packages | ForEach-Object { [string]$_.Version } | Select-Object -Unique) -join '、'
        Write-Log ("  {0}. {1}（{2}，版本 {3}）— {4}" -f $i, $g.Def.Label, $g.Def.Name, $versions, $g.Def.Note)
        Write-Log ("     重装：{0}" -f (Get-ReinstallHint $g.Packages[0] $g.Def))
    }
}
foreach ($e in $excluded) { Write-Log "已排除 $($e.Name)：$($e.Reason)" }
Write-Log '说明：只卸当前用户应用，不动其他用户与预配包；释放空间通常不大，主要减少预装干扰。'

if (-not $Execute) {
    Write-Log "==== 完成：只列候选，未卸载任何应用。确认要卸的逐项勾选后，加 -Execute 运行（逐项确认 + 还原点 + 日志 $logFile）===="
    Write-Host '这是预览，没有卸载任何应用。' -ForegroundColor Yellow
    return
}
if ($groups.Count -eq 0) { Write-Log '==== 完成：无候选，未卸载任何应用 ===='; return }

# 逐项确认（答 y 才卸，yes/EOF 都按否；没有「全部卸载」开关）
$selected = @()
foreach ($g in $groups) {
    $versions = @($g.Packages | ForEach-Object { [string]$_.Version } | Select-Object -Unique) -join '、'
    if (Read-Confirm ("卸载「{0}」（{1}，版本 {2}）？{3}。重装：{4} [y/N]" -f `
            $g.Def.Label, $g.Def.Name, $versions, $g.Def.Note, (Get-ReinstallHint $g.Packages[0] $g.Def))) {
        $selected += $g
    } else {
        Write-Log "$($g.Def.Label)（$($g.Def.Name)）：用户跳过"
    }
}
if ($selected.Count -eq 0) { Write-Log '==== 完成：用户未选择任何应用，未卸载任何应用 ===='; return }

# 卸载前还原点：建好并核实（或已有近期还原点）才动手，否则一个都不卸
if (-not (Ensure-RestorePoint)) {
    Write-Log '错误：没有可用的卸载前还原点，已中止，未卸载任何应用。请开启系统保护并以管理员身份运行，或先手动创建还原点后重试。'
    return
}

$succeeded = @(); $failed = @(); $skipped = @()
foreach ($g in $selected) {
    foreach ($pkg in @($g.Packages)) {
        # 卸载前复检（防竞态：确认期间包被更新/移除、依赖关系变化）
        try { $nowPackages = @(Get-AppxPackage -ErrorAction Stop) }
        catch {
            $failed += "$($g.Def.Name)：复检时读取应用列表失败（$($_.Exception.Message)）"
            Write-Log "失败 $($g.Def.Label)（$($g.Def.Name)）：复检时读取应用列表失败：$($_.Exception.Message)"
            continue
        }
        $now = @($nowPackages | Where-Object { $_.PackageFullName -eq $pkg.PackageFullName }) | Select-Object -First 1
        if (-not $now) {
            $skipped += "$($g.Def.Name)：已不存在"
            Write-Log "跳过 $($g.Def.Label)（$($g.Def.Name)）：包已不存在，未做任何事"
            continue
        }
        $reason = Get-ExcludeReason $now (Get-DependentMap $nowPackages)
        if ($reason) {
            $skipped += "$($g.Def.Name)：$reason"
            Write-Log "跳过 $($g.Def.Label)（$($g.Def.Name)）：状态已变化，现被排除（$reason）"
            continue
        }
        # 重装命令先记日志再卸载（卸完就查不到安装路径了）
        Write-Log "卸载 $($g.Def.Label)（$($now.PackageFullName)）；重装记录：$(Get-ReinstallHint $now $g.Def)"
        try {
            Remove-AppxPackage -Package $now.PackageFullName -ErrorAction Stop
            # 复查只查同名包（第23轮B：旧实现全量枚举全部已装包再过滤；
            # 同 PackageFullName 的包 Name 必为该候选名，结果等价）。
            # 卸载前复检仍全量枚举 + 重建依赖图（防竞态，不弱化）。
            $still = @(Get-AppxPackage -Name $g.Def.Name -ErrorAction Stop | Where-Object { $_.PackageFullName -eq $now.PackageFullName })
            if ($still.Count -gt 0) {
                $failed += "$($g.Def.Name)：卸载命令未报错，但包仍在"
                Write-Log "失败 $($g.Def.Label)（$($g.Def.Name)）：卸载命令未报错，但复查包仍在，未冒充成功"
            } else {
                $succeeded += $g.Def.Name
                Write-Log "已卸载 $($g.Def.Label)（$($g.Def.Name)）"
            }
        } catch {
            $failed += "$($g.Def.Name)：$($_.Exception.Message)"
            Write-Log "失败 $($g.Def.Label)（$($g.Def.Name)）：$($_.Exception.Message)"
        }
    }
}

Write-Log ("==== 完成：成功 {0} 个，失败 {1} 个，跳过 {2} 个，日志 {3} ====" -f `
    $succeeded.Count, $failed.Count, $skipped.Count, $logFile)
if ($failed.Count -gt 0) { Write-Log "失败清单：$($failed -join '；')" }
if ($skipped.Count -gt 0) { Write-Log "跳过清单：$($skipped -join '；')" }
Write-Log '回滚：按日志里的重装记录从 Store 装回，或用卸载前还原点系统还原。观察 1-2 天，有异常随时装回。'
