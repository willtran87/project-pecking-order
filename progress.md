# Progress log

Newest first. Entries before 2026-11-19 are in
[design/archive/PROGRESS_HISTORY.md](design/archive/PROGRESS_HISTORY.md); user-facing
changes are summarised in [CHANGELOG.md](CHANGELOG.md).

## 2026-11-28 - Improvement list, round 2 (branch improvements-2)

Owner decisions: keep git history (no rewrite), several refactor slices rather than a full split, merge and deploy when green.

- **Repo & release.** Web export no longer committed; `tools/release_web.ps1` (export, opening + gameplay shader capture, audits, gate, publish), `tools/fetch_web_build.ps1` for CI and clones, Pages smoke-tests each deploy (`web/tests/live-smoke.mjs`). LF everywhere, `.editorconfig`, Dependabot, `tools/clean_output.ps1` (dry run; 0.7 GB reclaimable locally, not deleted).
- **Guards.** `architecture_guard_test` (line budgets that only ratchet down; determinism; no direct simulation writes from features), `script_parse_sweep_test`, `ui_contrast_test` (WCAG AA), `audio_cue_loudness_test`, `save_fuzz_test`, `snapshot_budget_test`. The fuzzer found restore crashes mid-mutation on wrong-typed booleans, RNG states, maps and manager ids; `SaveShapeGuards` rejects them first.
- **Players.** Active rule icon always visible; Skip tutorial; Pause for asides (fewer interruptions), mono audio, soften highs (preferences v12); music ducks during decisions; varied frequent cues; ending lists the files that could have closed and a both-ledgers coda; coach dismissal leaves a goal reminder; low-powered browsers start at Low quality; playtest mode (`?playtest=1`) survey.
- **Refactors.** `office.gd` 18.3k -> ~16.6k (campaign orders, capacity, clock controls, dialogue presenters); `CreditLedgerState` (typed, own save slice); content tables in `default_content.tres`; 10 dead private functions removed; 56 has_method/call workarounds became typed calls.
- **Docs.** Player guide, CONTRIBUTING, accessibility statement, playtest plan, HUD inventory, releasing checklist; progress log slimmed.
- **Not done:** human playtests, audio by ear, screen-reader and device sessions (tooling ready); retiring the legacy five-step coach; per-shift intro cards and in-game How to play; mid-shift decisions; string-length and terminology lint; save export/import; incremental snapshots; download splitting and a service worker; visual regression and pose renders (need a GPU runner); branch protection (owner setting); remaining office/simulation splits.

## 2026-11-27 - Open-items pass (known failures, refactors, release)

- **Known failures: 18 -> 0.** Full native suite 304/304; `tests/known_failures.txt` is empty. Real bugs fixed on the way: the delivery receipt was blocked by the simulation's plainer notice; coach dismissal held the toast lane; same-kind receipts queued instead of replacing; sponsor markers hid for hens in training and in the glance dossier; the quota refresh overwrote the payoff counter; the probation report overflowed 390px at 150% and ran past 900px at 1280; feed-party pecking leaned away from the trough (model faces +Z, verified by render); static batches double-submitted shadows; essential guidance did not collapse the route-first coach. Stale tests were updated where copy changed intentionally, and failure messages now print observed values.
- **office.gd split (slice).** `office_settlement_feedback.gd` takes the Fund counter and settlement chip pools (49 functions, ~1,520 lines; office.gd 19.7k -> 18.3k) behind 20 delegating wrappers.
- **Typed state (slice).** `WorkToRuleState` (typed fields + `Record` class) owns work-to-rule rules, snapshot and its own validated save slice; save keys unchanged; `work_to_rule_state_test`.
- **Tuning data.** `core/simulation/balance/default_balance.tres` (`SimulationBalance`) holds 37 balance knobs and 9 economy tables; the simulation reads them as deep-frozen static vars; `simulation_balance_data_test`; balance ledgers unchanged.
- **Hygiene.** `*.import text eol=lf` ends phantom import diffs; `design/.gdignore`.
- **Release.** Fresh Web export with startup-shader capture: 61/61/60 programs incl. 5 gameplay programs (balanced/high/low). Startup-shader unit tests 15/15, browser audit (prepared/high/low/fallbacks, real pixels) and the beta release gate pass.
- **Still open:** human playtests, audio by ear, screen-reader/device sessions; further office.gd/simulation splits and typed state following the same patterns (see design/ARCHITECTURE.md).

