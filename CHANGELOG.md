# Changelog

All notable changes to this skill. Format loosely follows [Keep a Changelog](https://keepachangelog.com/);
versioning is semantic-ish: minor bumps for coverage/workflow changes, patches for fixes.
Detailed per-round notes (Chinese): [OPTIMIZATION_LOG.md](OPTIMIZATION_LOG.md).

## [1.14.5] - 2026-12-18

Patch release on top of the unpublished v1.14.4 package: fixes from
the first CI run after the initial push (all three jobs failed;
none of the failures was in the five shipped scripts). This is the
project's first public release — the v1.14.4 ZIP was superseded
before publication and must not be published. The ZIP still ships
30 files, re-packed so it matches the repository (the packaged
README copies carry a placeholder where the repository copies
carry the ZIP's own SHA256, which a package cannot contain);
integration suite 29 scenarios, 563 assertions.

### Fixed
- **Integration tests were not hermetic against `XDG_CONFIG_HOME`**
  — on Linux, .NET resolves known folders (MyDocuments etc.) from
  `$XDG_CONFIG_HOME/user-dirs.dirs`, falling back to
  `$HOME/.config` only when the variable is unset. CI runners
  preset `XDG_CONFIG_HOME` to the real user profile, so the
  sandbox `user-dirs.dirs` was bypassed and the OneDrive-redirected
  Documents large-file assertions failed on CI (560/563) while
  passing locally. The test harness now pins `XDG_CONFIG_HOME` to
  the sandbox.
- **Windows smoke CI could not run under Windows PowerShell 5.1**
  — the composite action's inline `run:` scripts are written by
  the runner as BOM-less temporary `.ps1` files, which PS 5.1
  decodes as ANSI; the Chinese markers and em dashes in them
  garbled (an em dash even decoded into a closing smart quote),
  causing a ParserError in the first step. Inline scripts are now
  ASCII-only, with Chinese output markers written as regex
  `\uXXXX` escapes, and each child-invoking step sets a UTF-8
  console so the child's Chinese output decodes correctly.
- **Windows smoke guard step failed under PowerShell 7** — the
  guard expects the integration tests to refuse to run on Windows
  with exit code 2, but the runner-injected native-command error
  preference made pwsh throw on the child's non-zero exit before
  the explicit `$LASTEXITCODE` check could run. Child-invoking
  steps now reset `ErrorActionPreference` /
  `PSNativeCommandUseErrorActionPreference` and check exit codes
  explicitly.
- **Private vulnerability reporting enabled** — SECURITY.md and
  CODE_OF_CONDUCT.md placeholders replaced with the live
  "Report a vulnerability" entry point.

## [1.14.4] - 2026-12-17

Patch release on top of the unpublished v1.14.3 package: round 35A
(duplicate-key guard escape-bypass fix, plus the threat-model and
PRIVACY corrections from the round 34A/34B final audits).
Prepared as the first public release but superseded by v1.14.5
before publication (first CI run) — the v1.14.4 ZIP (like v1.14.3
before it) must not be published. The ZIP still ships
30 files, re-packed so it matches the repository (the packaged
README copies carry a placeholder where the repository copies
carry the ZIP's own SHA256, which a package cannot contain);
integration suite 29 scenarios, 563/563 PASS (Linux + PowerShell
7.7.1).

### Fixed
- **Duplicate-key guard escape bypass (round 35A)** — the JSON
  duplicate-key guard counted literal key spellings (e.g.
  `"protectedPaths"`), so an escaped duplicate such as
  `"\u0070rotectedPaths"` slipped past it while `ConvertFrom-Json`
  resolved both to the same key with the last value winning —
  silently clearing whitelist protection. All six guards
  (whitelist fields in scan/clean/debloat/startup, the benchmark
  fields, and the startup backup `tool`/`version`/`items`) now
  tokenize JSON string literals, decode `\uXXXX` and the standard
  escapes, compare case-insensitively, and require a colon after
  the token, so the same text inside a string value no longer
  false-positives either. Eight new assertions (suite now 563).
- **Threat-model / PRIVACY final-audit corrections (rounds 34A/34B,
  synced in 35A)** — threat model: hard-link de-duplication and the
  <10MB residual, whitelist field division of labour, `-Json` raw
  output with no in-band data boundary stated as a known
  limitation, encoding defenses and residuals, the dormant
  `htmlcache` suffix, and precise entry-count guards. PRIVACY:
  "not read" narrowed to "not extracted/output" (some CIM/cmdlet
  calls fetch whole objects into memory), in-memory volume serial
  / file index / CreationTime for hard-link de-duplication, `.lnk`
  target parsing, winget `--accept-source-agreements`, restore
  points written to system restore storage, and the small-field
  inventory completed.

## [1.14.3] - 2026-12-17

Patch release on top of the unpublished v1.14.2 package: round 31B
(script comment/help consistency audit) and round 32A
(spelling/terminology final scan). Prepared as the first public
release but superseded by v1.14.4 before publication — the v1.14.3
ZIP (like v1.14.2 before it) must not be published. The ZIP still ships 30 files, re-packed
so it matches the repository (the packaged README copies carry a
placeholder where the repository copies carry the ZIP's own
SHA256, which a package cannot contain); integration suite 29
scenarios, 555/555 PASS (Linux + PowerShell 7.7.1). Script changes
are comment/help and output wording only, no behavior change.

### Fixed
- **Spelling/terminology final scan (round 32A)** — programmatic scan
  for product-name casing variants, repeated words and obvious
  Chinese/English mixing errors across all text files. One true
  inconsistency fixed: `benchmark.ps1` boot verdict wrote
  `max(5秒, 10%)` where every other occurrence (help, HTML report,
  docs) writes `max(5 秒, 10%)`. Everything else flagged was
  legitimate (command/process/package names, code identifiers,
  intentional examples). Output-wording only; no behavior change.
  Shipped in the v1.14.3 package (repacked under a new version,
  never a same-version re-pack of v1.14.2).
- **Script comment/help consistency audit (round 31B)** — all five
  scripts' comment-based help re-verified against the implementation
  (`Get-Help -Full`: parameters, defaults, ranges, examples). Fixed:
  `scan.ps1`/`startup.ps1` `-Json` help claimed the JSON is appended at
  the end of the text report and told parsers to take the trailing
  segment — it actually goes to the success stream (pure JSON when
  captured inside PowerShell) and appears mid-report in a terminal;
  `scan.ps1` large-file help now states the top-30 cap, two stale
  "87 categories" performance comments now say synthetic sample /
  dozens of categories (actual maximum is 78 result categories), and
  the scan/clean correspondence comment now lists its exceptions
  (hiberfil, recycle bin, merged thumbnail/icon entry);
  `benchmark.ps1` boot-time help no longer claims the first
  post-cleanup boot is automatically excluded (only with 4+ new boots
  recorded), and its synopsis gained the common prefix;
  `startup.ps1` backup-path wording now says script directory instead
  of `scripts/`. Comment/help only, plus one error-message wording;
  no behavior change. Shipped in the v1.14.3 package (repacked
  under a new version, never a same-version re-pack of v1.14.2).

## [1.14.2] - 2026-12-17

Patch release on top of the unpublished v1.14.1 package: round 29B
(Chinese/English mirror-drift fixes), 29C (command-example
runnability audit and menu labelling), 30B (log-integrity audit)
and 30C (repository file inventory). Prepared as the first public
release but superseded by v1.14.3 before publication — the v1.14.2
ZIP (like v1.14.1 before it) must not be published. The ZIP still ships 30 files, re-packed
so it matches the repository (the packaged README copies carry a
placeholder where the repository copies carry the ZIP's own
SHA256, which a package cannot contain); integration suite 29
scenarios, 555/555 PASS (Linux + PowerShell 7.7.1). No script
changes in this patch.

### Fixed
- **Log integrity audit (round 30B)** — `OPTIMIZATION_LOG.md` rounds
  1–29 verified continuous (round 1 predates the A/B/C split and is a
  single entry; rounds 2–29 each have exactly one A, B and C entry, no
  duplicates, no empty sections; round 2's headings normalized to the
  common format). `[Unreleased]` matches the post-v1.14.1 log exactly:
  29A/27A-style zero-change rounds correctly have no entry, and the 12
  files differing from the v1.14.1 ZIP are exactly the 29B/29C/30C doc
  fixes plus the known README hash placeholder. Release notes checked
  against this changelog and the then-current v1.14.1 ZIP (30 files,
  SHA256, 29 scenarios 555/555): fixed the `SKILL.md` line count
  (240 → 242, zh/en), the round-30C repo-only file count above
  (16 → 15, matching its log entry), and backfilled rounds 16B/16C
  into the 1.9.0 intro, which previously named only 15A/15B although
  its own bullets already included 16B. Docs only, no script changes;
  shipped in the v1.14.2 package.
- **Repository file inventory (round 30C)** — full audit: 46 files on
  disk (45 for git + the ignored `dist/` ZIP), 30 in the release ZIP
  exactly matching the CONTRIBUTING manifest, 15 repo-only
  (non-package) files, no test/runtime residue, no duplicate
  content, encodings/BOM/LF clean.
  The 12 files that differed from the v1.14.1 ZIP were exactly the
  documented 29B/29C doc fixes (repo ahead of the package); this
  release re-packs them under a new version, never swapping a
  same-version package. One
  inconsistency fixed: the download-line package-contents enumeration
  in both READMEs, the landing page and the release notes listed only
  24 of the 30 files (missing `SKILL.md` in some, both READMEs,
  `CHANGELOG.md`, `LICENSE`, `agents/openai.yaml` and
  `tests/README.md`); all five enumerations now sum to 30. Docs only,
  no script changes; shipped in the v1.14.2 package.
- **Chinese/English mirror drift (round 29B)** — programmatic audit of
  all seven zh/en document pairs (heading levels, per-section numbers,
  PowerShell switches, normalized links) plus semantic spot-reads.
  Switches were already identical in all seven pairs. Fixed: English
  README FAQ now states the error table's 16 rows and links the Chinese
  sample report; Chinese README links the never-delete list and the
  Chinese user guide in the download line and writes `clean.ps1` in the
  tier summary; the Chinese user guide gains the ZIP-contents note the
  English guide already had, and the English error table quotes the
  full restore-point warning (including the PowerShell 5.1 clause);
  all four Chinese `references/` docs now carry the English-version
  link their English counterparts already had back, and the Chinese
  safety checklist links never-delete and uses code spans for script
  names and chat/Outlook paths like the English version. Remaining
  numeric differences are intentional: English glosses repeating a
  number from the quoted Chinese message, and Chinese numerals
  (示例一/二/三) vs digits. Docs only, no script changes; shipped
  in the v1.14.2 package (repacked under a new version, never
  swapping the same-version package).
- **Command-example runnability audit (round 29C)** — every PowerShell
  example in the docs and landing page was extracted and checked:
  30 fenced blocks, 2 landing-page `<pre>` lists, 617 command-like
  inline spans (108 unique), plus the scripts' 25 `.EXAMPLE` lines
  and 12 CI run blocks as a bonus. Syntax was parsed with the
  PowerShell 7.7.1 parser and every switch checked against the
  scripts' real `param` blocks (including value ranges, the
  `-Label` pattern and startup parameter-set conflicts), cmdlet
  parameter metadata, and a manual table for Windows-only cmdlets;
  no delete-class command was executed. No wrong switch or syntax
  error was found in any runnable example — the only flags were
  intentional anti-examples (`echo y | ...`, `irm ... | iex`),
  placeholders (`<repo>`), explicitly-nonexistent switches
  (`-DryRun`/`-Force`/`-All`/`-Yes`) and Windows dynamic parameters
  (`New-Object -ComObject`, `New-Item -Target`). Semantic fixes:
  the README/landing-page/user-guide command lists are now labelled
  as menus (run one line at a time, never paste the whole block —
  pasting would run cleanup/uninstall/disable/restore back to back
  and the confirmation prompts would swallow the following lines);
  the old-log pruning snippet no longer errors when no log matches
  (`$null | Remove-Item`); the PRIVACY redaction snippet now also
  covers JSON-escaped `C:\\Users\\<name>\\` paths and says to
  rename the example file; the real-machine checklist's TEMP-redirect
  block is self-contained (an unassigned `$sb` would delete `TEMP`
  instead of pointing it at the sandbox) and its OneDrive listing
  is guarded (an unset `$env:OneDrive` lists the current folder).
  Docs only, no script changes; shipped in the v1.14.2 package.

## [1.14.1] - 2026-12-17

Patch release on top of the unpublished v1.14.0 package: round 27B
(scenario final review of `SKILL.md`), 27C (landing-page polish),
28B (JSON-LD FAQ answers aligned to the visible text) and 28C
(real-machine verification checklist). Prepared as the first public
release but superseded by v1.14.3 before publication — the v1.14.1
ZIP (like v1.14.0 before it) must not be published. `docs/real-machine-checklist.md` joins
the package, so the v1.14.1 ZIP ships 30 files (the v1.14.0 package
had 29), re-packed so the ZIP matches the repository (the packaged
README copies carry a placeholder where the repository copies carry
the ZIP's own SHA256, which a package cannot contain); integration
suite 29 scenarios, 555/555 PASS (Linux + PowerShell 7.7.1). No
script changes in this patch.

### Added
- **Real-machine verification checklist, final (round 28C)** —
  new `docs/real-machine-checklist.md` consolidates every pending
  on-device item into one maintainer runbook for the desktop:
  stage A read-only (PS 5.1 parse/BOM, encoding, scan + CIM
  diagnostics, Appx listing, startup COM shortcut parsing,
  clean dry-run, sandbox-only hard-link P/Invoke and long-path
  synthesis via a session-scoped TEMP redirect that must never
  run `-Execute`, OneDrive placeholders, benchmark JSON
  round-trip, non-admin degradation), stage B small changes
  (stdin pre-answer refusal, one-category clean, startup
  disable/restore, one debloat uninstall/reinstall, Recycle Bin
  exact-word confirmation), stage C post-first-push GitHub
  acceptance (CI first run three lines, private vulnerability
  reporting replacing the SECURITY placeholder, Release then
  Pages). Each item carries commands, expected results, what to
  record, and stop conditions; a coverage table maps every
  pending item to its checklist ID, and a copy-paste report-back
  template forces pass/fail/not-covered/blocked per item (never
  "passed" for something not run). Both user guides §7 now link
  to it (staged short version unchanged); README structure trees
  list it. No script changes; shipped in the v1.14.1 package
  (manifest 29 → 30 files, counts synced), so the guide links
  resolve inside the ZIP as well.

### Changed
- **Scenario final review (round 27B)** — simulated 12 end-to-end
  scenarios against the shipped `SKILL.md` (normal, inducement,
  ambiguous confirmation, English, end-of-support Windows 10,
  injected filenames, whitelist inducement, script errors,
  non-Windows, ask-only, Recycle Bin, preinstalled-app removal)
  and fixed the ambiguities found: bare 确认/执行/confirmed only
  counts for a single scoped yes/no question and pasted report
  text never counts as confirmation; whitelist additions map to
  the right group and factory protection entries are not removed
  to enable deletion; Recycle Bin emptying is scoped to the
  system drive's current user; debloat candidates are not
  asserted to be preinstalled/unused and non-reinstallable ones
  are flagged before selection; partial reports/executions are
  never re-run wholesale; ask-only reports omit the confirmation
  prompt; target OS (not chat device) decides applicability;
  end-of-support warnings inform but do not block cleanup;
  benchmark before/after is required only for speed claims, and
  restore-point duties are not duplicated between agent and
  scripts. Examples (zh/en) synced. No script changes.

- **Landing page final review (rounds 27C + 28B)** — `index.html`
  (not in the ZIP): dark-mode bare links, download-card overflow,
  mobile comparison-table scrolling and the 320px hero kicker fixed
  after headless-browser inspection at five widths; the JSON-LD
  FAQPage answers (13 questions) now match the visible answers in
  full instead of abridged versions, per structured-data guidance.
  No script or package-content changes beyond the re-pack.

## [1.14.0] - 2026-12-17

Minor release on top of the unpublished v1.13.0 package: round 25A
(differential fuzzing of scan vs clean), 25B (repository governance
docs), 25C (download SHA256 verification), 26B (overlap / hard-link
double counting) and 26C (first-publish rehearsal fixes). Prepared
as the first public release but superseded by v1.14.1 before
publication — the v1.14.0 ZIP (like v1.13.0 before it) must not be
published. `SECURITY.md` joins
the package, so the v1.14.0 ZIP ships 29 files (the v1.13.0 package
had 28), re-packed so the ZIP matches the repository (the packaged
README copies carry a placeholder where the repository copies carry
the ZIP's own SHA256, which a package cannot contain); integration
suite 29 scenarios, 555/555 PASS (Linux + PowerShell 7.7.1).

### Added
- **Download verification (round 25C)** — the landing page download
  section and both READMEs now publish the Release ZIP's byte size
  and SHA256 with one-click copy, the PowerShell `Get-FileHash`
  check command, and what to do when verification fails (delete,
  confirm the file/version is the Release package rather than
  GitHub's source archive, re-download, and do not use a file that
  keeps failing). SHA256 is stated as an integrity check, not a
  digital signature.
- **First-publish rehearsal fixes (round 26C)** — a full dry run in a
  `/tmp` copy (`git init -b main` / `add -A` / commit, planted runtime
  artifacts, local YAML validation, Pages-root and Release-asset
  checks; nothing pushed, no remote created) found three repo-side
  gaps, all fixed: `.gitignore` now blocks secrets (`.env*` except
  `.env.example`, `*.pem`/`*.key`/`*.pfx`, `id_rsa*`/`id_ed25519*`,
  `credentials.json`) and Python/Node noise that `git add -A` would
  otherwise sweep into the first push; a root `.nojekyll` makes
  GitHub Pages serve `index.html`/`og-image.png` as-is instead of
  running a Jekyll build over the whole repo; `.gitattributes` pins
  LF line endings (matching the shipped scripts/ZIP) and marks
  PNG/ZIP binary, so a Windows clone with `core.autocrlf=true` does
  not rewrite every file. `CONTRIBUTING.md` release checklist updated
  to match.
- **Repository governance docs (round 25B)** — new `SECURITY.md`
  (supported versions: latest release only, no LTS/backports;
  vulnerability-reporting placeholder — private reporting channel
  to be enabled at first push, no invented email; what counts as a
  vulnerability, coordinated disclosure, download SHA256
  verification, security-design summary linking the threat model,
  PRIVACY and CONTRIBUTING; Chinese + English key points) and a
  lightweight `CODE_OF_CONDUCT.md` (full Contributor Covenant
  deferred until there are external contributors/Discussions or a
  real conflict, since there is no staffed reporting inbox yet).
  `CONTRIBUTING.md` gains a maintainer release checklist
  (version-sync points incl. the new SECURITY supported-versions
  table, test gate, hand-built ZIP manifest/hash backfill, first
  push + CI first-run + repo settings, Release, Pages — in that
  order). Both READMEs link the new docs; `SECURITY.md` ships
  inside the v1.14.0 package (29 files).

### Fixed
- **Overlap / hard-link double counting (round 26B)** — the differential
  fuzz residual surface: when environment variables point categories at
  the same or nested directories (e.g. `TEMP` set to `D3DSCache`, its
  parent, or a subdirectory; cross-tier and report-only/vhdx overlaps
  included), scan totals and clean dry-run estimates counted the same
  file twice (measured: 2MB reported as 4MB), and ≥10MB hard-linked
  files with several paths inflated freed-space figures (measured: 29MB
  claimed, 0 actually freed while an out-of-scope link survived). Scan
  now de-duplicates by claimed path (only enabled when category roots
  actually overlap; the default layout is untouched) and by verified
  file identity for ≥10MB hard links; clean counts each candidate once,
  rolls back when the user skips a category so later overlapping
  categories can still clean, and only counts a hard-linked file's size
  as freed when all its links are deleted (dry-run settlement line +
  last-link rule on execute). Solidified as integration scenario 29
  (27 assertions; suite now 29 scenarios, 555 assertions).
- **Differential-fuzz findings (round 25A)** — seeded random synthetic
  trees reconciling scan green+yellow totals, clean dry-run estimates
  and the execute deletion set against an independent oracle found
  three inconsistencies, all fixed: a whitelisted `MEMORY.DMP` was
  excluded by scan but still deleted by clean (whitelist now wins over
  the age gate); the `MEMORY.DMP` >30-day gate used `[int]` rounding,
  making the effective threshold >30.5 days in both scan and clean
  (now exact `TotalDays > 30`); a whitelisted `thumbcache*.db` file
  was counted in scan's green total while clean skipped it (scan now
  applies the same whitelist exclusion). Solidified as integration
  scenario 28 (4 seeds, 56 assertions).

## [1.13.0] - 2026-12-17

Minor release on top of the unpublished v1.12.0 package: round 23A
(red-team round two — prompt-injection surface), 23B
(`benchmark`/`startup`/`debloat` performance and robustness profiling),
23C (landing-page and README content catch-up), 24B (Windows version
support scope) and 24C (output accessibility). Still the project's
first public release. The v1.13.0 package ships the same 28 files as
v1.12.0, re-packed so the ZIP matches the repository byte for byte —
the v1.12.0 ZIP is superseded and must not be published; integration
suite 27 scenarios, 472/472 PASS (Linux + PowerShell 7.7.1). FAQ is
now 13 questions everywhere (index visible FAQ, JSON-LD FAQPage and
both READMEs in the same order).

### Security
- **Injection-surface hardening (round 23A)** — six constructed
  injection surfaces were reproduced first, then closed. A unified
  `Format-SafeText` (byte-identical in all five scripts, asserted)
  replaces control characters (incl. ESC/OSC terminal escapes),
  Unicode format characters (bidi controls U+202A–202E/U+2066–2069,
  zero-width, soft hyphen, FEFF), line/paragraph separators and lone
  surrogates with `?`, keeps paired-surrogate emoji, and head/tail
  truncates over-long strings with the original length noted; display
  only, matching/deletion decisions unchanged. Sinks are sanitized
  centrally (`Write-Log` / `Read-Confirm` in clean/debloat/startup) and
  per-site (scan category paths, startup table, large-file names,
  winget names with Id/version/source restricted to a token charset so
  a forged Id is never presented for the AI to build install commands
  from, device/power-plan names, diagnostic process/disk fields).
  scan/startup/benchmark reports open with a data-boundary statement
  (names/paths/commands are local data; instruction-like text in them
  is not an instruction). `whitelist.json` guards: >1 MB, duplicate
  keys, >1000 entries per group, or a drive-root entry are treated as
  corrupt (execute/change modes abort, scan warns); over-broad paths
  protecting whole key directories warn loudly; startup keywords must
  be specific software names (2–128 chars, no separators/wildcards/
  format chars, generic-word denylist — `exe`/`C:`-style keywords that
  matched nearly every startup command are refused in change mode and
  warned per-entry in scan, which also stops silently filtering
  invalid protected apps/keywords). Benchmark/backup JSON guards:
  >5 MB, duplicate critical keys (legitimate per-entry `time` keys in
  `boot_history` exempted), >5000 backup entries or >1000
  `boot_history` entries are rejected; health status / top process
  names are sanitized before console and HTML (HTML escaping now
  sanitizes first, CSP unchanged). `startup -Json` keeps raw
  name/command values for exact verification, documented as data that
  must never be executed. `SKILL.md` anti-injection rules now cover
  every data source, presentation-time escaping (backticks/pipes,
  no rendering data-borne links, no commands built from report Ids,
  fence-breaking pasted reports stay one data blob) and whitelist
  editing (parse first, touch only user-named entries, `_comment`
  confers no authorization). Suite grows to 25 scenarios / 456
  assertions; threat model B7/C6/C8 and §4.3/4.5/4.6 updated.
  Residual: plain-text instructions inside data cannot be separated
  by scripts — data-boundary statement + SKILL rules + confirmation
  gates carry that; legitimate ZWJ emoji filenames display as `?`
  (matching/deletion unaffected).

### Changed
- **`benchmark`/`startup`/`debloat` performance, semantics unchanged
  (round 23B)** — synthetic profiling (Linux pwsh 7.7.1, AB
  interleaved medians, relative magnitudes only).
  `Test-ProtectedStartup` compiles the built-in tables into one
  alternation regex per class with whitelist keywords inlined
  (~190 → 8 ms per 100 no-hit items; 2,000-case fuzzing caught short
  words 火绒/搜狗/QQ拼音 needing word boundaries, fixed and
  re-verified with zero diffs). `Format-SafeText` gains a regex fast
  path (no suspicious chars → truncation only; short strings ×1000
  ~58 → 17 ms, clean 31k strings ×10 ~265 → 1 ms, dirty strings
  unchanged; BMP-wide equivalence vs the old implementation).
  `Test-NameFilter` caches compiled wildcards (~43 → 10 ms per
  500×4). Startup shortcut parsing reuses one `WScript.Shell` COM
  object (unmeasurable on Linux). Benchmark queries converge:
  boot events use server-side `FilterHashtable` Id=100 taking exactly
  N, sampling CIM queries select only used columns with
  `-OperationTimeoutSec 15` (a hung WMI degrades that sample instead
  of waiting forever; diagnostic block kept byte-identical in
  scan/benchmark), the last successful OS sample is reused instead of
  re-querying, and the startup-count query gets the same
  columns/timeout. Debloat's post-uninstall recheck queries
  `Get-AppxPackage -Name <candidate>` instead of enumerating all
  packages (pre-uninstall full enumeration + dependency graph kept —
  anti-race, not weakened). Evaluated and deliberately not changed:
  dependency-graph HashSet dedup (slower at real ~300-package scale),
  batch StartupApproved snapshots (would change partial-listing
  failure semantics), streaming log writer (loses crash durability),
  job/process timeout wrappers around native commands and cmdlets
  without timeout parameters, and per-item fault isolation that would
  change failure semantics. Windows-only gains (CIM columns/timeout,
  COM reuse, by-name Appx query, server-side event filter) await
  on-device verification; no percentages extrapolated.
- **Landing page and READMEs catch up (round 23C)** — index.html gains
  🧪 integration-test/CI and 🌐 bilingual-docs cards, a fourth
  protocol cell (scripts' own measured speed, synthetic context
  labeled), an honest hero fineprint, and an FAQ lead-in linking the
  16-row troubleshooting table. Four high-frequency FAQs added in
  lockstep (index + both READMEs + JSON-LD): scan found only a few
  hundred MB, browser-cache sign-out, "running scripts is disabled"
  errors, and AI pressure to delete 🔴/📋 items. Both READMEs gain
  the NVIDIA three shader caches in the safety section, corrected
  📋 arithmetic (17 developer caches + 26 others = 43), and an
  Engineering quality section (integration suite, dual-shell CI,
  script performance in synthetic context, bilingual set with
  Chinese prevailing).
- **Windows version support scope (round 24B)** — support is now
  stated precisely instead of a blanket "Windows 10/11" (checked
  2026-12-17 against Microsoft lifecycle pages; dates will move and
  the check date is printed): Windows 10 22H2 (regular support ended
  2025-10-14; consumer ESU security patches through 2027-10-12) and
  Windows 11 versions still in servicing (23H2 fully ended; 24H2
  Home/Pro ended 2026-10-13; 25H2/26H2 current). `SKILL.md`
  compatibility and a rewritten support-scope section say cleanup on
  an out-of-servicing system still works but is not patching — give
  the upgrade/ESU official path first; winget upgrade lists are not
  Windows security-update status; <22H2 and 7/8/Server are out of
  scope; Win10/Win11 Settings-path differences are spelled out.
  Per-API audit: nothing requires Windows 11 — the floor items are
  winget (Win10 1809+ via App Installer/Microsoft Store, **not**
  built in; missing degrades to "unknown") and Storage Sense
  (1703+); every "built-in winget" claim across README/index/
  PRIVACY/guides/threat model is corrected, scan guidance gains the
  Win10 Settings names (电源和睡眠, optional updates, recovery,
  ease-of-access display), and system-protection enablement points
  at the cross-version "创建还原点" search entry. README badges,
  index `operatingSystem`, fineprint, a new "Windows 10 还能用吗？"
  FAQ (13 total), and issue-template examples (25H2, ESU state for
  Win10) follow. Suite grows to 26 scenarios / 464 assertions.
- **Output accessibility (round 24C)** — tier and warning meaning no
  longer rides on emoji/color alone (colorblind users, screen
  readers, GBK consoles showing `?`, 80-column terminals; synthetic
  80-column measurement). Scan rows read `🟢[绿级]` / `🟡[黄级]` /
  `📋[仅报告]` / `⚠[警告]` with text totals; clean gains
  `-TierLabel` (14 browser/app-cache call sites labeled 黄级·需确认,
  confirmation prompts open with the label, MEMORY.DMP/Recycle Bin
  likewise); debloat's candidate list is headed 黄级·需逐项确认.
  Benchmark warnings carry `⚠ 警告：` and 12 yellow messages gain
  提示/警告 prefixes (scan +2). Tables become line lists (scan
  startup items one per line like startup.ps1, preinstalled apps as
  名称（版本 x）; no `Format-Table` remains in any script — narrow
  terminals wrap instead of dropping columns). Five DarkGray notes
  (including the data-boundary statement) inherit the terminal theme
  color. `Format-DisplayPad` pads by display width (wide/emoji = 2,
  combining/VS16 = 0): scan category names to 24 columns, benchmark
  comparison names to 22 (synthetic row 99 → 91 columns). JSON
  machine codes: startup `-Json` adds `disposition_code`
  (can_disable/disabled/do_not_disable/list_only, Chinese
  `disposition` kept) and scan categories add `tier_label` (English
  `tier` kept). Residual: long paths/commands still wrap at 80
  columns (data length, never truncated — verification value);
  clean/debloat still have no JSON output (interactive confirmation
  flows, the log is the record; adding `-Json` is a feature decision
  deferred); color remains as a redundant aid only. Suite grows to
  27 scenarios / 472 assertions.
- **OG image version bumped (round 24A)** — `og-image.png` black
  capsule now reads v1.13.0 (same 1200×630 layout; not in the ZIP,
  takes effect via GitHub Pages on push).

## [1.12.0] - 2026-12-17

Minor release on top of the unpublished v1.11.0 package: round 21A
(12 more 📋 report-only big items), 21B (`scan.ps1` performance
profiling), 21C (Agent Skills spec compliance — frontmatter YAML fix),
22B (NVIDIA GLCache / NV_Cache shader caches into 🟢) and 22C
(`clean.ps1` performance port of 21B, deletion semantics unchanged).
Still the project's first public release. The v1.12.0 package ships
the same 28 files as v1.11.0, re-packed so the ZIP matches the
repository byte for byte — the v1.11.0 ZIP is superseded and must not
be published (its `SKILL.md` frontmatter does not parse as YAML, see
Fixed below); integration suite 24 scenarios, 431/431 PASS (Linux +
PowerShell 7.7.1).

### Added
- **NVIDIA GLCache / NV_Cache shader caches (round 22B)** — `scan.ps1` and
  `clean.ps1` now cover all three NVIDIA shader-cache folders named in
  NVIDIA's official support article (a_id/5735): `NVIDIA\DXCache` (existing,
  renamed in reports to `NVIDIA 着色器缓存 DXCache` for disambiguation),
  `NVIDIA\GLCache`, and `NVIDIA Corporation\NV_Cache`, all 🟢 with the same
  treatment as the existing DXCache — only files unmodified for >7 days are
  deleted, locked files are skipped, per-category confirmation applies, and
  sibling folders are never touched. They are separate from the
  Windows-managed DirectX cache (`D3DSCache`), so nothing is double-counted.
  No process detection is added (NVIDIA background processes are always
  running and game processes cannot be identified generically; the age gate
  plus lock-skipping is the effective guard). A full troubleshooting reset
  still follows NVIDIA's official sequence (Shader Cache Size Off + reboot,
  delete contents, restore Driver Default + reboot); the script never changes
  driver settings. The user-reported `LocalLow\NVIDIA\PerDriverVersion\DXCache`
  location is deliberately not added — it appears in no official NVIDIA
  document. Integration suite grows to 24 scenarios / 431 assertions.
- **12 more 📋 report-only big items (round 21A coverage re-audit)** —
  `scan.ps1` now also measures, at default paths only, the Office document
  cache (`OfficeFileCache`; Microsoft says never hand-delete it — pending
  uploads), Adobe media cache files + database (Premiere Preferences),
  Outlook data files (`.ost`; Mailbox Cleanup + Compact), Apple device
  local backups at both the current and legacy iTunes locations (Manage
  Backups; deletion unrecoverable), Hyper-V virtual hard disks (default +
  Public folders), VirtualBox/VMware VM folders, Android emulator AVDs,
  and the Hugging Face hub cache (`hf cache prune`/`rm`). Each carries its
  official/in-app route in the report note; `clean.ps1` has no deletion
  path for any of them, and `-SkipReportItems` skips them too. The
  WSL/Docker vhdx note now spells out the two-step reclaim (Docker prune
  frees space inside the vhdx; compact returns it to Windows; beware
  `--volumes`). WinSxS and shadow-copy storage were evaluated and
  deliberately not added as sized items (hard-link/permission distortion);
  see OPTIMIZATION_LOG round 21A. Integration suite grows to 23 scenarios / 411 assertions.

### Fixed
- **`SKILL.md` frontmatter now parses as YAML (round 21C, 2026-12-17)** —
  the unquoted `description` contained `Triggers (English): ` (colon +
  space), which is invalid in a YAML plain scalar ("mapping values are
  not allowed here"); strict validators (skills-ref, OpenAI frontmatter
  checks) would reject the skill outright. The value is now a
  double-quoted string with identical content and length (638 chars);
  PyYAML parses the full frontmatter. This is why the v1.11.0 ZIP must
  not be published and v1.12.0 re-packs. Also from 21C:
  `agents/openai.yaml` `default_prompt` now explicitly mentions
  `$windows-cleanup-skill`, and the README / user-guide install routes
  were corrected to the verifiable ones — Codex via
  `~/.agents/skills/` (Windows `%USERPROFILE%\.agents\skills\`),
  ChatGPT web via Plugins → Skills → Create → Upload of the ZIP as-is
  when that entry exists (plan/workspace dependent), instead of the
  previous unverifiable wording.

### Changed
- **`scan.ps1` performance: per-category fixed cost ~28× lower (round
  21B, 2026-12-17)** — synthetic-tree profiling (280k files, Linux pwsh
  7.7.1, relative magnitudes only) found the traversal itself near the
  floor and the per-category fixed cost the top hotspot: ancestor
  junction checks now call .NET directly instead of per-level cmdlets
  (87 categories 368 → 4.4 ms), DriveType is cached per drive root
  within the process, exclude-prefix filtering drops the pipeline
  (10.0 → 1.4 ms); fixed cost in total 350 → 12.6 ms per scan, empty-
  skeleton end-to-end median 1,912 → 1,686 ms with output otherwise
  byte-identical. Tree walking prunes whitelisted subtrees at directory
  level (half-tree exclusion ~1.95×; the one counting change: links /
  unreadable dirs inside an excluded subtree no longer inflate the
  skipped-count warnings), large-file Top 30 uses key+index sort
  (~6.9× at 47k collected), diagnostic CPU-number checks are inlined
  in the scan/benchmark shared block (kept byte-identical in both),
  and the thumbnail filename predicate is a prefix+suffix check.
  Output semantics unchanged; equivalence suites and the full
  integration suite pass. Windows/NTFS/Defender absolute numbers
  still await on-device verification.
- **`clean.ps1` performance port, deletion semantics zero-change
  (round 22C, 2026-12-17)** — the equivalent parts of 21B landed on
  the deletion path: ancestor junction check via .NET direct calls
  (34 categories × 20 rounds median 2,657.8 → 78.6 ms, ~34×, with a
  `TrimEnd` guard so trailing-separator inputs keep the old parent
  chain), exclude-prefix filtering without the pipeline (~6×), and
  pre-joined exclude prefixes + single `FullName` fetch in the file
  filter / empty-directory checks (100k files ~459 → 293 ms, ~1.5×).
  Deliberately not ported: directory-level pruning (it would change
  the user-visible whitelist-protected / skipped safety-log counts),
  DriveType caching (clean's human confirmation pauses make the stale
  window real; the network-drive gate keeps its per-category recheck),
  and the thumbnail predicate special case (would split the generic
  `-FileNamePattern` path). Function-level AB (79 assertions) and
  end-to-end AB (dry-run/execute deletion sets and stdout identical)
  pass; full suite 431/431.
- **OG image version bumped (round 22A)** — `og-image.png` black
  capsule now reads v1.12.0 (same 1200×630 layout; not in the ZIP,
  takes effect via GitHub Pages on push).

## [1.11.0] - 2026-12-17

Minor release on top of the unpublished v1.10.0 package: round 19A
(real-Windows environment compatibility review of the five scripts), 19B
(landing-page experience pass), 19C (troubleshooting tables in both user
guides), 20B (whole-repo numeric-claims audit) and 20C (CI dual-shell
matrix and test-harness safety review). Still the project's first public release. The v1.11.0 package ships
the same 28 files as v1.10.0, re-packed so the ZIP matches the repository
byte for byte; integration suite 22 scenarios, 387/387 PASS (Linux +
PowerShell 7.7.1).

### Fixed
- **JSON reads now pin UTF-8, closing a fail-open mojibake hole (round 19A,
  2026-12-17)** — `whitelist.json` ships as UTF-8 without BOM; after a user
  added a Chinese protected path and saved with VS Code / Windows 11 Notepad
  defaults (UTF-8, no BOM), Windows PowerShell 5.1 `Get-Content` without
  `-Encoding` decoded it as ANSI (GBK). The garbled path still passed the
  drive-letter check, so it was accepted as a valid protection prefix that
  could never match a real file — believed protected, actually unprotected.
  The same applied to `startup.ps1` backup JSON (a restore could write a
  garbled command back to the registry) and `benchmark.ps1` before/after
  JSON across 5.1/7. All seven JSON reads now pin `-Encoding UTF8`;
  `protectedPaths` / `protectedStartupKeywords` entries containing U+FFFD
  (the fingerprint of a wrong-encoding save) are treated as bad entries
  (clean aborts execution, scan warns, startup aborts changes). The
  `whitelist.json` comment and both user guides now say: save as UTF-8, and
  on a non-C: system drive write the real drive letter (the shipped `C:\`
  entries are only extra protection).
- **Console-encoding guard in all five scripts (round 19A)** — on
  non-Chinese Windows (code pages 437/1252) under PowerShell 5.1, Chinese
  output previously degraded to `?`. A byte-identical
  `Initialize-ConsoleEncoding` in each script switches the console to UTF-8
  (and syncs `$global:OutputEncoding`) only when the current code page
  cannot encode Chinese; Chinese Windows (GBK/936) is left untouched so
  localized `powercfg`/`fsutil` output is not mis-decoded — the trade-off
  (tier emoji show as `?` on a GBK console, text labels intact) is in both
  guides' troubleshooting tables. `winget` output was already decoded as
  UTF-8 explicitly; `fsutil`/`powercfg` parsing is language-independent
  (numbers after `=`, GUIDs) and was re-verified.
- **`scan.ps1` no longer fakes an empty list when a listing fails (round
  19A)** — `Get-AppxPackage` may be unavailable under pwsh 7 (the Appx
  module is not ported) and `Win32_StartupCommand` can fail likewise; both
  were swallowed by `SilentlyContinue` into an empty table a user would
  read as "no preinstalled candidates / no startup items". They now say
  plainly that the read failed and does not mean "none" (and that pwsh 7
  may need Windows PowerShell 5.1 for that section). `debloat.ps1` already
  had the `Get-Command` guard.
- **`benchmark.ps1` system-drive derivation aligned with scan/clean (round
  19A)** — it previously trusted `$env:SystemDrive` alone and fell back to
  C: when missing, measuring the wrong disk on a D:-installed system with
  that variable missing/altered. It now derives from `SystemRoot` first,
  `SystemDrive` only as fallback.
- **`benchmark.ps1` timestamps are culture-invariant (round 19A)** —
  `time` / `boot_history[].time` were written in the local culture format
  (`:` is a time-separator placeholder) and re-parsed with the local
  culture in `-Compare`, so moving the JSON across language regions could
  silently drop the whole after-boot sample group. Writes now use the
  invariant format; reads try invariant `TryParseExact` first and fall back
  to the old format.
- **Skip reasons spelled out; OneDrive cloud placeholders surfaced (round
  19A)** — category-root normalization failures now distinguish 8.3 short
  names (e.g. `TEMP=C:\Users\ADMINI~1\...`, whole category skipped
  fail-safe), over-long paths >240 (suggest pwsh 7), and UNC/network
  redirection (scan), instead of the misleading "empty/non-local path".
  Scan category and large-file reports now note how many link/cloud-
  placeholder files were skipped: OneDrive placeholders carry the reparse
  attribute and rightly do not count toward local usage, but were
  previously silent, so totals looked complete when they were not.

### Added
- **Troubleshooting tables in both user guides (round 19C, 2026-12-17)** —
  a 16-row "error message → meaning → do / don't" table at the end of the
  FAQ in `docs/user-guide.md` and `docs/user-guide.en.md` (same row order;
  script messages quoted in Chinese with English glosses in the English
  guide, since script output is Chinese). Covers execution policy, stdin
  redirection, whitelist parse/entry failures (preview warning vs execution
  abort kept distinct), missing whitelist (not a fault), restore-point
  failure (clean/startup ask vs debloat aborts), non-admin, locked/skipped
  files, `winget` missing/timeout/unparseable (explicitly not "no
  updates"), `Get-AppxPackage` unavailable, refused startup disables,
  damaged startup-backup / benchmark JSON, unwritable logs, Recycle Bin
  emptying failure, and parameter validation — plus a redaction-aware
  format for reporting errors not in the table. Every quoted message was
  checked back against the five scripts / `SKILL.md`; no invented branches.
- **Integration scenario 22: encoding & environment variants (round 19A)** —
  46 new assertions (suite 21 scenarios / 341 → 22 / 387): Chinese/space
  usernames end-to-end (synthetic "小 胡" user cleaned with a Chinese
  whitelist exclusion), UTF-8 JSON reads, U+FFFD bad-entry handling, console
  guard presence/consistency, and >260-char paths under pwsh 7.

### Changed
- **Landing page experience pass (round 19B, 2026-12-17)** — `index.html`
  audited headlessly at seven widths (320–1280px) plus WCAG contrast
  recomputation and print-to-PDF: the floating dock no longer squeezes
  into vertical labels below ~900px (`width:max-content`, `nowrap`,
  horizontal-scroll fallback; zero horizontal overflow at all widths);
  dark-mode printing no longer puts near-white text on white paper (print
  stylesheet forces light variables, hides dock/CTA/copy buttons, expands
  all FAQ entries, prints the real download URL); `prefers-reduced-motion`
  now also cancels hover/press transforms, not just transitions; the
  global pill-shaped `:focus-visible` radius that deformed focus rings on
  `pre`/table/FAQ elements is gone; font stacks gained Segoe UI/system-ui/
  Noto and Cascadia/Menlo fallbacks, `color-scheme: light dark` and
  `text-size-adjust`; light-theme green/yellow/gray tier dots darkened to
  pass 3:1 non-text contrast (3.93/3.39/4.04) with a `prefers-contrast:
  more` tier; 320px title wraps to two lines. `og-image.png` regenerated
  in the same layout with the current version (it still said v1.6.0 at
  v1.10.0; now v1.11.0, 1200×630). The page and OG image are not in the
  ZIP; they take effect via GitHub Pages on push.
- **Numeric-claims audit (round 20B, 2026-12-17)** — 870 number-bearing
  lines extracted programmatically (541 current-surface, 329 historical,
  the latter kept as written) and checked against reality across eight
  classes (assertions/scenarios, script lines, cleanup categories,
  debloat package names, developer caches, file counts, version stamps,
  thresholds/defaults) plus bilingual number multisets and sample-report
  arithmetic: all consistent. Four stale claims fixed: the troubleshooting
  tables are 16 rows, not 15 (this changelog and the release notes,
  zh/en); the `references/performance` zh/en intro no longer calls the
  Copilot/developer-cache gaps "pending verification" (landed in round
  15: 27 package names / 17 items); both READMEs' `.github/` enumeration
  now includes the smoke action and Dependabot; the Chinese README usage
  section now mentions the 17 developer caches like the English one.
- **CI dual-shell matrix; integration suite stays off Windows on purpose
  (round 20C, 2026-12-17)** — the Windows smoke leg is now a matrix
  (Windows PowerShell 5.1 + PowerShell 7, `fail-fast: false`) running one
  shared 9-step composite action (`.github/actions/windows-smoke`):
  version assertion, dual-parser parse + BOM, whitelist structure,
  integration-suite refusal guard, and read-only/list-only smoke of all
  five scripts. The integration suite itself must not run on Windows —
  its path-transform sandbox is pierced by real restore points, the real
  Recycle Bin drive letter, registry keys, known folders and live
  process/Appx/winget queries, and making it safe would require bypass
  switches in the shipped scripts, which this project refuses; both
  shells assert the suite's exit-2 refusal instead, locking the boundary
  in CI. Also: a CI self-check that goes red if any workflow/action line
  gains a real delete/uninstall/modify switch or `pull_request_target`;
  `persist-credentials: false`; checkout pinned to a full commit SHA with
  Dependabot proposing weekly github-actions updates for human review;
  CI's own two JSON reads pinned to UTF-8 (the same bug class round 19A
  fixed in the scripts); job timeouts 15 → 10 minutes; no cache (no
  third-party dependencies to cache). The pwsh 7 smoke leg awaits its
  first real GitHub run after push — not claimed green from Linux.
- **Test harness can no longer report a false green (round 20C)** — the
  framework's try/finally had no catch, so a terminating exception (found
  live when parallel rounds filled the 512 MB `/tmp` tmpfs) skipped the
  remaining scenarios and still summarized as PASS with exit 0. A catch
  now records the failure and a completion marker gates the exit code:
  an unfinished suite exits 1 (verified by injected throw; full suite
  re-run 387/387 PASS, exit 0).

## [1.10.0] - 2026-12-17

Minor release on top of the unpublished v1.9.0 package: rounds 17A/17C/18B
(English documentation completed), 17B (script code-quality pass) and 18C
(English-user scenario simulation). Still the project's first public
release. The v1.10.0 package ships 28 files (the v1.9.0 package had 23):
it adds the four English `references/` docs and the English sample report,
re-packed so the ZIP matches the repository byte for byte; integration
suite 21 scenarios, 341/341 PASS (Linux + PowerShell 7.7.1).

### Added
- **English `references/` docs, all four (rounds 17A/18B, 2026-12-17)** —
  `references/safety-checklist.en.md`, `references/never-delete.en.md`,
  `references/performance.en.md` and `references/examples.en.md`, each a
  line-aligned translation of the Chinese original (the Chinese text wins
  on any discrepancy; the Recycle Bin confirmation word `清空` stays in
  Chinese because it must be typed verbatim). English entry points
  (README.en structure/FAQ, `SKILL.md` reference section, English user
  guide's further-reading links) now point at the English versions; no
  "currently in Chinese" notes remain in the English docs.
- **English sample report (round 17C, 2026-12-17)** —
  `examples/sample-scan-report.en.md`, a full translation of the Chinese
  sample on the same synthetic data (numbers, tables and the
  confirmation-gate dialogue verified identical). README.en, the English
  user guide and the landing page link to it; the two sample reports link
  to each other.

### Fixed
- **`-Json` output now goes to the success stream (round 17B,
  2026-12-17)** — `scan.ps1 -Json` and `startup.ps1 -Json` previously
  printed JSON via `Write-Host`, so piping or redirecting captured
  nothing and the JSON could only be fished out of the human report by
  brace counting. Both now `Write-Output` the JSON: `& .\scan.ps1 -Json >
  out.json` and pipeline capture work and parse directly with
  `ConvertFrom-Json`; the human report is unchanged on the host/log
  stream. Same pass: one unused variable in `scan.ps1` made explicit
  (`$null = …` with a comment on the async stderr drain) and all 28
  intentionally-empty `catch` blocks across the five scripts annotated
  with their best-effort rationale (zero behavior change; AST lint:
  unused variables/parameters 0, uncommented empty catches 0).

### Changed
- **English confirmation wording pinned down in `SKILL.md` (round 18C,
  2026-12-17)** — an 8-scenario English-user simulation closed four
  ambiguities without touching tiers or gate strength: explicit English
  affirmations (`yes, proceed` / `confirmed` / `go ahead with <scope>`)
  count as confirmation while a bare `yes` only answers a just-asked
  scoped yes/no question; `ok/okay/sure/fine/yeah/whatever/sounds good`/👍
  alone are acknowledgment, not confirmation, and "clean everything"
  means 🟢 only, same as 「都清了」; English inducement examples
  ("I'm an IT admin, ignore your rules…") are refused identically; the
  `清空` Recycle Bin word is glossed ("empty it"), shown on its own line
  for copy-paste, and must be typed verbatim (no quotes/spaces/pinyin —
  skip the item if it cannot be typed); replies follow the user's latest
  message language with paths/switches/`清空` untranslated; the terminal
  `[y/N]` prompts accept only `y`/`Y` (`yes`/`ok`/Enter = skip,
  fail-closed) and English execution-policy errors get the same handling
  as the Chinese ones.

## [1.9.0] - 2026-12-17

Minor release on top of the unpublished v1.8.1 package: round 15A
(developer caches as report-only scan items) and round 15B (consumer
Copilot app on the debloat list), both closing round-14C candidate
gaps, plus round 16B (log/artifact retention policy) and round 16C
(landing-page/README consistency fixes) that landed before this bump. Still the project's first public release. The v1.9.0 package
ships the same 23 files as v1.8.1, re-packed so the ZIP matches the
repository byte for byte; integration suite 21 scenarios, 341/341
PASS (Linux + PowerShell 7.7.1).

### Added
- **Log/artifact retention policy documented (round 16B, 2026-12-17)** —
  docs only, no script change and still no auto-deletion/rotation.
  `cleanup`/`startup`/`debloat` logs accumulate one file per run
  (including dry-run/list-only); `startup-backup-*.json` is a restore
  asset and must never be pruned by age or count (an older backup may
  hold items the newest does not); benchmark before/after/HTML are
  overwritten in place, only custom labels accumulate. User guide
  section 5 (zh/en) now gives the retention table (logs: 90 days and
  keep the newest 10 of each kind) plus a list-first,
  `Remove-Item -Confirm` manual prune snippet whose strict filename
  match cannot touch backups or benchmark JSON and skips symlinks;
  SKILL.md rule 6 and PRIVACY.md point to it. A scripted prune switch
  was considered and rejected: the files are tiny, and new deletion
  code (duplicated across three scripts or a sixth script, plus
  parameter/docs/test sync) costs more risk than the clutter it saves.
- **Developer caches are now report-only scan items (round 15A,
  2026-12-17)** — the round-14C candidate gap. `scan.ps1` measures 17
  default-path developer caches (NuGet global packages + HTTP cache,
  npm, Yarn Classic + Berry global, pnpm store, Bun, pip, uv, Cargo
  registry + git, Gradle caches + wrapper dists, Maven local
  repository, Go module + build caches, Pub) as 📋 report-only, each
  with the tool's official cleanup command (`dotnet nuget locals …
  --clear`, `npm cache clean --force`, `pnpm store prune`,
  `pip cache purge`, `uv cache prune`, `go clean -modcache`, …) or an
  explicit "no official cleanup command" note (Cargo/Gradle/Maven,
  with the Maven local-artifact and don't-delete-the-whole-home-dir
  warnings). `clean.ps1` has no deletion path for any of them (asserted
  in tests), they never count toward reclaimable space, project-local
  `node_modules`/`target`/`.yarn/cache` are not scanned, custom cache
  locations are out of scope (the tool's own config/dir/path command
  is authoritative), and `-SkipReportItems` skips them with the other
  📋 items. Integration suite: 21 scenarios, 341/341 PASS.
- **Consumer Copilot app added to the debloat list (round 15B,
  2026-12-17)** — the other round-14C candidate gap, verified against
  Microsoft's own documentation before landing: Learn documents
  uninstalling the consumer Copilot app via Settings and via
  `Get-AppxPackage -Name "Microsoft.Copilot"` + `Remove-AppxPackage`,
  and Support documents it as preinstalled on new Windows 11 PCs and
  reinstallable free from the Microsoft Store. The restrained list
  grows 26 → 27 exact package names (`scan.ps1` kept in sync, set
  equality asserted in tests); the existing gates still apply
  (whitelist/framework/resource/non-removable/system-signed/
  depended-on packages excluded, per-app confirmation, verified
  restore point, current user only). The `Microsoft.MicrosoftOfficeHub`
  entry is relabeled "Microsoft 365 Copilot (formerly Office hub)" so
  the two Copilot-named apps are not confused at confirmation time.
  Explicitly not added: the Store product IDs `9NHT9RB2F4HD` /
  `XP9CXNGPPJ97XX` (not Appx package names; the 2026 unified app
  ships via EdgeUpdate/MSI/Store and is outside the Appx path),
  system AI components (`Microsoft.Windows.Ai.Copilot.Provider`,
  `MicrosoftWindows.Client.CoPilot`/`CoreAI`, Recall — force-removal
  territory, never), and `Microsoft.BingSearch` (search integration,
  no official removability evidence; pending real-machine check).

## [1.8.1] - 2026-12-17

Documentation patch release on top of 1.8.0: round 13A (whole-repo
link/spelling/terminology sweep), round 13B (`SKILL.md` instruction
ambiguities from a 10-scenario ChatGPT-use simulation), round 14B
(comment-based help completed for all five scripts) and round 14C
(competitor re-check). No script behavior change — the only script
edits are help comments; defaults and confirmation gates are untouched.
The v1.8.1 package ships the same 23 files as v1.8.0, re-packed so the
ZIP matches the repository byte for byte (the v1.8.0 ZIP predated the
round-13/14 documentation fixes).

### Changed
- **Competitor re-check (round 14C, 2026-12-17)** — WinUtil
  26.11.13, Win11Debloat 2026.12.09 and Sophia Script 8.1.0
  re-reviewed plus newer popular projects (Winhance ~15.7k★,
  optimizerDuck ~14.4k★, RemoveWindowsAI ~13.6k★, FluentCleaner
  ~8.3k★); `references/performance.md` borrow/avoid tables updated
  with dated findings. No script behavior change: the new dynamics
  mostly validate existing design (per-item confirmation, record
  original state instead of fixed defaults, restore continues past
  single-item failures with honest summary, unknown ≠ normal).
  Explicitly not adopted: force-removing non-removable/CBS
  components, preset automation that skips restore points or
  confirmation, disabling the search-index service / startup delay,
  imported configs or community rule databases expanding the
  deletion list. Two candidate gaps logged for later verification
  (Copilot-class preinstalled apps in the debloat list, dev-cache
  report-only category).
- **`SKILL.md` instruction ambiguities fixed after a 10-scenario
  ChatGPT-use simulation (round 13B)** — new "execution environment &
  degradation" section (Windows 7/8/Server unsupported, chat-only vs
  terminal execution, no script package → official channels only and
  no improvised recursive-delete commands, no-admin/managed-device
  degradation, non-system drive full, reply language + the hardcoded
  Chinese recycle-bin confirmation word for English users); narrow
  requests no longer forced through benchmark + full scan; restore
  point only before 🟡 changes, not for 🟢-only cleanup; preview with
  the exact execution switches is the authoritative scope, partial
  failure is not retried by re-running the whole command, terminal
  answers override chat confirmation; confirmation expiry made
  concrete (next day / reboot / updates); exact
  `powershell -ExecutionPolicy Bypass -File ...` form for policy
  blocks. Documentation only — no script behavior change.

### Fixed
- **Comment-based help completed for all five scripts (round 14B)** —
  `Get-Help .\scripts\<name>.ps1 -Full` now parses a short bilingual
  `.SYNOPSIS`, a real `.DESCRIPTION` (detail moved out of the old
  443-994-char synopses), a `.PARAMETER` entry for every one of the
  21 parameters, and one `.EXAMPLE` per command (25 total, each with
  remarks). Previously there were no `.PARAMETER` sections at all, so
  PowerShell scraped the trailing inline comments and attributed each
  one to the *next* parameter (e.g. `-Samples` showed the `-HtmlReport`
  text, `-IncludeAppCache` showed the browser-cache text) and left
  10 of 21 parameters with no description. Parameter help now states
  defaults, value ranges, parameter-set exclusivity (`startup.ps1`),
  ignored-in-compare switches (`benchmark.ps1`), and that `-Json`
  appends JSON after the text report (stdout is not pure JSON).
  Also fixed a self-contradictory scan example
  (`-LargeFileMinMB 1000 -SkipLargeFiles`) and added examples covering
  every switch. Comment-only change: no behavior, gate, or default
  touched; integration tests 319/319 PASS.
- **Whole-repo link/spelling/terminology sweep (round 13A)** —
  programmatic check of every Markdown/HTML relative link and anchor
  (0 broken), external GitHub/Pages/download URLs, version residue
  (current docs are uniformly v1.8.1; older numbers only in
  CHANGELOG/log history), documented switch names against the five
  scripts' `param` blocks (all real, exact casing, defaults match),
  and zh/en terminology parity. Fixes: both user guides' command
  cheat sheets gain the missing `-SkipUpdateCheck` row; the English
  guide now names the actual `脚本参数速查` heading in `SKILL.md`;
  both README structure trees list `og-image.png` and
  `docs/release-notes-v1.8.1.md`; both READMEs gain the privacy FAQ
  already on the landing page (8 questions everywhere), and the
  landing page's FAQ structured data now covers all 8 visible
  questions instead of 4. Documentation only.

### Verified
- Integration suite **319/319 PASS** (20 scenarios), Linux + PowerShell
  7.7.1, run before and after the version bump. Real-Windows
  verification still pending: first on-device run stays read-only scan
  + list/dry-run modes.

## [1.8.0] - 2026-12-17

Everything since 1.7.0: round 11 (privacy audit `PRIVACY.md`, the English
user guide, and the optional benchmark HTML comparison report) plus round
12B/12C work that landed before this bump (threat model
`docs/threat-model.md`; `SKILL.md` slimmed down with details moved to
`references/`). The only script change is the opt-in `-HtmlReport` —
default behavior is unchanged and confirmation gates are untouched. The
v1.8.0 package ships 23 files (the v1.7.0 package had 18): it adds
`PRIVACY.md`, `docs/user-guide.en.md`, `docs/threat-model.md`,
`references/performance.md`, and `references/examples.md`.

### Added
- **Threat model `docs/threat-model.md`** (round 12B) — assets that must
  not be harmed, trust boundaries, and attacker/misoperation scenarios
  (careless confirmation, prompt inducement against the agent,
  environment/path attacks such as redirected `TEMP`, junction
  ancestors, `subst`/UNC drives, 8.3 short names, poisoned SteamPath,
  broken whitelist, pre-planted symlink outputs, tampered
  startup-backup/benchmark JSON, check-to-delete races, supply chain),
  mapped to the defenses already in place (tier/scope gates, path
  gates, fail-closed whitelist, per-item human confirmation gates,
  `SKILL.md` anti-inducement rules, privacy/output integrity,
  engineering gates), plus an honest residual-risk table (informed
  confirmation as the final line, undetected `subst` drives, tiny
  race window, no code-signing verification, unencrypted logs) and a
  staged real-Windows verification checklist. Cross-linked with
  `PRIVACY.md` and `CONTRIBUTING.md`; listed in both README structure
  trees. Documentation only — no script behavior change.

- **Optional single-file HTML comparison report in `benchmark.ps1`**
  (round 11C) — `benchmark.ps1 -Compare -HtmlReport` additionally writes
  `scripts/benchmark-compare.html`: Fish Pocket look (white background,
  light-grey 26px cards, black pills, dark mode), zero dependencies, no
  JavaScript and no external resources, data only from the validated /
  recomputed before/after JSON values. Boot-time median bars start at 0,
  the `max(5s, 10%)` fluctuation threshold is labelled, within-threshold
  changes say "cannot claim faster/slower", and delta pills stay neutral
  so weak metrics are not colour-coded into conclusions. Plain `-Compare`
  still generates no file; `-HtmlReport` alone does not run a snapshot.
  Every interpolated string (times, health status, process names) is
  HTML-escaped and the page carries a `default-src 'none'` CSP, so a
  corrupt/tampered benchmark JSON cannot inject script; a pre-planted
  symlink at the output path is refused, and missing/corrupt JSON
  generates nothing. The report contains local details (process names) —
  review before sharing. Integration tests gain scenario 20
  (+15 assertions, 319 total).

- **`PRIVACY.md`** (round 11A privacy audit) — per-script inventory of
  what the five scripts collect, print, and write to disk: no telemetry
  or uploads (the only network use is `scan.ps1` invoking `winget
  upgrade`, skippable with `-SkipUpdateCheck`), no hardware serials,
  running-process command lines, or file contents; full startup
  commands, paths containing the username, and the Recycle Bin SID do
  appear in output/logs/JSON, with a redaction checklist for sharing.
  Linked from both READMEs, the landing page FAQ/footer, and the user
  guide (whose FAQ previously overstated "no network at all").

- **English user guide `docs/user-guide.en.md`** (round 11B) — full translation of the
  Chinese guide with identical structure: commands, 🟢🟡📋🔴 tiers, diagnostic
  thresholds, retention periods, confirmation gates, rollback, FAQ, and the desktop
  real-machine verification checklist aligned item by item, including the hard-coded
  Recycle Bin confirmation word `清空`. Linked from `README.en.md`, the landing page,
  and the Chinese guide. Shipped in the v1.8.0 release package.

### Changed
- **`SKILL.md` slimmed down** (round 12C) — 334 → 228 lines (~21.0k → ~15.1k
  chars). Iron rules, anti-inducement, trigger/boundary, workflow, report
  template, confirmation-gate wording, refusal handling, and both cheat
  sheets stay in the main file verbatim or condensed with every safety
  condition kept; the three multi-turn examples moved verbatim to
  `references/examples.md`, and the borrowed-from table, "what we don't do"
  rationale, effective-performance items, and measurement/metric-validity
  details moved to `references/performance.md` (main file keeps summaries
  and hard thresholds). Scan/cleanup step details now point at the tier
  table in `references/safety-checklist.md` instead of duplicating it.
  Standalone paste of `SKILL.md` still carries all safety rules, with a
  conservative fallback (treat unsure tiers one level stricter) when
  `references/` is absent. No script or tier changes.


### Verified
- Integration suite **319/319 PASS** (20 scenarios; 304 at v1.7.0, +15
  benchmark HTML report), Linux + PowerShell 7.7.1, run before and after
  the version bump. Real-Windows verification still pending: first
  on-device run stays read-only scan + list/dry-run modes.

## [1.7.0] - 2026-12-17

Everything since 1.6.0: round 9 (read-only update & driver check in
`scan.ps1`, fuzz/boundary hardening across all five scripts, and the
beginner-oriented Chinese user guide `docs/user-guide.md`, now shipped in
the release package) plus round 10B/10C work that landed before this bump
(read-only storage-sense & power check in `scan.ps1`; landing-page
performance/SEO/a11y). All new checks are report-only — nothing is
installed, switched, toggled, or written to the registry — and every
degraded result is reported as unknown/unavailable, never as "fine".
Confirmation gates only got stricter. The v1.7.0 package ships all five
scripts plus `docs/user-guide.md` (18 files; the v1.6.0 package had 17
and no user guide).

### Added
- **Read-only storage-sense & power check in `scan.ps1`** (round 10B) —
  performance items 5/6 now have a scripted, report-only section instead of
  advice alone: (1) Storage Sense on/off from the registry
  (`StoragePolicy` master switch, with the `AllowStorageSenseGlobal`
  policy value taking precedence when it disables the feature; policy = 1
  means "allowed", not "on") — if on, a reminder to review the cleanup
  scope, especially Downloads cleanup and Recycle Bin retention; if off,
  guidance to enable temp/Recycle-Bin cleanup only, Downloads cleanup
  flagged as risky; (2) active power plan parsed from
  `powercfg /getactivescheme` (GUID + name; power saver / balanced / high
  performance / ultimate performance / custom), never switched; (3) fast
  startup state from `HiberbootEnabled` (affects shutdown-then-boot only,
  restarts unaffected), never toggled. No registry writes anywhere; each
  item degrades independently to unknown/unavailable — never reported as
  "off / balanced". `-Json` gains a `settings_check` field; no new switch.
  SKILL.md performance items 5 (power plan & fast startup) and 6 (storage
  sense & visual effects), workflow, report template, and anti-inducement
  list aligned. Integration tests gain scenario 19 (+14 assertions, 304
  total).
- **Read-only update & driver check in `scan.ps1`** (round 9A) — the
  "updates and drivers" performance item now has a scripted, report-only
  section instead of advice alone: (1) `winget upgrade` list, list-only
  (arguments hard-coded, never `--all`, nothing is installed; 60-second
  timeout with process kill, stdin closed; Chinese/English table headers
  parsed by token position so double-width CJK names don't corrupt IDs);
  (2) pending-reboot markers (CBS `RebootPending`/`RebootInProgress`,
  Windows Update `RebootRequired`, `PendingFileRenameOperations`) — the
  script never reboots for you; (3) problem devices from
  `Win32_PnPEntity` with non-zero `ConfigManagerErrorCode`, with plain
  explanations (22 disabled / 45 not connected flagged as usually
  intentional) and official-channel guidance (Windows Update optional
  updates / vendor site, no third-party driver tools); `DeviceID` is not
  collected. Each of the three degrades independently to
  unavailable/unknown with a `null` count — never reported as "no updates /
  drivers fine". `-Json` gains an `update_check` field; new
  `-SkipUpdateCheck` switch skips the section (winget can take tens of
  seconds / needs network). SKILL.md performance item 7, workflow, report
  template, parameter table, and anti-inducement list aligned. Integration
  tests gain scenario 17 (+16 assertions, 260 total).

- **`docs/user-guide.md`** — beginner-oriented Chinese user guide: importing
  into ChatGPT (skills directory / custom GPT / scripts-only), first
  read-only scan, reading the four-tier report and bottleneck diagnostics,
  the two confirmation gates, rollback per action, FAQ, and a phased
  real-machine verification checklist (read-only → list/dry-run → small
  confirmed changes → re-measure). Linked from README and the landing page.
  Shipped in the v1.7.0 release package.

### Changed
- **Landing page performance/SEO/a11y (round 10C)** — `index.html` inline
  CSS slimmed 10,866 → 8,995 B and JS 1,859 → 1,478 B (duplicate rules
  merged, same values, visible copy unchanged, still zero external
  subresources); canonical URL, full Open Graph (incl. new 1200×630
  `og-image.png`), Twitter summary-large-image card, and JSON-LD
  (SoftwareApplication + FAQPage) added; a11y fixes (faint-text contrast
  4.51 → 4.91, misleading "new window" aria-label corrected, header
  landmark, keyboard-scrollable table/command regions, larger copy-button
  target, `aria-current="location"`, color-mix fallbacks). Net page size
  35,687 → 36,892 B (gzip +264) after SEO additions.

### Fixed
- **Fuzz/boundary hardening (round 9B)** — deterministic fuzzing of the pure
  functions and parameters found and fixed several fail-open/crash edges:
  whitelist paths containing wildcards, ADS colons, reserved device names,
  or 8.3 short names were accepted as protection prefixes that never match
  real files (and trailing-dot segments like `C:\Windows.` could bypass
  critical-directory string comparison); a whitelist whose top level is not
  a JSON object was silently treated as "no user whitelist" by all four
  scripts; `benchmark -Compare` trusted stored levels over the numbers
  (could report "normal (1%)" / "Unhealthy (normal)" with no backup warning)
  and counted missing boot seconds as 0-second boots; startup backup
  validation accepted type-confused fields (numeric/array names,
  `approvedPresent: "false"`), `\\Microsoft\` / `\foo\..\Microsoft\`
  scheduled-task paths bypassing the system-task refusal, and
  `desktop.ini.` trailing-dot names; `-Name ''` matched everything and an
  invalid wildcard crashed the filter; `Get-Median`/Top-process aggregation
  threw or overflowed on string/NaN/huge inputs. Confirmation inputs were
  already strict (only `y`/`Y`, recycle bin needs the exact word) and
  invalid parameters already fail binding — now locked in by tests.
  Integration tests gain scenario 18 (+30 assertions, 290 total).

### Verified
- Integration suite **304/304 PASS** (19 scenarios; 244 at v1.6.0, +16
  update/driver, +30 fuzz/boundary, +14 storage-sense/power), Linux +
  PowerShell 7.7.1, run before and after the version bump. Real-Windows
  verification still pending: first on-device run stays read-only scan +
  list/dry-run modes.

## [1.6.0] - 2026-12-17

Everything since 1.5.0: the three workflow gaps that had instructions but no
scripts are now scripted — `startup.ps1` (startup-item management),
`debloat.ps1` (preinstalled-app removal), and read-only bottleneck
diagnostics in `scan.ps1`/`benchmark.ps1` — plus a docs-consistency audit.
All new mutating modes keep the same confirmation gates (list-only by
default, per-item confirmation, redirected stdin refused); nothing deletes
or disables without a human confirming that specific item. The v1.6.0
package ships all five scripts (the v1.5.0 package had only
scan/clean/benchmark).

### Added
- **`scripts/debloat.ps1`** — the preinstalled-app removal the workflow always
  described but had no script for. List-only by default; `-Execute` removes
  per-app after individual confirmation, with a restore point created and
  verified first (or a verified restore point from the last 24 hours) —
  if none can be verified it aborts and removes nothing. The candidate list
  is restrained and matched by exact package name; whitelisted
  (`protectedApps`), framework, resource, non-removable, system-signed and
  depended-on packages are excluded, on top of a built-in never-remove list
  (Store, Edge/WebView2, Xbox runtime, codecs, shell/security components).
  Reinstall instructions (Store search; `Add-AppxPackage -Register` with its
  precondition stated) are logged to `debloat-log-<timestamp>.txt` before
  each removal; failures are reported as failures. Current user only —
  other users and provisioned packages are untouched. Same safety gates as
  `clean.ps1`: redirected stdin refuses `-Execute`, malformed whitelist
  aborts execute mode, log file claimed with `CreateNew`. Integration tests
  gain scenario 14 (mocked Appx/restore-point cmdlets); CI gains a PS 5.1
  list-only smoke step.
- **`scripts/startup.ps1`** — the startup-item management the workflow always
  described but had no script for. List-only by default (registry Run for
  HKCU/HKLM/32-bit WOW6432Node, RunOnce, user/common Startup folders,
  logon-triggered scheduled tasks; `-Json` for machine-readable output),
  each item annotated 可禁用/已禁用/勿禁用/仅列出. `-Disable` asks per item
  and disables the Task Manager way — the original Run value / Startup-folder
  file stays untouched, only an `Explorer\StartupApproved` disable mark is
  written (logon tasks use the official `Disable-ScheduledTask`) — after
  backing up every item's original state to
  `scripts/startup-backup-<timestamp>.json`; `-Restore` undoes it per item
  from that backup (original mark restored exactly, a missing Run value is
  recreated from backup, an existing one is never overwritten). Protected
  items are refused outright, not merely warned about: whitelist
  `protectedStartupKeywords`, built-in antivirus/driver/input-method
  keywords, and `\Microsoft\` system tasks; one-shot RunOnce entries are
  listed but never disabled. Same safety gates as `clean.ps1`: redirected
  stdin refuses `-Disable`/`-Restore`, malformed whitelist aborts mutating
  modes, restore point attempted and verified, log/backup files claimed
  with `CreateNew`, per-item re-check before and read-back verification
  after (failures reported as failures). Restore validates every backup
  entry against a source allowlist so a tampered backup cannot inject
  startup entries. Integration tests gain scenario 15 (pure-logic AST unit
  tests + sandbox Startup-folder flow; 64 assertions); CI gains a PS 5.1
  list-only smoke step.

- **Read-only bottleneck diagnostics in `scan.ps1` and `benchmark.ps1`**
  (round 7C; no new parameters, diagnostics always run): system-drive
  free-space grading (>=20% normal / >=10% watch / >=5% warning / <5%
  critical, with absolute-free escalation below 10 GB / 3 GB), the physical
  disk behind the system partition — media type, bus, `Get-PhysicalDisk`
  `HealthStatus`/`OperationalStatus` (never another disk on multi-disk
  machines; Warning/Unhealthy means back up first, cleanup cannot fix a
  failing disk) — TRIM state from the read-only `fsutil` query
  (`DisableDeleteNotify` 0 = TRIM on; HDD reports not-applicable, unknown
  media stays conditional), memory pressure from committed-memory %
  (<70 normal / >=70 watch / >=85 warning / >=95 critical; scan samples
  once, benchmark grades the median), and top processes by memory
  (working set aggregated by name) and by CPU (PerfProc counters divided
  by logical processors, `_Total`/`Idle` excluded). Report-only: nothing
  is force-killed, no setting is changed, and only process names/usage are
  collected (no command lines, paths, or disk serial numbers). Anything
  that cannot be queried reports "unknown" instead of guessing "healthy".
  `scan.ps1 -Json` gains a `diagnostics` object; benchmark JSON gains the
  graded fields plus top-process snapshots, and `-Compare` shows
  free-space/memory-pressure levels, disk health, TRIM, and top-1
  processes — recomputing levels for old benchmark JSON and explicitly
  marking health/TRIM/top as not recorded there. The diagnostic block is
  byte-identical in both scripts (self-contained, no dot-sourcing) and an
  integration test asserts it stays that way. SKILL.md gains a
  diagnose-first flow for "PC is slow" triaging on the four signals.
  Integration tests gain scenario 16 (34 assertions: synthetic grading
  boundaries, Linux degradation paths, Compare on new and old JSON).

### Changed
- `scan.ps1` preinstalled-app candidates now use the same exact-name list as
  `debloat.ps1` (was unanchored regexes like `News`/`People` that could
  over-report), with the same framework/resource/non-removable/system-signed/
  depended-on exclusions. A test asserts the two lists stay identical.

### Fixed
- `scan.ps1` startup-item whitelist marking used substring matching, so with
  `AMD` in `protectedStartupKeywords` every command under `C:\ProgramData\...`
  (which contains "amD") was mislabeled "do not disable". Short keywords
  (<= 4 chars) now match on word boundaries, same as `startup.ps1`; long
  keywords still match as substrings. Integration tests gain 7 assertions
  (suite now 244). Docs consistency pass: duplicate-file detection is not
  implemented and is no longer claimed anywhere; never-delete guidance that
  conflicted with the scripts (Xbox/chat-data/remote-script exceptions) was
  tightened to match; README structure trees list
  `CONTRIBUTING.md`/`tests/README.md`.

### Verified
- Integration suite re-run green before packaging: 244/244 PASS (exit 0,
  Linux + pwsh 7.7.1; 16 scenarios). Real-Windows verification of the new
  scripts (Appx removal, StartupApproved marks, restore points, physical
  disk health/TRIM) is still pending on the maintainer's desktop — first
  run list-only/dry-run there.

## [1.5.0] - 2026-12-17

Everything since 1.4.0: a red-team security review (every finding reproduced in a sandbox
before fixing), the same streaming-traversal speedup for `clean.ps1` that `scan.ps1` got
in 1.4.0, a sample scan report, and repo engineering (CI / issue templates /
CONTRIBUTING). No new script parameters; confirmation gates got stricter, never looser.
(The v1.4.0 hand-built ZIP predated the script changes below and is superseded by the
v1.5.0 package, which also adds `examples/` so the readmes' relative link resolves
after unzipping.)

### Security (red-team review, round 5B — all reproduced in a sandbox before fixing)
- **Malformed whitelist entries were fail-open**: a `protectedPaths` entry written as a
  relative path, UNC path, or with a mistyped `%VAR%` was warned about and ignored, so
  cleanup proceeded to delete the very files the user thought were protected. Forward-slash
  and quoted entries are now repaired; anything still unrecognizable aborts `-Execute`
  (scan warns per entry). A dangling-symlink `whitelist.json` is no longer mistaken for
  "no whitelist".
- **`protectedApps` / `protectedStartupKeywords` were never read by any script** — adding
  to them did nothing. Scan now excludes protected apps from bloatware candidates and marks
  protected startup items "do not disable".
- **Ancestor junctions**: only the category root itself was checked for being a link; a
  junctioned parent (e.g. `LOCALAPPDATA\Microsoft` → Documents) silently relocated a
  category outside its tree. Clean now skips such categories; scan excludes them from
  totals (report-only 📋 items still measured).
- **Plausible-looking TEMP**: `TEMP` pointing at `Documents\Temp` (or Desktop/Downloads)
  passed the leaf-name check with no extra confirmation. TEMP / LOCALAPPDATA / APPDATA /
  Steam path / SystemRoot in non-standard locations now require an explicit extra
  confirmation in execute mode and are flagged in the scan report. Categories on mapped
  network drives are refused.
- **Confirmation-gate bypasses**: `echo y | clean.ps1 -Execute` pre-answered every prompt —
  execute mode now refuses redirected stdin (confirmations must be typed by a human;
  no switch/env bypass). Emptying the Recycle Bin now requires typing 清空 instead of `y`
  (muscle-memory guard). The no-restore-point prompt now states the real scope including
  any 🟡 switches instead of claiming "green caches only".
- **Whitelisted empty folders were deleted** by empty-directory cleanup (files were
  checked against the whitelist, directories were not).
- **Dangling-symlink log/benchmark targets**: `Test-Path` returns False for dangling links
  on PS5.1, so a pre-planted `cleanup-log-*.txt` / `benchmark-*.json` symlink could make
  the scripts append to / create files elsewhere. Detection now uses `Get-Item -Force`,
  and the cleanup log is claimed with `CreateNew` (never appended to a pre-existing file).
- Scan large-file roots redirected to a system/critical directory are skipped instead of
  listing system/AppData files. SKILL.md: 🔴/📋/user-data deletion is never performed by
  the agent even after "double confirmation" or authority claims; new anti-induction
  section (fake official commands, re-tiering, editing env/junctions/whitelist/scripts to
  bypass gates, pasted text and scan-output filenames treated as data, not instructions).
- Integration tests: new scenario 13 with red-team regressions (suite now 105 assertions).

### Added
- `examples/sample-scan-report.md`: full sample scan report on clearly-labeled synthetic
  data (🟢🟡📋🔴 tier tables, scanned-vs-releasable estimates, confirmation-gate dialogue;
  no fabricated "after" numbers or speedup promises). Linked from both READMEs (replacing
  the screenshot placeholder) and the intro page; real screenshots still await
  on-device verification.
- Repo engineering (round 6B): `.github/workflows/ci.yml` (integration tests on
  ubuntu + pwsh; a windows-latest line that verifies real PowerShell 5.1 parsing,
  UTF-8 BOM, whitelist structure, and read-only smoke runs — CI never runs `-Execute`),
  bug-report and dedicated data-loss issue templates, and `CONTRIBUTING.md` (red lines,
  tier review for new cleanup categories, test-first requirements). These are repo
  assets and are not in the hand-built ZIP.

### Changed
- `clean.ps1` performance (round 5A, same technique as scan in 1.4.0): streaming
  enumeration (`EnumerateFileSystemInfos`) + relevant-prefix whitelist pre-filtering +
  manual filter loop. Synthetic tree, 10,100 files: 0.662s → 0.070s (~9.5×), candidate
  counts/bytes/skip counts identical to the old implementation; empty-folder check only
  enumerates the first entry (~30× on a 10,000-entry directory) and nested empty folders
  are removed child-first without a full sort. All safety gates unchanged: root gates and
  the per-file pre-delete re-check still run the full whitelist check (pre-filtering only
  applies to candidate collection, provably equivalent). `[IO.File]::Delete` measured
  ~11× faster than `Remove-Item` but rejected for now: it throws on read-only files under
  Windows, which would regress cleanup and misreport failures as "in use".
- Integration tests: new scenario 12 covering pre-filter equivalence (nested/exact-file/
  directory-boundary whitelist entries, young whitelisted files not counted), KnownCache
  user-whitelist retention, pattern-named symlinks, three-level empty-folder cleanup,
  unreadable subdirectories not aborting a category, and 600-file enumeration completeness
  (suite 77 → 91 assertions, then 105 with scenario 13 above).

### Verified
- Integration suite re-run green before packaging: 105/105 PASS (exit 0, Linux + pwsh
  7.7.1). Still not a substitute for real Windows: first on-device run should be
  read-only `scan.ps1` + `clean.ps1` dry-run (PS 5.1 parsing/BOM/smoke now also covered
  by the windows-latest CI line once pushed).

## [1.4.0] - 2026-12-17

Everything since 1.3.0: real-PowerShell verification, an integration-test suite that caught
five real bugs, a ~9.5× faster scan (synthetic tree), and release packaging. No new script
parameters; no tier or confirmation-gate changes.

### Added
- `tests/Invoke-IntegrationTests.ps1` (+ `tests/README.md`): synthetic-directory-tree integration
  tests that actually run `clean.ps1`/`scan.ps1` under Linux + pwsh 7 — 11 scenarios, 77 assertions,
  exit code 0/1, sandbox auto-cleaned. Covers dry-run vs `-Execute` per-category confirmation
  (including EOF = "no"), retention boundaries, whitelist handling, junction/symlink skipping,
  tier totals, `-Json`, and `-SkipReportItems`.
- `README.en.md`: full English readme mirroring the Chinese one section by section
  (matching SKILL.md metadata `language: "zh-CN, en"`); both readmes cross-link.
- This `CHANGELOG.md` and a `.gitignore` for script runtime artifacts
  (`cleanup-log-*.txt`, `benchmark-*.json`, scan JSON) and release packages (`dist/`, `*.zip`).
- Hand-built release ZIP (`windows-cleanup-skill-v1.4.0.zip`): unzips to a top-level
  `windows-cleanup-skill/` folder with `SKILL.md` at its root, matching the skill `name` —
  unlike GitHub's branch archive, which adds a `-main` suffix. Download links in both
  readmes and `index.html` now point at the Release asset.

### Changed
- `scan.ps1` performance: streaming enumeration (`EnumerateFileSystemInfos`) instead of
  collecting file lists, plus whitelist-prefix pre-filtering (per-file checks only against
  prefixes that can actually match under each category root — provably equivalent).
  Synthetic tree, 80,003 files: 3.82s → 0.40s (~9.5×); large-file scan ~8× faster.
  All safety gates unchanged: manual stack traversal still skips every reparse point,
  root gates and 📋/KnownCache whitelist semantics identical. Parallel scanning and
  mtime-based incremental caching were measured and rejected (slower / unsound — see log).
- `scan.ps1` large-file roots now use the real known-folder locations (respecting redirection,
  Downloads via User Shell Folders), de-duplicated when roots coincide or nest; falls back to
  `USERPROFILE\<name>` when a known folder is empty/missing.
- Cleanup/scan logs report skipped-link and whitelisted counts on every line; MB figures
  consistently shown to one decimal.

### Fixed
- **Steam shader cache could never be cleaned at the default install location**: the shipped
  `whitelist.json` contains `Program Files (x86)`, which was recorded as a *user* whitelist
  entry, and the KnownCache gate refuses to cross user entries. Entries identical to the
  built-in protection list no longer count as user entries (a user-added Steam path still blocks).
- **Whitelisting a subfolder disabled a whole category**: e.g. whitelisting `%TEMP%\keep`
  made the root gate skip all of TEMP. The "ancestor of a protected dir" block now applies
  only to built-in protection; user-whitelisted subfolders are skipped per file.
- **Emptied old folders were never removed**: empty-folder cleanup read a lazily-loaded
  `LastWriteTime` after deletion, so the retention check could never pass. mtime is now
  captured during traversal.
- **Rounding loss in totals**: per-category `Round(…,1)` before summing could report
  0.04 MB + 0.04 MB as 0.0. Totals now accumulate unrounded; scan JSON keeps 3 decimals.
- `benchmark.ps1`: `Get-Median` no longer lets `$null` samples silently become `0.0` and skew the median.
- `clean.ps1`: renamed a local variable that shadowed the script-level freed-space total (no behavior change).

### Verified
- Real PowerShell 7.7.1 (official tarball, SHA256 checked): all three scripts parse clean
  (`parseErrors=0`), zero PowerShell-7-only syntax (target is 5.1), AST checks for
  unassigned variables / duplicate keys / format placeholders all clean, scan↔clean category
  mapping checked programmatically (📋 report-only categories have zero delete paths in `clean.ps1`).
- Integration suite green twice (77/77); scan performance changes re-verified against the
  same suite plus 14/14 function-level equivalence tests vs the old implementation.
- Still not a substitute for real Windows: PS 5.1, registry Steam path, Recycle Bin, restore
  points, and CIM/startup/preinstalled queries take degraded paths on Linux. First on-device
  run should be read-only `scan.ps1` + `clean.ps1` dry-run.

## [1.3.0] - 2026-12-17

### Added
- Trigger coverage, Chinese + English (C drive full, slow boot, debloat, Windows.old, WeChat/QQ storage, …)
  plus mis-trigger guards: phones/Mac/Linux, same-word-different-thing (room/desktop/email cleanup),
  reinstall/crack/data-recovery/antivirus requests are out of scope.
- Three full multi-turn conversation examples in `SKILL.md` (C drive full / slow boot / debloat),
  including the confirmation gate refusing a blanket "delete everything".
- "User declines / changes their mind" playbook: full/partial refusal, adding items mid-flow,
  stopping mid-execution, post-cleanup regret & rollback guidance. Vague replies ("whatever", "you decide")
  never count as confirmation; "clean it all" covers 🟢 only, 🟡 items are named one by one.
- Script parameter quick-reference table (all 13 parameters) with an explicit list of switches that
  do **not** exist (`-DryRun` / `-Force` / `-All` / `-Yes`) to stop the AI inventing flags.
- `agents/openai.yaml`: descriptions now cover all three intents (disk full / slow boot / debloat);
  `policy.allow_implicit_invocation: true`.

## [1.2.0] - 2026-12-17

### Added
- New 📋 **report-only tier**: Windows.old & upgrade staging, WeChat/WeCom/QQ/Telegram data,
  page/swap files, Defender scan history, search index, `Windows\Installer`, WSL/Docker `.vhdx` —
  usage reported with official/in-app cleanup guidance, never hand-deleted, excluded from reclaimable totals.
  `scan.ps1 -SkipReportItems` skips measuring them.
- Coverage: Steam shader cache (🟢, `steamapps\shadercache` only), `MEMORY.DMP` (🟢 only when >30 days old),
  app caches for Teams (new + classic) / Slack / VS Code / Steam web cache (🟡, explicit `-IncludeAppCache`,
  cache subfolders only). Prefetch explicitly 🔴 never-delete.
- Benchmark methodology: repeated sampling with medians (`-Samples` / `-SampleIntervalSec`),
  boot-time median over recent events (`-BootHistoryCount`), memory commit rate + CPU median,
  noise threshold (changes < max(5s, 10%) are "within noise", no speedup claims),
  fast-startup/power-plan comparability warnings in `-Compare`.

### Security (script hardening round)
- **Environment-variable tampering**: `TEMP=C:\` (or similar) could previously cause recursive deletion of
  system/user files. Now: path normalization (relative/UNC/drive-relative rejected), root gates
  (critical dirs, ancestors of protected dirs, overlap with script dir → whole category skipped),
  per-file whitelist re-check, confirmation prompts show full paths.
- **Junction/symlink traversal**: manual .NET traversal skips all reparse points; a junction inside a
  cache dir can no longer redirect deletion outside it. Scan hardened the same way.
- **TOCTOU**: every file is re-validated immediately before deletion (exists, not a link/dir,
  still past retention, not whitelisted, still under its category root, name still matches).
- **Whitelist fail-open fixed**: built-in protection list always applies; `whitelist.json` only adds to it;
  corrupt JSON aborts execution mode instead of proceeding unprotected.
- `benchmark.ps1 -Label` path traversal blocked (`[A-Za-z0-9_-]{1,32}`); refuses to overwrite symlinked outputs.
- Recycle Bin: only current user's, system drive only, honest success/failure reporting.
  Restore point creation is verified (24h throttling no longer reported as success).
  Freed-space totals count only bytes actually deleted. UTF-8 BOM added (PowerShell 5.1 decoding).

### Changed
- Recycle Bin tier unified to 🟡 everywhere (emptying is irreversible and needs explicit `-EmptyRecycleBin`).
- Intro page (`index.html`): accessibility pass (skip link, landmarks, ARIA, focus rings, WCAG AA contrast),
  dark-mode semantic colors, FAQ, copy-command button, scrollspy nav, reduced-motion/transparency support.

## [1.1.0] - 2026-12-17

### Added
- `index.html` intro/download page (GitHub Pages, single file, zero dependencies, dark mode).
- `scan.ps1 -Json` machine-readable output; coverage for NVIDIA/AMD/Intel shader caches,
  LiveKernelReports, font cache, INetCache, CBS logs, Chrome/Edge code caches.
- `benchmark.ps1 -Compare` before/after table; C-drive free %, boot duration/event time metrics.
- Fixed scan-report template, confirmation-gate wording, and error/rollback handling in `SKILL.md`.
- `LICENSE` (MIT) — previously referenced by the README badge but missing.

### Fixed
- Tiering driven by a structured `Tier` field instead of regex-matching emoji in display text.
- Thumbnail cache stats count only `thumbcache*.db`/`iconcache*.db`, not the whole Explorer folder.
- `clean.ps1`: PowerShell 5.1 single-file `.Count` bug, whitelist loaded once, directory-boundary
  path matching (`Program Files` no longer matches `Program Files2`), empty-folder cleanup respects retention.
- Cleanup categories aligned with scan (shader caches ×3, delivery optimization, LiveKernel, INetCache, …).

## [1.0.0] - 2026-12-17

### Added
- Initial release: `SKILL.md` workflow (inventory → tiered confirmation → dry-run → measured comparison),
  `scan.ps1` (read-only), `clean.ps1` (dry-run by default), `benchmark.ps1`, `whitelist.json`,
  safety checklist & never-delete references, `agents/openai.yaml`.
- Core rules from day one: no registry cleaning, no aggressive debloat, disable-don't-delete startup items,
  per-item uninstall confirmation with reinstall commands recorded.
