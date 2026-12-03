# What each attribute is worth in the owner's own tactic

Date: 3 December 2026. This summarises the owner's own FM27 Match Lab, Study 40 (the lab's findings file `docs/app-findings/2026-12-02-saved-tactic-values.md` and study page `docs/studies/40-saved-tactic-values.md`, in the separate lab repository; final), and the app's own scoring of its replays with `tools/lab_scoring`. The game is FM27 27.1.1. The design it answers is `docs/superpowers/specs/2026-12-02-fm27-attribute-values-in-the-saved-tactic-lab-study-design.md`.

## Answer in short

- **The owner's tactic values the same attributes in the same order as the forum's four-tactic test** (correlation 0.94) and the lab's earlier Study 13b (0.86). The top five are Pace, Acceleration, Jumping Reach, Stamina and Anticipation.
- **The app's rating is right in size.** Scored against the replays it predicts at a slope of 1.04 (SE 0.03).
- **The role score adds nothing beside the position score.** Its best share of the rating is 0.04 (SE 0.025), against the 0.30 it had.
- **The app's emphasis by position helps, and four cells of it were wrong** by more than 2.5 standard errors: Stamina for the wide attacking midfielders (too low), Jumping Reach and Acceleration for the defensive midfielder (too high) and Stamina for the centre back (too high).
- **The lab's finding misreads the app's emphasis.** Its "Now (app)" column is not what the app does, so its suggestions for the striker and the full backs call for nothing.
- **No bend within four levels either way, and nothing measurable for the weaker foot.**
- **Finishing and the goalkeeper's shot-stopping show only in real points,** not in expected points.

## What was asked

The app's rating was built from other people's tactics: base weights from a forum test of four tactics, emphasis by position from another forum campaign on a 3-4-2-1 for six positions, and FM26's tables for the other seven. The question was what one level of each attribute is worth for each slot of the tactic the owner plays, on his own squads.

## Method

- **Matches:** 19 saved matches from the owner's two saves, the squads as saved, the saved tactic with its roles and instructions, everyone at full condition and sharpness with no jadedness, the assistant managing.
- **The draw, in every replay:** every attribute of every starter moves −4, 0 or +4 levels (a third each), held within 1 to 20; the goalkeeping attributes for the goalkeeper only; the hidden and personality attributes and the weaker foot the same way.
- **Size:** 39,960 replays, each on its own seed, with a constant for each saved match.
- **Groups, by the slot in the saved tactic:** goalkeeper (19 slots over the matches), full backs at D (L) and D (R) (38), centre backs (38), wide attacking midfielders (38), strikers (30), the first layout's two midfielders, M (C) in possession and DM out of it (22), and three small groups from the second layout: a defensive midfielder, one who is DM in possession and M (C) out of it, and one who is AM (C) in possession and M (C) out of it (8 each).
- **Units:** league points a season of 38 matches for one level in one player. For a 46-match league, multiply by 1.21.

## The team's values, beside the forum's weights

One level in one outfield player, any slot, a season (SE 0.010 for each).

| Attribute | Lab | Forum base weight | Lab ÷ forum × 100 |
|---|---|---|---|
| Pace | 0.223 | 49.8 | 0.45 |
| Acceleration | 0.192 | 44.4 | 0.43 |
| Jumping Reach | 0.142 | 25.9 | 0.55 |
| Stamina | 0.136 | 31.5 | 0.43 |
| Anticipation | 0.079 | 20.4 | 0.39 |
| Balance | 0.062 | 13.0 | 0.48 |
| Dribbling | 0.061 | 9.2 | 0.67 |
| Pressure | 0.045 | 20.1 | 0.22 |
| Concentration | 0.043 | 15.3 | 0.28 |
| Composure | 0.038 | 4.6 | 0.82 |
| Vision | 0.031 | 3.7 | 0.83 |
| Work Rate | 0.022 | 11.3 | 0.19 |
| Strength | 0.021 | 15.5 | 0.13 |
| Determination | 0.019 | 7.1 | 0.27 |
| Decisions | 0.019 | 4.3 | 0.45 |
| Finishing | 0.014 in expected points | 8.8 | 0.16 |
| Agility | 0.007 | 6.1 | 0.12 |
| Long Shots | 0.002 | 6.4 | 0.04 |
| Dirtiness | −0.031 | none | |

