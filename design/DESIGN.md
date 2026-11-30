# Pecking Order — Living Design

This is the single current design document. It replaces the 35 "resolution",
"completion" and "polish" passes in [archive/](archive/), which are kept only
as history. Change this file when the design changes; do not add a new pass
document.

Source vision: [GAME_CONCEPT.md](../GAME_CONCEPT.md) (satire, pillars) and
[DEVELOPMENT_VISION.md](../DEVELOPMENT_VISION.md) (genre, technical direction).
Exact numbers: [FEATURES.md](FEATURES.md).

## Pillars (and how we check them)

| Pillar | Shows up as | Watch for |
|---|---|---|
| Cute presentation, cruel systems | Pastel office, puffy hens; strain, surveillance and quota systems underneath | Cruelty only in numbers, never seen on the floor |
| Comedy through recognition | Dialogue catalog, incident cards, farmer presentations | UI copy that reads like a spreadsheet instead of the coop's voice |
| Complicity creates better choices | Incident and petition trade-offs, Day-4 restructuring, complicity ledger | Choices with an obviously "right" answer |
| Every number tells a story | Plain-language consequences first, exact terms on request | Exact figures shown before the player cares about them |

## The player and the loop

The player is the newly promoted **rooster** managing a small flock (the
vision's recommended role; the concept's hen-player is the flock's view).

**One shift (270 two-minute work beats, about 3½ minutes of clock at 1× plus time spent on decisions; 3× and 10× compress it):**

1. **Morning rule:** choose throughput, shell quality or flock welfare.
2. **Route:** send claim trays to hens; specialty matches work faster.
3. **Watch & respond:** hens work automatically. Priority Peck (timed `E`)
   accelerates one file; incidents and hen requests interrupt with choices.
4. **Eggs:** finished claims become eggs that are graded at the sorter and
   only pay when they reach the farmer's presentation rail.
5. **Review:** the shift receipt explains the score in five ledgers.

**The campaign (five shifts):** First Clutch → Competing Orders → The Chosen
Roost → Ranking Day → The Permanent Record.

## Progressive disclosure (chapter gating)

New players see one system at a time. Schedule lives in
`core/experience/feature_introduction.gd`; Senior Roost files and players who
switch the schedule off see everything.

| Shift | New this shift |
|---|---|
| 1 | Route, Priority Peck, eggs, incidents (nothing else) |
| 2 | Feed Party, overtime, specialization milestone |
| 3 | Flock ties, Flockwatch operations & records |
| 4 | Capital: facilities, treasury terms, campus, middle managers |
| 5 | (nothing new: the ending is about what you did) |

Character banter defaults to ambient side-notes (`pause_for_asides = false`) so reactions never freeze the shift clock unless the player opts into pausing in Comfort & Controls. Unclicked Priority Peck windows close quietly without breaking best-fit routing momentum or the peck streak.

Decision cards and the first purchase describe effects in words (FASTER, LESS STRAIN, FEWER CRACKS); the exact percentage stays in the tooltip, and **Exact figures** in Comfort & Controls shows the numbers on the cards.

## Endings

The ending is chosen at the final review from the Day-4 restructuring
decision **and** the campaign's complicity ledger:

| Ending | Requires |
|---|---|
| Farmer's Favorite | Nominated the lowest-ranked hen for "variance" |
| Benevolent Rooster | Funded her redeployment |
| Collective Bargaining | Contested the ranking **and** earned real solidarity over the campaign |
| Probation Extended | Passed the numbers but never filed the people decision |
| Probation Terminated | Failed the review |

A ledger that contradicts the Day-4 choice (for example contesting the
ranking after a campaign of quota pressure) changes the coda: the flock
remembers.

## Design rules

1. **Playtest before patching the loop.** Loop changes need evidence from the
   [first-shift playtest card](FIRST_SHIFT_PLAYTEST_CARD.md) or opt-in
   telemetry (`tools/playtest_telemetry_report.mjs`), not another polish pass.
2. **Feature freeze until the card passes:** 4 of 5 unfamiliar players can
   explain the loop; median desire-to-continue ≥ 4/5.
3. **New systems must create a distinct decision.** A facility that is only a
   stat multiplier should be merged, not added.
4. **Words before numbers.** Every consequence gets a plain-language line; the
   exact figure is one hover or toggle away.
5. **Gate by chapter.** Anything new is scheduled in `feature_introduction.gd`.

## Open questions (need players, not code)

- Is Priority Peck satisfying enough to be the tactile verb, or does the loop
  need a second active verb?
- Does the five-shift campaign feel long enough for the ending to land?
- Which of the 13 facilities do players actually understand and use?
