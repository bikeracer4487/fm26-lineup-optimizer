# What jadedness costs in an FM27 match

Date: 1 December 2026. This summarises the owner's own FM27 Match Lab, Studies 32 and 34 (the lab's findings file `docs/app-findings/2026-12-01-jadedness.md` and study pages `docs/studies/32-jadedness.md` and `docs/studies/34-jadedness-and-sharpness.md`, in the separate lab repository). Both are controlled tests of one thing, the match itself. Study 32 came first and the app was built on it the same morning (`docs/superpowers/specs/2026-12-01-fm27-lab-fitness-costs-design.md`). Study 34 found how jadedness acts, and the design that uses it, `docs/superpowers/specs/2026-12-01-fm27-jadedness-as-lost-sharpness-design.md`, replaced the first one's jadedness part.

## Answer in short

- **Jadedness costs nothing in a match up to 400.** The whole squad at -500, 0, 200 or 400 played as well as at its saved levels (every t value 1 or less).
- **From 500 it costs, and the cost grows roughly in a straight line.** The cost starts somewhere between 400 and 500.
- **Per player the cost is modest.** One starter at 700 costs about what 90% condition costs. At 1,000 he costs about what 85% condition costs.
- **Study 32 measured the cost on the whole squad and divided by eleven.** Study 34 measured one starter at a time and agrees up to 850.
- **The cost is lost sharpness (Study 34).** At kick-off the game lowers a jaded player's match sharpness by one percentage point for every 20 jadedness above about 383, and never below 50%. A jaded player stored below 50% is lifted to 50%.
- **Once the lower sharpness is counted, nothing solid is left over for jadedness.** So a jaded player who is also unsharp costs less than the two costs added together.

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

## Study 34: how jadedness acts

Study 34 was designed in this repository (`docs/superpowers/specs/2026-12-01-fm27-jadedness-and-sharpness-together-lab-study-design.md`) after the lab noticed, while building it, that the engine changes a jaded player's sharpness before the match starts. It has two parts, on FM27 27.1.1.

### Part 1: the drop in sharpness at kick-off

No match was played. The lab wrote a stored sharpness (100, 90, 75, 60, 50 or 35%) and a jadedness (0, 300, 400, 500, 600, 700, 850 or 1,000) to every player of both sides of four saved matches, half of them at 100% condition and half at 70%, and read each player's sharpness after the engine had prepared the match: 453 readings, every pair of levels for at least nine players.

Sharpness points taken off, the mean over nine or ten players:

| Stored sharpness | 0 | 300 | 400 | 500 | 600 | 700 | 850 | 1,000 |
|---|---|---|---|---|---|---|---|---|
| 100% | 0 | 0 | 0.6 | 5.5 | 10.6 | 15.8 | 23.6 | 30.8 |
| 90% | 0 | 0 | 0.7 | 5.7 | 10.9 | 16.3 | 23.2 | 30.7 |
| 75% | 0 | 0 | 1.1 | 6.2 | 11.2 | 15.4 | 23.4 | 25.0 (stops at 50%) |
| 60% | 0 | 0 | 1.3 | 5.5 | 9.9 (stops at 50%) | 10.0 | 10.0 | 10.0 |
| 50% | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 35% | 0 | 0 | some lifted | lifted to 50% | lifted | lifted | lifted | lifted |

The rule that fits:

    above jadedness 383:   kick-off sharpness = the larger of 50% and (stored sharpness - (jadedness - 383) / 20 points)
    otherwise:             kick-off sharpness = stored sharpness

- **Points, not a share.** The same number of points comes off at 100%, 90% and 75%. A share of the stored sharpness fits about twice as badly (a spread of 1.48 points against 0.78).
- **The line is 383, fitted.** At exactly 400 the drop is 0 to 1.3 points and varies a little by player.
- **A floor of 50%, and a lift.** No jaded player kicks off below 50%. One stored at 35% with jadedness of 500 or more kicks off at 50% in every reading; at 400 some were lifted and some were not.
- **Nothing else moves it by as much as half a point:** Natural Fitness above 13 (0.45 of a point less, t -5.6), Stamina (0.2 more), condition at 70% against 100% (0.13), a substitute against a starter (0.08), age (0.04).
- **Never touched:** condition, and the second sharpness field.
- A substitute's sharpness is lowered too.

### Part 2: what the two cost together

17,975 replays of 20 saved matches, on the two clubs' own squads, not levelled. In every replay each starter drew a condition, a sharpness (100% half the time, otherwise 90, 75, 60, 50 or 35%), a jadedness (0 half the time, otherwise 400 to 1,000), a rating for his slot, a cap on his other position ratings and three points up or down on every attribute. The substitutes were rested. About a quarter of all starters in all replays were both jaded and below 100% sharpness. One attribute point on every attribute of an outfield starter was worth 0.0338 expected points (standard error 0.0013).

