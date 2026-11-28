# Testing & Validation

Quick start: `./tools/run_tests.ps1` runs every native Godot test in parallel shards and compares against [tests/known_failures.txt](../tests/known_failures.txt). The sections below document individual commands and browser audits.

**Golden values.** The campaign balance test's challenge-contract ledgers live in `tests/fixtures/balance/challenge_ledgers.json`; re-record them with `./tools/rerecord_balance_ledgers.ps1` after an intentional tuning change. Save-format fixtures live in `tests/fixtures/saves/` (one per schema version). `simulation_seed_sweep_test.gd` checks invariants across many seeds instead of exact numbers; prefer that style for new tests.

**Guard tests** (all `fast`, run on every CI shard):

| Test | Guards |
|---|---|
| `architecture_guard_test` | Line budgets for `office.gd`, the simulation and the save codec (ratchet down only); no unseeded randomness or extra wall-clock reads in `core/simulation`; no direct simulation writes from `features/` |
| `script_parse_sweep_test` | Every script under `core/`, `features/` and `tools/` loads and compiles |
| `ui_contrast_test` | WCAG AA (4.5:1) for every theme text/background pair, standard and high contrast |
| `audio_cue_loudness_test` | No feedback cue clips; every cue sits within a band of the median loudness |
| `simulation_balance_data_test` | Balance and content data files are complete, read-only at runtime, and actually read |
| `save_fuzz_test` | 500 seeded corruptions of the v30 fixture either load and round-trip or reject without side effects |

**Timing-sensitive UI checks** should sample every frame or wait with a bounded
deadline rather than sleep a fixed time: CI runs eight shards in parallel and
frames arrive late under load.

**Live site:** `web/tests/live-smoke.mjs [url]` boots a deployed build headless and checks it loads, presents frames and logs no errors; the Pages workflow runs it after every deploy.

## Validation

The beta acceptance contract, hardware-only sign-off boundaries, and complete release command are documented in [Beta Readiness](BETA_READINESS.md). The latest twenty-item action/reward closure is mapped in [Tactile Reward Loop Resolution](archive/TACTILE_REWARD_LOOP_RESOLUTION.md), including tactical pause planning and the honest human-playtest boundary. The complete 30-item structural pass is documented in [Intuitive, Fun, and Rewarding Loop Resolution](archive/INTUITIVE_FUN_ENGAGEMENT_RESOLUTION.md), the 20-item low-text clarity/delight pass is mapped in [Clarity and Delight Resolution](archive/CLARITY_DELIGHT_RESOLUTION.md), the fifteen engagement upgrades are traced in [Reward Loop Expansion Resolution](archive/REWARD_LOOP_EXPANSION_RESOLUTION.md), the strategy consolidation is mapped in [Guided Strategy and Payoff Resolution](archive/GUIDED_STRATEGY_PAYOFF_RESOLUTION.md), and the latest 24 physical/intuitive surfaces are mapped in [Physical and Intuitive Loop Resolution](archive/PHYSICAL_INTUITIVE_LOOP_RESOLUTION.md). Run `./tools/verify_beta_release.ps1` from the repository root to verify representative native contracts, Web behavior and accessibility, lint, and exact Pages/localhost payload parity.

Run this focused contract check for Rooster Operations, IT Coop, Flock Relations, Flock Provisions, Harvest Credit, their Flockwatch/dossier surfaces, persistence, and modeled rooms:

```powershell
$godot = "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe"
& $godot --headless --path . --script tests/operations_economy_test.gd
& $godot --headless --path . --script tests/operations_persistence_test.gd
& $godot --headless --path . --script tests/facilities_ui_test.gd
& $godot --headless --path . --script tests/claim_routing_ui_test.gd
& $godot --headless --path . --script tests/rooster_operations_office_visual_test.gd
& $godot --headless --path . --script tests/it_coop_visual_test.gd
& $godot --headless --path . --script tests/flock_relations_economy_test.gd
& $godot --headless --path . --script tests/flock_relations_persistence_test.gd
& $godot --headless --path . --script tests/flock_relations_case_ui_test.gd
& $godot --headless --path . --script tests/flock_relations_office_visual_test.gd
& $godot --headless --path . --script tests/flock_relations_office_integration_test.gd
& $godot --headless --path . --script tests/feed_procurement_state_test.gd
& $godot --headless --path . --script tests/feed_procurement_economy_test.gd
& $godot --headless --path . --script tests/feed_procurement_persistence_test.gd
& $godot --headless --path . --script tests/feed_procurement_ui_test.gd
& $godot --headless --path . --script tests/feed_procurement_coop_visual_test.gd
& $godot --headless --path . --script tests/feed_procurement_office_integration_test.gd
& $godot --headless --path . --script tests/harvest_credit_state_test.gd
& $godot --headless --path . --script tests/harvest_credit_economy_test.gd
& $godot --headless --path . --script tests/harvest_credit_persistence_test.gd
& $godot --headless --path . --script tests/farmer_relations_gallery_ui_test.gd
& $godot --headless --path . --script tests/farmer_relations_gallery_visual_test.gd
& $godot --headless --path . --script tests/farmer_relations_gallery_office_integration_test.gd
```

