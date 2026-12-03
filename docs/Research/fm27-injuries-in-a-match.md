# Who gets injured in an FM27 match

Date: 3 December 2026. This summarises the owner's own FM27 Match Lab, Study 39 (the lab's findings file `docs/app-findings/2026-12-02-injuries.md` and study page `docs/studies/39-injuries.md`, in the separate lab repository; final). It is a controlled test of one thing, the match itself, on game version 27.1.1. The design it answers is `docs/superpowers/specs/2026-12-02-fm27-injuries-in-a-match-lab-study-design.md`.

## Answer in short

- **A starter who kicks off tired is injured more often, but only steeply below about 70% condition.** From 100% down to 75% the risk rises gently (×1.3 at 75 to 79%). At 65 to 69% it is ×2.7, at 60 to 64% ×6 and at 50 to 54% ×24.
- **Jadedness barely moves the risk:** ×1.12 at most, at 800 to 1,000.
- **Injury Proneness matters:** 16 to 20 is ×1.5 against 1 to 5, and it multiplies with low condition.
- **Sharpness matters only through condition.**
- **Every injury the engine gives ends the player's match.** How long he is then out is not the match engine's to say.
- **A substitute is hurt at about a fresh starter's rate a minute,** so half a match is about half the risk.

## What was asked

Two of the app's rules kept a player out whatever his rating, on injury risk nobody had measured in FM27: the condition floor (85%, the old app's) and the rule that rests a player above jadedness 400. The lab had already measured what tiredness and jadedness cost in the match. What was left to justify the two rules was the risk of losing the player.

## Method

- **Can the lab see an injury?** Yes. The engine records it as an incident with its minute, the player leaves the pitch for good and a replacement comes on within about a minute. In 1,995 replays of an earlier study's configurations, 1 starter in 179 was injured a match.
- **The run:** 39,982 replays of 20 saved matches from the owner's two saves, each on its own seed, the squads as saved, the saved tactic, the assistant managing.
- **Drawn for every starter of the tested team, the goalkeeper included:** condition evenly from 50 to 100%; sharpness evenly from 35 to 100%; jadedness 0 half the time and otherwise evenly from 400 to 1,000; Injury Proneness evenly from 1 to 20.
- **As saved:** age, Natural Fitness, the substitutes and the opponent.
- **The pilot** showed the written values in the engine's input and that the engine reads Injury Proneness (a whole eleven at 20 had 40 injured starters in 320 replays, at 1 it had 16).
- **Size:** 439,802 starters of the tested team, 19,735 of them injured.

## The rates

Injured starters in every 1,000 a match. Every other draw is mixed in evenly, so the levels are higher than a fresh squad's; the ratios are what to read.

**Condition at kick-off:**

| Condition | Starters | Injured | In 1,000 (SE) | Against 95-100% |
|---|---|---|---|---|
| 95-100% | 51,846 | 450 | 8.7 (0.4) | 1.00 |
| 90-94% | 43,262 | 393 | 9.1 (0.5) | 1.04 |
| 85-89% | 42,954 | 420 | 9.8 (0.5) | 1.13 |
| 80-84% | 43,118 | 455 | 10.6 (0.5) | 1.22 |
| 75-79% | 43,349 | 498 | 11.5 (0.5) | 1.32 |
| 70-74% | 42,732 | 554 | 13.0 (0.6) | 1.49 |
| 65-69% | 43,436 | 1,009 | 23.2 (0.7) | 2.68 |
| 60-64% | 42,754 | 2,234 | 52.3 (1.1) | 6.0 |
| 55-59% | 43,304 | 4,758 | 110 (1.6) | 12.7 |
| 50-54% | 43,047 | 8,964 | 208 (2.2) | 24.0 |

**Jadedness:**

| Jadedness | In 1,000 (SE) | Against 0 |
|---|---|---|
| 0 | 43.0 (0.4) | 1.00 |
| 400-599 | 44.4 (0.8) | 1.03 (0.02) |
| 600-799 | 47.5 (0.8) | 1.10 (0.02) |
| 800-1,000 | 48.3 (0.8) | 1.12 (0.02) |

**Injury Proneness:**

| Injury Proneness | In 1,000 (SE) | Against 1-5 |
|---|---|---|
| 1-5 | 35.5 (0.6) | 1.00 |
| 6-10 | 41.6 (0.6) | 1.17 (0.03) |
| 11-15 | 49.0 (0.7) | 1.38 (0.03) |
| 16-20 | 53.3 (0.7) | 1.50 (0.03) |

**Sharpness:** 68 to 84% is ×1.14 against 85 to 100%, 52 to 67% ×1.37 and 35 to 51% ×1.52, over the whole range of condition.

