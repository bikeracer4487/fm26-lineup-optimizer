# What jadedness costs in an FM27 match

Date: 1 December 2026. This summarises the owner's own FM27 Match Lab, Study 32 (the lab's findings file `docs/app-findings/2026-12-01-jadedness.md` and study page `docs/studies/32-jadedness.md`, in the separate lab repository). It is a controlled test of one thing, the match itself. It changes nothing in the app by itself; the design that uses it is `docs/superpowers/specs/2026-12-01-fm27-lab-fitness-costs-design.md`.

## Answer in short

- **Jadedness costs nothing in a match up to 400.** The whole squad at -500, 0, 200 or 400 played as well as at its saved levels (every t value 1 or less).
- **From 500 it costs, and the cost grows roughly in a straight line.** The cost starts somewhere between 400 and 500.
- **Per player the cost is modest.** One starter at 700 costs about what 90% condition costs. At 1,000 he costs about what 85% condition costs.
- **The cost was measured on the whole squad and divided by eleven.** That is an assumption, not a measurement.

## What was asked

The game stores each player's jadedness as a number from -500 (fully rested) to 1,000 (the editor's top). Players above about 400 are shown as "Jaded". Does the match engine read it, and from what level does it cost points? An earlier lab test found nothing, but it wrote values the game never uses.

## Method

The lab replayed 12 of the owner's saved matches (lower-league and cup matches, the same as in Study 31 Part A), 30 seeds each, 3,960 replays in all, on FM27 27.1.1. Each match was replayed unchanged and with every player of the owner's squad, starters and substitutes, set to one jadedness level: -500, 0, 200, 400, 500, 600, 700, 850, 1,000 and 1,500. The assistant manager made substitutions live. The saved squads were at -500 to +320, 100 below zero on average, so they were at no cost.

## The costs

Whole squad at that level against the saved match, per game (t in brackets). The last two columns are the cost per player: the squad's xPts divided by eleven, then divided by 0.034 xPts, the value of one point on every attribute of an outfield starter of this squad (Study 31 Part A).

| Jadedness | Whole squad, xPts a game (t) | Per player, xPts | Per player, attribute points |
|---|---|---|---|
| -500 | +0.004 (+0.3) | 0 | 0 |
| 0 | +0.012 (+0.9) | 0 | 0 |
| 200 | +0.013 (+1.0) | 0 | 0 |
| 400 | +0.014 (+0.3) | 0 | 0 |
| 500 | -0.087 (-2.2) | -0.008 | 0.2 |
| 600 | -0.249 (-6.2) | -0.023 | 0.7 |
| 700 | -0.344 (-8.9) | -0.031 | 0.9 |
| 850 | -0.474 (-11.5) | -0.043 | 1.3 |
| 1,000 | -0.658 (-17.1) | -0.060 | 1.8 |
| 1,500 | -0.961 (-25.5) | -0.087 | 2.6 |

1,500 is above the game's range. It only shows that the cost keeps rising.

- **The engine reads jadedness at every level, but it only matters above 400.** Replays at -500, 0 and 200 were identical to each other in 85% to 91% of cases, and every replay at 400 or more differed from every lower level, yet at 400 the average result did not change.
- **Both ends suffer.** At 1,000 the squad created 0.56 less xG and conceded 0.61 more, slightly more in defence.
- **The assistant substitutes less.** From 400 up it made 0.5 to 0.65 fewer substitutions a match and made the first about two minutes later, probably because the substitutes were jaded too.
- **The lab's own season tests are safe.** They start every player at jadedness 0, which is the same as fully rested.

## How sure

- Solid for the whole-squad cost from 600 up (t of 6 or more) and for no cost up to 400.
- Likely, but small, at 500 (t -2.2).
- The per-player figures are one run, one squad and one tactic.

## What this does not say

- **Whole squad, not one player.** Dividing by eleven assumes the costs add up over players. That held for condition and sharpness (Study 31 Part B) but was not checked for jadedness. Part of the whole-squad cost may come from jaded substitutes.
- **Nothing about resting.** The study measured one match. In the game jadedness also slows recovery and may raise injury risk, and a replay of one match sees neither. It says the match cost is small until about 600. A case for resting a player at 400 to 600 rests on recovery and injury, not on match performance.
- **One squad and 12 matches.** The threshold and slope may differ for a squad in another league.
- Nothing about how fast jadedness builds up or falls between matches.

## What the app does with it

The design `docs/superpowers/specs/2026-12-01-fm27-lab-fitness-costs-design.md` turns the per-player column into an engine parameter (`jadednessCost`): no cost at or below 400, the figures above for 500 to 1,000, and the 1,000 cost for anything higher. The rest rule's line at 400 stays. The old steps go.
