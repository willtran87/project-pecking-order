# The longer game

This was a proposal on 24 December 2026. All of it is now built except stage 5, a week with real players, which needs real players. Version 1.0.0 went live on 25 December 2026. [DESIGN.md](DESIGN.md) describes the game as it is. This file keeps what was planned, what came out differently, and what nobody knows yet.

The aim is a browser game that would not look out of place next to paid games on Steam. The name stays, and there is no plan to sell it.

## In short

| Question | Answer |
|---|---|
| How idle is it? | It can be left alone, but hens only ever leave in front of you |
| What automates it? | One of your own hens, promoted to office manager |
| Why start again? | You move to a new office, and take three hens with you. The farmer gets the rest |
| Why does it matter who goes? | About one hen in three has a trait that changes where she sits, whether you promote her and what she is worth at 5:00 |
| How long is it? | 9 to 12 hours of careful play across six offices, up from about three |

## Where each stage stands

| Stage | Done when | Result |
|---|---|---|
| 1. Safe saves | A save from today opens in every later version | Built. Nine real older saves are tested |
| 2. Manager | Eight hours away never costs a hen, in 20 seeds | Built, and tested on every run |
| 3. Traits | The best hens to hand over often differ from the lowest ranked | Built, and tested on every run |
| 4. The move | Leaving early and leaving late finish six offices within a fifth of each other | Built. Leaving late takes about 15% longer, over 12 seeds |
| 5. Real players | They can say who they kept and why | **Not done.** [PLAYTEST.md](PLAYTEST.md) has everything needed to run it |
| 6. Offices 3 to 6, the truck, the ending | The whole game holds up from start to finish | Built. It holds up for simulated players only |

**Stage 6 came before stage 5, against the plan's own advice.** Real players were meant to come first because offices 3 to 6 are the most work, and everything has been judged by simulated players. If the first two offices do not hold people, fix those before touching the rest.

## What came out differently

| Planned | Built | Why |
|---|---|---|
| Each share makes hens lay 10% more | 8% | The later offices went by too fast |
| 12 hens at the top rank, in every office | 12, 24, 32, 40, then 46 | With 12, a later office was over before its new rank was seen on many desks |
| The same ceiling on his target everywhere | 55 to 85% of Downtown's in later offices | Each office's rule takes something out of a day, and each new rank takes twice as long to pay for itself |
| 16 to 19 hours in all | 9 to 12 | Office 6 was the long one, and its last three hours were only waiting: everything was bought, and the truck was not. It sells more now, and the longest wait is 40 to 70 minutes |
| A night with the manager is worth 40 to 80 minutes | 11 to 14 minutes from day 15, 47 to 62 from day 25 | She never buys equipment, departments or roosters, and early on those are most of the growth |
| The same ten pieces of equipment in every office | Two new ones in each office after the first, and three in the last | Late in an office there was nothing left to buy. In each office one of them also eases its rule |
| Six policies | Eight: also Bulk order and Training budget | With six, the last move had two to choose from instead of three |

## How long it takes

Hours of play for a careful simulated player. Nights with the manager shorten them.

| You leave each office | Offices 1 to 5, each | Office 6 | All six |
|---|---|---|---|
| As soon as you can | 0.8 to 2.0 | 2.4 to 2.9 | 9.0 to 9.8 |
| When shares per hour peak | 1.1 to 2.0 | 2.3 to 2.9 | 9.6 to 9.9 |
| When nearly everything is bought | 1.1 to 3.0 | 1.8 to 2.9 | 10.6 to 11.9 |

Each row is three random seeds. A casual player with a manager takes 23 to 31 hours, and loses a hen at most. `npm run balance` prints all of this again. With other seeds the casual player is short once or twice, mostly in the first days of an office, before there is a manager.

## Not known yet

- **Whether anybody cares which hen they keep.** This is the question the whole plan rests on.
- **Whether the rule in each office is a change of rhythm or a nuisance,** above all the phones in office 3. Simulated players do not get annoyed.
- **Whether people find the manager, the files and the move by themselves.**
- **How a full later office runs on a phone.** It has only been tried in a desktop browser at phone size.

## Still needed for the quality bar

These were never part of this plan, and matter just as much:

- A screen reader test by somebody who uses one. What it should say is built, but only checked by reading what is sent to it
- Testing on real phones, older laptops and fast-refresh screens

Built since: separate volumes for music and effects, text size, playing entirely by keyboard, a check of the colours for colour-blind players, a fuss when somebody is the first to reach a rank, six goals for each office, service awards that are kept for good, a safer way to buy many things at once, a browser tab that says how the day is going, equipment of their own for offices 2 to 6, hens who use it on their breaks, a flock that watches when somebody is taken, memos that ask for a decision, names of your own for the hens, seven tunes instead of four, playing with a controller, playing without a connection, a setting for less motion, credits and licences, and a page that says what to do when the game cannot start or breaks.

A run of 17 hours at high speed, over three offices, found nothing that piles up: memory stays at about 12 MB.

It has been played by script, not by hand, in Chrome, Firefox and the engine Safari is built on (that one has no sound on Windows, so sound in Safari is untested), with simulated fingers at phone size, and on a processor slowed to a sixth, where the picture simplifies itself and the clock still keeps true time. Real phones, real controllers and people who use screen readers are still to come.

## Decided along the way

The plan left three questions open and assumed the first answer to each. The game is built that way.

1. **Does the farmer take everyone you leave behind?** Yes. It is darker, and it fits the opening film. The gentler version is that they stay on under somebody else.
2. **Does it end?** Yes, with the truck. The office stays open afterwards.
3. **Can the manager be taken?** No, so she is a safe place for a favourite.
