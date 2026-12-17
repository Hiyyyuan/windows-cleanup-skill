# Sample scan report (synthetic data)

[中文版](sample-scan-report.md)

> ⚠️ **Every number on this page is a synthetic example, not a scan result from any
> real machine.** The machine specs, usage figures, startup items and dialogue are
> invented to demonstrate the report format, at the scale of a typical Windows 11
> machine (a daily driver used for a year or two, with the C: drive getting full).
> Your machine will scan completely differently: maybe only a few hundred MB is
> cleanable, or maybe the big space users are elsewhere.
> This sample **promises no amount of freed space or speed-up** — real results can
> only be judged by the `scan.ps1` / `clean.ps1` dry-run output on your machine and
> the before/after `benchmark.ps1` comparison.
>
> Format note: this is the report as organized by the AI following the `SKILL.md`
> report template, not a verbatim copy of `scan.ps1` console output. In real use,
> run the read-only scan first, then confirm tier by tier as shown here.

## Sample machine overview (fictional)

| Item | Sample value |
|---|---|
| System | Windows 11 (sample; no specific Build given) |
| Memory / disk | 16 GB / 512 GB NVMe SSD |
| C: drive | 297.6 GB total, **16.8 GB free (5.6%)** — diagnostic level "Warning" (<10%) |
| Request | C: drive is nearly full and needs cleaning; boot also feels slower lately |
| Scan method | `benchmark.ps1 -Label before` + `scan.ps1` (read-only; no files deleted) |

Pre-cleanup baseline (sample): the last 3 boot times were 44 / 46 / 51 seconds,
median **46 seconds**; 13 startup items; median memory commit rate 68%. These are
just baseline records — **whether it got faster after cleanup means rebooting 3–4
times and comparing medians**; a change smaller than max(5 seconds, 10%) is normal
fluctuation and does not prove a speed-up (see the quantified-verification section
of `SKILL.md`).

## Bottleneck diagnosis (read-only, synthetic sample)

Diagnose before cleaning: "boot got slower" does not mean "lots of junk". Of the
four checks, only free space flags a warning, so this time the focus is freeing
space + startup items, not memory or a failing disk.

| Diagnostic item | Sample value | Level | How to read it |
|---|---|---|---|
| System drive free space | 16.8 GB (5.6%) | Warning | <10% can affect performance and updates; free space first (see tiers below) |
| Physical disk | NVMe SSD, health Healthy | Normal | Not a failing disk; regular backups still recommended — Healthy is no guarantee it never fails |
| TRIM | Enabled | Normal | SSDs need no defragmentation |
| Memory commit rate | Median 68% (single scan sample 71%) | Normal (single sample: Caution) | A high single sample means re-measure and look at the median; free memory is not a pressure indicator |
| Top processes by memory | Browser ×12, ~2,340 MB; chat app ×3, ~860 MB (sample) | Report only | Aggregated by name, reported only, never force-killed; close via the app's own exit, item by item |
| Top processes by CPU | Browser 12% (single sample, sample) | Report only | Instantaneous snapshot; not attributed to cleanup; never end system/security processes |

If health were Warning/Unhealthy, the flow would stop here first: back up important
data, run the vendor diagnostics / replace the disk, and not start with a big
cleanup — cleanup cannot fix a failing disk. Anything that cannot be read is
reported as "unknown", never read as normal.

## Update & driver check (read-only, synthetic sample)

| Check item | Sample value | How to read it |
|---|---|---|
| Upgradable apps (winget) | 3 (sample: browser, Git, chat app) | Listed only, not installed; confirm each upgrade individually, no bulk upgrade-all |
| Pending-reboot flag | None | If flagged, save your work and reboot yourself first; the scripts never reboot for you |
| Problem devices (driver error codes) | 1: old printer, error code 45 (not connected) | 22 (disabled) / 45 (not connected) are usually deliberate disables or unplugged devices — no action needed; real problems go through Windows Update optional updates / the vendor site, not third-party "driver updater" tools |

