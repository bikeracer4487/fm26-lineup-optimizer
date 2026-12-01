# What one starter's condition and match sharpness cost in FM27

Date: 1 December 2026. This summarises the owner's own FM27 Match Lab, Study 31 (the lab's findings file `docs/app-findings/2026-12-01-condition-sharpness.md` and study page `docs/studies/31-player-condition-sharpness.md`, in the separate lab repository). It is a controlled test, not a forum thread. It changes nothing in the app by itself; the design that uses it is `docs/superpowers/specs/2026-12-01-fm27-lab-fitness-costs-design.md`.

## Answer in short

- **The cost of a tired or unsharp starter is best stated in attribute points.** That means how many points lower on every attribute the player would have to be to cost the team the same. It came out the same in all seven runs: weak, average and strong squads, three tactics, and the owner's own squad. A factor on the rating did not.
- **Condition costs more than sharpness, level for level.** 60% condition costs about 4.3 attribute points. 35% sharpness costs about 2.7. The condition curve steepens below 80%.
- **The cost is half-way between a multiplier and a fixed cost.** A starter who is better than the others on the pitch loses more when tired, but only about half as much more as a multiplier on his rating would say.
- **No position has its own curve.** One outfield curve fits.
- **The goalkeeper uses the same curves.** Expected points understate what low sharpness costs him.
- **Condition costs the same under every tactic tested.** Sharpness costs more under the owner's own tactic.

## What was asked

What does it cost when one starter is below 100% condition or match sharpness? Does the cost depend on the player's quality, on how strong the match is, or on the tactic? Earlier lab studies only ever changed all eleven players at once.

## Method

The lab replays a saved match many times with small changes and counts the results as expected points (xPts) from the chances each side makes. In every replay each starter of the owner's team got a random condition (100% half the time, otherwise 90, 85, 80, 70 or 60), a random sharpness (100% half the time, otherwise 90, 75, 60, 50 or 35) and every attribute moved by 3 down, 0 or 3 up. One regression, with a constant for each saved match, gives the cost of each level. Substitutes start at 100%. The assistant manager makes substitutions as in the game, so the costs include being taken off sooner. The game was FM27 27.1.1.

| Run | Matches | Players | Tactic |
|---|---|---|---|
| Ability 8, 12, 16 (three runs of 5,000 replays) | 8 | every player of both sides set to 8, 12 or 16 | the saved tactics |
| Three tactic runs (5,000 replays each) | 12 | everyone at 12 | the owner's tactic, and two game presets (Gegenpress, Tiki-Taka), familiarity held at 80 |
| Part A (15,000 replays) | 12 | the real players of both sides, as saved | the saved tactics |

A pilot came first on each run. Noise left after the pilot gave a standard error of about 0.008 xPts per level and run.

## The costs

Cost of one outfield starter against 100%, in attribute points (E). It is the average of the seven runs, with the standard error of that average.

| Level | Cost in attribute points (SE) | Range over the runs | Owner's squad (Part A) |
|---|---|---|---|
| condition 90% | 1.1 (0.08) | 1.0 to 1.6 | 1.0 |
| condition 85% | 1.7 (0.06) | 1.4 to 1.9 | 1.6 |
| condition 80% | 2.1 (0.05) | 1.9 to 2.3 | 2.3 |
| condition 70% | 3.2 (0.11) | 2.8 to 3.6 | 3.3 |
| condition 60% | 4.3 (0.17) | 3.5 to 4.8 | 4.5 |
| sharpness 90% | 0.2 (0.12) | -0.1 to 0.9 | 0.2 |
| sharpness 75% | 1.0 (0.13) | 0.5 to 1.4 | 1.0 |
| sharpness 60% | 1.7 (0.09) | 1.3 to 2.0 | 1.6 |
| sharpness 50% | 2.1 (0.11) | 1.8 to 2.6 | 2.2 |
| sharpness 35% | 2.7 (0.08) | 2.4 to 3.1 | 2.8 |

