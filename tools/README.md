# Tools

Run everything from the repository root in PowerShell unless noted.

## Testing

| Tool | Purpose |
|---|---|
| `run_tests.ps1` | **Main entry point.** Runs native Godot tests in parallel shards, compares results against `tests/known_failures.txt`, and fails on new failures or on known failures that now pass. `-Tag fast\|slow\|ui\|visual\|...`, `-Name <test>`, `-Shards <n>`. |
| `run_godot_test_shard.ps1` | Runs one shard (`-Shard i -Modulo n`) or an explicit `-TestNames` list. Used by `run_tests.ps1` and CI. Writes `shard-summary.json`. |
| `run_godot_full_suite.ps1` | Legacy sequential full-suite runner. Prefer `run_tests.ps1`. |
| `update_test_speed_tags.py` | Re-derives fast/medium/slow tags in `tests/test_tags.json` from a full run's timings (`python tools/update_test_speed_tags.py output/tests`). |
| `rerecord_balance_ledgers.ps1` | Re-records `tests/fixtures/balance/challenge_ledgers.json` after an intentional tuning change, then re-runs the balance test. Review the JSON diff before committing. |
| `verify_beta_release.ps1` | Full beta release gate: native gate tests, web lint and rendered tests, production server, evidence contracts, release parity. `-SkipGodot` for the CI web job. |
| `write_release_readiness_report.ps1` | Writes the release readiness JSON consumed by the gate. |

## Web build and deployment

| Tool | Purpose |
|---|---|
| `build_web_runtime.ps1` | Builds the stripped custom Godot Web export template (emsdk + pinned Godot source, patch in `web-runtime/`). Slow; only needed when engine options change. |
| `prepare_web_startup.mjs` | Post-export step: patches the Emscripten glue for startup shader adoption and writes `index.startup-shaders.json.gz`. |
| `engine_startup_probe.gd/.tscn` | Minimal scene used to measure engine start-up. |
| `release_web.ps1` | **One-command release**: export, opening + gameplay shader capture, manifest, shader unit and real-pixel audits, beta gate, publish ([checklist](../design/RELEASING.md)). |
| `publish_web_build.ps1` | Packages `docs/` and creates a `web-<sha>` GitHub Release; `.github/workflows/pages.yml` deploys it and smoke-tests the live site (`web/tests/live-smoke.mjs`). |
| `fetch_web_build.ps1` | Downloads and hash-checks the newest (or a given) `web-*` release into `docs/`. The export is not committed. |
| `../web/scripts/sync-game.mjs` | Copies the export from `docs/` into `web/public/game` (runs before `npm run dev/build/start`). |

## Housekeeping

| Tool | Purpose |
|---|---|
| `clean_output.ps1` | Lists (or with `-Apply` deletes) `output/` entries older than `-Days`. |

## Profiling (`profile_*.gd`)

Headless micro-benchmarks. Run with
`godot --headless --path . --script tools/profile_<name>.gd`. Each prints timings.

| Script | Measures |
|---|---|
| `profile_runtime_snapshot.gd` | `DepartmentSimulation.snapshot()` cost |
| `profile_runtime_projections.gd` | Read-model projection bundle cost |
| `profile_office_live_frames.gd` | Per-frame cost of the live office at each speed |
| `profile_office_load.gd`, `profile_office_scene.gd` | Office scene load / build time |
| `profile_office_presentation.gd` | Presentation-layer refresh cost |
| `profile_campaign_checkpoint.gd` | Save/checkpoint serialization cost |
| `profile_procedural_meshes.gd` | Procedural mesh generation |
| `profile_delivery_chips.gd`, `profile_fund_counter.gd`, `profile_grading_receipts.gd` | HUD chip/counter/receipt pools |
| `profile_egg_vfx.gd`, `profile_egg_arrival_feedback.gd`, `profile_routed_egg_animation.gd` | Egg effects and animation |

## Asset pipelines

| Tool | Purpose |
|---|---|
| `bake_office_surfaces.gd`, `bake_office_feedback.gd` | Bake office surface and feedback assets |
| `build_authored_score.py` | Deterministic pipeline for the authored music score in `assets/audio/authored_score/` |
| `blender/` | Blender scripts (`blender --background --python tools/blender/<script>.py`): chicken employee, predator fox, feed-party station, workstation optimize/polish, mesh inspection/repair, renders, and the Blender MCP launcher |

## Release and playtest evidence

| Tool | Purpose |
|---|---|
| `new_usability_playtest_session_kit.ps1`, `new_usability_playtest_evidence.ps1` | Create a usability playtest kit / evidence record from `design/usability-playtest-evidence.template.json` |
| `register_usability_playtest_session.ps1`, `usability_playtest_bundle.ps1` | Register a completed session / bundle evidence |
| `verify_usability_playtest_evidence.ps1`, `verify_usability_playtest_handoff.ps1` | Validate usability evidence and handoff |
| `new_physical_release_session_kit.ps1`, `new_physical_release_evidence.ps1` | Physical-device release session kit / evidence record |
| `register_physical_release_session.ps1`, `register_physical_session_bundle.ps1`, `physical_release_bundle.ps1` | Register and bundle physical sessions |
| `verify_physical_release_evidence.ps1`, `verify_physical_release_handoff.ps1` | Validate physical evidence and handoff |
| `playtest_telemetry_report.mjs` | Summarizes playtest receipts: milestones, drop-off, the agreed bars and the optional survey ([plan](../design/PLAYTEST_PLAN.md)) |