## 2026-11-27 - Review improvements (branch review-improvements, not pushed)

Worked through the graded review's improvement list. Decisions from the owner: forward-only git (no history rewrite), gate content rather than delete it, local branch only.

- **Save correctness.** Restore rejected valid checkpoints whose active playbook or relationship counters carried an earlier day (9 failing persistence tests); export now normalizes them and restore accepts earlier-day playbooks. A corrupted `"revenue_cents": "lots"` used to load as $0; scalars are now type-checked before mutation. Restoring a pending decision no longer grows an empty `petition` key. Every rejection records its codec line (`last_restore_rejection()`). v30+ migrations use a step registry; `tests/fixtures/saves/` + `save_migration_registry_test` cover fixtures, round trips and corruption.
- **Tests & CI.** `tools/run_tests.ps1` (parallel, tags, known-failure burn-down); CI runs all native tests in 8 shards against `tests/known_failures.txt` (19 → 18 entries). New `simulation_seed_sweep_test` (12 seeds × 2 shifts, invariants) and `ledger_aware_ending_test`. Balance ledgers moved to a golden JSON with `tools/rerecord_balance_ledgers.ps1`.
- **Performance.** Exact `snapshot()` ~43 ms → ~22 ms via a per-pass memo of the money derivations; duplicate snapshot builds removed from decision/capital handlers (opening a decision card built six).
- **Design.** Capital layer moves to shift 4; "Exact figures" preference (schema v11) with words-first decision chips and first purchase; endings read the complicity ledger ("A Late Objection"); return asides rotate; playtest receipt records furthest shift and ending; `tools/playtest_telemetry_report.mjs` summarizes receipts.
- **Presentation.** One notification lane (`OfficeStatusToastPresenter`), 12px font floor, distinct focus ring vs selection, `1× HOLD` speed label, branded loading shell (`assets/web/shell.html`), wider opening framing, overhead rail cut away in the prelude, lighter intake scrim. Verified in a scratch Web export at 1280×720.
- **Repo & docs.** Design docs moved to `design/`; `web/public/game` no longer committed (synced from `docs/`); `.blend` and art sources in LFS; README rewritten for players with `design/FEATURES.md`, `TESTING.md`, `ARCHITECTURE.md`, `DESIGN.md`, `CHANGELOG.md`, `tools/README.md`; release-asset Pages workflow added but inactive.
- **Verification.** Full native suite 284/302 (the 18 failures are exactly `tests/known_failures.txt`; baseline was 271/299) and the beta release gate (`-SkipGodot`, Node 24) pass. The committed `docs/` export still carries the 2026-11-20 `.pck` (only `index.html` uses the new shell); a release export needs the usual export + startup-shader capture before publishing.
- **Not done (needs people or owner decisions):** five unfamiliar-player sessions, audio by ear, screen-reader and physical-device sessions; switching Pages to the Actions workflow; splitting `office.gd`/`department_simulation.gd` beyond the toast presenter; typed state classes; the remaining 18 known failures.

## 2026-11-20 - Performance pass (download size and per-tick cost)

- **Web runtime.** `tools/build_web_runtime.ps1` now disables the following engine parts. The game never uses any of them:
  - 2D physics and 2D/3D navigation, XR, and networking (ENet, multiplayer, WebSocket, WebRTC, UPnP).
  - Theora video, MP3, and runtime glTF/FBX loading.
  - The BMP, DDS, HDR, JPG, KTX, TGA and Basis Universal image codecs.
  - Camera, CSG, GridMap, noise, interactive music, JSON-RPC, mbedTLS, msdfgen, visual shaders, the fallback text server, Graphite, and the Jolt physics backend. The project uses the default GodotPhysics3D for hen picking rays.

  Kept: rendering, HarfBuzz/ICU text shaping, SVG, RegEx, Ogg/Vorbis and WebP. Remove a flag before using its feature. `index.wasm` dropped from 39.5 MB to 30.0 MB (gzip 10.1 MB to 7.5 MB). The patch check now tolerates CRLF checkouts.