For this tactic the forum weighs Strength, Work Rate, Pressure and Long Shots too much, and Dribbling, Composure and Vision too little. The lab suggests base weights of about 5, 5, 10, 14 and 8 for Strength, Work Rate, Pressure, Dribbling and Composure.

## Each group's value over the team's

The lab's ratio for the five attributes that matter most, with its standard error.

| Attribute | CB | FB | W | ST | M (C)/DM | DM | DM/M (C) | AM (C)/M (C) |
|---|---|---|---|---|---|---|---|---|
| Pace | 0.59 (0.10) | 1.05 (0.11) | 1.19 (0.11) | 1.25 (0.12) | 0.99 (0.13) | 1.12 (0.21) | 0.71 (0.21) | 1.09 (0.21) |
| Acceleration | 1.03 (0.12) | 0.91 (0.12) | 1.02 (0.12) | 1.07 (0.14) | 1.00 (0.15) | 1.25 (0.25) | 0.76 (0.25) | 0.92 (0.25) |
| Jumping Reach | 1.64 (0.18) | 1.07 (0.17) | 0.57 (0.15) | 1.67 (0.20) | 0.21 (0.20) | 0.24 (0.33) | 0.34 (0.33) | 0.38 (0.33) |
| Stamina | 0.41 (0.16) | 1.14 (0.18) | 1.46 (0.19) | 1.02 (0.19) | 1.27 (0.23) | 1.60 (0.36) | 0.02 (0.34) | 0.71 (0.35) |
| Anticipation | 0.68 (0.28) | 1.06 (0.30) | 0.51 (0.28) | 1.35 (0.35) | 1.03 (0.38) | 1.97 (0.64) | 0.97 (0.60) | 1.81 (0.63) |

Also: Dribbling for the wide attacking midfielders 1.91 (0.46), and Balance for them 0.65 (0.36).

**One level on every attribute, by group** (expected points a season, one player): striker 1.45 (SE 0.16), wide attacking midfielder 1.38 (0.14), full back 1.16 (0.14), centre back 1.06 (0.14), M (C)/DM 0.76 (0.18), and for the small groups 1.44, 0.69 and 1.04 (0.30 each). The goalkeeper is 0.30 in expected points and 1.7 (SE 0.6) in real points.

## The bend, the foot and the goalkeeper

