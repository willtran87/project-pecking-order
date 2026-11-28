# Architecture & Contributor Guide

How the game is put together, where state lives, and the recipes for the most
common changes. Exact game rules are in [FEATURES.md](FEATURES.md).

## Layers

```
features/  (Nodes, scenes, UI, 3D)          presentation: reads snapshots, sends commands
   │  commands (method calls)     ▲ snapshot_changed / domain signals
   ▼                              │
core/simulation/DepartmentSimulation        authority: RefCounted, deterministic, headless
   ├─ *State helpers (campus, treasury, market desk, relations, playbook, ...)
   ├─ SimulationClock  (ticks per frame, batches publication)
   └─ SimulationSaveCodec (export / validate / migrate / restore)
core/campaign/   CampaignState, SeniorRoostState     multi-shift progression
core/persistence/ CampaignSaveStore, CheckpointCoordinator, CareerPortfolioStore
core/experience/ read-only guidance/projection helpers (pulse director, loop readability)
core/settings/   player preferences (separate file from the campaign save)
```

### Rules

1. **Only `core/` changes game state.** UI code calls a command on
   `DepartmentSimulation` (e.g. `set_worker_at_workstation`, `fund_feed_party`)
   and redraws from the next snapshot. Never write simulation fields from
   `features/`.
2. **The simulation is deterministic.** All randomness comes from the seeded
   RNGs created in `DepartmentSimulation`; never use `randi()`/`randf()` or
   wall-clock time in `core/simulation`.
3. **Snapshots are read models.** `snapshot()` builds a Dictionary for
   presentation. It is comparatively expensive: reuse the snapshot passed to
   `snapshot_changed` instead of calling `snapshot()` again in the same frame.
4. **No autoloads.** `features/office/office.tscn` (the main scene) composes
   everything. Pass dependencies explicitly.
5. **Typed GDScript.** `untyped_declaration` and `unsafe_method_access`
   warnings are enabled; keep new code fully typed.

### Main files (and their known debt)

| File | Role | Notes |
|---|---|---|
| `features/office/office.gd` | Composition root and most floor UI | ~18k lines. New features go in their own presenter/controller under `features/office/`, wired from `office.gd`, not into `office.gd` itself. Extracted so far: `office_settlement_feedback.gd`, `office_campaign_orders_presenter.gd`, `office_capacity_presenter.gd`, `office_clock_controls_presenter.gd`, `office_dialogue_coordinator.gd`, `office_status_toast_presenter.gd`, plus the older `office_*_presenter.gd` files. |
| `core/simulation/department_simulation.gd` | Simulation authority | ~14k lines. New subsystems get their own `*_state.gd` class that the simulation owns. `work_to_rule_state.gd` and `credit_ledger_state.gd` are the references: typed fields, a typed `Record`, its own snapshot, and `to_save_data()` / `validated()` for its save slice. |
| `core/simulation/balance/` | Balance and content data | `default_balance.tres` (`SimulationBalance`) holds the core balance numbers and economy tables; `default_content.tres` (`SimulationContent`) holds incidents, market contracts, petitions, claim resolutions, personnel actions and manager candidates. The simulation exposes both as read-only `UPPER_CASE` static vars. |
| `core/simulation/simulation_save_codec.gd` | Save export/restore/migrate | Friend class: reads simulation internals. Give new state classes their own save slice (see `WorkToRuleState`) and call it from the codec. |
| `features/office/office_preview_runner.gd` | Deterministic preview/fixture scenes | Writes simulation fields directly for staged screenshots; test-only. |

### Extracting a piece of `office.gd`

Presenters are `RefCounted` classes that take the `Office` in `_init` and
read/write its fields (`office.X`), so tests and diagnostics keep observing the
same values. Office keeps a thin wrapper for each entry point other code calls.
Move a contiguous block of functions at a time, re-run the editor bootstrap
(`godot --headless --path . --editor --quit`) to register the new class, and
run the tests that reference the moved functions.

## Recipe: tune the balance

1. Edit `core/simulation/balance/default_balance.tres` (Godot inspector, or as
   text). Values that are not yet in the file are still constants in
   `department_simulation.gd`; to move one, add an `@export` field to
   `simulation_balance.gd` and swap the constant for
   `static var NAME: <type> = BALANCE.name` (tables: `_read_only(BALANCE.name)`).
2. Run `./tools/rerecord_balance_ledgers.ps1` and review the ledger diff; it is
   the record of what the change did to a full campaign.
3. Run `./tools/run_tests.ps1 -Tag balance`.

## Recipe: add a saved field

1. Add the field to the owning state class (or `DepartmentSimulation`) with a
   typed default.
2. Bump `SAVE_STATE_VERSION` in `department_simulation.gd`.
3. `simulation_save_codec.gd`:
   - `export_save_state()`: write the field.
   - Register the step in `MIGRATION_STEP_METHODS`
     (`N-1: "_migrate_vN-1_to_vN"`) and write that function: it takes
     `(state, original_version)` and returns the migrated copy, or `{}` to
     reject. Steps v1–v29 are older and live in the `match` inside
     `_migrate_save_state()`; do not add to it.
   - `restore_save_state()`: validate type and range **before** mutating and
     `return _reject(<line>)` on anything invalid (saves fail closed, and
     `last_restore_rejection()` names the failing check). Top-level scalars
     read with `int()`/`float()` belong in `RESTORED_INTEGER_FIELDS` /
     `RESTORED_REAL_FIELDS`.
4. Generate a fixture for the new schema in `tests/fixtures/saves/`
   (`simulation_v<N>_<scenario>.json`; keep the older ones).
   `tests/save_migration_registry_test.gd` restores every fixture, checks the
   round trip and fails closed on corruption.
5. Add a round-trip case to `tests/simulation_persistence_test.gd` and, if
   campaign-level, `tests/campaign_save_store_test.gd`.
6. Run `./tools/run_tests.ps1 -Tag persistence`.

## Recipe: add a facility

1. Add its key to `FACILITY_ORDER` and its levels/costs/effects to
   `FACILITY_DEFINITIONS` in `department_simulation.gd`; put runtime logic in
   `facility_operations.gd` or a new `*_state.gd`.
2. Gate when it appears in `core/experience/feature_introduction.gd` so new
   players are not shown it before the chapter that introduces it.
3. Add the 3D visual as `features/office/<facility>_visual.gd`, driven only by
   snapshot data.
4. Add a save field (recipe above) for any new persistent state.
5. Add an economy test (`tests/*_economy_test.gd`) covering purchase, upkeep
   and the reserve preflight.

## Recipe: add dialogue

Lines live in `features/office/character_dialogue_catalog.gd`, keyed by
character and situation. Keep each situation's pool at five or more lines; the
catalog avoids repeating a recently shown line.

## Testing

- `./tools/run_tests.ps1` runs everything; `-Tag fast` for a quick loop.
- New failing tests must be fixed, not added to `tests/known_failures.txt`.
  The list exists only to burn down pre-existing failures.
- Prefer behavioural assertions (relationships, invariants, ranges) to frozen
  literals. When a golden value is unavoidable, keep it in one constant with a
  comment saying how to re-record it.

## Web build

`docs/` holds the committed Godot Web export (served by Pages today).
`web/` is a Vinext wrapper that serves the same export from
`web/public/game`, synced from `docs/` by `web/scripts/sync-game.mjs`. See
[tools/README.md](../tools/README.md) for export, startup-shader preparation
and the release-asset Pages deployment.