**Age, as saved and not drawn:** 21 to 23 is ×0.95 against 17 to 20, and 24 to 34 is ×0.82.

**By position:** centre backs are hurt at 0.23 of an attacking midfielder's rate, strikers at 0.42, defensive midfielders at 0.65, full backs at 0.90 and the goalkeeper at 0.04.

**The fitted ratio for one step,** over the whole range of condition and over 75 to 100% only:

| Step | 50 to 100% condition | 75 to 100% only |
|---|---|---|
| 10 points less condition | 2.77 (a straight line does not fit) | 1.16 |
| 10 points less sharpness | 1.10 | 1.01 |
| 100 more jadedness | 1.015 | 1.013 |
| One point more Injury Proneness | 1.029 | 1.046 |

## How it works

- **The injury comes late, when the condition in the match is low.** 86% of injuries are in the second half. A starter who kicked off at 95 to 100% was hurt at a median of 71% in-match condition; one who kicked off at 50 to 64%, at 28%.
- **The match takes a fixed number of points of condition** (the lab's Study 36), so a man who kicks off below about 70% spends the second half where injuries come thick. That is why the risk turns steep there.
- **Sharpness acts through condition:** over 75 to 100% condition it is worth ×1.01 for 10 points.
- **The risks multiply** in the range the app works in. At 75 to 84% condition, tired alone is ×1.30, Injury Proneness 15 or more alone ×1.48, and both together ×1.90, against a product of 1.92.
- **Substitutes:** 7.5 injuries in 100,000 minutes, against 6.9 for a fresh starter (95 to 100% condition, no jadedness, sharpness 85% or more).

## Over a season

For one starter over 46 matches, from a base of 0.46 injuries a season at 95 to 100% condition:

- **At 80% condition every match:** ×1.3, about +0.15 injuries a season, one more in about seven seasons.
- **At 70%:** ×1.5, +0.23 a season.
- **At 65%:** ×2.7, +0.8 a season.
- **At jadedness 700:** ×1.10, +0.05 a season.
- **At Injury Proneness 15 instead of 5:** ×1.33 to ×1.57, +0.15 to +0.26 a season.

## How sure

- **The bands for condition are solid:** more than 40,000 starters in each, six times the injuries the design asked for.
- **Jadedness is solid as "small":** ×1.12 with a standard error of 0.02.
- **Injury Proneness is solid in size, likely in shape:** ×1.03 to ×1.05 a point depending on the range fitted.
- **Age and Natural Fitness are weak:** as saved and not drawn, so their ratios are partly the players'.
- **Not checked against the game.** The design asked for a saved match with an injury, replayed on its own seed. No match in the app's history has one. A saved match replays exactly, so the engine's injury should be the game's.

## What this does not say

- **How long an injured player is out,** and whether that depends on condition or Injury Proneness. No such field was found in what the engine writes.
- **Injuries in training,** and anything jadedness does over weeks.
- **Two saves,** in the lower leagues and the Championship; the assistant manages and may take a tired man off.

## Where the finding is wrong about the app

**Corrected in the lab on 3 December 2026** (its commit f0e33b4): the finding now reads `restLimitRules` as jadedness limits, says a match's injuries give no basis for moving them with Injury Proneness or age, and puts the injury-prone step on the condition floor, as the app's `injuryProneFloor` has it. What follows is the finding as first written.

Its table of parameters suggests, for `restLimitRules`, "a step of 0.10 in the condition limit for every 3 points above 10". Those rules set a player's **jadedness** limit for Rest's advice; the app has no condition limit that moves with Injury Proneness. Read as a condition floor the suggestion is also too large: the risk between 70% and 100% is nearly flat, so matching a ×1.3 risk by condition there takes 20 points and buys almost nothing. What the bands support is one step near the floor, where the risk turns: ×1.5 on the 13 in 1,000 at 70 to 74% is about 19, close to the next band down (23 at 65 to 69%).

## What the app does with it

Designed in `docs/superpowers/specs/2026-12-03-fm27-injury-floor-role-share-and-emphasis-design.md` and built by `docs/superpowers/plans/2026-12-03-fm27-injury-floor-role-share-and-emphasis.md`, at the owner's decisions of 3 December 2026:

- **`conditionFloor` is 0.70,** where the risk turns steep, and FM27 measured.
- **A player with Injury Proneness 15 or more has a floor of 0.75** (`injuryProneFloor`), derived from the figures above.
- **The rule that rests a player above jadedness 400 stays,** and so do Rest's limits. Their stated reasons now say that injury is not among them.
- **No injury cost is charged in the rating.** Between 70% and 95% it is +0.001 to +0.005 injuries a match, and how long a player is out is not known.
