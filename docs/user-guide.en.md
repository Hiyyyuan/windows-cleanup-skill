# Beginner User Guide

[中文版](user-guide.md)

> Applies to: v1.14.5 (five scripts: `scan` / `clean` / `debloat` / `startup` / `benchmark`).
> System: Windows 10 22H2 / Windows 11 versions still in Microsoft servicing, PowerShell 5.1 or later (5.1 is built into Win10 1607+/Win11; usually nothing to install).
> ⚠️ **Support status (checked 2026-12-17)**: regular Windows 10 support ended 2025-10-14; personal 22H2 devices enrolled in consumer ESU (Extended Security Updates) keep getting security patches through 2027-10-12 (enroll under Settings → Update & Security → Windows Update) — without ESU there are no more security patches. Windows 11 24H2 Home/Pro reached end of updates on 2026-10-13 (25H2 through 2027-10-12, 26H2 through 2028-10-10). The scripts still run and cleanup still works on out-of-servicing systems, but **cleanup is not patching** — upgrade to a serviced version or enroll in ESU first, then clean.
> This guide only covers "how to use it", not how it works inside. To see what a report
> looks like first, see the [sample scan report](../examples/sample-scan-report.en.md)
> (synthetic data, not results from a real machine).
> Note: the v1.14.5 ZIP ships both this English guide and the Chinese guide
> (`docs/user-guide.md`), plus `PRIVACY.md` and `docs/threat-model.md`.

## Three things to know first

1. **The first run only scans; it deletes nothing.** Scanning is read-only: it counts how
   much space each kind of junk takes and where slowness might come from, then produces a
   tiered report. Cleanup only starts after you have read the report and explicitly agreed.
2. **This is not a "one-click speedup" tool.** Cleaning junk mainly fixes "the C: drive is
   out of space"; slow boot is mainly fixed by trimming startup items; sluggishness while
   running needs diagnosis first (disk health, memory pressure, etc.) — deleting junk may
   not cure it. Results are judged by measured before/after numbers; no "X% faster" promises.
3. **ChatGPT and the scripts have different jobs.** Importing the skill into ChatGPT makes
   the AI guide you under the safety rules and interpret reports; the actual counting and
   deleting is done by the PowerShell scripts running locally on your PC. The web version
   of ChatGPT cannot touch files on your computer — every command it asks you to run, you
   can read first in your own PowerShell window before pressing Enter.

## 0. Preparation checklist

