# HUD inventory (density audit)

What the floor HUD shows during a running shift, from the visibility rules in
`features/office/office_pulse_presenter.gd` and `office.gd`.

## Always visible while a shift runs

| Element | Purpose | Notes |
|---|---|---|
| Day, clock, speed buttons, pause | Time control | Core; keep |
| Feed Fund counter | Money | Core; animated by `OfficeSettlementFeedback` |
| Quota readout (`QUOTA · n / m`) | The farmer's target | Core |
| Active rule icon | Today's flock rule | Icon only; written name and terms appear on Inspect (hold H) |
| Clean-streak label | Quality chain | Shown only while a clean streak (`> 0`) is running |
| Next-step hint (`GuidanceActionButton`) | Single plain-language cue | Quiet hint without secondary icon strips |
| Routing strip and trays | The main verb | Core |
| Notification lane (toasts) | Receipts and warnings | One lane; history in Flockwatch |
| Flockwatch and Settings buttons | Navigation | Full opacity; never dimmed by secondary focus passes |

## Only while inspecting (hold H)

Explain-mode summary strip (`_explain_strip`) and the written active policy name (`LivePolicyLabel`).

## Retired from the running HUD (Phase 1 declutter)

- `ActivePlaybookButton` (`PLAN [Q]` 21-item dropdown menu)
- `CoreLoopPulse` (`PLAN → WORK → RESPOND → REWARD` 4-icon strip)
- `RewardLoopPulse` (`SIGNATURE · CONTRACT · COMBO · NEXT REWARD` 4-icon strip)
- `ClutchCartonPulse` (duplicate 3-egg carton icons beside Clean Streak)
- `RivalPulseLabel` (`RIVAL ±0`)
- `ConsequenceIconStrip` (3 `Benefit / Cost / Risk` icons inside the guidance button)
- `ShiftEggGoalLabel` (`n LEFT` payoff counter competing with Quota)