Successful runs end with their matching `_PASSED` markers, including the Flock Relations, Feed Procurement, Harvest Credit, and Farmer Relations Gallery markers. The broader project suite remains listed below.

```powershell
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/simulation_smoke_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/presentation_smoke_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/office_layout_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/packing_annex_economy_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/packing_annex_office_integration_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/office_detail_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/visual_systems_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/egg_seating_regression_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/office_storytelling_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/office_atmosphere_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/office_signage_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/environmental_text_fit_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/environmental_signage_hierarchy_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/progression_system_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/management_loop_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/audio_feedback_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/decision_loop_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/decision_loop_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/claim_routing_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/claim_routing_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/egg_grading_feedback_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/campaign_state_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/campaign_save_store_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/senior_roost_state_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/senior_board_mandate_state_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/senior_roost_economy_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/senior_roost_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/senior_roost_integration_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/senior_roost_sponsorship_state_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/career_sponsorship_economy_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/career_sponsorship_persistence_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/career_sponsorship_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/career_sponsorship_integration_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/simulation_persistence_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/incident_docket_variety_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/personnel_career_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/staffing_economy_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/farm_treasury_state_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/farm_treasury_department_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/campaign_unlock_effects_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/probation_campaign_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/probation_campaign_integration_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/peck_assist_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/peck_assist_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/flock_restructuring_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/campaign_ending_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/campaign_score_receipt_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/shift_hen_highlight_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/first_clutch_coach_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/first_clutch_induction_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/living_clutch_storytelling_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/feedback_timing_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/chicken_lifecycle_pause_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/feedback_orchestra_integration_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/flock_petition_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/flock_petition_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/market_contract_economy_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/market_contract_shift_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/market_contract_persistence_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/market_contract_review_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/farm_mutual_contract_board_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/farm_mutual_contract_board_visual_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/facilities_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/service_coop_economy_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/service_coop_persistence_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/farm_mutual_service_coop_visual_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/farm_mutual_service_coop_office_integration_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/market_contract_season_clause_economy_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/market_contract_season_clause_persistence_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/farm_mutual_negotiation_room_visual_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/market_contract_negotiation_office_integration_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/wellness_training_economy_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/wellness_training_persistence_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/campus_portfolio_reveal_ui_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/campus_portfolio_reveal_office_integration_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/wellness_nest_visual_test.gd
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --script tests/training_roost_visual_test.gd
```

The authored Service Coop, Negotiation Room, negotiated board, Wellness Nest, Training Roost, Harvest Credit Gallery, Rooster Operations Office, IT Coop, Flock Relations Office, Flock Provisions Co-op, Farmgate Dispatch Depot, Capital Blueprint, commissioning reveal, and complete campuses can also be captured directly. These commands write focused PNGs under `captures/`, including the Depot's locked, survey, and three cumulative operating states, `dispatch_campus.png`, `capital_blueprint.png`, and `farmgate_commissioning_reveal.png`:

```powershell
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-service-coop
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-service-coop-ui
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-negotiation-room
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-negotiation-board-ui
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-expansion-overview
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-wellness-nest
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-training-roost
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-care-campus
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-farmer-relations-gallery
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-rooster-operations-office
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-rooster-operations-ui
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-it-coop
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-operations-campus
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-flock-relations
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-flock-provisions
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-governance-campus
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-farmgate-locked
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-farmgate-survey
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-farmgate-l1
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-farmgate-l2
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-farmgate-l3
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-dispatch-campus
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-capital-blueprint
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --path . -- --capture-commissioning-reveal
```

The project is organized by feature. Authoritative simulation state lives under `core/simulation`; 3D presentation and interface code live with their features.


## Browser Experience

The `web` directory contains a responsive frontend that mounts the Godot browser runtime directly into its game terminal. Its Vinext toolchain requires Node.js `>=22.13.0`.