Anything unreadable (winget not installed / timed out, registry or device info
unreadable) is reported as "unknown", never read as "no updates / drivers fine";
add `-SkipUpdateCheck` to skip when in a hurry.

## Storage Sense & power settings (read-only, synthetic sample)

| Check item | Sample value | How to read it |
|---|---|---|
| Storage Sense | Not enabled (sample) | Consider enabling it under Settings → System → Storage → Storage Sense, cleaning only temporary files / Recycle Bin; be careful with the "Downloads" cleanup option. The scripts never enable it automatically |
| Power plan | Balanced (sample) | The recommended default; usually no change needed. If a Power saver plan still lags while plugged in, consider switching to Balanced; the scripts never switch it automatically |
| Fast Startup | Enabled (sample) | Shutdown-then-boot uses hybrid startup; Restart is unaffected. Consider turning it off for dual-boot / Wake-on-LAN / driver issues; the scripts never toggle it automatically |

Anything unreadable (no registry record, powercfg unavailable) is reported as
"unknown", never read as off / Balanced.

---

## 🟢 Safe to delete (regenerable caches; can be cleaned in bulk after the report)

"Scanned usage" is the total directory size; "estimated releasable" is estimated by
retention period (temporary files: only older than 24 hours; shader/update caches:
only older than 7 days; dumps/logs: only older than 30 days). Actual freed space
follows the `clean.ps1` dry-run preview and the execution log; files in use are
skipped, never force-killed.

| Category | Scanned usage | Estimated releasable | Notes |
|---|---:|---:|---|
| User temporary files `%TEMP%` | 4.86 GB | 4.12 GB | Regenerable; files from the last 24 hours are kept |
| System temporary files `C:\Windows\Temp` | 0.73 GB | 0.61 GB | Same as above |
| Windows Update download cache | 3.42 GB | 2.95 GB | Download cache only; never hand-delete WinSxS |
| Delivery Optimization cache | 0.58 GB | 0.41 GB | Same category as the official cleanmgr item |
| DirectX shader cache | 0.64 GB | 0.52 GB | Rebuilt on first run of games/apps; may stutter briefly |
| NVIDIA shader cache DXCache | 1.73 GB | 1.36 GB | Same as above; GLCache/NV_Cache listed separately when present (not in this sample) |
| Steam shader cache `steamapps\shadercache` | 1.15 GB | 0.92 GB | Only shadercache; game files and mods untouched |
| Thumbnail/icon cache | 0.38 GB | 0.29 GB | Only `thumbcache*.db`/`iconcache*.db`; rebuilt automatically by the system |
| Font cache | 0.12 GB | 0.08 GB | Rebuilt automatically; files held by services are skipped |
| INetCache | 0.21 GB | 0.16 GB | System network cache, regenerable |
| Crash dumps + error reports + LiveKernel dumps | 0.46 GB | 0.31 GB | Only older than 30 days; recent ones kept for troubleshooting |
| CBS update logs | 0.28 GB | 0.19 GB | Only older than 30 days |
| **Total** | **14.56 GB** | **~11.92 GB** | The difference is files inside their retention period, untouched this time |

## 🟡 Needs your confirmation (item-by-item selection; scripts leave these alone by default)

