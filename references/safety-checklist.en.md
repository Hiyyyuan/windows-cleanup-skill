# Safety Checklist & Tier Details

> English version of [safety-checklist.md](safety-checklist.md); if the two ever disagree, the Chinese original governs.

## Tier table

Tier definitions: 🟢 regenerable — `clean` may clear it by default (confirmed per category); 🟡 only touched with an explicit switch / per-item confirmation; 📋 report-only — `clean` never touches it, only official / in-app guidance is given, and it never counts toward reclaimable space; 🔴 never touch.

| Category | Tier | Notes |
|---|---|---|
| User temp files `%TEMP%` (>24h) | 🟢 | Regenerable; locked files are skipped |
| System temp files `C:\Windows\Temp` (>24h) | 🟢 | Same as above |
| Emptying the Recycle Bin | 🟡 | Irreversible once emptied; explicit `-EmptyRecycleBin`, with the size reported and re-confirmed before emptying |
| Windows Update download cache (>7 days) | 🟢 | Only `SoftwareDistribution\Download` is cleared; never hand-delete WinSxS — component cleanup goes through DISM/cleanmgr |
| Thumbnail/icon cache (only `thumbcache*.db`/`iconcache*.db`, >7 days) | 🟢 | Rebuilt automatically by the system; the whole Explorer folder is not cleared |
| Font cache (>30 days) | 🟢 | Rebuilt automatically by the system; files locked by a service are skipped |
| DirectX (`D3DSCache`, Windows-managed) / NVIDIA's three (`NVIDIA\DXCache`, `NVIDIA\GLCache`, `NVIDIA Corporation\NV_Cache` — NVIDIA support article a_id/5735 lists deleting their contents, auto-recreated) / AMD / Intel shader caches (>7 days) | 🟢 | Only each cache folder's contents; sibling folders untouched. Rebuilt on a game/app's first run, with brief stutter. Routine cleanup deletes only files unmodified for >7 days and skips locked ones; a full troubleshooting reset follows NVIDIA's official sequence (Shader Cache Size Off + reboot, delete, restore + reboot) — the script never changes driver settings |
| INetCache (>7 days) | 🟢 | System network cache, regenerable |
| CBS update logs (>30 days) | 🟢 | Windows Update troubleshooting logs; recent ones are kept |
| LiveKernel memory dumps (>30 days) | 🟢 | Kernel-event dumps; recent ones are kept for troubleshooting |
| Crash dumps, error reports, logs (>30 days) | 🟢 | Recent ones are kept for troubleshooting |
| Delivery Optimization cache (>7 days) | 🟢 | Same category as the official cleanmgr item |
| Steam shader cache `steamapps\shadercache` (>7 days) | 🟢 | Regenerable; only `shadercache` is touched, never `common` (the games themselves) / `workshop` (mods); each game recompiles shaders on its first launch afterwards |
| Full memory dump `MEMORY.DMP` (>30 days) | 🟢 | Recent dumps (≤30 days) drop to 📋 and are kept for troubleshooting; the age gate is enforced inside the script |
| Browser cache (Cache + Code Cache, Chrome/Edge) | 🟡 | Explicit `-IncludeBrowserCache`; cookies/passwords/history are untouched |
| Teams/Slack/VS Code caches, Steam web cache | 🟡 | Explicit `-IncludeAppCache`; quit the app completely first (the script checks for its process); only Cache/Code Cache/GPUCache/CachedData subfolders are cleared — sign-in state/settings/databases are untouched; new Teams uses Microsoft's official LocalCache path and may require signing in again afterwards |
| Preinstalled-app uninstall | 🟡 | `debloat.ps1` only lists candidates by default; `-Execute` confirms per app and only uninstalls after a verified restore point, recording reinstall instructions; restrained list of exact package names, excluding whitelisted/framework/resource/non-removable/system-signed/depended-on packages; current user only, provisioned packages untouched |
| Startup-item disable | 🟡 | `startup.ps1` only lists by default (Run/RunOnce/Startup folders/logon-triggered scheduled tasks); `-Disable` confirms per item and only writes the StartupApproved disable mark / disables the task the official way — original entries are never deleted; a backup JSON is written first and `-Restore` restores per item; do-not-disable items (whitelist/antivirus/drivers/input methods/system tasks) are refused by the script, and RunOnce entries are listed but never disabled |
| Turning off the hibernation file | 🟡 | Fast startup stops working along with it |
| Large files (>500MB, in the known Desktop/Documents/Downloads/Videos folders) | 🟡 | Report only — the user decides; the scripts do no duplicate-file detection |
| Windows.old / `$WINDOWS.~BT` / `$Windows.~WS` | 📋 | Never hand-delete (permissions/hard links); use Settings → System → Storage → Temporary files → "Previous version of Windows"; deleting forfeits rollback to the previous version (Windows auto-deletes it after ~10 days) |
| Page file `pagefile.sys` / swap file `swapfile.sys` | 📋 | System-managed; adjust via system settings, never delete or hand-edit |
| Chat-app data (WeChat `xwechat_files`/`WeChat Files`, WeCom `WXWork`, QQ `Tencent Files`, Telegram `tdata`) | 📋 | Contains chat-history databases and sent/received files (`tdata` also holds the sign-in session) — never hand-delete; clean up via each app's in-app storage management; `scan` only checks the default locations |
| Defender scan history `Scans\History` | 📋 | Has audit value and is tamper-protected; never hand-delete — view it in Windows Security and let the system rotate it |
| Windows Search index `Windows.edb` | 📋 | Hand-deleting triggers a full rebuild; if it's broken, use Indexing Options → Advanced → Rebuild |
| `Windows\Installer` | 📋 | Deleting it breaks uninstall/repair for lots of software; report-only, always |
| WSL/Docker virtual disks `.vhdx` | 📋 | Hand-deleting equals deleting the whole Linux system; in Docker, check `docker system df` and prune by category first (beware `--volumes` deleting volume data) — pruning only frees space inside the vhdx, then `wsl --shutdown` + Optimize-VHD/diskpart compact returns it to Windows |
| Office document cache `Office\16.0\OfficeFileCache` / Adobe media cache `Adobe\Common\Media Cache Files`+`Media Cache` / Outlook data `Microsoft\Outlook` | 📋 | Microsoft says never hand-delete the Office cache (pending uploads would be lost) — use Office File → Options → Save → Cache Settings; Adobe via Premiere Preferences → Media Cache → Delete (close projects first); Outlook `.ost` data is never hand-deleted — use Mailbox Cleanup + data-file Compact + a shorter offline-retention window (a `.pst` may be the only copy); default paths only |
| Apple device local backups `Apple\MobileSync\Backup` + legacy `Apple Computer\MobileSync\Backup` | 📋 | iPhone/iPad local backups; deletion is unrecoverable — delete/archive per backup in Apple Devices/iTunes Manage Backups, never hand-delete subfolders |
| VM image default folders (Hyper-V `Hyper-V\Virtual Hard Disks`, default + Public / `VirtualBox VMs` / Documents `Virtual Machines` / Android `.android\avd`) | 📋 | Never hand-delete disk images or snapshot/checkpoint files (broken chains / whole-machine loss); delete via Hyper-V Manager / VirtualBox Manager / VMware Delete from Disk / Android Studio Device Manager (power off first); default folders only, customized locations per the app; never delete the whole `.android` (holds debug.keystore) |
| Hugging Face model cache `.cache\huggingface\hub` | 📋 | Official cleanup: `hf cache prune` / `hf cache rm <repo>` (older: `huggingface-cli delete-cache`); never hand-delete blobs (shared across revision snapshots); if `HF_HOME`/`HF_HUB_CACHE` was customized, `hf cache ls` is authoritative |
| Developer caches, 17 items (NuGet global packages/HTTP, npm, Yarn Classic/Berry global, pnpm store, Bun, pip, uv, Cargo registry/git, Gradle caches/wrapper, Maven local repository, Go module/build, Pub; default paths only) | 📋 | `clean` has no deletion path for them; only usage plus the official cleanup command is reported (`dotnet nuget locals … --clear` / `npm cache clean --force` / `yarn cache clean` / `pnpm store prune` / `bun pm cache rm` / `pip cache purge` / `uv cache prune` / `go clean -modcache` · `-cache` / `dart pub cache clean`), and the user runs the command themselves. Cargo/Gradle/Maven have no official cleanup command (Cargo 1.88+ and Gradle clean up periodically on their own; if Gradle space must be freed, `gradle --stop` first; Maven holds locally built artifacts — never delete it wholesale). Never delete the whole `.cargo`/`.gradle`/`.bun` (they contain the tool itself/config/credentials); pnpm/uv hard-link into projects, so usage ≠ reclaimable; if a location was customized, the tool's own config/dir/path command is authoritative; project-local `node_modules`/`target`/`.yarn/cache` are not scanned |
| Prefetch `Windows\Prefetch` | 🔴 | Not cleaned: Windows manages it itself, and deleting it slows startup down (a common junk-cleaner misconception) |
| Registry cleaning | 🔴 | Not done; see [never-delete.en.md](never-delete.en.md) |
| Disabling system services | 🔴 | Report the trade-offs only |
| Unknown folders under AppData | 🔴 | Untouched until the owning app is identified |