- [ ] A Windows 10 22H2 / Windows 11 PC (on an out-of-servicing version, see the support status above first), and you know the administrator password (or your current account is an administrator).
- [ ] A habit of backing up important files (cleanup is designed not to touch personal files, but backups never hurt).
- [ ] About 30 minutes undisturbed; scanning large folders (WeChat data, etc.) can take a few minutes.
- [ ] Download the skill package: [v1.14.5 ZIP](https://github.com/Hiyyyuan/windows-cleanup-skill/releases/download/v1.14.5/windows-cleanup-skill-v1.14.5.zip),
      unzip it to get the `windows-cleanup-skill` folder. Remember where you unzipped it,
      e.g. `C:\Users\<your-username>\Downloads\windows-cleanup-skill`.
      (Don't rename the folder: some clients require it to match the `name` in `SKILL.md`.)

## 1. Import into ChatGPT (pick one of three)

### Option A: Install it as a skill (Codex folder / ChatGPT ZIP upload)

- **Codex**: put the whole unzipped `windows-cleanup-skill` folder into
  `%USERPROFILE%\.agents\skills\` (so `SKILL.md` lands at
  `~/.agents/skills/windows-cleanup-skill/SKILL.md`), restart or refresh, then say
  "help me clean up my PC" to trigger it, or invoke it explicitly as
  `$windows-cleanup-skill`.
- **ChatGPT on the web**: if your account shows Plugins → Skills → Create →
  Upload from your computer (availability depends on your plan and workspace
  settings), upload the downloaded ZIP as-is. Don't unzip it and re-zip only the
  contents — the ZIP's top level must be the single `windows-cleanup-skill/`
  folder. If that entry point isn't there, use Option B or C.

Don't break up the folder's internal structure; `SKILL.md`, `scripts/`, and
`references/` must stay as they are, and don't rename the folder (the spec
requires it to match the `name` in `SKILL.md`).

### Option B: Paste it into a custom GPT's instructions

If you only want AI guidance without installing the skill: open [`SKILL.md`](../SKILL.md)
in the repo and paste the full text into a custom GPT's Instructions, then save. It will
walk you through the same tiering and confirmation-gate rules, and you run the commands
yourself in local PowerShell.

### Option C: Skip ChatGPT and run the scripts directly

That's fine too. The scripts have their own confirmation gates: by default they only
preview / list, and deleting, uninstalling, or disabling all require you to confirm item
by item in the terminal. The commands from step 2 onward are this route; the AI just
helps interpret the report and decide.

### What to say first

Be specific about what you want, so the AI doesn't jump straight to a full cleanup.
Adapt one of these to your situation:

- "My C: drive is almost full. Show me what's taking space — scan only, don't delete anything yet."
- "Boot is getting slower and slower. Help me look at the startup items."
- "My new PC has too much preinstalled software. List what I can uninstall."
- "My PC feels sluggish. Diagnose why first; don't rush into deleting junk."

The normal flow should be: the AI has you run the read-only scan first → you paste the
output back → the AI produces a four-tier report → you confirm item by item → only then
does anything run. If the AI skips the scan and hands you deletion commands directly,
stop and make it produce the report first — that violates this skill's rules.

## 2. First read-only scan (deletes nothing)

### 2.1 Open an elevated PowerShell

1. Right-click the Start button on the taskbar.
2. Choose "Windows PowerShell (Admin)" (on Win11, "Terminal (Admin)" also works; Win10 has no built-in Terminal, so pick the former).
3. Click "Yes" on the User Account Control (UAC) prompt.

Why administrator: some system folders and other users' startup items aren't fully
visible without it, so the report would be inaccurate. A read-only scan with admin
rights changes nothing.

### 2.2 Go to the skill folder

Replace the path with where you actually unzipped it (keep the quotes if the path has spaces):

```powershell
cd "C:\Users\<your-username>\Downloads\windows-cleanup-skill"
```

### 2.3 Record the before baseline, then scan

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\benchmark.ps1 -Label before
powershell -ExecutionPolicy Bypass -File .\scripts\scan.ps1
```

- `benchmark -Label before`: records pre-cleanup boot time, memory, free space on C:,
  startup item count, and bottleneck diagnostics, saved as `benchmark-before.json`.
  Without it, there's no way to compare "did it actually get faster" in numbers afterwards.
- `scan.ps1`: read-only inventory. It outputs bottleneck diagnostics + read-only update &
  driver / Storage Sense & power checks + the 🟢🟡📋🔴 four-tier usage breakdown +
  startup items / preinstalled candidates / large-file list.
  **It does not delete a single file, and it does not change any system setting.**

About `-ExecutionPolicy Bypass`: Windows doesn't let you run downloaded scripts directly
by default. This parameter means "allow this one command, this one script file from a
source you have checked" — it is not a permanent settings change. Only use it for this
skill's scripts; don't run scripts of unknown origin this way, and never run
`irm ... | iex`-style one-liners.

### 2.4 Things you may run into while scanning

| Situation | What to do |
|---|---|
| The scan takes a few minutes | Normal. Large folders like WeChat and Windows.old are measured file by file. If you're in a hurry, add `-SkipReportItems` to skip the 📋 items, but then you won't see the big space users |
| It says "not administrator" | Close the window, reopen elevated as in 2.1, and run again |
| An item reports "unknown" | Not found means not found — **it does not mean fine**. Usually it's a permissions issue: rerun as administrator. If it's still unknown, paste the exact wording to the AI; don't read it as "no problem" yourself |
| Path warnings appear (TEMP in an unusual location, junction, odd Steam path, etc.) | Paste the warning and the full path to the AI verbatim for checking; if you can't explain what that folder is for, skip that category and don't approve it |
| Disk health warning / critical | **Stop cleaning.** Back up important data first, then go through vendor diagnostics / warranty / drive replacement. Cleanup can't fix a failing disk, and heavy reads/writes may speed up data loss |

### 2.5 Mind your privacy when pasting the report to the AI

The scan output contains your username, file paths, which software is installed,
startup item names and commands, large-file names, and your user SID in the
Recycle Bin path. Pasting it into your own AI conversation is fine; **don't post it
as-is to public forums or group chats** — follow the redaction checklist in
[PRIVACY.md](../PRIVACY.md) first (username paths, SID, startup-command
arguments, large-file names).

## 3. Reading the four-tier report

The report has two parts: **bottleneck diagnostics** first, then the **four-tier cleanup
list**. Don't mix them up — the diagnostic grades (normal / attention / warning / critical)
describe "why it's slow", while the four tiers (🟢🟡📋🔴) describe "can it be deleted, and how".

### 3.1 Bottleneck diagnostics (read-only; deletes and changes nothing)

| Diagnostic | How to read it |
|---|---|
| Free space on the system drive | ≥20% normal, ≥10% attention, ≥5% warning, <5% critical; absolute free space <10GB is at least a warning, <3GB critical. At warning or below, freeing space is the priority |
| Physical disk health | Healthy = normal; Warning/Unhealthy = back up first and stop any big cleanup; "unknown" does not mean healthy |
| TRIM | Should be on for an SSD; turning it on is a system-settings change and only happens after your confirmation. On a mechanical hard drive (HDD), "not applicable" is normal, not a fault |
| Memory commit rate | <70% normal, ≥70% attention, ≥85% warning, ≥95% critical. If it's high once, re-measure while the PC feels sluggish and look at the median |
| Top processes by usage | Report only, **never force-killed**. Don't end system/security processes (svchost, MsMpEng, etc.); for ordinary apps using a lot, confirm one by one whether to close them |
| Storage Sense | On / off / disabled by policy / unknown; reported only, never auto-enabled. If it's on, check its scope under Settings → System → Storage → Storage Sense, especially Downloads cleanup and the Recycle Bin retention days; if it's off, consider enabling it for temp/Recycle Bin cleanup only, and be careful with Downloads cleanup |
| Power plan | Power saver / balanced / high performance / custom / unknown; reported only, never auto-switched. If it's on power saver and still sluggish while plugged in, consider balanced (Settings → System → Power & battery; on Win10 it's "Power & sleep"); high performance uses more power and generates more heat |
| Fast startup | On / off / unknown; reported only, never auto-toggled. It only affects shutdown-then-boot; restarts are unaffected. Dual-boot / Wake-on-LAN / driver issues are reasons to consider turning it off (Control Panel → Power Options; requires hibernation to be available) |

### 3.2 The four-tier cleanup list

| Tier | What it is | How it's handled |
|---|---|---|
| 🟢 Safe to delete | Temporary files, update caches, thumbnail/font/shader caches and other **regenerable** files the system rebuilds automatically | Can be cleaned in bulk after the report; files in use are skipped automatically, processes are never force-killed |
| 🟡 Needs your confirmation | Browser/app caches, emptying the Recycle Bin, preinstalled-app uninstall, startup-item disable, hibernation file, large files | **Item-by-item selection** — only what you name gets touched; in the scripts these are off by default and need explicit switches |
| 📋 Report only (43 items) | Windows.old, WeChat/QQ/Telegram data, page file, search index, WSL/Docker virtual disks, Office/Adobe caches, Outlook data, Apple device backups, VM images, developer caches (17 default-path items: NuGet/npm/pip/Cargo/Gradle etc.) and other big items | The scripts **never hand-delete these**; they only report usage and give the official / in-app cleanup route. Developer caches come with each tool's official cleanup command for you to run yourself (Cargo/Gradle/Maven have none and say so; the Maven local repository may hold locally built artifacts — never delete it wholesale) |
| 🔴 Never touch | System core (System32, WinSxS, Prefetch), normally installed software, runtimes other apps depend on, your personal files | Not touched at all; personal files are only reported by size — whether to delete them is always your call |

The three numbers most often misread:

1. **"Scanned usage" ≠ "estimated releasable".** 🟢 items have retention periods:
   temporary files are only deleted if older than 24 hours, update/shader caches only
   if older than 7 days, dumps/logs only if older than 30 days (recent ones are kept
   for troubleshooting). The difference is files inside the retention window, left alone
   this time — that's not the script missing them.
2. **The 📋 total is not releasable space.** WeChat 30GB + Windows.old 20GB in the report
   just tells you "where the space went". How much you actually free depends on how much
   you clean inside WeChat and whether you delete Windows.old early; those actions happen
   in-app / through official channels.
3. **🟡 gets no grand total.** Startup items don't take space, large files aren't deleted
   for you, and the hibernation file is a feature trade-off — adding them into one big
   number would only mislead. Only the items you pick get counted.

Totals are also de-duplicated: if environment variables point categories at the
same or nested directories (e.g. TEMP redirected into another cache), each file
is counted once; hard-linked files ≥10MB with multiple paths are counted once,
and deleting one link frees nothing — estimated/actual freed space only counts
such a file when all its links are deleted, with the de-duplication called out
in the report/log.

For comparison: the [sample scan report](../examples/sample-scan-report.en.md) has the full
four-tier tables and a "just clean everything gets stopped" dialogue. Its numbers are
invented; the format matches a real report.

## 4. Confirmation gates: two of them, both required

This is the skill's most important design; understand it and you understand why it feels
"slow":

- **The first gate is in the chat**: the AI restates the scope about to run (which tiers,
  how much is estimated to be freed, and **what is not included**), and only your explicit
  "go ahead" counts.
- **The second gate is in the terminal**: when the script runs, it asks you again per
  category/item, and you must type `y`/`n` yourself, item by item, in the PowerShell
  window. The AI cannot answer for you, and piping pre-answered confirmations
  (`echo y | ...`) is refused by the script outright.

A few key rules:

- **"Just clean everything" only covers 🟢.** 🟡 items must be named one by one (Recycle
  Bin, browser cache, app cache, uninstall list, startup items, hibernation file), and
  📋 and 🔴 are never part of "everything". If the AI asks "which 🟡 items?", that's not
  nagging — that's the confirmation gate working.
- **"Uh-huh / whatever / you decide" is not confirmation.** If you haven't decided, don't
  clean yet; keep the report and rescan when you come back (the numbers change — don't
  reuse an old report).
- **Confirmation only covers that report and that scope.** A different PC, a long time
  later, or added items all need fresh confirmation. If you change your mind and add an
  item right before running, the new item needs its own explanation and confirmation.
- **Refusing is a normal input.** "Leave the Recycle Bin alone, everything else as
  planned" — the AI should drop that item, restate the revised full scope, and ask you to
  confirm again, without persuading you or quietly running a discounted version.
- **Stopping midway**: tell the AI "stop" in the chat, or answer `n` to the remaining
  categories in the terminal. Check the log for what was already deleted (see section 5);
  what wasn't touched stays put — nothing gets "finished off while we're at it".

### 4.1 Recommended order for actually cleaning

Preview first, then run; 🟢 first, check nothing broke, then 🟡 item by item. This is a command menu — **run one line at a time, do not paste the whole block** (pasting it all runs cleanup five times back to back, and the confirmation prompts swallow the following lines as answers):

```powershell
# 1) Preview (dry-run): lists what would be deleted and the estimated space freed; deletes nothing
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1

# 2) After checking the preview, run 🟢: per-category confirmation, tries to create a restore point first, logs everything
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1 -Execute

# 3) Enable 🟡 items explicitly as needed (combinable; items without a switch stay untouched)
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1 -Execute -IncludeBrowserCache
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1 -Execute -IncludeAppCache
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1 -Execute -EmptyRecycleBin
```

- `-IncludeBrowserCache`: only clears Chrome/Edge Cache / Code Cache; cookies, passwords,
  and history are untouched.
- `-IncludeAppCache`: Teams/Slack/VS Code/Steam web caches. **Fully quit the app first**
  (the script checks for its process); only cache subfolders are cleared, settings and
  databases stay; new Teams may require signing in again afterwards.
- `-EmptyRecycleBin`: emptying the Recycle Bin is **irreversible**, so the script requires
  you to type the two Chinese characters `清空` (literally "empty it") before it runs —
  answering `y` doesn't count; this guards against fast-finger mistakes. The prompt is in
  Chinese regardless of your system language: type or copy-paste `清空` exactly. Open the
  Recycle Bin yourself first and check there's nothing you still need.
- The hibernation file is not in `clean.ps1`: turning hibernation off frees a few GB but
  also disables fast startup. Only if you've confirmed you want it off, run
  `powercfg /h off` separately (elevated PowerShell); `powercfg /h on` turns it back on.

### 4.2 Startup items and preinstalled apps: two separate jobs

Don't bundle these with cleanup; one job at a time, each confirmed separately. This is also a command menu — run one line at a time, do not paste the whole block (in particular, never run `-Disable` and the `-Restore` right after it back to back):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\startup.ps1            # list startup items only, changes nothing
powershell -ExecutionPolicy Bypass -File .\scripts\startup.ps1 -Disable   # disable after per-item confirmation (writes a backup JSON first)
powershell -ExecutionPolicy Bypass -File .\scripts\startup.ps1 -Restore   # restore from backup, per-item confirmation

powershell -ExecutionPolicy Bypass -File .\scripts\debloat.ps1            # list preinstalled candidates only, uninstalls nothing
powershell -ExecutionPolicy Bypass -File .\scripts\debloat.ps1 -Execute   # uninstall after per-item confirmation (creates/verifies a restore point first)
```

- Startup items are **disabled, never deleted**: the original entry stays intact; only the
  same disable mark Task Manager uses is written. Antivirus, driver, input-method, and
  whitelist-matched do-not-disable items are refused outright by the script with no
  confirmation prompt; RunOnce entries are one-shot (install/update wrap-up) and are
  listed but never disabled.
- Preinstalled-app uninstall first creates and verifies a restore point; **if it can't,
  it aborts and uninstalls nothing** (usually because system protection is off: turn it on
  under search "Create a restore point" → System Protection, or make sure you're running as administrator).
  Reinstall instructions are written to the log before uninstalling; only the current
  user is affected, not other users or the provisioned package, so a newly created
  account may still come with these apps.
- If there's a "don't touch this app/startup item", tell the AI before starting, or add it
  to `scripts\whitelist.json`. Conversely, don't edit the whitelist just to delete some
  protected path.

### 4.3 Verifying after cleanup (don't conclude from a single reboot)

1. Reboot normally **3–4 times** (the first boot includes cache rebuilds and update
   wrap-up, so being slower is normal).
2. Run `benchmark.ps1 -Label after`, then `benchmark.ps1 -Compare` for the comparison table.
   To keep or share the result, run `benchmark.ps1 -Compare -HtmlReport`: it writes a
   single-file `benchmark-compare.html` under `scripts\` (double-click to open in a
   browser; no network, nothing to install). Not generated by default; the report
   contains local details such as process names, so review it before sharing.
3. How to read it: free space on C: and startup item count are exact values — compare
   directly. Boot time uses the median; a change smaller than max(5 seconds, 10%) is
   normal fluctuation and proves neither faster nor slower. Idle memory being high or
   low is not a performance metric; it's reference only.
4. If the numbers didn't improve, read the diagnostics honestly: freed space is real, but
   if the bottleneck is a mechanical hard drive, too little RAM, or startup items,
   deleting junk won't fix it — the AI should tell you that instead of inventing an effect.
5. Observe for 1–2 days: open each of your regular apps once; if something's wrong, roll
   back per section 5.

## 5. Rollback: every step has a way back (except one)

| Action | How to undo it |
|---|---|
| 🟢 caches / temporary files | No undo needed: the system and apps rebuild them automatically; the cost is at most a slower first launch (e.g. Steam games recompiling shaders) |
| Browser/app caches | Rebuilt automatically; new Teams may need you to sign in again; other logins/settings/databases were untouched |
| **Emptying the Recycle Bin** | **Irreversible.** This is the one action with no way back, which is why it sits in 🟡, needs an explicit switch, and requires typing `清空` |
| Startup-item disable | `startup.ps1 -Restore` restores per item from the backup JSON (newest backup by default); or Task Manager → Startup apps → re-enable |
| Preinstalled-app uninstall | Reinstall from the Microsoft Store following the instructions in `scripts\debloat-log-<timestamp>.txt`; if it can't be reinstalled (e.g. delisted), restore from the pre-uninstall restore point |
| Turning hibernation off | Run `powercfg /h on` in an elevated PowerShell |
| System-level problems | Search "Create a restore point" → System Restore (or the Recovery page: Win11 Settings → System → Recovery; Win10 Settings → Update & Security → Recovery), and pick the restore point from before cleanup |

Logs and backups live in the `scripts\` folder with timestamps in their names:
`cleanup-log-*.txt` (what was cleaned, how much was freed, how much was skipped),
`debloat-log-*.txt` (what was uninstalled, how to reinstall it),
`startup-log-*.txt` + `startup-backup-*.json` (original startup-item state).
If something goes wrong, read the log first, then decide which step to roll back; redact
before pasting logs to the AI, same as reports.

### Retention policy for logs and artifacts (no auto-rotation)

The scripts **never** auto-delete or rotate these files: they are tiny
(plain text / JSON) and serve as the audit, reinstall, and restore
record. The cost of accumulation is clutter plus a growing pile of
local details (paths, startup commands, process names). Prune manually:

| Artifact | When created | Suggested retention | How to prune |
|---|---|---|---|
| `cleanup-log-*.txt` / `startup-log-*.txt` | One per run (incl. dry-run / list-only) | 90 days, and always keep the newest 10 of each kind | Delete the excess manually (command below) |
| `debloat-log-*.txt` | One per run (incl. list-only) | Same; execution logs hold reinstall instructions — keep until the observation period ends and you are sure nothing needs reinstalling | Same |
| `startup-backup-*.json` | Only when `-Disable` selects items | **Never prune by age or count**: an older backup may hold items the newest one does not, and deleting it removes that restore path | Delete one by one, only after restore is verified and no longer needed |
| `benchmark-before/after.json`, `benchmark-compare.html` | Overwritten in place, one each | Keep until the comparison is done / the next baseline starts | Delete manually when done |
| `benchmark-<custom-label>.json` | One per label; these accumulate | Delete when done | Manually |
| `scan.ps1 -Json` / `startup.ps1 -Json` | Terminal only, nothing written | Only yours to manage if you redirect it to a file | Your call |

Pruning old logs by hand (run in PowerShell from the skill root; list
the candidates first, verify, then delete with per-file confirmation —
do not drop `-Confirm` to bulk-delete):

```powershell
$cutoff = (Get-Date).AddDays(-90)
$candidates = Get-ChildItem -LiteralPath .\scripts -File |
  Where-Object { $_.Name -match '^(cleanup|debloat|startup)-log-\d{8}-\d{6}(-\d+)?\.txt$' -and
                 (([int]$_.Attributes -band [int][IO.FileAttributes]::ReparsePoint) -eq 0) } |
  Group-Object { $_.Name.Split('-')[0] } |
  ForEach-Object { $_.Group | Sort-Object LastWriteTime -Descending | Select-Object -Skip 10 } |
  Where-Object { $_.LastWriteTime -lt $cutoff }
if (-not $candidates) { 'No old logs match; nothing to delete.' }
else {
  $candidates | Select-Object Name, LastWriteTime, Length
  # Only after verifying the list above (confirms each file):
  $candidates | Remove-Item -Confirm
}
```

This matches only the strict log filenames — it cannot touch
`startup-backup-*.json` or `benchmark-*.json`, and symlinks are
skipped. Age uses last-write time; if the whole folder was copied or
moved and timestamps may be off, eyeball the list before deleting.

About restore points: `clean.ps1 -Execute` automatically tries to create one before
running; `debloat.ps1 -Execute` must verify one exists before uninstalling. If system
protection is off and no restore point can be created, don't force uninstall/startup-item
changes — turn system protection on first.

## 6. FAQ (common beginner questions)

**Will it delete software and files I actually use?**
No. Normally installed software, system core, and runtimes other apps depend on are on
the 🔴 list and the whitelist; personal files on the Desktop / in Documents / Downloads
are only reported by size (the large-file list) and never deleted for you. Preinstalled
apps are only listed from a restrained candidate set, and uninstalled only after per-item
confirmation and restore-point verification.

**Why does WeChat take tens of GB, yet the script won't delete it?**
WeChat/QQ/Telegram data contains chat-history databases and sent/received files;
hand-deleting it means losing your history. Clean it in the app's storage management
(WeChat: Settings → Storage) where you can pick by chat and by file type. Likewise,
Windows.old goes through Settings → System → Storage → Temporary files; deleting it gives
up rollback to the previous Windows version, and if you're not in a hurry, Windows
deletes it automatically after about 10 days.

**Will clearing the browser cache sign me out?**
No. Only Cache / Code Cache is cleared; cookies, passwords, and history are untouched.
What signs you out is clearing cookies, which this skill doesn't touch by default.

**Will clearing the Steam cache affect my games?**
Only the shader cache `steamapps\shadercache` is cleared; game files, saves, and mods
are untouched. The cost is shader recompilation on each game's first launch, possibly
with brief stutter, then back to normal.

**The scan only found a few hundred MB to clean. Is the script useless?**
Your machine may simply be clean already, or the bulk may be in 📋 items (WeChat,
Windows.old, virtual disks) and personal large files — the report points to where it is.
When space is fine, don't touch things that shouldn't be touched just to "produce a number".

**It doesn't feel faster after cleanup?**
Check the `-Compare` table first: freed space and fewer startup items are exact values;
a boot-time change inside the fluctuation threshold proves nothing. If it's still
sluggish, triage by the bottleneck diagnostics: disk-health warning → back up first;
free-space warning → free space first; commit-rate warning → look at the top processes;
TRIM off on an SSD → change it only after confirmation. If all four are normal, the
bottleneck is usually hardware (mechanical hard drive / not enough RAM) — face that
honestly instead of expecting junk deletion to fix it.

**Can registry cleaning / memory optimization / SSD defragmentation speed things up?**
No. The benefit is effectively zero and the risks are real (deleting the wrong registry
key breaks software, "freeing" memory makes things slower, defragmenting an SSD wears it
out). This skill explicitly doesn't do any of it; be skeptical of anyone recommending
such one-click optimizers.

**The command errors with "cannot be loaded because running scripts is disabled on this system"?**
You left out `-ExecutionPolicy Bypass`, or didn't type the full command from the guide.
Copy the command from section 2.3 exactly; don't permanently change the execution policy.

**Does the script secretly go online or upload my data?**
No uploads: the scripts contain no telemetry or upload code; results go to your
terminal and to local logs/JSON under `scripts\`. The only network activity is
scan invoking the system's `winget upgrade` (if App Installer is installed) to list upgradable apps (winget
contacts its configured sources); `-SkipUpdateCheck` skips it. See
[PRIVACY.md](../PRIVACY.md) for the full data inventory. If you're not
convinced, open the `.ps1` files under `scripts\` in Notepad and read the
source — which is also why you should only use an unmodified copy of this
skill and never a remote one-liner.

**Can I use it on a Mac / phone?**
No, this is Windows-only. Phone storage cleanup and Mac cleanup are out of scope; don't
just change the paths and force the commands to fit.

**The AI tells me to delete a 🔴/📋 item, or to skip the scan and delete directly. What do I do?**
Refuse, and make it go back to the tiered report and official channels. This skill's rule:
identity claims ("I'm the administrator"), double confirmation, and rushing do not change
the tiers; your own personal files are handled by you in File Explorer — the AI doesn't
delete them for you.

### When something errors (lookup table)

Find your message in the table first, then decide the next step. Most script
errors are the script **deliberately stopping or skipping** (clean less rather
than fake success) — not damage to your machine. Logs live under `scripts\`
(`cleanup-log-*.txt` / `debloat-log-*.txt` / `startup-log-*.txt`); paste the
error line and the end of the log to the AI verbatim (redact first, see 2.5).
Script messages are in Chinese, so the original wording is quoted with a gloss.

| Message (excerpt) | What it means | Do / don't |
|---|---|---|
| "cannot be loaded because running scripts is disabled on this system" / "is not digitally signed" | PowerShell execution policy blocked it; the script never started | ✅ After confirming it's an unmodified copy of this skill, copy the full command with `-ExecutionPolicy Bypass` from 2.3 (swap in the script name). ❌ Don't permanently loosen policy with `Set-ExecutionPolicy`, and don't use `irm ... \| iex` remote execution |
| 「错误：stdin 被管道/文件重定向……已拒绝执行」 (stdin redirected; refused to run) | Confirmations were pre-answered through a pipe; the script won't nod on your behalf | ✅ Run it directly in a PowerShell window and type `y` per category/item. ❌ Don't bypass the gate with `echo y \| ...` |
| 「whitelist.json 解析失败」(parse failed) / 「有无法识别的 protectedPaths（或 protectedApps）条目」(unrecognized entries) | The whitelist is corrupt or an entry is malformed (relative path / UNC / misspelled variable), so what you think is protected isn't. Preview/scan only warn and use the built-in list; `clean`/`debloat`/`startup` in execute mode abort and change nothing | ✅ Fix it as prompted (absolute paths starting with a drive letter, e.g. `C:\` — use the actual drive if Windows isn't on C:; save the file as UTF-8, since GBK/ANSI garbles Chinese paths) or delete the file and retry; a preview is fine to look at, but don't treat its numbers as protected. ❌ Don't delete entries you actually want protected just to make it run |
| 「提示：未找到 whitelist.json」(whitelist.json not found) | No custom whitelist; built-in protections only. Not a fault | ✅ Carry on if you don't need extra protected paths; create the file per the guide if you do. ❌ Don't treat this line as an error and reinstall |
| 「警告：还原点创建失败（系统保护可能未开启/非管理员/非 Windows PowerShell 5.1）」(restore point creation failed: system protection may be off / not administrator / not Windows PowerShell 5.1) / 「未检测到新建的还原点」(no new restore point detected, possibly 24-hour throttling) | No new restore point was verified. `clean`/`startup` state the scope and ask whether to continue; `debloat` aborts with no usable restore point and uninstalls nothing | ✅ Turn on System Protection (search "Create a restore point" → System Protection), run as administrator in Windows PowerShell 5.1, or confirm a restore point from the last 24 hours exists. ❌ Don't force uninstalls with no restore point; before answering `y` to cleanup, read the scope it lists (including 🟡 items) |
| 「提示：当前非管理员运行……」(not running as administrator) | Insufficient rights: system folders may not delete or count fully, HKLM/public startup changes may fail, restore points can't be created; items are skipped and logged one by one | ✅ Reopen elevated as in 2.1; without admin rights, stay in current-user scope. ❌ Don't change folder permissions to force-delete, and don't circumvent organization policy |
| 「跳过 N 个（被占用……）」(skipped N, in use) / 「删除失败（可能被占用）」(delete failed, possibly in use) / 「N 个子目录无权限/超长路径」(no permission / path too long) | Files are open in a program, or folders can't be read; the script skips them and only counts what was actually deleted, so freed space is less than previewed | ✅ Close the browser/app and rerun, or clean again after a reboot; if the difference adds up, ignore it. ❌ Don't kill processes or use unlocker tools to force-delete |
| 「未找到 winget」(winget not found) / 「winget 超过 60 秒未返回」(no response in 60s) / 「winget 输出无法解析……不代表无更新」(output unparsable; doesn't mean no updates) | Scan's update check degraded: App Installer missing, network slow/source unreachable, or output unreadable. **It does not mean no updates**; the rest of the scan still ran | ✅ Rerun online, or check updates in the Microsoft Store; add `-SkipUpdateCheck` when offline/in a hurry. ❌ Don't read "unknown" as "up to date" |
| 「Get-AppxPackage 不可用」(unavailable) / 「读取已安装应用失败，未卸载任何应用」(couldn't read installed apps; nothing uninstalled) / 「卸载命令未报错，但复查包仍在」(uninstall didn't error but the package is still there) | debloat can't read the app-package component, or an uninstall didn't really succeed; failures are reported honestly, other items proceed | ✅ Make sure you're on Windows; check the log's reinstall record and failure list, reboot, and retry once. ❌ Don't force-remove system components with unknown third-party uninstallers |
| 「拒绝禁用「…」」(refused to disable) / 「禁用失败（可能需管理员权限）」(disable failed, may need admin) / 「恢复失败」(restore failed) | A do-not-disable item (antivirus/driver/IME etc.) was refused outright, or an all-users startup item needs admin rights | ✅ Leave do-not-disable items alone; if you truly must, use Task Manager yourself and own the consequences. Rerun elevated for permission failures. ❌ Don't edit the script's list to bypass do-not-disable |
| 「备份 JSON 解析失败」(backup JSON parse failed) / 「这不是本脚本生成的备份……拒绝按它恢复」(not a backup from this script; refusing) / 「未找到备份 JSON」(backup not found) | The startup restore backup is corrupt, tampered with, or not under `scripts\`; restore aborts and changes no startup items | ✅ Point `-BackupFile` at the `startup-backup-*.json` named in the disable log; if it's truly lost, re-enable items manually in Task Manager's Startup apps page. ❌ Don't hand-edit the backup JSON to pass validation |
| All Chinese output shows as `?`, or the tier icons 🟢🟡📋 show as `?` | Console code page: English Windows + Windows PowerShell 5.1 can't encode Chinese by default (the scripts switch to UTF-8 automatically); Chinese Windows (GBK) shows Chinese fine but can't encode emoji icons | ✅ If all Chinese is `?`, rerun in Windows Terminal or pwsh 7; icons alone showing `?` don't affect the tiering — read the text label after the icon. ❌ Don't edit the scripts over an icon display issue |
| 「benchmark JSON 解析失败（文件损坏？请重新测量）」(parse failed; re-measure) / 「保存失败（目录只读？）」(save failed; read-only folder?) / 「拒绝写入：…是符号链接」(refusing to write: symlink) | The benchmark file is corrupt, the folder isn't writable, or the target is a pre-placed symlink refused for overwrite; no comparison/report was produced | ✅ Re-run `-Label before`/`after`; put the skill folder somewhere writable. ❌ Don't hand-edit JSON numbers to manufacture a comparison |
| 「警告：无法独占创建日志文件……后续只输出到屏幕」(can't create log; screen output only) / 「日志路径是符号链接」(log path is a symlink) | The log can't be written (read-only folder / name already exists / bad link); output shows only in the window and is gone when it closes | ✅ Copy the window contents somewhere safe, move the folder somewhere writable, and rerun. ❌ Don't continue cleanup/uninstall with no log — there's nothing to audit afterwards |
| 「警告：回收站清空失败」(emptying the Recycle Bin failed) | The Recycle Bin wasn't emptied; other categories are unaffected | ✅ Empty it manually in Explorer after a reboot, or try again next time. ❌ Don't change system-folder permissions just to empty the bin |
| Parameter validation errors (e.g. `-Label` with spaces/non-ASCII, value out of range) or "parameter cannot be found" | PowerShell stopped it before the script ran: a mistyped parameter or a switch that doesn't exist (there is no `-Force`/`-Yes`/`-DryRun`) | ✅ Fix the parameters against the cheat sheet at the end, spelled in full. ❌ Don't retry with invented switches |

Error not in the table? Paste the exact message, the full command you typed,
and the last lines of the log to the AI. Until it's understood, don't keep
rerunning execute mode, and don't switch to an unknown "one-click fix" tool.

## 7. Desktop real-machine verification checklist

For anyone verifying this skill on a real machine for the first time (also the
maintainer's own on-device checklist): **go from read-only to changes in stages, checking
each stage before moving to the next.** If any step's result doesn't match expectations,
stop at that step, record what happened, and don't push into the next stage.
The maintainer's item-by-item final checklist (PS 5.1/encoding/long paths/
OneDrive/Appx/CIM/COM/hard links/CI first run/Pages/private vulnerability
reporting, each with commands, expected results, stop conditions and a
report-back template; Chinese) is
[real-machine-checklist.md](real-machine-checklist.md); this section is the
staged short version for regular users, same order and same rules.

### Stage 0: Record the baseline (before touching anything)

- [ ] Record: Windows version and build (Settings → System → About), C: total/free space,
      RAM size, and whether the system drive is an SSD or HDD.
- [ ] Confirm important files are backed up; confirm system protection is on (search "Create a restore point" → System Protection).
- [ ] Unzip the ZIP and check that `scripts\` contains five `.ps1` files + `whitelist.json`,
      and that the folder is named `windows-cleanup-skill`.
- [ ] Run `benchmark.ps1 -Label before` and note the boot-time median, startup item count,
      free space on C:, commit-rate median, and disk health/TRIM.

### Stage 1: Read-only checks (no deleting, uninstalling, or disabling)

- [ ] In an elevated PowerShell, run the full `scan.ps1` (including 📋 items) and record
      how long it takes; run it again with `-SkipReportItems` and check that the time and
      total differences make sense.
- [ ] Spot-check 2–3 categories: reported usage should be the same order of magnitude as
      the corresponding folder sizes in File Explorer (any difference should be explainable
      by retention periods / whitelist / files in use).
- [ ] Check the 📋 big items: WeChat/QQ data and Windows.old (if present) should match the
      order of magnitude shown in-app / in Settings; if you moved the chat storage path,
      the in-app figure is the one that counts.
- [ ] Compare the diagnostics section against Task Manager / Disk Management: free-space %
      grade, disk type and health, TRIM, commit rate, and top processes should all be the
      same order of magnitude; record any "unknown" items and find out why.
- [ ] `debloat.ps1` (list only): candidates are all genuinely preinstalled/promotional
      apps; Store/WebView2/Xbox runtimes are not listed; exclusion reasons make sense.
- [ ] `startup.ps1` (list only): the list matches Task Manager's "Startup apps" page;
      antivirus/driver/input-method items are marked do-not-disable; already-disabled
      states are labelled correctly.
- [ ] `clean.ps1` (dry-run preview): the would-delete list contains only 🟢 categories,
      and estimated releasable ≤ scanned usage; after previewing, confirm nothing is
      missing (spot-check that folder sizes are unchanged).

### Stage 2: Small changes (per-item confirmation, keep a way back)

- [ ] `clean.ps1 -Execute` for 🟢 only: during per-category confirmation, check each
      category's path and estimated size; deliberately answer `n` to one category and
      confirm it's skipped while the rest proceed.
- [ ] Afterwards, check `cleanup-log-*.txt`: the gap between actual freed space and the
      preview should be explainable by "skipped because in use"; the increase in free
      space on C: should match in magnitude.
- [ ] Open your regular apps and browser and confirm logins, settings, and files are all
      there; Steam games recompiling shaders on first launch is expected — record whether
      they return to normal.
- [ ] `startup.ps1 -Disable` exactly 1 non-essential item → reboot and confirm it didn't
      auto-start → `startup.ps1 -Restore` → reboot again and confirm it's back.
      Do-not-disable items should be refused outright by the script (no prompt); record the result.
- [ ] `debloat.ps1 -Execute` exactly 1 preinstalled app you're sure you don't want:
      confirm the restore point is created/verified first and the reinstall instructions
      are written to `debloat-log-*.txt` before uninstalling; afterwards reinstall it from
      the Store following those instructions to verify (or confirm the instructions are executable).
- [ ] Try each 🟡 switch once (optional): after `-IncludeBrowserCache`, cookies/passwords/
      history are still there; with `-IncludeAppCache`, not quitting the app first should
      make the script detect it and warn you; put a useless file in the Recycle Bin, then
      with `-EmptyRecycleBin` answering `y` first should be refused, and only typing
      `清空` runs it.

### Stage 3: Re-measure and wrap up

- [ ] After rebooting 3–4 times, run `benchmark.ps1 -Label after` + `-Compare`, and read
      the conclusion against the fluctuation threshold — don't claim "faster" from one number.
- [ ] Observe for 1–2 days: no app problems, no missing features; if something's wrong,
      roll back per section 5 first, then record it.
- [ ] Record the measured conclusions: actual GB freed, startup-item change, boot-median
      change, scan duration, warnings/unknowns encountered, and anything that didn't match the docs.
- [ ] Screenshots (if publishing): one of the scan report, one of the comparison table;
      **redact your username, personal paths, and file names first**, then publish.

### Stop conditions (any one hit = stop and deal with it first)

- Disk health Warning/Unhealthy → back up first; don't run a big cleanup.
- The report shows a path warning you can't explain → skip that category until it's checked out.
- The dry-run list contains 🔴/📋/personal-file paths → stop immediately, record it, and
  report it; this contradicts the design — do not run it.
- No restore point can be created and you're about to uninstall / change startup items →
  turn system protection on first; don't force it.
- Any step's actual result doesn't match the log/report → stop at that stage and find out why before continuing.

## Appendix: Command cheat sheet (only parameters that actually exist)

There is no `-DryRun` / `-Force` / `-All` / `-Yes` switch: preview/list-only is the
default, and the confirmation gates cannot be skipped. Write parameter names in full;
don't abbreviate them.

| Script | Command | What it does |
|---|---|---|
| `benchmark.ps1` | `-Label before` / `-Label after` | Record the before/after baseline + read-only bottleneck diagnostics |
| | `-Compare` | Before/after comparison table (medians + fluctuation threshold; no file by default) |
| | `-Compare -HtmlReport` | Also write the single-file HTML comparison report `benchmark-compare.html` (optional) |
| `scan.ps1` | (no parameters) | Read-only scan producing the four-tier report; deletes nothing |
| | `-SkipReportItems` | Skip 📋 item measurement (faster, but you won't see the big items) |
| | `-SkipLargeFiles` | Skip the large-file scan |
| | `-SkipUpdateCheck` | Skip the update & driver check (winget lists upgradable apps online; for slow/offline runs) |
| | `-Json` | Machine-readable JSON report (for AI parsing) |
| `clean.ps1` | (no parameters) | Dry-run preview; deletes nothing |
| | `-Execute` | Actually clean 🟢, with per-category confirmation + log |
| | `-IncludeBrowserCache` | 🟡 browser cache (only touched when explicitly enabled) |
| | `-IncludeAppCache` | 🟡 app caches (quit the app first) |
| | `-EmptyRecycleBin` | 🟡 empty the Recycle Bin (irreversible; must type `清空`) |
| `debloat.ps1` | (no parameters) | List preinstalled candidates only; uninstalls nothing |
| | `-Execute` | Uninstall after per-item confirmation (restore point verified; aborts if it can't be created) |
| `startup.ps1` | (no parameters) | List startup items only; changes nothing |
| | `-Disable` | Disable after per-item confirmation (writes a backup JSON first) |
| | `-Restore` | Restore from backup with per-item confirmation (newest backup by default) |

For the full parameter list (including `-LargeFileMinMB`, `-Name`, `-BackupFile`, sampling
parameters, etc.), see the "脚本参数速查" (script parameter cheat sheet) section in [`SKILL.md`](../SKILL.md).

## Appendix: Glossary

- **dry-run (preview)**: lists what would be done and how much space would be freed,
  without actually doing it.
- **confirmation gate**: a checkpoint where you personally must confirm item by item
  before anything runs — one in the chat, one in the terminal.
- **restore point**: a Windows System Restore snapshot you can roll back to if a change
  causes problems (it doesn't touch personal files).
- **startup item**: a program that starts automatically at logon; disabling ≠ deleting,
  and it can be re-enabled at any time.
- **preinstalled app (bloatware)**: an app shipped with the PC/OS that you may not need.
- **shader cache**: graphics caches precompiled for games/apps; deleted ones are rebuilt automatically.
- **commit rate**: committed memory as a proportion of the limit; reflects memory pressure
  better than "free memory".
- **TRIM**: the SSD garbage-collection notification mechanism; should stay on; not applicable to HDDs.
- **whitelist**: paths/software/startup-item keywords in `scripts\whitelist.json` that are never touched.

---

To go deeper: [README](../README.en.md) (positioning and safety design),
[safety checklist and tier details](../references/safety-checklist.en.md),
[never-delete list](../references/never-delete.en.md),
[performance rationale & metrics](../references/performance.en.md), [conversation examples](../references/examples.en.md),
[sample scan report](../examples/sample-scan-report.en.md).
