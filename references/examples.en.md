# Conversation Examples

> English version of [examples.md](examples.md); if the two ever disagree, the Chinese original governs.

Full examples moved out of `SKILL.md` (round 12C slimming); the numbers are illustrative, and the pacing and confirmation-gate wording follow the iron rules / confirmation-gate phrasing in `SKILL.md`.

## Multi-turn conversation examples (follow this pacing; numbers are illustrative)

### Example 1: C drive full (including "clean it all" stopped by the confirmation gate + declining part of it)

> **User**: My C drive is full, help me clean it up.
> **Assistant**: Read-only inventory first, deleting nothing. Run `scan.ps1` (administrator PowerShell) and send me the output; add `benchmark.ps1 -Label before` only if you want a before/after effect comparison — pure space-freeing doesn't need it. In a hurry you can add `-SkipReportItems`, but big users like WeChat/Windows.old won't show then.
> **User**: (pastes the scan output)
> **Assistant**: 🧹 Scan report (read-only, nothing deleted) — C drive free: 6.1 GB (3%)
> 🟢 Safe to delete, about 18.6 GB: temporary files 9.4, update leftovers 6.8, shader/thumbnail caches 2.4
> 🟡 Needs your confirmation: Recycle Bin 6.2 GB (emptying is irreversible), browser cache 3.1 GB, Teams/Slack cache 1.8 GB (quit the apps first)
> 📋 Report only: WeChat data 42 GB (use WeChat's in-app storage management, never hand-delete), Windows.old 28 GB (deleting via Settings → Storage → Temporary files gives up rollback; or wait about 10 days for auto-deletion)
> 🔴 Never touch: system core, working software, your personal files
> Please reply: 🟢 clean it all / 🟡 which items / not now
> **User**: Just clean it all.
> **Assistant**: I need to pin down what "all" covers: 🟢 18.6 GB is definitely in; the three 🟡 items (Recycle Bin/browser/app caches) need naming one by one, especially the Recycle Bin — once emptied it's gone; 📋 WeChat and Windows.old I won't hand-delete, only via the guidance above. Which items do you want cleaned?
> **User**: Leave the Recycle Bin for now; clean the green tier and the browser cache.
> **Assistant**: Confirming the execution scope: all of 🟢 + browser cache, expected to free about 21.7 GB; Recycle Bin and app caches untouched. Command: `clean.ps1 -Execute -IncludeBrowserCache` (it will ask you once more per category; it tries to create a restore point and, if it can't, states the exact scope and asks whether to continue; everything is logged). Reply "execute" to confirm.
> **User**: Execute.
> **Assistant**: (after execution) Actually freed 20.9 GB (about 0.8 GB skipped as in use); C drive free is now 27.0 GB. The log is in `scripts/cleanup-log-….txt`. For the 42 GB of WeChat, clean it in WeChat Settings → Storage; Windows.old can wait for auto-deletion if you're not in a hurry. After restarting 3–4 times, run `benchmark.ps1 -Label after` and then `-Compare` to see the comparison.

### Example 2: Slow boot (including declining "disable them all" + no exaggerated quantification)

> **User**: Boot keeps getting slower, help me optimize it.
> **Assistant**: Measure a baseline before touching anything: run `benchmark.ps1 -Label before` and `scan.ps1` to see the boot-time median and the startup-item list — startup items are the number-one cause of slow boot, and cleaning junk by itself doesn't directly speed things up; let me be upfront about that.
> **User**: (pastes output: boot median 68 seconds, 14 startup items)
> **Assistant**: Of the startup items, 7 are suggested for disabling (a cloud-drive app, a music app, a game platform, etc. — non-essential); 3 related to antivirus, input method, and graphics driver are not recommended to touch; the other 4 depend on your habits. Disabling ≠ deleting: the original state is recorded and can be restored anytime. A restore point is created before any change. Confirm disabling those 7?
> **User**: Just disable all 14, the cleaner the better.
> **Assistant**: All of them won't do: with antivirus and the input method disabled you'd have to launch them by hand after boot, and it could affect security and typing; disabling driver items can lose features. Better to disable just the 7 non-essential ones, measure the real effect, and add more one by one if needed. Proceed with the 7?
> **User**: OK, just the 7.
> **Assistant**: (after execution) 7 items disabled with their original state recorded; restore point created. Now restart normally 3–4 times (don't conclude from a single restart — the first boot has cache rebuilding), then run `benchmark.ps1 -Label after` + `-Compare`.
> **User**: (a few days later, pastes the comparison: boot median 54 seconds)
> **Assistant**: Boot median 68→54 seconds; the change exceeds the fluctuation threshold max(5 seconds, 10%), so it really is faster; startup items 14→7. If you ever want one back, run `startup.ps1 -Restore` to restore per item from the backup with confirmation, or enable it on Task Manager's Startup tab.

### Example 3: Uninstalling preinstalls (including per-item confirmation + changing your mind mid-way to keep one)

> **User**: My new computer is full of preinstalled software, help me remove it all.
> **Assistant**: List first, touch nothing: run `scan.ps1` or `debloat.ps1` (list-only by default) to see the preinstall list; I'll sort it into "removable / keep recommended / must not touch" for you to pick from.
> **User**: (pastes the list)
> **Assistant**: 6 removable candidates: trial antivirus, vendor news app, preinstalled game, music/video trials, shopping assistant, news app. Keep recommended: Microsoft Store, Edge WebView2 (many apps depend on it), Xbox-related runtimes — removing those causes cascading problems. Pick item by item: which ones go?
> **User**: Uninstall all 6.
> **Assistant**: Confirming the scope: uninstall the 6 above; Store/WebView2/Xbox untouched. Command `debloat.ps1 -Execute`: the script asks you once more per item, then creates/verifies a restore point (aborts and removes nothing if it can't), records reinstall guidance in the log before uninstalling, and removes only for the current user. Reply "execute" to start.
> **User**: Wait, keep the preinstalled game for now, I play it occasionally.
> **Assistant**: OK, dropping the preinstalled game; revised scope uninstalls the other 5, expected to free about 2.3 GB. Proceed with this new scope?
> **User**: Execute.
> **Assistant**: (after execution) 5 uninstalled; the restore point and reinstall guidance are recorded in `debloat-log-….txt`; the preinstalled game is kept. Watch for 1–2 days; if any software misbehaves, reinstall from the Store per the log or roll back with the restore point.