> Note: 🟢/🟡 categories map one-to-one between `scan` and `clean` (preinstalled-app uninstall is executed by `debloat.ps1`, with the same candidate list as `scan`); 📋 categories appear only in the `scan` report — `clean` has no corresponding deletion path at all. The Steam shader cache lives inside the protected Program Files (x86); the script passes the built-in protection only via the double gate of "known cache suffix + explicit marker", and the user whitelist never passes.

## Pre-execution checklist
- [ ] Scan report produced and tiered; bottleneck diagnostics reviewed (on a disk-health warning/severe state, back up first and stop any large cleanup — cleanup cannot fix a failing disk; health/TRIM/commit-rate "unknown" is never read as normal; top processes by usage are report-only and never force-killed, and system/security processes must not be ended; turning TRIM on is a settings change and counts as 🟡 per-item confirmation, and does not apply to HDDs)
- [ ] The user has explicitly confirmed which tiers/items to execute
- [ ] Restore point created (mandatory when uninstalling apps / changing startup items)
- [ ] Whitelist loaded, with the user's "don't touch" items added; the `scan` report has no "unrecognized protectedPaths entry" warning (if it does, fix the entry first — `clean` execute mode will abort)
- [ ] Dry-run preview shown, with the estimated space to be freed
- [ ] Before clearing app caches (`-IncludeAppCache`), Teams/Slack/VS Code/Steam are fully quit
- [ ] Before uninstalling preinstalled apps, the apps to remove are closed; `debloat.ps1 -Execute` confirms per app, and aborts if a restore point cannot be created (enable system protection / run as administrator first)
- [ ] Before disabling startup items, the disposition marks in the `startup.ps1` list have been reviewed; do-not-disable items are not force-disabled around the script, and `-Disable` per-item confirmation is typed by the user themselves (all-users items need administrator rights)
- [ ] Updates and drivers are report-only: the winget list is listed, never installed (installs are confirmed per app, never bulk-upgraded), pending reboots are not rebooted for the user, and problem-device drivers come from Windows Update optional updates / the vendor's site (no third-party driver tools); if any of the three cannot be checked, report "unknown", never "no updates / drivers fine"
- [ ] Storage Sense and power are report + guidance only: Storage Sense on/off (including policy-disabled) / power plan / fast startup are never auto-enabled, switched, or toggled, and the registry is never written to change them; if Storage Sense is already on, remind the user to review its Downloads cleanup and Recycle Bin retention; if it cannot be checked, report "unknown", never "off / balanced"
- [ ] The scan report has no unexplained path warnings (TEMP in an unusual location / junction ancestor / unusual Steam path / network drive); for any warned category, verify the full path with the user — if it can't be explained, skip it
- [ ] `-Execute`/`-Disable`/`-Restore` are confirmed per category/item by the user themselves in a PowerShell window (piped stdin pre-answers are refused by the scripts; emptying the Recycle Bin requires typing 清空)

## During execution
- Execute per category and log per category; one category failing does not affect the others — record the failure reason
- Locked files are skipped; never force-kill processes or change permissions to force-delete
- Never silently widen the scope: a category not in the report must not be cleaned "while we're at it"

## After execution
- Re-scan and compare: free space and its grade, startup-item count, commit-rate grade, disk health/TRIM state (`benchmark.ps1 -Compare`)
- Give the log path and the rollback method
- Suggest a reboot + 1–2 days of observation

## Rollback quick reference
- System problems: search "Create a restore point" → System Restore (or the Recovery page: Win11 Settings → System → Recovery; Win10 Settings → Update & Security → Recovery), pick the pre-cleanup restore point
- Accidentally deleted files: restore from the Recycle Bin (once emptied, they are unrecoverable — which is why emptying requires a report and confirmation first)
- Startup items: `startup.ps1 -Restore` restores per item from the backup JSON (latest backup by default); or Task Manager → Startup apps → re-enable
- Preinstalled apps: reinstall from the Microsoft Store following the reinstall record in `debloat-log-*.txt`; the Register command in the log only works while another user's / the provisioned copy still exists; delisted legacy apps may be impossible to reinstall — the pre-uninstall restore point is then the only way back
