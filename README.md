# Pecking Order

An idle game about running a downtown office full of chickens. Hens lay eggs at their desks all day. At 5:00 the farmer drives in to collect. If you are short, you make up the difference in chickens.

Built with [three.js](https://threejs.org) and [Blender](https://www.blender.org). This is a prototype.

![The office at 5:00, with the farmer waiting](media/farmer.jpg)

## Run it

Needs Node 24 or newer.

```powershell
npm install
npm run dev
```

Then open http://localhost:5188. Add `?speed=8` to run the clock faster while developing, or `?coldopen` to see the game as a new player does, without touching your save.

| Command | What it does |
|---|---|
| `npm run dev` | Development server |
| `npm test` | Tests for the rules and the music |
| `npm run balance` | Plays 60 days as five kinds of player and prints how each fares |
| `npm run build` | Type-check, then build to `site/` |
| `npm run models` | Rebuild every model from `blender/build_kit.py` (needs Blender 5) |
| `npm run pictures` | Take the shop's pictures of those models again (needs Chrome or Edge) |

## How it plays

New players first watch a 50 second opening: Mabel's first day, and everyone else's last. It can be skipped at any point, and watched again from the title screen.

- **Eggs are both your money and your debt.** Spend them on hens, promotions, departments and equipment. Whatever is left in the egg tank at 5:00 has to cover the farmer's target.
- **The shop tells you the risk.** Each purchase says whether it pays for itself today, or how short it would leave you.
- **Falling short costs hens.** You choose who goes, in the list or by tapping them at their desks: many juniors, or a few seniors. The farmer always leaves you one.
- **Meeting the target raises the next one,** up to about what the office can lay in a day. It also builds a streak that makes everyone lay more.
- **Records keeps the last 14 days.** It shows how each one stood at 5:00, who lays the most, and who left with the farmer.
- **Leaving is safe.** The clock stops while the game is closed or in the background. The flock lays at half speed for up to two hours, and those eggs arrive after the farmer's next visit.

Drag to look around, scroll or pinch to zoom, tap a hen to hurry an egg or wake her. Arrow keys and `+`/`-` also move the camera, `Esc` pauses, and `M` turns the sound on or off. Volume, picture quality and full screen are under Settings.

## Where things are

| Path | Contents |
|---|---|
| [src/sim/](src/sim) | The rules, with no rendering. [balance.ts](src/sim/balance.ts) holds every number |
| [src/scene/](src/scene) | The 3D office. Reads the rules' state and events, never changes them |
| [src/music/](src/music) | The band. [tunes.ts](src/music/tunes.ts) is the sheet music, [voices.ts](src/music/voices.ts) the instruments |
| [src/ui/](src/ui) | The HUD, in plain DOM and CSS |
| [blender/](blender) | Model source. [build_kit.py](blender/build_kit.py) generates `public/models/kit.glb` and `pecking-order.blend` |
| [DESIGN.md](DESIGN.md) | What the game is trying to be, and what is not built yet |

To change a model, edit `blender/build_kit.py`, then run `npm run models` and `npm run pictures`. Edits made by hand in the `.blend` are overwritten by the next run.

## The Godot version

This repository used to hold a Godot deckbuilder with the same chickens. Its last commit is `7916cf5`.