How the points were worked out: the cost in xPts divided by what one point on every attribute of that starter is worth, which was 0.028 to 0.036 xPts a game depending on run and position mix (0.032 pooled, 0.034 on the owner's squad).

The same costs in xPts a game, for one outfield starter. The six levelled runs are pooled (standard error 0.003). Part A is in brackets with its t value.

| Level | Six levelled runs | Owner's squad (t) |
|---|---|---|
| condition 90% | -0.037 | -0.033 (-6.9) |
| condition 85% | -0.054 | -0.055 (-11.4) |
| condition 80% | -0.067 | -0.078 (-16.3) |
| condition 70% | -0.100 | -0.113 (-23.8) |
| condition 60% | -0.136 | -0.153 (-31.9) |
| sharpness 90% | -0.008 | -0.007 (-1.5) |
| sharpness 75% | -0.031 | -0.034 (-7.1) |
| sharpness 60% | -0.055 | -0.055 (-11.6) |
| sharpness 50% | -0.067 | -0.075 (-15.4) |
| sharpness 35% | -0.087 | -0.097 (-20.2) |

Every level except sharpness 90% is clear of noise in every run (t of 4 to 20). Sharpness 90% is only just clear when the runs are pooled (t -2.7); the app's value for it is small and less sure. In real points, not xPts, the costs are a little larger, because low condition also costs finishing.

Each level costs most in defence. At 60% condition the team concedes 0.19 more xG a game and creates 0.09 less.

## Does the cost depend on the match's strength? No

At ability 8, 12 and 16 the ten levels together did not differ (p 0.11). The cost in points is the same in a weak match as in a strong one. The owner's squad paid 10 to 15% more xPts at 70% condition and below (p 0.007), but one attribute point is also worth more there, so in attribute points it is the same.

## Does a better player lose more? Yes, but less than a multiplier says

Within a match, a starter whose attributes are higher than his team-mates' and opponents' loses more when tired or unsharp. The extra, per attribute point above the rest, pooled over all seven runs:

- condition 60%: -0.0074 xPts a game (t -5.8)
- condition 70%: -0.0078 (t -6.1)
- condition 80%: -0.002 (t -1.8)
- sharpness 75% and below: -0.004 to -0.007 (t -3.2 to -5.5)
- nothing at condition 85% and 90% or sharpness 90%

A multiplier on the rating would predict about twice that (the lab measured 40% to 65% of it). So the cost is half-way between a multiplier and a fixed cost. What matters is a player's quality relative to the others on the pitch. Raising every player in the match leaves the cost unchanged. For a starter two points above his team-mates at 60% condition the difference is about 0.01 to 0.02 xPts a game.

## Positions and the goalkeeper

- **No position has its own curve.** In each ability run one position differed from the pooled curve at t of 3 or more, and a different one each time. None did in the three tactic runs. With 60 position tests a run, that is what chance gives. On the owner's squad the defensive midfielder cost less at 60% condition and 35% sharpness, but a point on his attributes is also worth less (0.027 against 0.032 a game), so in attribute points he costs the same.
- **The goalkeeper:** low condition costs points (60%: -0.062 xPts, t -6.1 on the levelled squads; -0.050, t -3.2 on the owner's) and goals (about +0.19 against). Low sharpness costs real goals without more xG against (+0.12 to +0.22 a game at 75% and below). That is worse shot-stopping, and expected points cannot see it. An attribute point on a goalkeeper is worth only 0.006 xPts a game, so the outfield curves are the nearest fit, and expected points understate his cost.

## Minutes played

The assistant takes tired players off sooner. Outfield starters at 100% play about 93.5 minutes on average (93.8 on the owner's squad, stoppage time included). At 80% condition they play 87.7 and at 60% 82 to 83. Sharpness barely changes minutes (91 to 94). The costs above include this, as in the game.

## The tactic

- **Condition costs the same under all three tactics** (p 0.81).
- **Low sharpness costs the same under the two game presets** (p 0.69). The owner's own tactic pays about 0.02 to 0.03 xPts a game more at sharpness 60% to 90% (p 0.008 against Tiki-Taka, 0.07 against Gegenpress). At 50% and 35% the three agree. One tactic cannot say which part of it causes this, and the extra is at most about 1.5 points a season for a player.

## One player against the whole squad

Changing the whole squad at once, divided by eleven, gave about the same cost as one player at a time, perhaps slightly more at the lowest levels. So the costs can be applied player by player.

## How sure

- High for the ten costs: seven runs agree in attribute points, and the owner's own squad matches.
- Likely but small for sharpness 90%.
- The form between a multiplier and a fixed cost is measured (p 0.001 on the owner's squad; six of the seven runs show it alone, p 0.012 to 0.001; the pooled figures are the t values above), but the weight is only roughly one half.

## What was not tested

- Condition below 60% and sharpness below 35%.
- Condition lost during a match, and recovery or sharpness gain between matches. This is one replay at a time.
- Whether a player with high Stamina or Natural Fitness loses less at the same starting condition. Those attributes were only moved with all the others.
- One tactic of the owner's and two presets: not enough to say which feature of a tactic raises the sharpness cost.
- The assistant manages substitutions in every replay. A human manager's choices were not tested.

## What the app does with it

The design `docs/superpowers/specs/2026-12-01-fm27-lab-fitness-costs-design.md` turns these costs into engine parameters (`conditionCost`, `sharpnessCost`), with the untested end of each curve kept as a derived guess. It reads one outfield curve for every position and for the goalkeeper. The old factor curves go.
