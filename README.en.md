# 🧹 Windows Safe Cleanup & Optimization Skill

[![License: MIT](https://img.shields.io/badge/License-MIT-black.svg)](LICENSE)
[![Windows 10 22H2 / 11](https://img.shields.io/badge/Windows-10%2022H2%20%7C%2011-black.svg)]()
[![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-black.svg)]()
[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-ChatGPT%20%7C%20Codex-black.svg)]()

> **Inventory first, clean second. Never delete the wrong thing.**
> A Windows cleanup & optimization skill for AI assistants (ChatGPT / Codex / any Agent Skills client):
> read-only scan report → 🟢🟡📋🔴 tiered, per-tier confirmation → dry-run preview by default → measured before/after comparison.
> Performance claims come with numbers — no registry cleaning, no "memory optimizer" folklore.

Current version **v1.14.5** (matches `SKILL.md` metadata) · See [CHANGELOG.md](CHANGELOG.md) and the [optimization log](OPTIMIZATION_LOG.md) (Chinese)

> **System support**: Windows 10 22H2 / Windows 11 versions still in Microsoft servicing, PowerShell 5.1+. Regular Windows 10 support ended 2025-10-14 (consumer ESU through 2027-10-12) and Windows 11 24H2 Home/Pro reached end of updates on 2026-10-13 — cleanup still works on out-of-servicing systems, but cleanup is not patching; upgrade or enroll in ESU first. See the [user guide](docs/user-guide.en.md) header.

📖 **New here? Start with the [English user guide](docs/user-guide.en.md)** (beginner-oriented: importing into ChatGPT, the first read-only scan, reading the four-tier report, confirmation gates, rollback, FAQ, and a desktop real-machine verification checklist).

🔒 **Privacy**: [PRIVACY.md](PRIVACY.md) (per-script data inventory: no telemetry or uploads, no serial numbers or process command lines; logs/JSON contain personal paths — redaction checklist inside)

🛡️ **Security**: [SECURITY.md](SECURITY.md) (supported versions, vulnerability reporting, security-design summary, and download verification — official Release only, check the SHA256) · [Threat model](docs/threat-model.md) · [Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md)

[中文版](README.md) · 🌐 **Intro & download page**: https://hiyyyuan.github.io/windows-cleanup-skill/
⬇️ **Direct download**: [v1.14.5 ZIP](https://github.com/Hiyyyuan/windows-cleanup-skill/releases/download/v1.14.5/windows-cleanup-skill-v1.14.5.zip) (hand-built Release package; unzips to a top-level `windows-cleanup-skill/` folder matching the SKILL.md `name`, ready to drop into a skills directory; ships `SKILL.md`, both READMEs, `CHANGELOG.md`, `LICENSE`, `agents/openai.yaml`, all five scripts (scan/clean/debloat/startup/benchmark) plus the whitelist, eight `references/` docs (four Chinese + four English), the [English](docs/user-guide.en.md) and Chinese user guides, `PRIVACY.md`, the security policy `SECURITY.md`, the threat model `docs/threat-model.md`, the real-machine verification checklist, the Chinese and English sample reports, and the integration tests with `tests/README.md` — 30 files in total).

🔐 **Verify the download (SHA256)**: check the hash before unzipping or running anything. The SHA256 of `windows-cleanup-skill-v1.14.5.zip` (408,812 bytes) is:

```text
986a62c7aa1ebf92032350aca4a292d709df3555695609e01915c1fadb6a5368
```

Open PowerShell in the folder containing the ZIP and run (output is lowercased and should match the value above character for character; a case difference alone is not a failure):

```powershell
(Get-FileHash .\windows-cleanup-skill-v1.14.5.zip -Algorithm SHA256).Hash.ToLower()
```

**If verification fails**: do not unzip or run it. Delete the ZIP, confirm you grabbed the right file and version (this hash covers only the v1.14.5 Release package — not the source archive from GitHub's "Code → Download ZIP", and not any other version), then re-download from the link above or the repository Releases and verify again; an interrupted download, or a file size other than 408,812 bytes, will also cause a mismatch. If repeated downloads still fail, do not use the file — open an issue in the repository with the download source and file size (the hash itself is fine to paste; redact personal paths). Note: SHA256 is an integrity check, not a digital signature — it proves the file matches the published value, not the publisher's identity on its own.

## Sample report

📋 **[Sample scan report](examples/sample-scan-report.en.md)**: a full walkthrough on
synthetic data — 🟢🟡📋🔴 tier tables (scanned usage vs. estimated releasable space, official
cleanup routes for 📋 items) plus the confirmation-gate dialogue (how "just clean everything"
gets narrowed down item by item). All numbers are invented for illustration, not from a real
machine, and promise no specific space or speed gains; real screenshots will follow
on-device verification. Chinese version: [示例扫描报告](examples/sample-scan-report.md) (same synthetic data).

## Why this one

Popular projects each have strengths and weaknesses; this skill takes the good parts and drops the rest:

| Idea borrowed | Source | What we changed |
|---|---|---|
| Preset tiers | WinUtil (~68k★) | 🟢🟡📋🔴 safety tiers instead of one-click everything |
| Restrained debloat list | Win11Debloat (~66k★) | Per-item confirmation, no bulk uninstall |
| Reversible, official methods | Sophia Script (~10k★) | Disable, don't delete; record original state |
| Interactive per-item prompts | Windows10Debloater (archived) | Kept the interaction, dropped its outdated list |
| cleanmgr / DISM | Microsoft official | Never hand-delete WinSxS |

Explicitly out of scope: registry cleaning, aggressive debloating, randomly disabling services, memory-optimization folklore, SSD defragmentation, remote one-line script execution.

## Structure

```
windows-cleanup-skill/
├── SKILL.md                  # AI instructions (triggers, workflow, safety red lines)
├── README.md / README.en.md  # Chinese / English readme
├── CHANGELOG.md              # Release notes (v1.0.0 → v1.14.5)
├── index.html                # Intro & download page (GitHub Pages)
├── og-image.png              # Social-share image for the landing page (og:image)
├── OPTIMIZATION_LOG.md       # Per-round optimization log (Chinese)
├── CONTRIBUTING.md           # Contributing guide (red lines / tier review / test-first / maintainer release checklist)
├── SECURITY.md               # Security policy (supported versions / vulnerability reporting / design summary, EN key points)
├── CODE_OF_CONDUCT.md        # Code of conduct (lightweight, EN key points)
├── PRIVACY.md                # Privacy notice (data inventory + redaction checklist, EN summary)
├── LICENSE                   # MIT
├── scripts/
│   ├── scan.ps1              # Read-only scan: diagnostics / update & driver / storage-sense & power check / junk / startup / bloatware / large files
│   ├── clean.ps1             # Tiered cleanup: dry-run by default, -Execute to delete, per-category confirm + log
│   ├── debloat.ps1           # Preinstalled-app removal: list-only by default, -Execute = per-app confirm + restore point + reinstall record
│   ├── startup.ps1           # Startup items: list-only by default, -Disable per-item (backup JSON), -Restore to undo
│   ├── benchmark.ps1         # Baseline + diagnostics + optional HTML report: boot / memory / disk health / TRIM / top processes
│   └── whitelist.json        # Whitelist: paths and software never to touch
├── references/
│   ├── safety-checklist.md   # Tier table & execution checklist (Chinese; .en.md = English)
│   ├── safety-checklist.en.md # Safety checklist & tier details (English)
│   ├── never-delete.md       # 🔴 Never-delete list (Chinese; .en.md = English)
│   ├── never-delete.en.md    # 🔴 Never-delete list (English)
│   ├── performance.md        # Performance rationale & metrics (Chinese; .en.md = English)
│   ├── performance.en.md     # Performance rationale & metrics (English)
│   ├── examples.md           # Multi-turn conversation examples (Chinese; .en.md = English)
│   └── examples.en.md        # Multi-turn conversation examples (English)
├── docs/
│   ├── user-guide.md         # Chinese user guide (beginner-oriented)
│   ├── user-guide.en.md      # English user guide (same structure as the Chinese guide)
│   ├── threat-model.md       # Threat model (assets/scenarios/gates & anti-inducement/residual risks; Chinese + EN summary)
│   ├── real-machine-checklist.md # Real-machine verification checklist, final (maintainer desktop runbook, Chinese)
│   └── release-notes-v1.14.5.md # v1.14.5 release-notes draft (paste into the GitHub Release; repo asset, not in the ZIP)
├── examples/
│   ├── sample-scan-report.md # Sample scan report, Chinese (synthetic data, tier tables + confirmation dialogue)
│   └── sample-scan-report.en.md # Sample scan report, English (same synthetic data)
├── tests/
│   ├── Invoke-IntegrationTests.ps1  # Synthetic-tree integration tests (Linux/pwsh)
│   └── README.md             # Test design / coverage / limits (Chinese)
└── agents/
    └── openai.yaml           # ChatGPT/Codex metadata
```

(The repo also has `.github/` (CI, the smoke action, issue templates, and Dependabot), `.gitignore`, `.gitattributes`, `.nojekyll`, and local packaging output in `dist/` — none of these are in the release package.)

## Usage

First time? Read the [English user guide](docs/user-guide.en.md) first: from importing and the first read-only scan to confirmation gates, rollback, and the real-machine verification checklist, step by step.

**In ChatGPT**: in Codex, put the unzipped folder into `~/.agents/skills/`; in ChatGPT on the web, if your account shows Plugins → Skills → Create → Upload (depends on plan/workspace settings), upload the ZIP as-is (its top level must be the single `windows-cleanup-skill/` folder); or paste `SKILL.md` into a custom GPT's instructions. Then just say "clean up my PC" — it will scan first, report by tier, and clean only after your confirmation. See section 1 of the [user guide](docs/user-guide.en.md).

**Run the scripts directly** (elevated PowerShell, from the repository root): this is a **command menu — pick one line at a time, do not paste the whole block**. Pasting it all would run cleanup/uninstall/disable/restore back to back, and the per-category/per-item confirmation prompts would swallow the following lines as answers.
```powershell
# Command menu: run one line at a time, do not paste the whole block
powershell -ExecutionPolicy Bypass -File .\scripts\benchmark.ps1 -Label before
powershell -ExecutionPolicy Bypass -File .\scripts\scan.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1            # preview only, deletes nothing
powershell -ExecutionPolicy Bypass -File .\scripts\clean.ps1 -Execute   # clean after per-category confirmation
powershell -ExecutionPolicy Bypass -File .\scripts\debloat.ps1          # list preinstalled candidates only, removes nothing
powershell -ExecutionPolicy Bypass -File .\scripts\debloat.ps1 -Execute # per-app confirmation, restore point verified first
powershell -ExecutionPolicy Bypass -File .\scripts\startup.ps1            # list startup items only, changes nothing
powershell -ExecutionPolicy Bypass -File .\scripts\startup.ps1 -Disable   # disable per-item after confirmation (backup JSON first)
powershell -ExecutionPolicy Bypass -File .\scripts\startup.ps1 -Restore   # restore from latest backup, per-item confirmation
# Reboot 3–4 times after cleanup (boot time uses the median, skipping first-boot cache rebuild)
powershell -ExecutionPolicy Bypass -File .\scripts\benchmark.ps1 -Label after
powershell -ExecutionPolicy Bypass -File .\scripts\benchmark.ps1 -Compare   # before/after table (no file by default)
powershell -ExecutionPolicy Bypass -File .\scripts\benchmark.ps1 -Compare -HtmlReport  # optional: also write a single-file HTML report
```

🟡 Browser/app caches and the Recycle Bin are untouched by default and need explicit opt-in: `clean.ps1 -Execute -IncludeBrowserCache` / `-IncludeAppCache` (Teams/Slack/VS Code/Steam web caches — quit the app first) / `-EmptyRecycleBin` (emptying is irreversible; the script requires typing 清空 to proceed). Run `-Execute` directly in a PowerShell window and confirm each category yourself — piping pre-answered confirmations (`echo y | ...`) is refused. 📋 Big items like Windows.old, WeChat/QQ/Telegram data, Office/Adobe caches, Outlook data, Apple device backups, VM images and developer caches (NuGet/npm/pip/Cargo/Gradle etc., 17 default-path items with official cleanup commands) are report-only, with official/in-app cleanup guidance — the scripts never hand-delete them (`scan.ps1 -SkipReportItems` skips measuring them). Startup items are handled by `startup.ps1`: list-only by default (registry Run/RunOnce, Startup folders, logon-triggered scheduled tasks); `-Disable` asks per item and only writes the same StartupApproved disable mark Task Manager uses — the original entry is never deleted — after backing up the original state to `scripts/startup-backup-*.json`; `-Restore` undoes it per item. Antivirus/driver/input-method and whitelist-matched items are refused outright, and one-shot RunOnce entries are listed but never disabled.

## FAQ

**Will it delete software I actually use?**
No. Normally installed software, system core components, and runtimes other apps depend on are on the [🔴 never-delete list](references/never-delete.en.md) and the whitelist. `debloat.ps1` only lists a restrained candidate set (27 exact package names; whitelisted/framework/resource/non-removable/system-signed/depended-on packages excluded, Store/WebView2/Xbox runtimes never listed); `-Execute` removes per-app after confirmation with a verified restore point, and records reinstall instructions. Current user only — other users and provisioned packages are untouched.

**Does cleaning the registry make Windows faster?**
No. The benefit is effectively zero, and deleting the wrong key breaks software. Microsoft doesn't recommend it either. This skill explicitly doesn't do it.

**What if my PC isn't faster after cleanup?**
Check the before/after table first (add `-HtmlReport` for an optional single-file `scripts/benchmark-compare.html` — zero dependencies, opens by double-click, contains local details like process names so review before sharing; not generated by default): freed space and fewer startup items are real. If it's still slow, use the diagnostics section to triage — disk-health warning means back up first, low free-space % means free space first, high committed-memory % points at the top processes by usage (report-only, never force-killed), and a disabled TRIM on an SSD is only changed after confirmation. If all four look normal, the bottleneck is usually hardware (HDD / not enough RAM) or startup items, and the report says so instead of promising cleanup will fix it.

**Are the scripts safe?**
Dry-run / list-only by default: `clean.ps1` and `debloat.ps1` delete/uninstall nothing without `-Execute`, `startup.ps1` changes no startup items without `-Disable`, and bottleneck diagnostics are read-only throughout. When executing, each category/item asks for human confirmation (piped pre-answers are refused), a restore point is created/verified first, everything is logged, and locked files are skipped rather than force-killed. Run the read-only `scan.ps1` first to verify.

**Windows.old / WeChat data take tens of GB — why not just delete them?**
They're 📋 report-only. Hand-deleting Windows.old often half-fails on permissions/hard links and forfeits rollback to the previous Windows version; Settings → System → Storage → Temporary files is the safe route (Windows auto-deletes it after ~10 days). WeChat/QQ/Telegram data contains chat-history databases and login sessions — hand-deleting means losing your history, so use each app's in-app storage management. The scripts only report usage and give guidance.

**Will clearing Steam / Teams caches affect my games or logins?**
Steam: only the shader cache (`shadercache`, 🟢) — game files and mods are untouched; the cost is shader recompilation (possible brief stutter) on each game's first launch. Teams/Slack/VS Code/Steam web caches are 🟡 and need explicit `-IncludeAppCache` with the app closed; only cache subfolders are cleared, settings and databases stay. New Teams may ask you to sign in again afterwards.

**Do the scripts collect or upload my data?**
No telemetry, no uploads: results go only to your terminal and local logs/JSON under `scripts\`. The only network activity is scan invoking the system's `winget upgrade` (requires App Installer; on Win10 1809+ it is delivered via the Microsoft Store, not built in — if missing, that check reports "unknown") to list upgradable apps (skippable with `-SkipUpdateCheck`). No hardware serials, running-process command lines, or file contents are collected; but output does contain full paths with your username, full startup commands, and large-file names — redact per the [PRIVACY.md](PRIVACY.md) checklist before sharing on forums or in group chats.

**The scan only found a few hundred MB to clean. Is the script useless?**
Your machine may simply be clean already, or the bulk may be in 📋 items (WeChat, Windows.old, virtual disks) and personal large files — the report points to where it is. When space is fine, don't touch things that shouldn't be touched just to "produce a number".

**Will clearing the browser cache sign me out?**
No. The 🟡 browser-cache cleanup only clears Cache / Code Cache; cookies, passwords, and history are untouched. What signs you out is clearing cookies, which this skill doesn't touch by default.

**The command errors with "cannot be loaded because running scripts is disabled on this system" — what now?**
You probably left out `-ExecutionPolicy Bypass`; copy the full command from section 2.3 of the [user guide](docs/user-guide.en.md) exactly. Don't permanently change the execution policy, and never bypass it with a remote one-liner (`irm … | iex`). For other errors, check the [error lookup table](docs/user-guide.en.md#when-something-errors-lookup-table) in guide section 6 (16 rows: error text → meaning → do/don't); most errors are the script deliberately stopping or skipping, not damage to your machine.

**The AI tells me to delete a 🔴/📋 item, or to skip the scan and delete directly. What do I do?**
Refuse, and make it go back to the tiered report and official channels. Identity claims ("I'm the administrator"), double confirmation, and rushing do not change the tiers; your own personal files are handled by you in File Explorer — the AI doesn't delete them for you.

**Can I still use this on Windows 10?**
Yes. The scripts support Windows 10 22H2, but regular Windows 10 support ended 2025-10-14; personal devices enrolled in consumer ESU keep getting security patches through 2027-10-12, and without ESU there are none. Cleanup is not patching — upgrade to Windows 11 or enroll in ESU first, then clean. Windows 11 24H2 Home/Pro also reached end of updates on 2026-10-13; move to 25H2/26H2.

**How is this different from WinUtil / Win11Debloat?**
Those are tools; this is a workflow + safety ruleset for an AI assistant. It borrows their tiering and restrained lists, but enforces inventory-first, per-tier confirmation, reversibility, and measured verification.

## Safety design

- Dry-run / list-only by default; `clean.ps1`/`debloat.ps1` delete/uninstall nothing without `-Execute`, `startup.ps1` changes nothing without `-Disable`
- Tiered handling: 🟢 regenerable caches (temp files, Windows Update / Delivery Optimization caches, thumbnail/icon/font caches, DirectX and all three NVIDIA shader caches `DXCache`/`GLCache`/`NV_Cache`, AMD/Intel/Steam shader caches, crash dumps, etc.) / 🟡 per-item confirmation (browser/app caches, emptying the Recycle Bin, preinstalled-app uninstall, startup-item disable, hibernation file; large files >500MB are report-only, deletion is the user's call) / 📋 report-only (43 items in total: 17 developer-cache items plus 26 others including Windows.old, chat data, the page file, and Office/Adobe/Outlook/Apple backups/VM images — official/in-app cleanup; developer caches report usage plus the official command, e.g. `npm cache clean --force` / `pip cache purge`, and `clean.ps1` has no deletion path for them) / 🔴 never touch
- Read-only update & driver check: winget upgrade list (list-only, never installs; 60s timeout, `-SkipUpdateCheck` to skip), pending-reboot markers, and problem-device error codes are report-only; unknown is reported as unknown, never as "no updates / drivers fine"; drivers come from Windows Update / the vendor, not third-party driver tools
- Read-only storage-sense & power check: whether Storage Sense is on (registry read-only, including policy-disabled; if on, a reminder to review Downloads cleanup / Recycle Bin retention), the active power plan (`powercfg /getactivescheme` parsed as power saver / balanced / high performance / custom), and fast-startup state — report + settings guidance only, never auto-enabled/switched/toggled; unknown is reported as unknown, never as "off / balanced"
- Honest measurement: instantaneous metrics sampled repeatedly and reported as medians; boot time from multiple events with a noise threshold — no speedup claims from a single reading. Read-only bottleneck diagnostics (disk health / TRIM / free-space and committed-memory grading / top processes) report "unknown" when a query fails instead of guessing "healthy", and top processes are never force-killed
- Whitelist protects system core and normal software; user data is reported, never deleted on your behalf; a malformed whitelist entry aborts execute mode instead of being silently ignored
- Abnormal environment/registry locations (TEMP inside Documents, odd Steam path, etc.) require extra confirmation; categories behind a junction ancestor or on a network drive are skipped entirely; links are never followed
- Restore point attempted before cleanup; full logging; locked files skipped, never force-killed; per-category confirmation must be typed by a human — piped pre-answers are refused
- Privacy: no telemetry, no uploads (the only network use is scan invoking winget to list upgrades; `-SkipUpdateCheck` skips it); no hardware serials, running-process command lines, or file contents are collected, but full startup commands and paths containing your username do appear in output/logs/JSON — redact per [PRIVACY.md](PRIVACY.md) before sharing
- Startup items are disabled, not deleted (StartupApproved mark + backup JSON to restore; protected items refused); preinstalled-app uninstalls are per-item confirmed with a verified restore point, record the reinstall command, and affect the current user only (provisioned packages untouched); every step is reversible

## Engineering quality

- **Integration tests**: 29 scenarios, **563/563 assertions passing** on a synthetic directory tree (deletion happens only inside the sandbox; runs on Linux/pwsh — see [tests/README.md](tests/README.md), Chinese). Synthetic tests are not a real-machine guarantee; absolute numbers on real hardware still await on-device verification, and section 7 of the [user guide](docs/user-guide.en.md) ships a staged verification checklist
- **Dual-shell CI**: Windows PowerShell 5.1 and PowerShell 7 each run the same parse + read-only/preview smoke suite on real Windows (catching PS7-only syntax, encoding, and dual-shell runtime differences), plus the full integration suite on Ubuntu + pwsh. CI never performs real deletions/uninstalls/changes, and a self-check guard blocks real-execution switches from creeping in
- **Script performance** (synthetic tree, Linux pwsh, relative magnitudes only — not a "your PC gets faster" promise): `scan.ps1` per-category fixed cost ~350 → 12.6 ms per scan (~28×), `clean.ps1` junction-ancestor checks ~34× and file filtering ~1.5×, `startup.ps1` do-not-disable checks ~190 → 8 ms per 100 synthetic items; absolute Windows/NTFS/Defender numbers await on-device verification (see [CHANGELOG.md](CHANGELOG.md))
- **Full English set**: README, user guide, sample scan report, and all four `references/` docs have English versions (same structure, commands, and thresholds); [PRIVACY.md](PRIVACY.md) carries EN key points and the [threat model](docs/threat-model.md) an English summary. If they disagree, the Chinese version wins

## License

MIT
