# Design

## The idea

You fill an office with corporate chickens for a man who will always come to collect. The office is the score: every hen, desk and coffee machine you own is standing in it, and every hen you lose leaves an empty desk with her things in a box.

## The one decision

Eggs buy growth, and eggs pay the farmer. Everything else exists to make that choice interesting:

- Spending early in the day compounds. Spending late is a gamble.
- The next target follows your output, so success never buys safety, only a bigger office.
- A missed target costs roughly the same share of the flock as the share you were short.

Moving office asks the same question once for the whole flock: of everybody here, which three?

## Rules worth knowing before changing them

| Rule | Why |
|---|---|
| Hens hired or promoted today earn no extra credit with the farmer | Otherwise you could turn eggs into credit at 4:59 |
| A missed target still leads to a target based on output | Otherwise missing on purpose every day keeps it near zero |
| The target has a ceiling: 115% of a day's output, or 95% once there is nothing left to buy | It grows at least 12% a day. Without a ceiling it outran every full office, and around day 118 he took nearly everyone |
| Eggs laid while away arrive after the next visit | Otherwise closing the tab is a way to stall him |
| Nothing can be bought during a visit | The deadline has to mean something |
| The farmer always leaves one hen | An idle game should never lock you out |
| Hens only ever leave in front of the player | The game is about handing over chickens, so it must never do that behind your back. If the manager is short, he waits in his chair |
| On the manager's days he asks for at most 95% of a day's output | At 115% she was short within days, however hard she saved |
| Days change hands in the morning | Otherwise you let her run the day for the lower target and take it back at 4:59 |
| The manager lays nothing and cannot be taken | It has to cost something to keep somebody safe |
| No trait depends on the time of day | "Pays for itself today" assumes hens lay steadily |
| Shares grow with the cube root of eggs laid | With the square root, each office went by faster than the last |
| He asks for less in later offices | Each new rank takes twice as long to pay for itself as the one before |

`npm run balance` checks these against six players. Careful play should miss almost nothing, greedy play should lose hens constantly but survive, and never buying should be safe for about ten days and then squeeze. A manager is never short, and leaving an office early or late should finish all six within a fifth of each other.

## Six offices

| 1. Downtown | 2. Business park | 3. Call centre |
|---|---|---|
| ![Downtown: terrazzo, pale walls and strong carpets](media/office.jpg) | ![The business park: a lawn across the road, pale partitions and a reserved space for the truck](media/park.jpg) | ![The call centre: a car park behind, and a yellow receiver over every hen whose phone is ringing](media/calls.jpg) |

| 4. Open plan | 5. Night shift | 6. Head office |
|---|---|---|
| ![Open plan: a wooden floor and no partitions](media/plan.jpg) | ![The night shift: 48 hens at their desks under strip lights](media/night.jpg) | ![Head office with everything bought, from the switchboard to the bronze hen](media/head.jpg) |

| Office | What is different | New at the top | New in the shop |
|---|---|---|---|
| 1. Downtown | Nothing. This is the game as it always was | Vice president | The first ten |
| 2. Business park | He comes at noon and at 5:00, for half each time | Senior vice president | Reserved parking, public address system |
| 3. Call centre | Desk phones ring. Take the call for eggs, or that department works at half speed for 15 seconds | Executive vice president | Switchboard, wallboard |
| 4. Open plan | No partitions, so whatever reaches a department reaches the whole floor | President | White noise machine, table tennis table |
| 5. Night shift | 9:00 at night to 5:00 in the morning. Hens doze twice as often | Chair | Vending machine, floor polisher |
| 6. Head office | All of it at once, and his truck is for sale | Owner | Putting green, stock ticker, bronze hen |

- **Same floor, different building.** Every office has the same plan and 48 desks. `scene/places.ts` holds what changes: floor, carpets, walls, street, trees and light. Add an office there and in `sim/company.ts`.
- **Each office sells something that eases its own rule.** Reserved parking puts his first visit back to 1:00, the switchboard takes the calls you miss for half the eggs, the white noise machine keeps a loud hen to the desks beside her, and the vending machine keeps everybody awake longer. It costs enough that you have lived with the rule first. Anything that would do nothing in an office is not sold there.
- **The rest fill the end of an office.** Before them, the last hour or more was only waiting. What each one brings is worked out by asking the rules what the flock would lay with it (`Game.with`), so the shop and the hens can never disagree.
- **On moving day the ones you keep stay in their seats** while everybody else files past them. Nothing is said about it.
- **It ends with the truck.** He says it is not for sale. Once it is yours nobody comes at 5:00, and he has left his hat on the chair. The office stays open, with nothing due.

