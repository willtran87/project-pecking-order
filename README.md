# Pecking Order

**A darkly comic turn-based deckbuilder and coop-management roguelike about chickens processing insurance claims in a corporate coop.** Hens peck at screens and lay eggs as deliverables while the Rotisserie Tribute quota climbs every shift. Draft claim cards, stack PTS and Mult synergies, manage stress with Coffee Pots and Break Couch rotations, collect desk Relics and Executive Memos, and survive through Shift 9's Boss Audit—or push into Endless Overtime.

The question isn't *can you hit quota?* It's *who gets sent to the Rotisserie when you come up short?*

**[▶ Play in your browser](https://willtran87.github.io/project-pecking-order/)** (desktop Chrome, Edge or Firefox recommended; first load takes a few seconds while the office is prepared)

![The coop floor during a shift](design/media/office-floor.png)

## How to play

1. **Choose a starter deck.** Open a run with a specialized coop dossier (Standard Flock, Caffeinated Crunch, Golden Egg Syndicate, or Union Floor) and 4–6 active perches.
2. **Assign claims & ring the Work Bell.** Each shift gives you **5 Work Bells**. Route claim cards from your hand onto matching hen specialties, use Break Couch or Coffee Pot charges to keep stress down, and ring the bell to resolve deliverables into **PTS × Mult**.
3. **Survive the Rotisserie Tribute.** Clear each shift's Quota before the final bell. Falling short forces a Rotisserie Tribute sacrifice—unless a Spare Voucher or relic saves your flock.
4. **Draft upgrades between shifts.** Spend Corn on **Desk Relics**, **Executive Memos**, **Perch Upgrades**, and **Claim Card Packs** in the Supply Closet, and fend off mid-shift Fox Raids.
5. **Beat the Shift 9 Boss Audit.** Clear all 9 shifts (including Boss Modifiers on Shifts 3, 6, and 9) to win the run, or continue into **Endless Overtime**.

## Running locally

Open this directory in Godot 4.7 and run the project, or use:

```powershell
& "$env:LOCALAPPDATA\Programs\Godot\4.7\Godot_v4.7-stable_win64.exe" --path .
```

Controls and comfort settings are available in-game via **Settings [F10]** and the **? Rules** modal on the Tribute HUD. Key shortcuts: **Space / Enter** rings the Work Bell, **1–5** select hand cards, **Tab** cycles hens, **F** brews coffee, **G** calls a Fox Bouncer during raids, and **F10** opens Settings & Controls.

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
| Run one test | `./tools/run_tests.ps1 -Name tribute_roguelike_test` |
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