- **Portraits.** The 16 NPC portraits now import as lossy WebP at quality 0.9, still capped at 512 px. In the pack they dropped from 2.73 MB to 0.80 MB, and `index.pck` from 12.2 MB to 10.3 MB. Compared with the previous lossless imports on visible pixels: 34–37 dB PSNR, with 99th-percentile channel error of at most 20/255. They are indistinguishable at display size; under a 2× zoom the feather texture is slightly softer. To revert, set `compress/mode=0` in their `.import` files.
- **Per-tick snapshot.** Measured with `tools/profile_office_live_frames.gd`:
  - `FlockRelationships` memoizes pair snapshots and clears the memo on every mutation. `relationship_rows` dropped from 2.4 ms to 0.24 ms.
  - The hire-projection base and the feed delta are computed once per read instead of once per hen, and `facility_effects()` once per snapshot.
  - The IT Coop and Rooster Operations visuals now cache emissive materials. They had been duplicating one material per pip on every refresh.
  - Cached tick snapshot: 9.5 ms to 5.9 ms. Facility storytelling refresh: 5.7 ms to 4.3 ms.
- **Not changed.** The Office `_process` loop measured about 0.1 ms per frame, and all idle per-frame nodes combined under 0.1 ms, so gating them was not worth the risk.
- **Verification.**
  - Full suite: 271 pass, the same set as before, with no new failures. `campaign_balance_playthrough` keeps the same 22 pre-existing failures.
  - A/B on the same machine: 204 s on this branch vs 224 s on master.
  - Startup shader manifest: 63/63/62 programs plus 7 gameplay programs (unchanged). The shader browser audit and the 15 frame-state/startup-shader unit tests pass, and a live browser check showed no console errors.

## 2026-11-19 - Review follow-up: scope, satire, architecture, hygiene

- **Progressive feature introduction** (`core/experience/feature_introduction.gd`). Probation shift 1 is the core loop only: route, Priority Peck, eggs, incidents and the closing credit memo. Shift 2 adds PLAN with Fast/Safe/Flock and the manager intervention. Shift 3 adds the remaining playbook kinds, Career Workshop, Flock Ties, Feed Party, overtime and the Ops/Capital/Records Flockwatch pages. This is presentation only (simulation rules are unchanged), Senior Roost is ungated, and `Office.progressive_feature_introduction = false` opts out. The shift-planning briefing names what is new.
- **Complicity ledger** (`core/experience/complicity_ledger.gd`, `DepartmentSimulation.complicity_ledger_snapshot()`). Derived without a save field from incident tones (danger/pressure = company, care = flock), credit memo styles, petition responses and the restructuring dossier (weighted double). Incident cards name the witness hen who pays for or is covered by each response, and the personal consequence is now meaningful (company: trust -6, grievance +6, stress +6, morale -4; flock: trust +5, grievance -4, stress -5, morale +3). Closing credit memos show the running tally, and the final review shows the verdict (COMPANY BIRD / FLOCK FIRST / BOTH LEDGERS) plus the recent choices that took a side.
- **Architecture.** `office.gd` went from 30.5k to about 19.7k lines and `department_simulation.gd` from 27.3k to about 14.2k, via RefCounted components:
  - office: `office_web_bridge`, `office_environment_builder`, `office_review_presenter`, `office_first_clutch_coach`, `office_pulse_presenter`, `office_decision_presenter`, `office_guidance_presenter`
  - simulation: `simulation_save_codec`, `market_contract_desk`, `facility_operations`, `playbook_authority`, `flock_relations_desk`
  - Externally used methods keep signature-identical delegators. Calls to delegated methods route through the owner so subclass overrides still dispatch.
  - Simulation components hold a WeakRef to avoid RefCounted cycles.
  - Members read across components carry explicit types; cross-class `:=` inference needs them.
- **Hygiene.** 35 superseded pass write-ups and pre-2026-09-13 progress entries moved to `design/archive/`. `*~RF*.TMP` is ignored.
- **Baseline before this work:** 29 of 296 tests were already failing on the checkpointed in-progress tree (listed in the session report). Several of them fail with nondeterministic messages between runs.