## Hens with traits

![A hen's personnel file: her rank, trait, desk, neighbours and what she has laid, and what can be changed](media/file.jpg)

About one hen in three has a trait, and keeps it for good. Each one has to change a decision: who goes up (fast learner, set in her ways), where she sits (good company, loud, light sleeper) or who goes (his favourite, hard to place, well liked). "Lays 5% more" would not.

- **Props mean rank, so a trait shows in how she sits.** The loud one throws her head back and flaps, the light sleeper sits bolt upright and keeps looking round. Her name tag has one word, her file has the rest, and she sounds a little different.
- **Loss leaves a mark.** When a hen goes, the one beside her keeps something of hers, on top of her own screen. Nobody mentions it.
- **A quiet department is one that has lost somebody well liked.** Its screens are dark until noon.

## Memos

![A memo from Fox and Partners about Henrietta, on a day that is going to be short](media/memo.jpg)

About every third day somebody wants an answer. It is the only thing in the game that asks you something other than what to buy.

| From | Asks | Yes means | It costs |
|---|---|---|---|
| Fox and Partners | May they hire one of your better hens away? | They pay for her | She leaves now |
| Perch Staffing | Will you take on somebody with experience and a catch? | A senior hen, cheaper than bringing one up | Eggs, and nearly always one of your juniors has to give up her desk |
| Training | One place left on a course | She has a trait for good | Eggs |
| A hen | Shall we all stop for cake? | Nobody dozes off for the rest of the day | Ten seconds of laying |
| A hen | It is about the noise | The loud one stops, and those near her sleep less | What she laid extra |
| Payroll | Shall everybody stay late? | Overtime eggs tomorrow | They doze off twice as often tomorrow |
| The farmer | More today, or less today? | The other way round tomorrow | |
| The farmer | A bet on what is in the tank at 5:00 | Half as much tomorrow if you win | A fifth more if you lose |

- **No never changes anything.** It is the first answer on the page, and a memo nobody reads lapses when he comes. So nobody loses a hen to something they did not notice. There are none on the manager's days or while you are away.
- **Neither answer may be plainly right.** Every sum is worked out from what a promotion costs here and now, because an offer that is fair on day 5 is a gift on day 50. `npm run memos` plays both answers out for four days, hundreds of times, and compares the two. Each should come out ahead in roughly a third to two thirds of cases. A player who agrees to everything but the fox finishes an office as fast as one who agrees to nothing.
- **What was agreed is over the day after.** `today` and `tomorrow` in the save hold the terms. The next target is worked out as if there had been none, or one good bet would make every day after it easier.
- **They come before noon,** so there is still a day in which to act on the answer.
- **She goes the other way.** Somebody who leaves for another job walks out of the door and down the street, not to the truck, and everybody watches. Records says where she went.
- **Hens can be given a name of your own.** It is in her file. No two may have the same one, or the farmer's list would make no sense.

The rules are in `sim/memos.ts` and `sim/game.ts`, the words in `ui/memo.ts`.

## Look

| 11:25 | 4:45 |
|---|---|
| ![The office in cool morning light](media/office.jpg) | ![The office under a red sunset, with its lamps on and the truck arriving](media/evening.jpg) |

A downtown insurance office, about 1990. Putty, slate, petrol, aluminium and glass, with muted cubicle fabric, soft bevels and rounded birds.

- **The farmer is the only farm thing in the building.** Red, straw and denim are his: the hat, the truck, the target ring, the phone he rings on, the chair kept for him. Keep the company cool and grey so that he always looks wrong in it.
- **One unit is 70 cm.** The building, the street, the vehicles and the farmer are life size, and the desks are cut down for hens. He is 1.95 m in his hat, about two and a half hens. The sizes and colours are in `blender/palette.py`.
- **Yolk yellow is eggs**, and so money. The company's own mark is an egg in bars.
- **Sunlight is the clock.** Morning light at 9:00, long red shadows at 5:00, then strip lights, headlights and lit windows across the city while the farmer is there.
- **The truck is the deadline.** It drives along the top of the screen all day, then along the real street for the last 26 seconds. Nothing else in the street moves.
- **Rank reads at a glance.** Colour, size, comb and one prop each: lanyard, eyeshade, glasses, headset, tie, top hat. The later ranks have a bowler and pearls, a fur collar, a stovepipe hat and a chain, then a chair with wings. The last rank, Owner, wears a straw hat. It is the only time anything of the farmer's is on somebody else, and it is on purpose.
- **You can see what she thinks of it.** Every hen has eyes that move, two lids to each, a beak that opens and a neck that stretches. She shuts her eyes to lay, beams when she is tapped, hired or promoted, and looks sideways when the truck is near and the tank is short. Traits show on the face before you open her file: the stubborn one scowls, the favourite is smug, the talker never shuts up. Eyes get there before the head does, and everybody blinks. `scene/faces.ts` has the moods.
- **The farmer has a face, and keeps it under his hat.** From the office camera there is a hat, a moustache and a straw. The film goes low enough to see the rest. He frowns when he counts and when he is short. When he is paid his eyebrows go up, and that is all you get.
- **Creases are painted in.** There are no textures on the models. `settle` in `blender/shapes.py` darkens every point that is tucked in against something, so feathers, joints and undersides read from across the room.
- **The tubes show the work.** Every egg goes from its hen to the tank by pneumatic tube, and a new department brings its own branch. They are standard issue, not an upgrade. They run low along the partitions and cross above the aisles, so from the office camera no hen's head is ever behind one. With all six departments open, three hens of 48 sit partly behind the clear glass of the main. `scene/tubes.ts` has the routes. The farmer does not use them: his eggs are thrown on the truck.
- **The egg tank is the gauge.** The red ring is today's target. The code calls it the hopper.
- **Nothing tall stands south or east of the office.** The player's camera is up there. `scene/city.ts` keeps those buildings for the cold open only.
- **Colour belongs to the departments.** Each has its own strong carpet and partitions. The floor, walls and furniture between them stay pale and quiet so the hens stand out.
- **Things touch the ground, and the city is out of focus.** `scene/lens.ts` adds contact shadows, soft focus and glow after the scene is drawn. It cost about 2 ms a frame at 1600 by 900 on an RTX 3090. `scene/pace.ts` drops it on machines that cannot keep up, and puts it back if that did not help. A machine that needed the simpler picture starts with it next time, and gets another try at the full one after a week.
- **The browser's tab is part of the office.** It says the time and whether the target is covered, to two figures so that it does not flicker. Behind another tab the day stands still, so there it says what the flock has laid, or that the manager is running things (`ui/heading.ts`).
- **It is meant to be left open.** `scene/frames.ts` holds the picture to about 60 frames a second on faster screens, half that while another window is in use, and a handful behind the pause menu.
- **Equipment works when nobody is looking.** The floor polisher leaves its dock by itself, gives the player first go at a golden egg, and gets there as the time runs out. It keeps to the aisles, and goes past no rooster (`scene/polisher.ts`). The wallboard shows real numbers, and the switchboard flashes while a phone rings. The bronze hen is the same model as the others, cast by `scene/still.ts`.
- **Hens take breaks.** Now and then one or two get up, use something the office has bought and sit down again, and somebody always tries a new thing first (`scene/breaks.ts`). It is only for show: they lay just as much. Nobody goes unless there is time to be back before the farmer comes, and nobody goes while the tank is short. A quick learner never goes at all. Once the truck is yours, they go far more often. With reduced motion, everybody stays put.
- **Everybody watches.** When hens are led away, the others turn to follow them, and the ones in the truck look back. Whoever sat beside one of them keeps glancing at the box on her desk until somebody new has it.
- **Desks are lived in.** An occupied desk has a program on its screen. After her first night a hen brings something from home: a cactus, a photo, a lamp, binders. So a bare desk with a hen at it is somebody hired today, who covers nothing at 5:00. An empty one is dark and bare. The wall clock tells the game's time.
- **In the shop, what you can afford comes forward.** Its row is lighter and its price is a yolk button with an egg on it. An egg on a tab means there is something in there you can buy now. What cannot be bought at any price sinks below what can.
- **Holding a button never gets you into trouble.** It buys about seven a second, and stops when one more would leave less than 5% over what he wants, unless that one pays for itself in time. Going further is one tap at a time. Enter works the same way. Somebody who taps the same thing three times in a row is told about it, once ever.
- **Nothing in the shop moves under a hand.** Rows change places only when no pointer, finger or keyboard focus is on them, or a second tap would buy something else. `ui/order.ts` has the rule.
- **Hens are people.** Whoever has just been hired or promoted has her name over her for two seconds. The first to reach a rank gets a chord, and her whole department hops. Records names the best layer and the one who has been there longest.
- **Records measures days against their targets.** Targets grow a thousandfold in a month, so the chart shows how full the tank was at 5:00 and never plain eggs.
- **Goals pay nothing.** Six of them in Records, worked out from the office as it stands (`sim/goals.ts`), so nothing about them is saved. They start again in every office.
- **Service awards pay nothing either, but they are kept.** 24 of them (`sim/awards.ts`), worked out from the office where possible and noticed as they happen where not. Each is written down with the office and the day. Five give away what is coming, so they are only listed as confidential until they are earned. An award that is also a goal is announced once, as the award.
- **One line of news at a time.** Two at once take turns, and on a phone they stand above the buttons, never on them. A new choice, such as the manager or the move, is announced once.
- **The red ring is what he wants.** One is round the tank. When he is short, one hangs over every hen picked for him, and goes with her to the truck. Hens can be picked at their desks as well as in the list. The opening film has no rings, because nobody chooses there.
- **The hens leave in single file,** all at one pace and nearest first, so that they do not walk through each other. Only a very big payment, near thirty hens, still bunches up. The camera starts at their desks and goes out with them. The film's walk past Mabel uses the same rule.
- **What needs no decision takes less room.** In the shop, things already in the office and promotions with nobody to promote are half height. Tapping something you own shows it to you.
- **A met target goes round the room.** Every hen hops in turn as the farmer drives off. With reduced motion they stay in their seats.

## Sound

The company has its music piped in, and it is what an office had in 1990: electric piano, fretless bass, bossa nova guitar, vibraphone, flute, and strings that are plainly not strings. Pleasant, competent, and played by nobody.

- **The office is the band.** With three hens it is a trio and somebody on the tune. Hi-hats, guitar, vibraphone fills and a second melody join as the desks fill, each at its own head count (`PARTS` in `music/arrange.ts`).
- **Every day has its own tune.** There are seven, each about as long as a working day, so a week goes by before one comes round again: Please Hold, Casual Friday, Carpet Tile, Out of Office, Overtime, Any Other Business and Minutes of the Last Meeting. Each office starts one further on than the last, which gives the night shift Overtime on its first night.
- **The farmer brings his own music.** Harmonica, banjo and a boot on the floor, which nobody else in the building has. While the target is not covered they creep in over the company's tune, a clock starts, and the company's tune goes behind a wall. If you have enough eggs you hear none of that until he arrives.
- **He has one tune in two moods.** Major if you paid, minor if you are short.
- **At 5:00 the tape machine is switched off,** so the company's tune winds down in pitch. The next one starts from the top in the morning.
- **The title screen has only the strings.** The rest of the band comes in with the player. Pausing turns the music down and does not stop it, so a tune never starts over because of a pause.
- **Music stays under the effects.** A cluck or the till always has to be heard over a full band.

Nothing is recorded. `music/voices.ts` works out every instrument when the page opens, and `music/tunes.ts` is the sheet music, written to be read and changed. `tests/music.test.ts` checks the score, since a wrong note in a text file is easy to miss.

## Voice

Plain and slightly too calm. The company never says anything bad has happened. The farmer has no name: he is just "the farmer".

## Playing without a mouse, or without seeing it

![How to play, as somebody holding a controller sees it](media/controls.jpg)

- **Everything can be done from the keyboard.** `H` wakes a hen or hurries the best one who is ready. `1`, `2` and `3` are the three tabs. A question from the farmer takes the focus, with the answer he would accept already filled in.
- **A controller moves the same outline.** The stick or D-pad goes to the next thing on the screen in that direction, and one button presses it, so there is no second interface to keep up. How to play shows the buttons by the names on the controller in hand. `ui/pad.ts` has the rules.
- **Less motion is a setting too.** It follows the computer unless the player says otherwise. Everything that moves for show asks `stage.calm`, or is switched off under `:root[data-calm]` in `style.css`.
- **What happens is also said.** A hidden line (`.news`) tells screen readers when the farmer comes, who left, what the new day asks for and when the target is met.
- **Text has three sizes.** Every size in `style.css` is multiplied by `--text`, except the big egg count and the name of the game. The shop gets wider to make room.
- **Colour is never the only sign.** Short days are red and also stand below the target line, and every warning is in words.

## Title screen and menus

![The title screen](media/title.jpg)

The title screen is the player's own office, at its own time of day, seen from the street. Before the first office it is yesterday's. Hens type and lay for show, but nothing is earned and the clock stands still. `scene/front.ts` has the camera.

- **Every menu is the lobby directory.** White letters on black felt in an aluminium frame, with what you get on the right. The yolk egg marks the line you are on. `ui/menu.ts` is the board, and `ui/pages.ts` is what is written on it. Add a page there before you invent another kind of panel.
- **The camera flies in.** Continue and the end of the opening both sweep into the player's view. With reduced motion they cut.
- **Pausing really stops the day,** including the farmer in mid stride. Sound, picture and leaving are behind the pause button, so the shop holds only the business.
- **A question puts the harmless answer first.** "Keep this office" is above "Close it and start again".

## Saves

An office can hold many hours, so nothing the game does by itself may lose one.

- **When the game breaks, it stops.** An error in the middle of a frame ends the day at once and saves nothing more, because the save from a few seconds before is good and what is left in memory may not be. The page that comes up can go back in, or save the office to a file. So can the pages for a browser without 3D graphics and for a load that failed. If it breaks twice in a quarter of an hour, it is probably the office itself, so the page also offers yesterday's copy, or a new office if there is none.
- **It opens without a connection.** `scripts/offline.ts` writes `sw.js` when the game is built. The page itself always comes from the network if there is one, so an update is never held back. The models have a mark in their address that changes with them, or a browser could put new code together with old models for ten minutes after an update.
- **Every old office still opens.** To change what is saved, raise `SAVE_VERSION`, add a step to `sim/saved.ts`, and keep a real save from before the change in `tests/saves`. The tests fail without all three. The original is put aside before it is upgraded.
- **A save is checked before it is used.** If it is damaged, the copy from the day before opens, and the title screen says so. The damaged one is put aside, not deleted.
- **A newer version's save is left alone.** The game asks for a reload and does not offer a new office.
- **One tab has the office.** Another one steps aside and offers "Carry on here". Before this, closing a forgotten tab could put an old day back over a new one.
- **A file is the same save.** It goes through the same checks, and opening one asks first if there is already an office.
- **Service awards are kept apart from the office,** so closing one does not lose them. A file carries them too, and opening it adds them to the ones already there. Nothing ever takes one away.

## Cold open

New players, and anyone who opens a new office, first watch 50 seconds of somebody else's last day. It teaches the whole game without a word of explanation: eggs fill the tank, the sign counts down, the farmer comes at 5:00, and he takes hens for what is missing.

| Seven hens file past her desk | Seven desks, seven boxes, one screen still on |
|---|---|
| ![Mabel watching from her desk as the farmer points the others to his truck](media/opening.jpg) | ![The office at night, with Mabel the only hen left](media/boxes.jpg) |

- **The tubes are struck for shots 9 and 10,** where the camera stands behind the desks and they would cross the farmer.
- **It is the real game.** `sim/yesterday.ts` sets up an ordinary `Game`, and the rules decide who goes. Mabel is left because a hen hired that day covers nothing. `tests/yesterday.test.ts` fails if a balance change breaks that.
- **The scene speaks for itself.** Nothing is written over the picture: no name tags, captions or dialogue. The only words are the office's own signs and the title card. If a beat needs a label, fix the staging.
- **Nobody mentions it again.** The boxes are gone by morning and the seven hens are not in Records. Mabel is the only one who watches the street.
- **The first tap is Mabel.** Day 1 holds at 9:00 until the player taps her, even after a reload.
- **Skip is there from the first second.** With reduced motion the shots are the same but the camera holds still. Phones held upright have their own framing, so change `wide` and `tall` together.

"Watch the opening" on the title screen plays it again and returns there. While developing, `/?coldopen` opens the game as a new player sees it, without touching your save.

## Not built yet

- Anything learned from real players. [PLAYTEST.md](PLAYTEST.md) is ready, and nobody has played the longer game yet
- The farmer changing over time, or anyone else visiting. The fox from the old game only writes
- Testing on real phones, and with a real screen reader by somebody who uses one
- The rest of the list at the end of [PLAN.md](PLAN.md)
