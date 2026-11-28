# Playtest plan

Two rounds of five sessions with people who have not seen the game. Round 2
runs after fixing what round 1 finds, so improvement can be measured.

## Bars (agreed before session 1)

| Measure | Target | Source |
|---|---|---|
| First delivered egg | under 90 s for 5 of 5 | receipt `opening_timing.route_to_delivery_seconds` |
| Finishes shift 1 | 4 of 5 | receipt `complete` |
| Explains Priority Peck correctly afterwards | 3 of 5 | facilitator question |
| Survey clarity after shift 1 | mean 4 / 5 or better | in-game survey |
| Survey fun after shift 1 | mean 3.5 / 5 or better | in-game survey |
| Says the game is about management, labour or complicity | 3 of 5 | survey "about" answer |

## Running a session

1. Create the kit: `./tools/new_usability_playtest_session_kit.ps1`.
2. Open the live build with **`?playtest=1`** added to the URL
   (`https://willtran87.github.io/project-pecking-order/?playtest=1`). Playtest
   mode shows a three-question survey after shift 1 and at the ending; it is
   optional and never blocks play.
3. Ask the player to think aloud. Do not explain anything the game does not.
   Note every moment of confusion with a timestamp.
4. After shift 1 (or 30 minutes), ask: "What does Priority Peck do?" and "What
   were you trying to achieve?"
5. Have the player open Comfort & Controls (F10) → Playtest receipt and save
   the export. It contains no personal data and is never sent anywhere.
6. Register the session: `./tools/register_usability_playtest_session.ps1`.

## Summarising

```
node tools/playtest_telemetry_report.mjs path/to/receipts/
```

prints milestone timings, where players stopped, friction signals, the bars
above, survey means and every "about" answer.

## Findings template

Copy one block per finding into `design/playtest-findings/<date>.md`:

```
### <short title>
- Severity: blocker | major | minor | polish
- Players affected: n of 5 (sessions …)
- What happened: <observed behaviour, quote if possible>
- Why (best guess): <cause>
- Fix: <proposed change> — owner, status
```

Fix blockers and majors before round 2; re-run the same bars.