- **The bend:** the value of a level from −4 to the saved value against the saved value to +4 differs for no attribute by 2 standard errors. Pace and Acceleration lean toward less gain at the top, as the app's curves have it. The starters' values sit mostly at 9 to 14, so the ends of the scale are not tested.
- **The weaker foot:** 0.008 a season a level for the team (SE 0.010), and no group or flank differs. The app's weight implies about 0.024, within 2 standard errors.
- **The goalkeeper, in real points a season for one level:** Agility 0.63 (SE 0.07; the app's table has 0.50), Reflexes 0.47 (0.45), Aerial Reach 0.23 (0.19), Acceleration 0.16 (0.07), Concentration 0.11 (0.13), Handling −0.01 (0.07), Command of Area 0.05 (0.07). The app's table stands.
- **Real points and expected points:** expected points are worked out from expected goals and cannot see what changes how often a shot goes in. Finishing is 0.01 expected points for a striker and 0.23 real points (SE 0.06). For everything else the two agree, and real points are two and a half to three times noisier.

## The app's own scoring (3 December 2026)

`tools/lab_scoring` rates each configuration's ten outfield starters with the standard profile, with the saved attributes plus the configuration's changes (`lab-scoring study40`), and `fit40.py` turns the change in rating into expected points a game (rating points × 0.0338 ÷ the rating points one attribute point is worth in that match, 10.07 on average) and fits the result on it with a constant for each saved match. A slope of 1 means rating differences are right in size. "Share" is the share of the variance within a match that the rating explains; one replay is noisy, so the shares are small and only their order matters.

| What is fitted | Slope (SE) | Share |
|---|---|---|
| The whole rating as the app gave it (role share 0.30) | 1.037 (0.028) | 0.03422 |
| The position score alone | 0.929 (0.024) | 0.03746 |
| The role score alone | 0.352 (0.024) | 0.00559 |
| Position and role, each free | 0.915 (0.025) and 0.039 (0.025) | 0.03752 |
| Role share 0.05 | 0.960 (0.024) | 0.03752 |
| Role share 0.05 and the four cells below | 0.974 (0.024) | 0.03850 |
| No emphasis at all, role share 0.05 | 0.985 (0.025) | 0.03661 |

- **The role score's best share is 0.041 (SE 0.025).** The same scoring of Study 38 gave 0.083 (SE 0.035). Weighted by their errors the two give 0.054 (SE 0.020).
- **What the emphasis adds, beside one table for every position, predicts at 0.65 (SE 0.10).** By group it is 0.98 (SE 0.17) at the centre backs and 1.25 (SE 0.28) at the strikers, both Purity's measured rows, and not different from 0 at the full backs (−0.15, SE 0.33) or the wide attacking midfielders (0.29, SE 0.24), whose emphasis was FM26's.
- **Free values do not beat the app.** Fitted on half the replays and tested on the other half:

  | Fit | In the fitted half | In the other half |
  |---|---|---|
  | A free value for each group and attribute (152 terms) | 0.04527 | 0.03448 |
  | A free value for each attribute, one for the team (19 terms) | 0.03872 | 0.03722 |
  | The app's position and role scores, each with a free slope | 0.03752 | 0.03735 |
  | One table for every position | 0.03667 | 0.03658 |

  The lab's values by group are too noisy to use in place of the profile's.
- **The lab's base weights for this tactic** add 0.0006 to the share on the replays they were fitted on.

## Where the finding is wrong about the app

**Corrected in the lab on 3 December 2026** (its commit f0e33b4): the finding now works the lab's values out as the app does, dividing by the position's level, and sets the full backs against D (L) and D (R). On that footing the striker and the full backs agree with the app, and what differs is the four cells below: Jumping Reach (about 0.2 against 1.00) and Acceleration (about 1.1 against 1.49) for the defensive midfielder, Stamina for the centre back (0.45 against 1.00) and for the wide attacking midfielders (1.42 against 0.69). It also corrected its rows for D (C) and AM (C), which had the same error. What follows is the finding as first written.

The finding's "Now (app)" column for `measuredEmphasis` takes the app's multiplier to be the position's value ÷ the team's, capped at 2. The profile does something else: it first divides by the position's level (its summed values over the team's), and leaves a cell alone when it is within the position's margin. It also sets the owner's full backs against the app's wing-back positions; they play at D (L) and D (R), whose emphasis was FM26's.

The app's real multipliers, read from the weights the engine builds (`cells40.py`), beside the lab's ratios. A position's weights are divided by their sum, so only the shape along a row matters.

| Position | Pace | Acceleration | Stamina | Jumping Reach | Anticipation |
|---|---|---|---|---|---|
| ST (C), app | 1.00 | 0.85 | 0.74 | 1.37 | 1.00 |
| ST, the lab's ratios | 1.25 | 1.07 | 1.02 | 1.67 | 1.35 |
| D (L) and D (R), app | 1.10 | 0.97 | 1.13 | 1.15 | 1.13 |
| FB, the lab's ratios | 1.05 | 0.91 | 1.14 | 1.07 | 1.06 |
| D (C), app | 0.77 | 1.00 | **1.00** | 1.82 | 1.00 |
| CB, the lab's ratios | 0.59 | 1.03 | **0.41** | 1.64 | 0.68 |
| DM, app | 1.00 | **1.49** | 1.00 | **1.00** | 1.00 |
| DM (8 slots), the lab's ratios | 1.12 | 1.25 | 1.60 | **0.24** | 1.97 |
| M (C)/DM (22 slots), the lab's ratios | 0.99 | 1.00 | 1.27 | **0.21** | 1.03 |
| AM (L) and AM (R), app | 1.14 | 1.10 | **0.69** | 0.87 | 1.04 |
| W, the lab's ratios | 1.19 | 1.02 | **1.46** | 0.57 | 0.51 |

- **The striker:** the finding says the app gives 2.0 for Acceleration, Pace, Jumping Reach and Anticipation and calls it too steep. The app gives 0.85, 1.00, 1.37 and 1.00, which is the lab's shape (the lab's ratios ÷ 1.25 are 0.86, 1.00, 1.34 and 1.08).
- **The full backs:** the finding says the app gives Jumping Reach 0.45. That is the wing backs' cell; at D (L) and D (R) it is 1.15, against the lab's 1.07.
- **The defensive midfielder:** the finding says the app gives Pace 0.32, Stamina 0.47 and Anticipation 0.13. It gives 1.00 for each. What differs is Jumping Reach and Acceleration.

