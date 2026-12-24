# Plan for the longer game

A proposal from 24 December 2026. Stage 1 is built, and nothing else yet. [DESIGN.md](DESIGN.md) describes the game as it is.

The aim is a browser game that would not look out of place next to paid games on Steam. The name stays, and there is no plan to sell it.

## In short

| Question | Answer |
|---|---|
| How idle is it? | It can be left alone, but hens only ever leave in front of you |
| What automates it? | One of your own hens, promoted to office manager |
| Why start again? | You move to a new office, and take three hens with you. The farmer gets the rest |
| Why does it matter who goes? | About one hen in three has a trait that changes where she sits, whether you promote her and what she is worth at 5:00 |
| How long is it? | About 16 to 19 hours of play across six offices, up from about three |

## The problem

A careful simulated player has everything after 2.9 to 3.2 hours. The trouble starts sooner than that:

- The shop has 28 things to discover: ranks, departments, roosters and equipment. **27 of them turn up in the first 61 minutes.** The other hour and fifty minutes has one.
- After that there is nothing to do and no reason to open a new office.
- Every hen of the same rank is worth the same, so choosing who goes is arithmetic.
- It cannot be left running. Hens are lost if nobody buys anything, and the day stops when the tab is hidden.

## 1. How idle it is

**When you are here, nothing changes.** Days stay two minutes long, and tapping, golden eggs and the phone are still only for people who are looking.

**When you are away, hens are safe.** This is the rule the rest hangs on. The game is about handing over chickens, so it must never do that behind your back.

| You are | Without a manager | With a manager |
|---|---|---|
| Watching | You run the office | You or she runs it, decided each morning |
| Away up to two hours | Overtime at half pay, as now | The same |
| Away longer | The same two hours of overtime | She works real days instead, up to eight hours |

**If she is ever short, he waits.** The clock stops at 5:00 and the farmer sits in the chair kept for him until you come back. You find him there.

A hidden tab and a closed one count the same. The missed days are played through at once on return, which took under 0.7 seconds for eight hours in tests. She then reports what happened: days worked, who was hired, who was promoted.

## 2. The office manager

Once four departments are open (about 17 minutes in), you can make one of your hens the manager. She stops laying and gets a desk by the door. The farmer cannot take her, so it is also a way to keep somebody safe.

**What she does:** looks at the books every 30 seconds, hires, promotes, and keeps back enough for 5:00 plus a fifth.

**What she never does:** buy equipment, departments or roosters, tap a hen, catch a golden egg, or answer the phone. The interesting purchases wait for you.

**On her days the farmer asks for no more than 95% of a day's eggs.** She needs this. Today he can ask for up to 115%, and saving harder does not make up for it:

| Rule on her days | How long before she was first short |
|---|---|
| Up to 115%, as now | 14 to 123 days (half an hour to about four and a half hours) |
| Up to 95% | Never, in 230 days (eight hours) |

Each row is at least 12 runs, starting from days 5, 12, 25 and 45.

**You hand over in the morning, not at 4:59.** Otherwise the lower target is a trick: let her run the day, then take it back just before he arrives.

**A night with her is worth 40 to 80 minutes of play.** That moves an office along without finishing it. Paying overtime as well was too much, because one night from day 25 then nearly completed the office.

## 3. Moving office

When 12 hens hold the top rank and all six departments are open, the company offers you a bigger office. You can go at once or stay and build.

**On moving day you choose three hens.** They keep their names, traits and history, and start again as interns: "Experience does not transfer." The farmer brings a bigger truck for everyone else. It is the 5:00 choice made once for the whole flock, and it is what the opening film has been showing all along: somebody else's moving day.

**You leave with shares in the company.**

- Shares = the cube root of the eggs laid in this office, counted in millions, rounded down.
- Each share you have ever earned makes every hen lay 10% more, for good.
- They are never spent, so there is no second shop.

**You also pick one of three company policies,** for good. Five moves means five picks, so no two players end up with the same company. Some to start with:

| Policy | Effect |
|---|---|
| Relocation allowance | Bring five hens instead of three |
| Fitted kitchen | Offices open with the coffee machine and water cooler |
| Standing arrangement | A manager from the first day |
| Interviews | See a hen's trait before you hire her |
| Good faith | Once per office, he lets a shortfall go |
| Open door | Swap desks at any time, not only in the morning |

### Six offices

Each has a new rank at the top, a new look, and one rule that changes the rhythm. All keep the same floor plan and 48 desks, because hens and their desks are most of the drawing work.

| Office | What is different |
|---|---|
| 1. Downtown | The game as it is |
| 2. Business park | He comes twice a day, at noon and at 5:00, for half each time |
| 3. Call centre | Phones ring at the desks all day. Answer in time for eggs, or that department slows down for a while |
| 4. Open plan | No partitions, so traits that touch the neighbours reach the whole floor |
| 5. Night shift | 9:00 at night to 5:00 in the morning. Hens doze twice as often |
| 6. Head office | Everything at once, and something new in the shop: his truck |

