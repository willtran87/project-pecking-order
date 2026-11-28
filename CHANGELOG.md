# Changelog

Player- and contributor-facing changes, newest first. The detailed working log
is [progress.md](progress.md); older detail is in
[design/archive/PROGRESS_HISTORY.md](design/archive/PROGRESS_HISTORY.md).

## Unreleased: improvements round 2

### Players
- The active flock rule stays visible all shift as an icon beside the clock.
- "Skip tutorial" on the title card (pre-selected once you have filed a
  campaign); the coach can still be replayed from Comfort & Controls.
- Comfort & Controls: "Pause for asides" (off = fewer interruptions), mono
  audio, and softened highs.
- The music steps back while a decision is open; the most frequent sounds vary
  slightly instead of repeating exactly.
- The ending names the files that could have closed instead, and a mixed
  campaign ledger gets its own coda.
- Playtest mode (`?playtest=1`) adds an optional three-question survey.

### Contributors
- The Web export is no longer committed; releases are built with
  `tools/release_web.ps1` and fetched with `tools/fetch_web_build.ps1`. Pages
  smoke-tests every deploy.
- More of `office.gd` moved into presenters (campaign orders, capacity, clock
  controls, dialogue); credit history became a typed `CreditLedgerState`;
  content tables moved into `default_content.tres`.
- New guards: architecture line budgets and rules, a script parse sweep, WCAG
  contrast, cue loudness, save fuzzing.

## 2026-11-28: review improvements (released as web-495e22ecbf)

### Players
- Chapter gating: the capital layer (facilities, build plan, staffing/cases
  shortcuts, Flockwatch Capital) now arrives on shift 4.
- Words before numbers: decision cards and the first purchase say FASTER,
  LESS STRAIN, FEWER CRACKS; exact figures are in tooltips and behind
  "Exact figures" in Comfort & Controls.
- Endings read the whole campaign's complicity ledger: contesting the
  ranking after a company-first campaign becomes "A Late Objection", and
  contradictory choices change the coda.
- HUD fixes: one notification lane, larger effect-chip text, cleaner speed and
  settings labels, rule picker no longer looks pre-selected.
- A "Preparing the office" loading screen with real progress.
- Fixes: delivery receipts show money and the restored Peck together; hens at
  the feed party now lean into the trough; the probation report fits phones
  at large text; compact-sponsor hens keep their marker.

### Contributors
- `tools/run_tests.ps1`: parallel, tag-aware test runner with a burn-down
  `tests/known_failures.txt`. CI runs the full native suite in shards.
- README rewritten for players; detailed spec moved to
  `design/FEATURES.md`, test commands to `design/TESTING.md`, contributor
  guide in `design/ARCHITECTURE.md`.
- Design docs moved from `docs/` (the Pages root) to `design/`.
- `web/public/game` is no longer committed; it is synced from `docs/`.
- `.blend` and art-source PNGs tracked with Git LFS.
- Release-asset Pages deployment workflow (`.github/workflows/pages.yml`).

## 2026-11 — Performance and CI
- Stripped custom Web runtime, lossy NPC portraits, cheaper per-tick snapshots.
- Master CI green again after re-recording campaign balance ledgers.

## 2026-09 — Readability, pacing and presentation
- Shift clock and action pacing (two-minute work beats, 1×/3×/10×).
- Compact readability passes: two-row HUD, selected-hen cubicle cutaway,
  44 px touch targets, portrait guidance.
- First-two-shift clarity, reward-camera handoff, office performance pass.

## 2026-08 — Game-loop completion
- Guided Fast/Safe/Flock strategies, Active Playbook, rewarding-loop and
  mastery/replay passes, challenge contracts.

## 2026-07 — Economy and release hardening
- Farm Treasury, facilities, Farm Mutual contracts, campus expansion.
- Physical-release evidence pipeline and beta release gate.