| Category | Usage | Impact | How to restore / switch |
|---|---:|---|---|
| Browser cache (Chrome 1.84 + Edge 0.96) | 2.80 GB | Only Cache/Code Cache; cookies/passwords/history untouched | Rebuilt automatically; `-IncludeBrowserCache` |
| App cache (Teams 0.87 / Slack 0.43 / VS Code 0.61 / Steam web 0.35) | 2.26 GB | Fully quit each app first; new Teams may require signing in again after cleaning | Rebuilt automatically; `-IncludeAppCache` |
| Recycle Bin | 5.37 GB | **Irreversible once emptied**; the script requires typing the two characters `清空` | None; `-EmptyRecycleBin` |
| Hibernation file `hiberfil.sys` | 6.40 GB | Turning hibernation off also disables Fast Startup | `powercfg /h on` restores it; run separately after confirmation |
| 4 preinstalled-app candidates (vendor news 0.18 / preinstalled mini-game 0.64 / trial media app 0.31 / shopping assistant 0.12; sample names) | ~1.25 GB | `debloat.ps1` uninstalls only after per-item confirmation; Store/WebView2/Xbox runtimes are never candidates | Restore point verified + reinstall guidance recorded; can be reinstalled |
| 13 startup items, 5 suggested to disable (cloud drive / music / game platform and other non-essentials, sample) | — | Disabled, not deleted; 3 items (antivirus, input method, driver-related) should not be touched; the other 5 depend on your habits | Re-enable any time in Task Manager's Startup tab |
| Large files (a 5.8 GB installer image and a 4.2 GB video asset in Downloads, sample) | 10.0 GB | Your personal files; the scripts **report only, never delete for you** | Your call, in File Explorer |

🟡 items get no "total releasable": startup items take no space, large files are
not deleted for you, and the hibernation file is a feature trade-off — adding them
into one big number would only mislead. Only the items you pick get counted.

## 📋 Report only (not counted as releasable; use official / in-app cleanup routes)

| Category | Usage | Recommended route |
|---|---:|---|
| WeChat data | 31.5 GB | In WeChat: Settings → Storage management; contains the chat-history database — never hand-delete |
| Windows.old (sample: day 6 after upgrade) | 21.8 GB | Settings → System → Storage → Temporary files → "Previous version of Windows"; deleting it gives up rolling back to the old version, or wait ~10 days for the official auto-delete |
| WSL virtual disk `.vhdx` | 14.2 GB | Hand-deleting it deletes the whole Linux system; to shrink, `wsl --shutdown` then the official compact |
| Page file `pagefile.sys` | 8.0 GB | System-managed; never delete or hand-edit |
| QQ data | 7.9 GB | In QQ's storage management; never hand-delete |
| `Windows\Installer` | 6.8 GB | Deleting it breaks uninstall/repair of installed software; report only, always |
| Telegram data `tdata` | 2.6 GB | In-app storage management; contains the login session — never hand-delete |
| Search index `Windows.edb` | 1.6 GB | Hand-deleting triggers a full rebuild; if broken, rebuild via Indexing Options |
| Full memory dump `MEMORY.DMP` (sample: 12 days old) | 1.6 GB | Kept ≤30 days for troubleshooting; only moves to 🟢 after 30 days |
| Defender scan history | 0.3 GB | Has audit value and tamper protection; view in Windows Security, rotated by the system itself |
| Swap file `swapfile.sys` | 0.25 GB | System-managed; never delete or hand-edit |
| Developer cache: NuGet global packages (sample) | 6.3 GB | Official cleanup `dotnet nuget locals global-packages --clear`, run by you; restore re-downloads afterwards |
| Developer cache: npm (sample) | 2.1 GB | Official cleanup `npm cache clean --force`, run by you |
| Developer cache: Gradle caches (sample) | 4.8 GB | No official cleanup command; Gradle self-cleans periodically. If you must free space, `gradle --stop` first; never delete the whole `.gradle` |

The 📋 total is ~109.8 GB — that only explains "where the space went"; it is
**not releasable space**, and `clean.ps1` has no deletion path for any of it. How
much you actually free depends on how much you clean inside WeChat and whether you
delete Windows.old early; those decisions and actions happen through the official /
in-app routes.

## 🔴 Never touch

| Category | Why it is left alone |
|---|---|
| `System32` / `WinSxS` and other system core | Deleting the wrong thing breaks the system; component cleanup goes through DISM/cleanmgr only |
| `Windows\Prefetch` | Managed by Windows itself; deleting it slows boot down |
| Microsoft Store / Edge WebView2 / Xbox runtimes | Other software depends on them; uninstalling causes cascading breakage |
| Normally installed software | Out of cleanup scope; uninstall via the normal uninstall flow, item by item |
| Your documents, photos, desktop files | Size reported only; the delete decision is always yours |
| AppData directories of unknown ownership | Left alone until ownership is identified |
| The registry | No "registry cleaning/optimization" — benefit ≈ 0, risk is real |