Export the current game build:

```powershell
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64_console.exe" --headless --path . --export-release Web docs/index.html  # web/ copies it in via npm run sync:game
```

Then run the local frontend:

```powershell
Set-Location web
npm run dev
```

To verify the shell copy and quiet accessible operations narration:

```powershell
Set-Location web
npm run lint
npm test
```

For the release soak, install Chromium once and keep the local frontend running:

```powershell
Set-Location web
npx playwright install chromium
npm run audit:soak -- http://localhost:3000/?build=runtime-soak
```

The default soak performs four real camera, Flockwatch, Settings, checkpoint,
backup-download, validated restore, and Continue cycles. It fails on browser
errors, lost authoritative state, checkpoint failures, input stalls, diagnostic
growth, WebAssembly or JavaScript heap growth beyond budget, or accumulating
Godot/DOM objects, nodes, or event listeners. Duration and budgets can be
overridden with the documented `RUNTIME_SOAK_*` environment variables in
`web/tests/runtime-soak-audit.mjs`.

For the active-production progression gate, keep the frontend running and execute:

```powershell
Set-Location web
npm run audit:progression -- http://localhost:3000/?build=active-progression
```

The default gate completes two full 10x shifts through the real campaign UI. It
handles morning directives, timed incidents, farmer reviews, closing-credit
decisions, probation reports, the first milestone, and the Farm Mutual board;
then it compares matched running Day 1 and Day 3 samples. Frozen shift evidence
must contain real eggs and quota results, checkpoints must remain verified, and
Godot/DOM/JavaScript/WebAssembly growth must stay inside the documented
`ACTIVE_PROGRESSION_*` budgets. The headless result uses ANGLE SwiftShader, so
absolute GPU throughput is reported rather than claimed as physical-hardware proof.

For the complete five-shift probation endurance gate, run the cross-platform preset:

```powershell
Set-Location web
npm run audit:probation -- http://localhost:3000/?build=full-probation
```

This follows the same production UI through all five farmer reviews and the
authored pass/fail screen. It requires a final five-shift safeguard receipt,
advancing authoritative revisions, verified checkpoints, responsive frame
presentation, bounded staffed-model growth, and zero browser errors. A valid
failed probation is recorded as an honest terminal outcome rather than treated
as a timeout; the exact failed criteria remain in the audit report for balance
analysis. `ACTIVE_PROGRESSION_*` environment variables can still override the
preset when investigating a specific renderer or machine.

For the touch-first phone audit, keep the frontend running and execute:

```powershell
Set-Location web
npm run audit:touch -- http://localhost:3000/?build=touch-first-audit
```

This starts a new campaign through touch, performs a one-finger camera pan,
uses the dedicated touch zoom control, opens and closes Flockwatch and Settings,
rotates between 844x390 landscape and 390x844 portrait, captures both layouts,
and fails on browser errors, horizontal overflow, undersized targets, a visible
handbook during focused play, or camera input leaking behind a management panel.

For the configurable-camera gate, keep the frontend running and execute:

```powershell
Set-Location web
npm run audit:camera-controls -- http://localhost:3000/?build=camera-controls-audit
```

The audit completes the real opening briefing, retires the optional coach,
opens Settings, verifies all 18 semantic actions, changes Pan Right from its
`D / Right Arrow` defaults to `J`, and returns to the floor. It fails unless the
new binding is transactionally saved, `D` is inert, `J` reaches the camera, and
the browser remains error-free. Captures include the complete scrolled camera
binding grid and the resumed office.

For the color-vision accessibility gate, keep the frontend running and execute:

```powershell
Set-Location web
npm run audit:color-vision -- http://localhost:3000/?build=color-vision-audit
```

The audit selects the safe palette through the real keyboard-accessible Settings
control, captures the `[N]`, `[P]`, and `[A]` routing cues on the active floor,
reloads the browser, and fails unless the independent preference file restores
the exact mode without browser errors.

Open `http://localhost:3000`. The frontend reads the generated Godot manifest at runtime, so later game exports do not require manually updating bundle sizes.

For a repeatable responsive visual audit while the frontend is running:

```powershell
node tests/responsive_web_audit.mjs "http://localhost:3000/?build=responsive-audit" "captures/responsive-guided"
```

The audit captures 2560x1600, 1440x900, 390x844, and 844x390 layouts, records canvas geometry and `render_game_to_text`, and fails when the browser reports an error.
