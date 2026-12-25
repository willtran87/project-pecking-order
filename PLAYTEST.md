# A week with real players

Everything about the longer game has been judged by simulated players. This is how to find out whether people care which hens they keep.

**It has worked if** most players, asked who they kept, name a hen and give a reason that is about her.

## Before you start

- **The longer game is live,** as version 1.0.0, since 25 December 2026. Players use [the ordinary link](https://willtran87.github.io/project-pecking-order/).
- **Find five to ten people.** At least two who play idle games, two who do not, and two who will mostly play on a phone. No real phone has been tried yet.
- **Tell them only this:** "It is about an office full of chickens. Play it as much or as little as you like for a week." Do not explain traits, the manager or moving. Whether they find those is part of the question.

## At the end of the week

Ask for two things.

**1. Their save file.** In the game: Pause, then **Save file**. It holds the office and the time they left it, and nothing about them. Put all the files in one folder, then run:

```powershell
npm run playtest -- C:\path\to\folder
```

It lists how far each player got, who they took to each office, what they agreed to and how many targets they missed.

**2. A few answers,** in this order. The first is the one that matters, so ask it before anything hints at it.

1. Which hens do you remember? What about them?
2. Did you move office? Who did you take, and why them?
3. Think of a time the farmer was short. How did you choose who went?
4. What did you do when you had to stop playing for the day? What did you find when you came back?
5. When were you bored? When were you annoyed?
6. Was there anything you never worked out?
7. Would you open it again next week?

## What the answers mean

| If you hear | Then |
|---|---|
| "I took the three at the top of the list" | Traits are not doing their job. Look at how a hen's trait shows before looking at the numbers |
| Names, but no traits | People like the hens and miss the rules. Make the trait easier to see from across the room |
| "I did not know I could move" | The offer in the shop is too quiet |
| Nobody mentions the manager's report | Coming back is not a moment yet |
| Several people stop in the same office | Its rule is a nuisance and not a change of rhythm. Change the rule, not the prices |
| Someone lost hens while they were out | A bug. It is not supposed to be possible |

Offices 3 to 6 were built before this test, although the plan had it the other way round. If the first two offices do not hold people, fix those before touching the rest.
