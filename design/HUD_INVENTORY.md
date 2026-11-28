# HUD inventory (density audit)

What the floor HUD shows during a running shift, from the visibility rules in
`features/office/office_pulse_presenter.gd` and `office.gd`. Use it with the
playtest notes: anything players never look at is a candidate to move behind
Inspect (hold H); anything they keep hunting for should be promoted.

## Always visible while a shift runs

| Element | Purpose | Notes |
|---|---|---|
| Day, clock, speed buttons, pause | Time control | Core; keep |
| Feed Fund counter | Money | Core; animated by `OfficeSettlementFeedback` |
| Quota readout (`QUOTA · n / m`) | The farmer's target | Core |
| Three order tiles (orders glance) | Scored goals for the shift | Separate from quota; `OfficeCampaignOrdersPresenter` |
| Active rule icon | Today's flock rule | Icon only; name and terms in tooltip / on Inspect (added 2026-11-28) |
| Routing strip and trays | The main verb | Core |
| Notification lane (toasts) | Receipts and warnings | One lane; history in Flockwatch |
| PLAN button | Playbook | Only once introduced (shift 2+) and when relevant |
| Flockwatch and Settings buttons | Navigation | |
| Clean-streak label | Quality chain | Only while a chain is running |

## Only while inspecting (hold H)

Consequence icons (goal / danger / reward), rival pulse, core-loop pulse
(PLAN → WORK → RESPOND → REWARD), payoff counter (`n LEFT`), reward loop,
the written policy name, clutch carton.

## During the opening (shift 1, first eggs)

Opening goal header and egg slots replace the quota readout until the first
clutch is complete.

## Known inconsistencies to resolve

- The consequence icons and the payoff counter are declared inspect-only, but
  two later refresh paths in the pulse presenter
  (`_apply_professional_loop_presentation` and
  `_apply_rewarding_loop_presentation`) can set them visible outside
  inspection.
  Decide which rule is intended; `opening_experience_progression_test` and
  `management_loop_ui_test` encode the inspect-only reading.
- The orders glance and the quota both count eggs with different targets
  ("BONUS AT 18" vs "QUOTA 16"); playtests should confirm players read them as
  different things.

## Candidates to cut or merge (pending playtest evidence)

1. Merge the clean-streak label into the reward area of the orders glance.
2. Show the PLAN button only when a playbook power is actionable.
3. Fold the speed buttons into one cycling control on narrow screens (already
   compact below 720 px).