One jaded starter at 100% stored sharpness, against a rested one:

| Jadedness | Expected points a game (t) | Attribute points (SE) | Study 32, whole squad / 11 | The kick-off sharpness predicts | Left over (SE) |
|---|---|---|---|---|---|
| 400 | -0.001 (-0.2) | 0.03 (0.13) | 0.0 | 0.03 | 0.06 (0.13) |
| 500 | -0.004 (-1.0) | 0.12 (0.13) | 0.2 | 0.21 | 0.02 (0.13) |
| 600 | -0.027 (-5.6) | 0.79 (0.14) | 0.7 | 0.40 | 0.25 (0.14) |
| 700 | -0.030 (-6.5) | 0.90 (0.14) | 0.9 | 0.64 | 0.19 (0.14) |
| 850 | -0.037 (-7.9) | 1.11 (0.14) | 1.3 | 0.98 | 0.17 (0.14) |
| 1,000 | -0.034 (-7.3) | 1.01 (0.14) | 1.8 | 1.21 | -0.05 (0.14) |

- **The costs add up over players** up to 850: one starter costs what Study 32's whole squad cost, divided by eleven. At 1,000 the whole squad cost more, probably through its jaded substitutes.
- **The lower sharpness explains the cost.** The lab fitted the same replays twice. With each starter's sharpness replaced by his kick-off sharpness, what is left over for jadedness is between -0.05 and +0.25 attribute points and never beyond a t of 1.7. Pooled over 600 to 850 it is 0.20 (standard error 0.10).
- **Two separate costs get the unsharp player wrong.** A starter at 75% sharpness or below with jadedness of 600 or above costs 0.73 attribute points less than his sharpness cost and his jadedness cost added (t +5.0), because the floor stops his sharpness at 50%. At levels a real player reaches (35 to 60% sharpness with 600 to 1,000 jadedness) the two forms differ by up to 0.65 attribute points.
- **The sharpness costs were measured again and agree with Study 31's:** 0.37 attribute points at 90%, 1.06 at 75%, 1.45 at 60%, 1.90 at 50% and 2.55 at 35% (standard errors 0.12 to 0.16), against 0.2, 1.0, 1.7, 2.1 and 2.7.
- **Nothing below 35% sharpness could be measured,** since the floor lifts every jaded player to 50%.
- **The goalkeeper.** A jaded goalkeeper cost 0.02 to 0.08 expected points a game with no pattern by level (400 cost as much as 600, and 1,000 least). The lab advises the same rule for him.
- **The engine changes nothing in a player's stored condition, sharpness or jadedness during a match** (from the lab's Study 36). What a match adds to jadedness, the game adds afterwards.

### What the lab changed from the design

- Its host used to stop any replay in which a jaded player's sharpness had been written, because the engine changes it. The host now logs that sharpness after preparation and accepts the change, and the study's pilot checks the logged figure against the rule (55 jaded starters, each within 3.5 points).
- The design asked for the sharpness cost below 35% to be fitted. It could not be: no kick-off sharpness falls there.

### A limit: the sharp player at 600 to 700

"The kick-off sharpness predicts" in the table above uses the sharpness costs that Study 34 itself measured (0.37 at 90%). The app holds Study 31's (0.2 at 90%), which the lab says to keep. On the app's costs the rule gives a sharp starter 0.12 attribute points at 500, 0.25 at 600, 0.51 at 700, 0.91 at 850 and 1.27 at 1,000, against the 0.12, 0.79, 0.90, 1.11 and 1.01 measured for him. So the app charges a sharp starter at 600 about half a point less than was measured, and at 700 about 0.4 less (this document's arithmetic from the two tables, not the lab's). The lab judged what is left over not solid. The design records it as a limit and does not correct for it.

## How sure, after Study 34

- Solid: the rule for the drop (453 readings, a spread of 0.78 points), no cost up to 400, the costs at 600 and above, and that the pair costs less than the two added.
- Not solid: anything left over for jadedness once the lower sharpness is counted.
- Jadedness was written, not earned: a player written to 700 has not played the matches that would put him there. Two saves, lower leagues and one Championship club.

## What the app does with it

The first design (`docs/superpowers/specs/2026-12-01-fm27-lab-fitness-costs-design.md`) turned Study 32's per-player column into an engine parameter, `jadednessCost`, a factor of its own beside sharpness. The second (`docs/superpowers/specs/2026-12-01-fm27-jadedness-as-lost-sharpness-design.md`) replaced it with the rule above (`kickOffSharpness`: the line 383, 20 jadedness a point, the floor 50%): a player's sharpness cost is read at the sharpness he kicks off with, and there is no jadedness cost. The rest rule's line at 400 stays; it rests on recovery and injury, which no single match can measure.
