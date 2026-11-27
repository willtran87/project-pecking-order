# Pecking Order

**A darkly comic management game about chickens processing insurance claims in a corporate coop.** Hens peck at screens and lay eggs as deliverables. You are the newly promoted rooster who routes their work, protects (or spends) their wellbeing, and survives a five-shift probation. Then the farmer collects the eggs and presents them as proof of his leadership.

The question isn't *can you hit quota?* It's *what will hitting quota turn you into?*

**[▶ Play in your browser](https://willtran87.github.io/project-pecking-order/)** (desktop Chrome, Edge or Firefox recommended; first load takes a few seconds while the office is prepared)

![The coop floor during the first shift](design/media/office-floor.png)

## How to play

1. **Pick the morning rule.** Every shift opens with a policy: throughput, shell quality or flock welfare.
2. **Route the work.** Select a hen and send her a claim tray. Hens are faster on trays that match their specialty.
3. **Watch the eggs.** Finished claims become eggs. Clean eggs pay; cracked eggs come back as rework.
4. **Make the hard call.** Incidents, petitions and the Day-4 restructuring force choices between the numbers and the flock.
5. **Face the review.** After five shifts the farmer decides whether you keep the badge, and your choices decide which ending you get: *Farmer's Favorite*, *Benevolent Rooster*, *Collective Bargaining*, or something worse.

Deeper systems (contracts, facilities, the campus, managers and the Senior Roost) unlock as the campaign goes on.

## Running locally

Open this directory in Godot 4.7 and run the project, or use:

```powershell
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64.exe" --path .
```

Keyboard shortcuts:

- `Space`: pause or resume
- `1`, `2`, `3`: select a decision card, annual Board Mandate, or Farm Mutual folder while its surface is open; otherwise normal, fast, and ultra speed
- `4`: advance safely at 10x until the next decision, shift review, or open Priority Peck window; press again to stop and restore the prior pace
- `Enter`: authorize the selected policy, incident response, annual Board Mandate, or disclosed Farm Mutual binder
- `N`: open or close the Farm Mutual rider drawer while contract planning is active
- `R`: restore Standard Terms for the selected Farm Mutual binder
- `D`: file the standard book instead of taking outside Farm Mutual work
- `C`: continue from the Farm Mutual Board after a binder or decline receipt is filed
- `E`: perform a Priority Peck for the focused eligible hen, or the recommended eligible hen from overview
- `P`: fund a feed party
- `O`: toggle overtime
- `V`: open or close the Flockwatch Ledger
- `Click`, `Tab`, `Esc`: inspect/select, move keyboard focus, or return through the current held reveal/planner to the office overview
- `F10`: open or close Comfort & Controls

The Comfort & Controls ledger persists separately from the campaign save. It provides independent Master, sound-effect, interface, corporate-music, and office-ambience levels; mute controls; system, reduced, or full motion; 100%, 125%, or 150% interface scale; high contrast; a color-blind-safe gameplay palette with redundant lane and egg-quality symbols; three visual-quality presets; standard, lenient, or extended Priority Peck timing; and a default-on focus-loss safety that pauses a live shift while another window or browser tab owns focus, then restores the exact prior clock speed only when no management surface owns the pause. Core floor actions plus camera pan and zoom can be rebound for keyboard or gamepad buttons, while pointer drag/wheel, touch drag/pinch, controller sticks, `F10`, and `Esc` remain safe built-in routes. On Web, validated preferences also use a fixed, size-bounded browser mirror so an immediate reload cannot outrun the virtual filesystem's asynchronous IndexedDB flush.

Default gamepad bindings mirror the floor controls: Start pauses, D-pad Left/Down/Right selects 1x/3x/10x speed, D-pad Up advances safely to the next moment, A performs Priority Peck, Y funds a Feed Party, X toggles overtime, Back opens Flockwatch, Right Bumper cycles hens, B returns to the office overview, and Guide opens Comfort & Controls. The simulation pauses while the settings ledger is open and preserves the previously focused control when it closes.

## Development

| Task | Command |
|---|---|
| Run every native test (parallel shards, known-failure aware) | `./tools/run_tests.ps1` |
| Run a fast subset | `./tools/run_tests.ps1 -Tag fast` |
| Run one test | `./tools/run_tests.ps1 -Name campaign_save_store_test` |
| Web wrapper dev server | `cd web; npm install; npm run dev` |
| Full beta release gate | `./tools/verify_beta_release.ps1` |

- [Feature specification](design/FEATURES.md): exact rules and numbers for every system
- [Architecture & contributor guide](design/ARCHITECTURE.md): where simulation authority lives, how to add a save field or facility
- [Testing & validation](design/TESTING.md): individual test commands and browser audits
- [Economy terms](design/EXPANSION_ECONOMY.md) · [Beta readiness](design/BETA_READINESS.md) · [Playtest card](design/FIRST_SHIFT_PLAYTEST_CARD.md)
- [Changelog](CHANGELOG.md) · [Progress log](progress.md) · [Tool index](tools/README.md)
- Design history: [design/archive/](design/archive/)
