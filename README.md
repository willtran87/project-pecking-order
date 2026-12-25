# Pecking Order

An idle game about running a downtown office full of chickens. Hens lay eggs at their desks all day. At 5:00 the farmer drives in to collect. If you are short, you make up the difference in chickens.

**[Play it in your browser](https://willtran87.github.io/project-pecking-order/)**. There is nothing to install, and your office is saved in that browser. After the first visit it also opens without a connection. It has been played through in Chrome, in Firefox and in the engine behind Safari. It has a layout for phones, not yet tested on a real one.

![The title screen: the player's own office at sunset, with the farmer's red truck parked outside and 4 of 24 service awards earned](media/title.jpg)

Built with [three.js](https://threejs.org) and [Blender](https://www.blender.org). Everything in it, the music included, was made for this game, apart from the two typefaces.

## How it plays

New players first watch a 50 second opening: Mabel's first day, and everyone else's last. It can be skipped at any point, and watched again from the title screen.

![The opening: the farmer points at his truck and seven hens file past, watched by Mabel from her desk](media/opening.jpg)

- **Eggs are both your money and your debt.** Spend them on hens, promotions, departments and equipment. Whatever is left in the egg tank at 5:00 has to cover the farmer's target.
- **The shop tells you the risk.** Each purchase says whether it pays for itself today, or how short it would leave you. Hold a button to keep buying: it stops while there is still a little to spare.
- **Falling short costs hens.** You choose who goes, in the list or by tapping them at their desks: many juniors, or a few seniors. The farmer always leaves you one.
- **Meeting the target raises the next one,** up to about what the office can lay in a day. It also builds a streak that makes everyone lay more.
- **Records keeps the last 14 days.** It shows how each one stood at 5:00, who lays the most, and who left with the farmer. It also has six goals for the office you are in, from ten targets in a row to everybody at the top rank.
- **Service awards are for good.** There are 24, from the first target met to things you will not see coming. They stay with you through every move, and even if you open a new office.
- **Some hens are not like the others.** About one in three has something about her: a fast learner, a loud voice, the farmer's favourite. It changes whether you promote her, where she sits and whether you would hand her over. Right-click a hen, or hold a finger on her, to open her file. You can change her name there.
- **Every few days somebody sends a memo.** A rival wants to hire one of your best away, somebody has a birthday, the farmer fancies a bet. Neither answer is plainly right, and nothing happens if you leave it.
- **Leaving is safe.** You never lose a hen while you are away. The clock stops, and the flock lays at half speed for up to two hours.
- **One hen can run the place.** Make her office manager, and when you are out for longer she works real days, up to eight hours of them. If she is ever short, the farmer sits down and waits for you.
- **Then you move to a bigger office.** You choose three hens to take. The farmer gets the rest. There are six offices, each with a new rank at the top, its own rule and equipment you have not seen before, and the last one ends the story.
- **Your office is kept in the browser.** It is saved every few seconds. **Save file** in the menu makes a copy to keep, or to open on another computer.
- **The tab keeps you posted.** With another window in front, the browser's tab says what time it is and whether the target is covered. Behind another tab, it says what the flock has laid without you.

| Before 5:00 | At 5:00 |
|---|---|
| ![Late afternoon, with the target covered and the farmer's truck pulling up outside](media/evening.jpg) | ![The farmer waiting while the player picks which hens to hand over](media/farmer.jpg) |
| The target is covered, but promoting Nell would leave you 554K short. | He is 12,833 eggs short, so somebody goes. The red rings are over whoever is picked. |

| Moving day | The night shift |
|---|---|
| ![Forty-five hens file into the farmer's truck past rows of empty desks, while three stay in their seats](media/moving.jpg) | ![The fifth office at night, lamps on, with 48 hens at work](media/night.jpg) |
| Three hens stay with you. The other 45 go with the farmer. | The fifth office opens at 9:00 at night. |

| A hen's file | While you were out |
|---|---|
| ![Henrietta's file: executive vice president, a fast learner, 119 days here, with choices to change her desk, her job or her name](media/file.jpg) | ![Hilda's report: 206 days worked, the farmer had his eggs every day, and nobody has gone](media/report.jpg) |
| Henrietta has been here since the first office. She learns fast, so promoting her costs less. | Nine hours away. Hilda, the manager, worked eight of them and lost nobody. |

![Head office with everything bought: a row of equipment along the north wall, a bronze hen and a putting green on the pavement, and a reserved space for the farmer's truck](media/head.jpg)

Head office, with everything in it. The space is reserved, so the farmer comes at 1:00 instead of noon. Only his truck is left to buy, and he says it is not for sale.

![Two hens in top hats playing table tennis with an egg, and two more talking by the water cooler](media/break.jpg)

The hens use what you buy. The table is the size it is, so every shot is a jump.

![A memo from Fox and Partners, who would like to hire Henrietta away for 17 million eggs](media/memo.jpg)

The office will be short at noon, and Fox and Partners would pay well for Henrietta.

| Records | Service awards |
|---|---|
| ![Records: how full the tank was at 5:00 on each of the last 14 days, and the goals for this office](media/records.jpg) | ![The service awards, 13 of 24, each with the office and the day it was earned](media/awards.jpg) |
| Every day against its target, and what is left to do here. | What has been earned, where and when. |

| On a computer | On a phone |
|---|---|
| <img src="media/office.jpg" width="560" alt="Four departments in the morning, the newest still nearly empty, with the shop on the right"> | <img src="media/phone.jpg" width="190" alt="The office a day later on a phone held upright, with the shop underneath and the farmer on the phone"> |

Drag to look around, scroll or pinch to zoom, tap a hen to hurry an egg or wake her. Arrow keys and `+`/`-` also move the camera, `H` hurries an egg, `1`, `2` and `3` turn to Flock, Office and Records, `Esc` pauses, and `M` turns the sound on or off. A controller works too: the stick or D-pad moves the outline, and How to play lists the rest of its buttons. Volume, picture quality, text size, how much moves and full screen are under Settings.

| With a controller | Settings |
|---|---|
| ![How to play, with a controller's buttons listed under the rules](media/controls.jpg) | ![Settings: sound, music, effects, picture, text, motion and full screen](media/settings.jpg) |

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
| `npm test` | Tests for the rules, the music, saved offices and settings, controllers, and the shop's pictures |
| `npm run balance` | Plays one office as six kinds of player, then nights with a manager, then all six offices. Takes a minute or two |
| `npm run memos` | Plays both answers to every memo and says how often each comes out ahead. Takes a minute |
| `npm run playtest -- <folder>` | Sums up the save files that players send back. [PLAYTEST.md](PLAYTEST.md) says what to ask them |
| `npm run build` | Type-check, then build to `site/` |
| `npm run models` | Rebuild every model from the scripts in `blender/`, in about a minute and a half (needs Blender 5) |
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
| [scripts/](scripts) | The commands above that are not Vite, and [offline.ts](scripts/offline.ts), which makes the built game open without a connection |
| [public/](public) | What is served as it is: the models, the icons, and the [licences](public/licences.txt) that Credits links to |
| [media/](media) | The pictures in these documents |
| [tests/](tests) | What `npm test` runs. [saves/](tests/saves) has real offices from older versions |
| [blender/](blender) | Model source, one script to a subject: [hens](blender/hens.py), [farmer and truck](blender/farmer.py), [office](blender/office.py), [what the later offices sell](blender/later.py), [building](blender/building.py), [street](blender/street.py). [build_kit.py](blender/build_kit.py) turns them into `public/models/kit.glb` and `pecking-order.blend` |
| [DESIGN.md](DESIGN.md) | What the game is trying to be, and what is not built yet |
| [PLAN.md](PLAN.md) | How it became a longer game: what was planned, what was built, and what is still untested |
| [PLAYTEST.md](PLAYTEST.md) | How to run a week with real players |

To change a model, edit its script in `blender/`, then run `npm run models` and `npm run pictures`. Edits made by hand in the `.blend` are overwritten by the next run.

## Put it live

Every pull request is tested and built by [checks.yml](.github/workflows/checks.yml). Merging does not change the live site. To do that, run the **Deploy Pages** workflow by hand, from the Actions tab or with:

```powershell
gh workflow run pages.yml --ref master
```

The version is the one in [package.json](package.json), and the game shows it under Credits. 1.0.0 went live on 25 December 2026.

## The Godot version

This repository used to hold a Godot deckbuilder with the same chickens. Its last commit is `7916cf5`.