**How it ends:** you buy the truck. At 5:00 nobody comes. The office stays open for as long as you like after that.

### Does moving pay?

It should be a choice, not a chore or a trap. With each new rank costing 7.2 times the last and laying 3.6 times as much:

| You leave | Offices 1 to 5, each | Office 6 | All six |
|---|---|---|---|
| As soon as you can | 0.9 to 1.6 hours | 11 hours | 17 hours |
| When shares per hour peak | 1.1 to 1.4 hours | 10 hours | 16 to 17 hours |
| When everything is bought | 2.9 to 3.5 hours | 3 hours | 19 hours |

The totals are close, so players can suit themselves. Two warnings:

- **Ten or eleven hours in one office is too long.** The truck's price has to end the game well before everything else is bought.
- **More generous shares break it.** When they grew with the square root of eggs, each office went by faster than the last: staying to the end took 2.9 hours in the first and 35 minutes in the sixth.

## 4. Hens with traits

About one hen in three has one, and keeps it for good. The rest are ordinary, so the special ones stand out. Each trait has to change a decision. "Lays 5% more" does not.

| Trait | Effect | The decision |
|---|---|---|
| Fast learner | Promotions cost 25% less | Who goes up |
| Set in her ways | Lays 50% more, costs twice as much to promote | Who goes up |
| Good company | The rest of her department lays 4% more | Where she sits |
| Loud | Lays 40% more, her department dozes twice as often | Where she sits |
| Light sleeper | Never dozes, and wakes the hens beside her | Where she sits |
| His favourite | Covers double at 5:00 | Who goes |
| Hard to place | Lays 20% more, covers half | Who goes |
| Well liked | If she goes, her department lays nothing until noon | Who goes |

**What the game needs for this:**

- **Choosing who to promote.** Today it is always the longest-serving hen. The one-tap button stays, and the hen's own card gets one too.
- **A personnel card** with her name, rank, trait, days worked, eggs laid and who sits beside her. Right-click or hold to open it, since a tap still means a tap.
- **Swapping two desks,** in the morning only.
- **A way to see a trait from across the room:** how she sits, moves and sounds, plus one word on her name tag. Props already mean rank.

**Loss should leave a mark.** When a hen goes, the one beside her keeps something from the box on her own desk. Nobody mentions it.

No trait depends on the time of day. The shop's "pays for itself today" assumes hens lay steadily, and it has to stay true.

## Build order

Each stage can go live by itself.

| Stage | What | Done when |
|---|---|---|
| 1. Safe saves (built) | Old saves are upgraded, a backup is kept, and an office can be saved to a file and loaded again | A save from today opens in every later version |
| 2. Manager | Her, the away rules, the farmer in his chair, the report | Eight hours away never costs a hen, in 20 seeds |
| 3. Traits | Eight traits, personnel cards, choosing who to promote, swapping desks | In tests, the best hens to hand over often differ from the lowest ranked |
| 4. The move | Shares, policies, choosing three, the business park | In the simulator, leaving early and leaving late finish six offices within a fifth of each other |
| 5. Real players | Five to ten people play for a week | They can say who they kept and why |
| 6. The rest | Offices 3 to 6, the truck, the ending | The whole game holds up from start to finish |

**Saves came first** because the game used to throw away any save from a different version. Every later stage changes what is saved, and anyone who has played the live site has an office there to lose.

**Real players come before offices 3 to 6** because those are the most work, and everything so far has been judged by simulated players.

## Still needed for the quality bar

These are not part of this plan, and matter just as much:

- Separate volumes for music and effects, and more of both
- Text size, colour-blind checks, playing entirely by keyboard, and a screen reader test
- Testing on real phones, older laptops and fast-refresh screens
- More reactions from the flock, above all when somebody is promoted or taken
- Goals to chase, such as records per office and offices with odd rules

## For you to decide

The plan assumes the first answer to each.

1. **Does the farmer take everyone you leave behind?** Yes is darker and fits the opening film. The gentler version is that they stay on under somebody else.
2. **Does it end?** Yes, with the truck. The other way is to keep opening offices forever.
3. **Can the manager be taken?** No, so she is a safe place for a favourite. Yes would be crueller, and riskier for people who leave it running.

## Where the numbers come from

They come from the real rules in `src/sim`, played by simulated players, with the new rules added in a throwaway copy. The six-office totals held for three random seeds and for a slower, more cautious player.

**Not tested yet:** traits, policies, the special rule in each office, and the price of the truck. All of them will move the totals. Hours are time spent playing, so nights with the manager shorten them.

**Known rough edge:** late in an office, a little over two hours away with the manager earns less than a little under. Stage 2 has to smooth that out.

Stage 2 should also teach `npm run balance` about the manager, and stage 4 about shares and new ranks, so that these tables can be checked again.
