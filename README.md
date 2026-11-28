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

Controls, comfort settings and a glossary are in the
[player guide](design/PLAYER_GUIDE.md). The short version: **Space** pauses,
**1/2/3** set speed, **E** Priority Pecks, **V** opens Flockwatch, **H** (hold)
explains what you are looking at, **F10** opens Comfort & Controls.

## Accessibility

Supported: keyboard and gamepad routes for floor actions, decisions and menus, rebindable keys, 100-150% interface
scale, high contrast, a colour-blind-safe palette with redundant symbols,
reduced motion, per-channel audio, lenient Priority Peck timing, plain-word or
exact-number decision cards, and screen-reader announcements on the Web build.
Text and theme colours are tested against WCAG AA contrast.

Known gaps: the game has not yet been tested with a screen reader (NVDA,
VoiceOver) or on physical phones and tablets; announcements can be long; the
3D office itself is visual-only. Reports are welcome as issues.

## Development

| Task | Command |
|---|---|
| Run every native test (parallel shards, known-failure aware) | `./tools/run_tests.ps1` |
| Run a fast subset | `./tools/run_tests.ps1 -Tag fast` |
| Run one test | `./tools/run_tests.ps1 -Name campaign_save_store_test` |
| Web wrapper dev server | `cd web; npm install; npm run dev` |
| Full beta release gate | `./tools/verify_beta_release.ps1` |
| Release the Web build | `./tools/release_web.ps1` ([checklist](design/RELEASING.md)) |

- [Feature specification](design/FEATURES.md): exact rules and numbers for every system
- [Architecture & contributor guide](design/ARCHITECTURE.md): where simulation authority lives, how to add a save field or facility
- [Testing & validation](design/TESTING.md): individual test commands and browser audits
- [Economy terms](design/EXPANSION_ECONOMY.md) · [Beta readiness](design/BETA_READINESS.md) · [Playtest card](design/FIRST_SHIFT_PLAYTEST_CARD.md)
- [Contributing](CONTRIBUTING.md) · [Player guide](design/PLAYER_GUIDE.md) · [Releasing](design/RELEASING.md)
- [Changelog](CHANGELOG.md) · [Progress log](progress.md) · [Tool index](tools/README.md)
- Design history: [design/archive/](design/archive/)