---

## Confirmation-gate dialogue example (synthetic)

> **User**: Read the report. Just clean everything.
>
> **Assistant**: "Everything" needs its scope confirmed first. 🟢 at ~11.92 GB
> estimated releasable is definitely in; 🟡 items must be named one by one —
> browser cache 2.80 GB, app cache 2.26 GB (quit Teams and the other apps first),
> Recycle Bin 5.37 GB (**emptying it cannot be undone**), hibernation file 6.40 GB
> (turning it off disables Fast Startup); preinstalled-app uninstall and
> startup-item disabling are two separate matters. 📋 WeChat 31.5 GB and
> Windows.old 21.8 GB I will not hand-delete; they go through the official /
> in-app routes in the report. Which items do you want cleaned?
>
> **User**: Leave the Recycle Bin for now, and keep hibernation. Green plus
> browser cache is fine. App cache can wait until I've closed Teams.
>
> **Assistant**: Confirmed scope: all of 🟢 + browser cache, estimated
> 11.92 + 2.80 = **14.72 GB** freed (files in use will be skipped; the log is the
> final word); **not included**: Recycle Bin, app cache, hibernation file,
> preinstalled-app uninstall, startup items; 📋/🔴 untouched entirely. Command:
>
> ```powershell
> powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1 -Execute -IncludeBrowserCache
> ```
>
> Before running it tries to create a restore point, and each category asks you
> once more — confirmation must be typed by you, item by item, in the PowerShell
> window; I cannot answer for you, and piped pre-answers are rejected by the
> script. Reply "execute" to confirm.
>
> **User**: Execute. And disable those 5 startup items while you're at it.
>
> **Assistant**: 🟢 + browser cache runs with the scope above. Startup items are
> new scope, so separate confirmation: the 5 suggested are non-essential cloud
> drive / music / game platform items (sample); antivirus, input method and
> driver-related items stay (`startup.ps1` outright refuses those do-not-disable
> items). Disable only, never delete; original state is backed up as JSON and can
> be re-enabled any time via `-Restore` or Task Manager. Confirm disabling these
> 5? I'll give the steps after that — not bundled with this cleanup.
>
> **User**: Confirmed, disable them.
>
> **Assistant**: OK, two separate jobs: first run the cleanup command and confirm
> each category; the log lands in `scripts\cleanup-log-<timestamp>.txt`. Then run
> `startup.ps1 -Disable` and confirm the startup items one by one from the list
> (backup and log both in the scripts folder). Afterwards, reboot normally 3–4
> times (avoiding the first boot's cache rebuild), then run
> `benchmark.ps1 -Label after` + `-Compare` to see the change in boot median and
> C: free space — if the numbers did not improve, I'll say so plainly and we'll
> look at where the bottleneck is together.

*The sample ends here: nothing was actually executed, and no "after cleanup"
numbers were invented. In the real flow, actual freed space follows the execution
log, and speed-up is judged by the before/after median comparison against the
fluctuation threshold — never by a single number.*

---

## How to read this sample

- **Start with the bottleneck diagnosis**: a health warning means back up and stop
  cleaning; a free-space % warning means free space first; commit rate and top
  processes decide whether to talk about closing apps / adding memory.
- **Then the 🟢 estimated releasable** — that is what the scripts can safely free;
  the gap from scanned usage is files inside their retention period.
- **Pick 🟡 item by item**; especially do not casually select-all the Recycle Bin
  (irreversible) and the hibernation file (a feature trade-off).
- **📋 shows where the big space went**: the bulk is often here, but it only moves
  through official / in-app routes — never treat its total as releasable.
- **🔴 is the promise list**: these never appear in a deletion command.
- To see a real report on your own machine: in an admin PowerShell run
  `powershell -ExecutionPolicy Bypass -File .\scripts\scan.ps1` (read-only, deletes
  nothing); add `-SkipReportItems` to skip the 📋 usage tally when in a hurry.
