# Contributing

## Setup

- **Godot 4.7** (stable, win64 console build for headless runs). The tools look
  for it at `%LOCALAPPDATA%\Programs\Godot\4.7\`; pass `-Godot <path>` otherwise.
- **Node 22 or newer** for the Web wrapper (`web/`) and browser audits.
- **Git LFS** for `.blend` files and art sources.
- After cloning, register script classes once:
  `godot --headless --path . --editor --quit`.
  Re-run it whenever you add a script with a new `class_name`.
- No Web export is committed. `./tools/fetch_web_build.ps1` downloads the
  latest released build into `docs/` if you need it for Web work.

## Everyday loop

| Task | Command |
|---|---|
| Fast tests | `./tools/run_tests.ps1 -Tag fast` |
| One test | `./tools/run_tests.ps1 -Name <test_name>` |
| Everything (what CI runs) | `./tools/run_tests.ps1` |
| Web wrapper dev server | `cd web; npm install; npm run dev` |

CI runs every native test in 8 shards plus the Web gate on each push and pull
request. A failing test must be fixed, not added to `tests/known_failures.txt`
(the list is empty and only shrinks).

## Rules of the codebase

Read [design/ARCHITECTURE.md](design/ARCHITECTURE.md) first. In short:

- Only `core/` changes game state; UI calls simulation commands.
- The simulation is deterministic: seeded RNGs only, no wall-clock state.
- New features get their own class; `office.gd` and the simulation have line
  budgets enforced by `tests/architecture_guard_test.gd`.
- Keep GDScript fully typed.
- Balance numbers live in `core/simulation/balance/default_balance.tres`.
- Prefer behavioural test assertions (relationships, ranges, presence) over
  frozen copy or literals.

## Commits and pull requests

- Small, focused commits with a message that says why.
- Line endings are LF (`.gitattributes`, `.editorconfig`).
- Releases: see [design/RELEASING.md](design/RELEASING.md).
