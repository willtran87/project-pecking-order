# Pecking Order

An idle game about running a downtown office full of chickens. Hens lay eggs at their desks all day. At 5:00 the farmer drives in to collect. If you are short, you make up the difference in chickens.

**[Play it in your browser](https://willtran87.github.io/project-pecking-order/)**. There is nothing to install, and your office is saved in that browser. It has a layout for phones, not yet tested on a real one.

![The title screen: the player's own office at sunset, with the farmer's red truck parked outside](media/title.jpg)

Built with [three.js](https://threejs.org) and [Blender](https://www.blender.org). This is a prototype.

## How it plays

New players first watch a 50 second opening: Mabel's first day, and everyone else's last. It can be skipped at any point, and watched again from the title screen.

![The opening: the farmer points at his truck and seven hens file past, watched by Mabel from her desk](media/opening.jpg)

- **Eggs are both your money and your debt.** Spend them on hens, promotions, departments and equipment. Whatever is left in the egg tank at 5:00 has to cover the farmer's target.
- **The shop tells you the risk.** Each purchase says whether it pays for itself today, or how short it would leave you.
- **Falling short costs hens.** You choose who goes, in the list or by tapping them at their desks: many juniors, or a few seniors. The farmer always leaves you one.
- **Meeting the target raises the next one,** up to about what the office can lay in a day. It also builds a streak that makes everyone lay more.
- **Records keeps the last 14 days.** It shows how each one stood at 5:00, who lays the most, and who left with the farmer.
- **Leaving is safe.** The clock stops while the game is closed or in the background, or the computer is asleep. The flock lays at half speed for up to two hours, and those eggs arrive after the farmer's next visit.
- **Your office is kept in the browser.** It is saved every few seconds. **Save file** in the menu makes a copy to keep, or to open on another computer.

| Before 5:00 | At 5:00 |
|---|---|
| ![Late afternoon, with the target covered and the farmer's truck pulling in](media/evening.jpg) | ![The farmer waiting while the player picks which hens to hand over](media/farmer.jpg) |
| The target is covered, but either promotion would leave you short. | He is 3,060 eggs short, so somebody goes. The red rings are over whoever is picked. |

| On a computer | On a phone |
|---|---|
| <img src="media/office.jpg" width="560" alt="Three departments at work in the morning, with the shop on the right"> | <img src="media/phone.jpg" width="190" alt="The same office on a phone held upright, with the shop underneath and the farmer on the phone"> |

Drag to look around, scroll or pinch to zoom, tap a hen to hurry an egg or wake her. Arrow keys and `+`/`-` also move the camera, `Esc` pauses, and `M` turns the sound on or off. Volume, picture quality and full screen are under Settings.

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
| `npm test` | Tests for the rules, the music, saved offices and settings, and the shop's pictures |
| `npm run balance` | Plays 60 days as five kinds of player and prints how each fares. `npm run balance -- 160` plays longer |
| `npm run build` | Type-check, then build to `site/` |
| `npm run models` | Rebuild every model from `blender/build_kit.py` (needs Blender 5) |
| `npm run pictures` | Take the shop's pictures of those models again (needs Chrome or Edge) |

## Where things are

| Path | Contents |
|---|---|
| [src/sim/](src/sim) | The rules, with no rendering. [balance.ts](src/sim/balance.ts) holds every number |
| [src/scene/](src/scene) | The 3D office. Reads the rules' state and events, never changes them |
| [src/music/](src/music) | The band. [tunes.ts](src/music/tunes.ts) is the sheet music, [voices.ts](src/music/voices.ts) the instruments |
| [src/ui/](src/ui) | The HUD and menus, in plain DOM and CSS |
| [src/main.ts](src/main.ts) | Loading, the main loop, and coming and going |
| [src/save.ts](src/save.ts) | What the browser remembers. [saved.ts](src/sim/saved.ts) reads and upgrades offices from older versions |
| [scripts/](scripts) | The commands above that are not Vite |
| [tests/](tests) | What `npm test` runs. [saves/](tests/saves) has real offices from older versions |
| [blender/](blender) | Model source. [build_kit.py](blender/build_kit.py) generates `public/models/kit.glb` and `pecking-order.blend` |
| [DESIGN.md](DESIGN.md) | What the game is trying to be, and what is not built yet |
| [PLAN.md](PLAN.md) | How it could become a longer game, stage by stage |

To change a model, edit `blender/build_kit.py`, then run `npm run models` and `npm run pictures`. Edits made by hand in the `.blend` are overwritten by the next run.

## Put it live

Every pull request is tested and built by [checks.yml](.github/workflows/checks.yml). Merging does not change the live site. To do that, run the **Deploy Pages** workflow by hand, from the Actions tab or with:

```powershell
gh workflow run pages.yml --ref master
```

## The Godot version

This repository used to hold a Godot deckbuilder with the same chickens. Its last commit is `7916cf5`.