## The four cells

The best value for each cell, the other cells as they were and the role share at 0.05, found by trying every 0.05 and taking the rating as it is (`cells40.py`).

| Cell | Was | Best alone (one-SE range) | Best with the others set | Set to |
|---|---|---|---|---|
| AM (L) and AM (R), Stamina | 0.69 | 1.60 (1.45 to 1.80) | 1.60 | 1.5 |
| DM, Jumping Reach | 1.00 | 0.40 (0.15 to 0.65) | 0.30 | 0.3 |
| D (C), Stamina | 1.00 | 0.50 (0.35 to 0.60) | 0.50 | 0.5 |
| DM, Acceleration | 1.49 | 1.20 (1.05 to 1.35) | 1.10 | 1.1 |
| M (C), Jumping Reach | 0.74 | 0.20 (0.00 to 0.55) | 0.80 | left at 0.74 |

Jumping Reach at M (C) looked wrong in the lab's ratios (0.21 for the M (C)/DM group) and does not hold up. Most of the central midfielders' slots are M (C) in possession and DM out of it, so the two cells cannot be told apart there; once the defensive midfielder's cell is set, the best value at M (C) is where it already was.

## League points at the app's positions

`ResultsWorth` blends a slot's two positions by the weight the rating uses, so `worth40.py` fits the values the same way: for each position, each starter's change in levels times the share of his slot that the position holds. Expected points a 38-match season for one level; Finishing in real points. Cells at 3 standard errors or more:

| Position (SE of a cell) | Cells |
|---|---|
| D (L) and D (R) (0.021) | Pace 0.24, Acceleration 0.17, Stamina 0.16, Jumping Reach 0.15, Balance 0.10, Anticipation 0.08, Dribbling 0.07, Composure 0.06 |
| D (C) (0.021) | Jumping Reach 0.24, Acceleration 0.20, Pace 0.13, Balance 0.09 |
| DM and M (C) together (0.021) | Pace 0.22, Acceleration 0.19, Stamina 0.14, Anticipation 0.10 |
| AM (L) and AM (R) (0.021) | Pace 0.27, Stamina 0.20, Acceleration 0.20, Dribbling 0.11, Jumping Reach 0.08; Finishing 0.22 (SE 0.05) |
| ST (C) (0.024) | Pace 0.28, Jumping Reach 0.24, Acceleration 0.20, Stamina 0.14, Anticipation 0.11, Balance 0.10, Concentration 0.10; Finishing 0.22 (SE 0.06) |
| AM (C) (0.067) | too few slots: Pace 0.26 and nothing else at 3 standard errors |

These agree with the finding's table by group. Purity's striker row, which the app had, is about twice these (Pace 0.60, Acceleration 0.48, Jumping Reach 0.49): one club and one tactic.

## How sure

- **Solid:** the order of the attributes; the role score's small share (two studies agree); the centre back's and the striker's emphasis; the wide attacking midfielders' Stamina; league points for the striker, centre back, full back and wide attacking midfielder.
- **Likely:** the defensive midfielder's two cells and the central midfielders' league points (few slots, and split between two positions).
- **Weak:** anything for the central attacking midfielder (8 slots, one phase).

## What this does not say

- **Two saves, one tactic each.** The values are for these roles in these shapes. The forum's base weights and Purity's rows, from other tactics, stay as the guard against that.
- **Every attribute moves at once,** so each value is measured among ten other changed players.
- **Nothing for the wing-back positions, M (L) or M (R):** the owner's tactics have no player there.
- **Whether a rating point is worth the same at every slot.** One level on every attribute measured about twice as much in a striker as in the first layout's central midfielders, about 2 standard errors apart. The app counts them the same.

## What the app does with it

Designed in `docs/superpowers/specs/2026-12-03-fm27-injury-floor-role-share-and-emphasis-design.md` and built by `docs/superpowers/plans/2026-12-03-fm27-injury-floor-role-share-and-emphasis.md`, at the owner's decisions of 3 December 2026:

- **The role score is 5% of an outfield rating** in the standard profile, and the position score 95%.
- **The four cells are set** in the profile's `labEmphasis`.
- **`resultsWorthRules` takes the table above,** with Purity's rows kept for the central attacking midfielder, the wing backs and the goalkeeper.
- **Left alone:** the base weights (the owner's choice), the curves, the weaker foot and the goalkeeper's table.
