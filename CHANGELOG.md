# Changelog

Player- and contributor-facing changes, newest first. The detailed working log
is [progress.md](progress.md); older detail is in
[design/archive/PROGRESS_HISTORY.md](design/archive/PROGRESS_HISTORY.md).

## Unreleased: review improvements

### Players
- Chapter-gated systems: advanced economy surfaces (treasury terms, facilities,
  campus, managers) appear only once the campaign introduces them.
- Plain-language consequences first; exact figures stay one toggle away
  ("Exact terms" in Comfort & Controls).
- Endings now draw on the whole campaign's complicity ledger, not only the
  Day-4 restructuring choice.
- HUD fixes: one notification lane, larger effect-chip text, cleaner speed and
  settings labels, rule picker no longer looks pre-selected.
- A "Preparing the office" loading screen with real progress.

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
