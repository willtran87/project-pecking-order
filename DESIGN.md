# Design

## The idea

You fill a barn with corporate chickens for a man who will always come to collect. The office is the score: every hen, desk and coffee machine you own is standing in it, and every hen you lose leaves an empty desk with her things in a box.

## The one decision

Eggs buy growth, and eggs pay Dale. Everything else exists to make that choice interesting:

- Spending early in the day compounds. Spending late is a gamble.
- The next target follows your output, so success never buys safety, only a bigger office.
- A missed target costs roughly the same share of the flock as the share you were short.

## Rules worth knowing before changing them

| Rule | Why |
|---|---|
| Hens hired or promoted today earn no extra credit with Dale | Otherwise you could turn eggs into credit at 4:59 |
| A missed target still leads to a target based on output | Otherwise missing on purpose every day keeps it near zero |
| Eggs laid while away arrive after the next visit | Otherwise closing the tab is a way to stall him |
| Nothing can be bought during a visit | The deadline has to mean something |
| Dale always leaves one hen | An idle game should never lock you out |

`npm run balance` checks these against five players. Careful play should miss almost nothing, greedy play should lose hens constantly but survive, and never buying should be safe for about ten days and then squeeze.

## Look

A 1970s farm co-operative that became an insurance office. Avocado, harvest gold, barn red, soft bevels, rounded birds.

- **Sunlight is the clock.** Morning light at 9:00, long red shadows at 5:00, lamps and headlights while Dale is there.
- **The truck is the deadline.** It drives along the top of the screen all day, then along the real road for the last 26 seconds.
- **Rank reads at a glance.** Colour, size, comb and one prop each: lanyard, eyeshade, glasses, headset, tie, top hat.
- **The hopper is the gauge.** The red ring is today's target.

## Voice

Plain and slightly too calm. The company never says anything bad has happened.

## Cold open

New players, and anyone who starts over, first watch 50 seconds of somebody else's last day. It teaches the whole game without a word of explanation: eggs fill the hopper, the sign counts down, Dale comes at 5:00, and he takes hens for what is missing.

- **It is the real game.** `sim/yesterday.ts` sets up an ordinary `Game`, and the rules decide who goes. Mabel is left because a hen hired that day covers nothing. `tests/yesterday.test.ts` fails if a balance change breaks that.
- **Only the office talks.** The sign, two name tags and the title card. No dialogue, no captions.
- **Nobody mentions it again.** The boxes are gone by morning and the seven hens are not in Records. Mabel is the only one who watches the road.
- **The first tap is Mabel.** Day 1 holds at 9:00 until the player taps her, even after a reload.
- **Skip is there from the first second.** With reduced motion the shots are the same but the camera holds still. Phones held upright have their own framing, so change `wide` and `tall` together.

While developing, open `/?coldopen` to play it again without touching your save.

## Not built yet

- A reason to start again: a prestige layer once all 48 desks are full
- Content past roughly two hours of careful play
- Hens with traits, so that who you hand over matters beyond rank
- Dale changing over time, or anyone else visiting (the fox from the old game is an obvious candidate)
- Testing on real phones and with a screen reader
