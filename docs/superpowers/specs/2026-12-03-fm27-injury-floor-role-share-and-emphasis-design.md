# The condition floor from measured injuries, the role score's share, four emphasis cells and league points: design

Written 3 December 2026, from FM27 Match Lab's Studies 39 (injuries in a match) and 40 (attribute values in the saved tactic), both final, and from the app's own scoring of Study 40's replays. Nothing here is built.

## 1. Intent

Two of the app's rules rested on figures nobody had measured in FM27: the condition below which a player is left out (85%, the old app's), and the 30% of every outfield rating that is a role score. The lab has now measured both. The owner held the role score's share for Study 40 on 2 December 2026, and the fitness rules for Study 39.

The owner judges the app by what it shows. What he should see after this: a tired player is left out only where the injury figures say the risk turns steep, the rating follows what wins matches in his own tactic a little more closely, and Scouting and Contracts give a league-points figure at his full backs, wide attacking midfielders and central midfielders, where they now say "not measured".

## 2. Goals

- The condition floor is the measured one: 70%, and 75% for a player whose Injury Proneness is 15 or more.
- The role score is 5% of an outfield rating, and the position score 95%.
- Four emphasis cells of the standard profile take the lab's measured value.
- The league-points table is the lab's for the positions of the owner's tactic.
- The stated reasons for the jadedness rules say what Study 39 found.
- The app's rating can be scored against Study 40's replays with a kept tool, and the build is checked with it.
- The owner sees what changes on the captured squad and on his own before the app is installed.

## 3. Non-goals

- The base weights (`outfieldBaseWeights`), the curves, the weaker foot's weight and the goalkeeper's table. The owner chose to leave the base weights; the lab found no bend, nothing measurable for the foot, and the goalkeeper's table within its errors.
- The rule that leaves a player above jadedness 400 out of lesser matches, and Rest's limits by age, Natural Fitness, Stamina and Injury Proneness. The owner chose to keep both. Only their stated reasons change.
- An injury cost in the rating or the planner.
- The emphasis of the striker, the full backs, the central attacking midfielder and the wing backs.
- A weight for each slot (the lab found one level on every attribute worth 1.4 league points a season in a striker and 0.7 to 0.8 in a central midfielder; not solid enough to build on, section 13).
- The carried-over profile, the engine-tests profile and the port check.
- Any screen's layout.

## 4. Anti-goals

- **Taking the lab's "Now (app)" column for the emphasis as the app's.** It is wrong (section 6.3). Building its suggestions for the striker, the defensive midfielder's Pace, Stamina and Anticipation, or the full backs' Jumping Reach would move cells that already agree with the measurement.
- **Replacing the profile's tables with the lab's tables by group.** Fitted on half of Study 40's replays and tested on the other half, they predict worse than one table for every position (section 6.2).
- **A floor the owner cannot overrule.** His setting in Settings still replaces the engine's floor, and he can still pick a player below it.
- **A silent default for Injury Proneness.** A player whose record lacks it is an error that names him and the column.

## 5. Constraints

- The engine's rules in `CLAUDE.md`: every tunable number in `EngineParameters` or a `RatingProfile` with an evidence label and a source; every rule with a test where it changes an outcome and one where it does not; the same inputs give the same lineup; sentences in `Reporting/`, every `switch` exhaustive.
- `EngineParameters` stays at or under 1,024 bytes. It holds 127 parameters, each one pointer wide (1,016 bytes), so this design adds one parameter and no more.
- The lab's files are private to the lab. Nothing from its `runs/` and nothing from the owner's saved state goes into this repository.
- Source strings that name a `.py` file "(branch customizable-tactics)" are tested and are not reworded. A source may be added to after such a string.

## 6. The evidence

### 6.1 Study 39: injuries in a match (the lab's `docs/app-findings/2026-12-02-injuries.md`, final)

39,982 replays of 20 saved matches. Every starter of the tested team drew a condition (50 to 100%), a sharpness, a jadedness and an Injury Proneness. 19,735 starters were injured, and every injury ended the player's match.

| Condition at kick-off | Injured per 1,000 starters (SE) | Against 95-100% |
|---|---|---|
| 95-100% | 8.7 (0.4) | 1.00 |
| 85-89% | 9.8 (0.5) | 1.13 |
| 80-84% | 10.6 (0.5) | 1.22 |
| 75-79% | 11.5 (0.5) | 1.32 |
| 70-74% | 13.0 (0.6) | 1.49 |
| 65-69% | 23.2 (0.7) | 2.68 |
| 60-64% | 52.3 (1.1) | 6.0 |
| 50-54% | 208 (2.2) | 24.0 |

- **The risk is nearly flat to 75% and steep below 70%.** Between 75% and 100% it rises by ×1.16 for every 10 points of condition lost. Below 70% it doubles about every 5 points.
- **Injury Proneness:** 16 to 20 against 1 to 5 is ×1.50 (SE 0.03); 11 to 15 is ×1.38. In the 75 to 100% range a point is ×1.046. It multiplies with low condition (tired and prone together ×1.90, the product 1.92).
- **Jadedness:** ×1.03 at 400 to 599, ×1.10 at 600 to 799, ×1.12 at 800 to 1,000 (SE 0.02). Under the 1.2 the study's design set as the least that would change the app.
- **Sharpness** matters only through condition (×1.01 for 10 points, in the 75 to 100% range).
- **Age,** as saved and not drawn: older players were hurt less (24 to 34 against 17 to 20, ×0.82).
- **A substitute** is hurt at about a fresh starter's rate a minute.
- **Not measured:** how long a player is out, and injuries in training.
- **Not checked against the game:** no saved match in the app's history has an injury to replay.

**One thing the finding has wrong about the app.** It suggests "a step of 0.10 in the condition limit for every 3 points above 10" for `restLimitRules`. Those rules set a player's jadedness limit for Rest's advice, not a condition limit. This design puts Injury Proneness at the condition floor instead (section 8.4).

### 6.2 Study 40: attribute values in the saved tactic (the lab's `docs/app-findings/2026-12-02-saved-tactic-values.md`, final)

39,960 replays of 19 saved matches. Every attribute of every starter moved −4, 0 or +4 levels.

- The owner's tactic values the same attributes in the same order as the forum's four-tactic test (correlation 0.94) and the lab's Study 13b (0.86). The top five are Pace, Acceleration, Jumping Reach, Stamina and Anticipation.
- No bend within ±4 levels. The weaker foot is worth nothing measurable, by group or by flank.
- Finishing and the goalkeeper's shot-stopping show only in real points, not in expected points.
- The goalkeeper's table agrees with the app's within its errors.
- League points a season for one level, by group, are in the finding. Section 6.4 refits them at the app's positions.

### 6.3 The app's own scoring of Study 40 (3 December 2026, a throwaway tool; section 8.7 keeps it)

The throwaway is in the design session's scratchpad, which a restart clears, so the plan carries its code in full: a Swift program that rates the configurations and four Python scripts (the fits of this section, the candidates, the best value for each cell, and section 6.4's league points).

Each configuration's ten outfield starters were rated with the standard profile, with the saved attributes plus the configuration's changes. The change in rating was turned into expected points a game as `tools/lab_scoring/fit.py` does for Study 38 (rating points × 0.0338 ÷ the rating points one attribute point is worth in that match, 10.07 on average). The result was fitted on it with a constant for each saved match. A slope of 1 means rating differences are right in size. "Share" is the share of the variance within a match that the rating explains; one replay is noisy, so the shares are small and only their order matters.

| What is fitted | Slope (SE) | Share |
|---|---|---|
| The whole rating as the app gives it (role share 0.30) | 1.038 (0.028) | 0.03422 |
| The position score alone | 0.929 (0.024) | 0.03746 |
| The role score alone | 0.352 (0.024) | 0.00559 |
| Position and role, each free | 0.915 (0.025) and 0.039 (0.025) | 0.03752 |
| Role share 0.05 | 0.960 (0.024) | 0.03752 |
| Role share 0.05 and the four cells of section 8.2 | 0.974 (0.024) | 0.03850 |
| No emphasis at all, role share 0.05 | 0.985 (0.025) | 0.03661 |

- **The rating is right in size.** Study 38 gave 0.74 for differences between players; Study 40, for changes to the same players, gives 1.04.
- **The role score adds nothing beside the position score.** Its best share is 0.041 (SE 0.025). Study 38 gave 0.08 (SE 0.035). Weighted by their errors the two give 0.054 (SE 0.020).
- **The present emphasis helps.** Beside one table for every position, what the emphasis adds predicts at 0.65 (SE 0.10). By group it is 0.98 (SE 0.17) at the centre backs and 1.25 (SE 0.28) at the strikers, and not different from 0 at the full backs (−0.15, SE 0.33) or the wide attacking midfielders (0.29, SE 0.24), whose emphasis is FM26's.
- **Free values do not beat the app.** Fitted on half the replays and tested on the other half:

  | Fit | In the fitted half | In the other half |
  |---|---|---|
  | A free value for each group and attribute (152 terms) | 0.04527 | 0.03448 |
  | A free value for each attribute, one for the team (19 terms) | 0.03872 | 0.03722 |
  | The app's position and role scores, each with a free slope | 0.03752 | 0.03735 |
  | One table for every position | 0.03667 | 0.03658 |

  The lab's values by group are too noisy to use in place of the profile's.
- **The lab's "Now (app)" column for `measuredEmphasis` is wrong.** It takes the app's multiplier to be the position's value ÷ the team's, capped at 2. The profile first divides by the position's level (its summed values over the team's), and leaves a cell alone when it is within the position's margin. The app's real multipliers, read from the weights the engine builds:

  | Position | Pace | Acceleration | Stamina | Jumping Reach | Anticipation |
  |---|---|---|---|---|---|
  | ST (C), app | 1.00 | 0.85 | 0.74 | 1.37 | 1.00 |
  | ST, the lab's ratios | 1.25 | 1.07 | 1.02 | 1.67 | 1.35 |
  | D (L) and D (R), app (FM26) | 1.10 | 0.97 | 1.13 | 1.15 | 1.13 |
  | FB, the lab's ratios | 1.05 | 0.91 | 1.14 | 1.07 | 1.06 |
  | D (C), app | 0.77 | 1.00 | 1.00 | 1.82 | 1.00 |
  | CB, the lab's ratios | 0.59 | 1.03 | **0.41** | 1.64 | 0.68 |
  | DM, app | 1.00 | **1.49** | 1.00 | **1.00** | 1.00 |
  | DM (8 slots), the lab's ratios | 1.12 | 1.25 | 1.60 | **0.24** | 1.97 |
  | MC/DM (22 slots), the lab's ratios | 0.99 | 1.00 | 1.27 | **0.21** | 1.03 |
  | AM (L) and AM (R), app (FM26) | 1.14 | 1.10 | **0.69** | 0.87 | 1.04 |
  | W, the lab's ratios | 1.19 | 1.02 | **1.46** | 0.57 | 0.51 |

  A position's weights are divided by their sum, so only the shape along a row matters. The striker's row has the lab's shape (the lab's ratios ÷ 1.25 are 1.00, 0.86, 0.82, 1.34, 1.08). The owner's full backs play at D (L) and D (R), not at the wing-back positions the finding compared them with, and their row agrees with the lab's.
- **Four cells disagree, each by more than 2.5 of the lab's standard errors** (bold above). The best value for each, the other cells as now and the role share at 0.05, found by trying every 0.05 and taking the rating as it is:

  | Cell | Now | Best alone (one-SE range) | Best with the others set |
  |---|---|---|---|
  | AM (L) and AM (R), Stamina | 0.69 | 1.60 (1.45 to 1.80) | 1.60 |
  | DM, Jumping Reach | 1.00 | 0.40 (0.15 to 0.65) | 0.30 |
  | D (C), Stamina | 1.00 | 0.50 (0.35 to 0.60) | 0.50 |
  | DM, Acceleration | 1.49 | 1.20 (1.05 to 1.35) | 1.10 |
  | M (C), Jumping Reach | 0.74 | 0.20 (0.00 to 0.55) | 0.80 |

- **Jumping Reach at M (C) does not hold up.** The owner was shown five cells and chose to build them. Most of the central midfielders' slots are M (C) in possession and DM out of it, so the two cells cannot be told apart there; once the defensive midfielder's cell is set, the best value at M (C) is 0.80, where it is 0.74 now. It is left as it is (section 10).
- **The lab's base weights for this tactic** (Strength 5, Work Rate 5, Pressure 10, Dribbling 14, Composure 8) add 0.0006 to the share on the replays they were fitted on. The owner chose to leave the forum's, which rest on about 1.05 million matches over four tactics.

### 6.4 League points at the app's positions (3 December 2026, the same throwaway tool)

`ResultsWorth` blends a slot's two positions by the weight the rating uses, so the values were fitted the same way: for each position, each starter's change in levels times the share of his slot that the position holds. Expected points a 38-match season for one level; Finishing in real points. Cells at 3 standard errors or more:

| Position (SE of a cell) | Cells |
|---|---|
| D (L) and D (R) (0.021) | Pace 0.24, Acceleration 0.17, Stamina 0.16, Jumping Reach 0.15, Balance 0.10, Anticipation 0.08, Dribbling 0.07, Composure 0.06 |
| D (C) (0.021) | Jumping Reach 0.24, Acceleration 0.20, Pace 0.13, Balance 0.09 |
| DM and M (C) together (0.021) | Pace 0.22, Acceleration 0.19, Stamina 0.14, Anticipation 0.10 |
| AM (L) and AM (R) (0.021) | Pace 0.27, Stamina 0.20, Acceleration 0.20, Dribbling 0.11, Jumping Reach 0.08; Finishing 0.22 (SE 0.05, real points) |
| ST (C) (0.024) | Pace 0.28, Jumping Reach 0.24, Acceleration 0.20, Stamina 0.14, Anticipation 0.11, Balance 0.10, Concentration 0.10; Finishing 0.22 (SE 0.06, real points) |
| AM (C) (0.067) | too few slots (8, in possession only): Pace 0.26 and nothing else at 3 standard errors |

These agree with the finding's table by group. The app's present striker row is about twice these (Pace 0.60, Acceleration 0.48, Jumping Reach 0.49).

## 7. Approaches

**The rating (role share and emphasis):**

1. **Numbers in the standard profile's file (chosen).** The role share and a short table of measured cells go into `rating_profile_fm27_four_tactics.json`, each with its evidence entry. The profile's base weights, curves, Purity's emphasis and the FM26 emphasis stay. It is the smallest change, every number keeps its own source, and section 6.3 shows it is also the best-predicting of the three.
2. **The lab's tables by group in place of the emphasis.** Rejected: they predict worse on replays they were not fitted on, the lab has no wing backs and too few central attacking midfielders, and it would throw away the striker's and centre back's rows that Study 40 confirms.
3. **A profile fitted to the owner's tactic.** Rejected: one tactic a save, and a change of shape or role would leave it wrong with no sign.

**The floor:**

1. **A hard floor at the measured point, one step higher for the injury-prone (the owner's choice).** One number moves and one rule is added, and the owner's setting still overrides.
2. **An injury cost set against the player's worth.** Rejected: between 70% and 95% it is +0.001 to +0.005 injuries a match (the lab's formula, 0.0087 × 1.16 for every 10 points below 100), far below what the rating already takes off a tired player (1.7 attribute points at 85%, 3.2 at 70%), and the lab could not measure how long an injured player is out, so the cost has no size.
3. **75% for everyone.** Offered to the owner and not chosen.

## 8. The design

### 8.1 The role score's share

- The standard profile's outfield `roleShare` becomes **0.05** and its `positionShare` **0.95**. `consensusShare` stays 0 and `roleScoreRule` stays as it is.
- The number lives in `rating_profile_fm27_four_tactics.json` as a top-level `"roleShare": 0.05`, read and checked as the goalkeeper's is (from 0 to 1, or the file is malformed and the error names it). The position share is 1 less it.
- Evidence **FM27 measured**. Source: the app's scoring of FM27 Match Lab's Studies 38 and 40 (`tools/lab_scoring`), best share 0.08 (SE 0.035) and 0.04 (SE 0.025); `docs/Research/fm27-attribute-values-in-the-saved-tactic.md`.
- The engine-tests profile keeps 0.70 and 0.30: it is a fixture for the tests that use it, and its numbers do not move. The carried-over profile is untouched. A goalkeeper's shares are untouched (role share 0).

### 8.2 Four measured emphasis cells

- A new section of the same file, `"labEmphasis"`, holds a multiplier for a position and an attribute. It **replaces** the multiplier that cell would otherwise take from `measuredEmphasis` or `fm26Emphasis`; every other cell is built as now, and the position's weights are divided by their sum as now.

  | Position | Attribute | Multiplier | Now |
  |---|---|---|---|
  | AM (L) | Stamina | 1.5 | 0.69 |
  | AM (R) | Stamina | 1.5 | 0.69 |
  | DM | Jumping Reach | 0.3 | 1.00 |
  | DM | Acceleration | 1.1 | 1.49 |
  | D (C) | Stamina | 0.5 | 1.00 |

  Each value lies inside both the range the lab's ratio gives when read along the app's row and the one-SE range of the app's own fit, rounded to one decimal.
- The file is malformed, with an error naming the file, the section and the offender, when a position is unknown or is the goalkeeper, an attribute is unknown or has no base weight, or a multiplier is below 0. A multiplier of 0 removes the attribute at that position, as a weight of 0 does now.
- Evidence entry `labEmphasis`, **FM27 measured**. Source: FM27 Match Lab, Study 40 (39,960 replays of the owner's two saves, one tactic each), each cell more than 2.5 standard errors from the app's former multiplier and set where the lab's ratio and the app's own fit agree; `docs/Research/fm27-attribute-values-in-the-saved-tactic.md`.
- **The check:** with the role share and these cells, the kept scoring tool (section 8.7) gives a slope of 0.97 (SE 0.024) and a share of 0.0385 on Study 40 for the whole rating as the engine gives it, against 1.04 and 0.0342 before. It passes at a slope from 0.95 to 1.00 and a share from 0.0383 to 0.0387. (The design's figure was worked out without the familiarity factors; before the change that made no difference to three decimals, the starters being in their own slots.)

### 8.3 League points

`resultsWorthRules` becomes:

| Position | League points a 38-match season for one level | From |
|---|---|---|
| ST (C) | Pace 0.28, Jumping Reach 0.24, Acceleration 0.20, Stamina 0.14, Anticipation 0.11, Balance 0.10, Concentration 0.10, Finishing 0.22 | the lab |
| AM (L), AM (R) | Pace 0.27, Stamina 0.20, Acceleration 0.20, Dribbling 0.11, Jumping Reach 0.08, Finishing 0.22 | the lab (new rows) |
| D (L), D (R) | Pace 0.24, Acceleration 0.17, Stamina 0.16, Jumping Reach 0.15, Balance 0.10, Anticipation 0.08, Dribbling 0.07, Composure 0.06 | the lab (new rows) |
| D (C) | Jumping Reach 0.24, Acceleration 0.20, Pace 0.13, Balance 0.09 | the lab |
| DM, M (C) | Pace 0.22, Acceleration 0.19, Stamina 0.14, Anticipation 0.10 | the lab (DM replaced, M (C) new) |
| AM (C) | as now | Purity |
| WB (L), WB (R) | as now | Purity |
| Goalkeeper | as now | Purity |
| M (L), M (R) | no row: "Not measured" | |

- A cell is in the table when its value is at least 3 standard errors above 0 in section 6.4's fit. Finishing is the real-points figure, since expected points cannot see it.
- Evidence stays **FM27 measured**. The source names both: the lab's Study 40 for the rows above marked so, fitted at the app's positions with the rating's phase weights, and Purity's tables for the central attacking midfielder, the wing backs and the goalkeeper.
- The sentence is unchanged ("Worth about +1.8 league points a season over A (FM27 measured on one tactic)."). The lab's rows are one tactic a save, so the bracket still holds.
- The figures are for 38 matches and are not scaled to the owner's league (section 13).

### 8.4 The condition floor

- `conditionFloor` becomes **0.70**, evidence **FM27 measured**. Source: FM27 Match Lab, Study 39, the bands of section 6.1; not checked against the game; `docs/Research/fm27-injuries-in-a-match.md`. The old source's two references are dropped: this is no longer the old app's rule.
- One new parameter, `injuryProneFloor`, a rule of two numbers: **from Injury Proneness 15, the floor is 0.75.** It holds the floor itself and not a step, so no two fractions are added. Evidence **derived**. Source: Study 39's ×1.38 at Injury Proneness 11 to 15 and ×1.50 at 16 to 20, which multiply with low condition; at 70 to 74% that takes 13 injured in 1,000 to about 19, close to the next band down (23 at 65 to 69%), so one band of 5 points keeps the prone player's risk at the floor near everyone else's. The 0.75 and the line at 15 are this design's.
- **A player's own floor** is `conditionFloor`, or the rule's floor when his Injury Proneness is at or over the line and the rule's floor is the higher. `RiskRules` holds it as one function, and everything that compares a condition with the floor calls it: the exclusion, the selector's left-out line, Rest's "low condition" and its count of days back to the floor.
- **The owner's setting is the floor for everyone.** When he has set a floor in Settings, the app hands the engine that figure as `conditionFloor` and as the rule's floor, so the injury-prone get no floor of their own. An owner who has a floor saved (turning "Use the engine's 85%" off stores 85%) sees no change in who is left out until he presses "Use the engine's 70%", and the comparison of section 8.9 says so.
- **The exclusion carries its floor.** `Exclusion.belowConditionFloor` holds the condition, the floor that applied and whether it was the injury-prone one, so each sentence can say so without working anything out. Three places name the floor, and each keeps its shape and gains the clause, with every number printed from the parameters:

  | Where | For anyone | For the injury-prone |
  |---|---|---|
  | `ErrorDescriptions` (a projected condition, and "Chosen by you, overriding: …") | "condition 68% is below the 70% floor" | "condition 72% is below the 75% floor for Injury Proneness 15 or over" |
  | The selector's left-out line (the next fixture, a condition as imported) | "below the 70% condition floor at 68%" | "below the 75% condition floor for Injury Proneness 15 or over at 72%" |
  | Rest's reason | "Condition 68% is below the 70% floor" | "Condition 72% is below the 75% floor for Injury Proneness 15 or over" |

- **No silent default.** A player with no Injury Proneness on his record is an error naming him and the attribute (`RatingError.missingAttribute`, as Rest already throws). `RiskRules.exclusion` becomes throwing; its three callers already sit in throwing code or are made to.
- The floor still does not apply to a player the owner picks himself, and `canBeOverridden` is unchanged.

### 8.5 The jadedness rules' stated reasons

No rule changes. The words do:

- `jadedThreshold`'s source gains: Study 39 found injury risk in a match ×1.03 at 400 to 599 and ×1.12 at 800 to 1,000, so the line rests on the cost in the match and on recovery, not on injury; kept as a hard rule at the owner's word of 3 December 2026.
- `restLimitRules`' source gains: Study 39 found no basis in a match for its Injury Proneness and age steps (jadedness moves injury risk by ×1.12 at most; older players were hurt less); kept at the owner's word of 3 December 2026, since training and recovery are out of the lab's reach. The part naming the `.py` file is not reworded.
- Rest's "What the game's messages mean" gains one line: "In a match, a player is injured more often when he kicks off tired, and steeply so below 70% condition; jadedness barely moves the risk. (FM27 measured)" The 70% is what was measured, so it is printed from the engine's own `conditionFloor` (`EngineParameters.fm27`), not from the owner's setting.

### 8.6 What is shown

- **Settings:** the button reads "Use the engine's 70%" (it prints the engine's figure). The explanation gains a sentence, built from the engine's parameters: "With the engine's floor, a player with Injury Proneness 15 or over is left out below 75%."
- **Fixtures and Match Selection:** the sentences of section 8.4's table. Fewer players are left out for condition.
- **Rest:** a player between his floor and 85% is no longer listed for low condition; the new line under the game's messages.
- **Scouting and Contracts:** a league-points line at full back, wide attacking midfield and central midfield in place of "Not measured"; a striker's figure about half what it was.
- **Every rating** moves a little. No layout changes.
- The pictures of Settings, Rest, Fixtures, Match Selection, Scouting and Contracts are looked at, light and dark.

### 8.7 The scoring tool

`tools/lab_scoring` gains Study 40 beside Study 38. It is the plan's **first task, built and run on the profile as it is now,** so that section 6.3's tables are reproduced by a kept tool before anything moves.

- `swift run -q lab-scoring study40 <the lab's run folder> <an output folder outside the repository>` rates every configuration (the saved attributes and personality from `squads.json`, plus each line's changes from `configs.jsonl`, the weaker foot's change on the weaker foot) with the standard profile. For each configuration it writes the match, the results, the goalkeeper's change in rating and, for each outfield slot, the change in every weighed attribute on the profile's scale and in levels, in the foot's curve value, in each phase's role score and position score, and in the whole rating. A header holds the profile's position weights, foot weights and shares, and each match's slots. This is the throwaway's format; the Python side needs the changes by attribute to try other weights.
- `fit40.py <that folder>` prints section 6.3's fits: the whole rating, position and role alone and free, the role share's grid, one table for every position, the emphasis by group, and the two-halves table. It also rebuilds the position score from the header's weights and stops if it is not the engine's.
- `cells40.py <that folder>` prints the app's multiplier for each position and attribute, and the best value and one-SE range for a named cell.
- `worth40.py <that folder>` prints section 6.4's league points at the app's positions, so `resultsWorthRules`' figures can be worked out again.
- **Before the change** the first three reproduce sections 6.3 and 6.4. **After it** `fit40.py`'s "whole rating" row is the check of section 8.2, and `cells40.py` shows the five multipliers as set.
- **Study 38 is scored again before and after** with the existing command, which keeps working as it is (with no first word, or with `study38`). Its replays had no part in choosing the role share's exact value or the cells, so it is a check on other data: the share of variance the standard profile's attribute part explains there must not fall. Its printed figures move with the profile (0.74 will no longer come out); the old and new go in the plan's closing sections and in `docs/notes/engine.md`.
- It reads the lab's files where they are and writes nothing into the repository.

### 8.8 The documents

- Two research documents, in the lab's own figures and the app's scoring, with the lab's finding named as the source: `docs/Research/fm27-injuries-in-a-match.md` and `docs/Research/fm27-attribute-values-in-the-saved-tactic.md`. The second says plainly where the finding's "Now (app)" column is wrong.
- `docs/notes/proposed-changes-from-research.md`: P16 and P17 as read and as decided (already added with this design).
- `docs/notes/engine.md` (Rating profiles, Selection, Rest, league points, the command line's tools), `docs/notes/app.md` (the pictures checked), `docs/notes/history.md` (the entry), `CLAUDE.md` (the design and plan's line, the test counts, the tool's line).

### 8.9 The comparison before the app is installed

As for the last three changes: `select`, `plan` and `advise` on the captured squad before and after, and the same from the owner's saved state through a throwaway test that is never committed. The owner sees:

- every eleven that changed, with who came in and out and the ratings behind it;
- the players whose rating moved most, up and down, and by how much the squad's ratings moved as a whole;
- every player who is now pickable between 70% and 85% condition, and every one the injury-prone floor leaves out, and whether the owner's saved settings hold a floor of his own;
- every change in Rest's list;
- the league-points lines that appeared or halved.

Nothing is installed until he says so.

## 9. Decisions the owner made (3 December 2026)

Each was put as a choice with the figures, and he took the recommended option each time.

1. **The role score's share is 0.05** (offered: 0.10, 0, hold at 0.30).
2. **The emphasis cells are built and the base weights are left** (offered: cells and base weights, neither).
3. **The floor is 70%, and 75% for the injury-prone** (offered: 75% for everyone, keep 85%).
4. **The 400 rule and Rest's limits stay, with their reasons corrected** (offered: drop the proneness steps from Rest's limits, make 400 a cost only).

## 10. Calls this design makes, the owner's to change

- **Jumping Reach at M (C) is left at 0.74.** He chose five cells; the closer fit supports four (section 6.3).
- **The cells' values** (1.5, 0.3, 1.1, 0.5), rounded inside the two ranges.
- **The owner's own floor is the floor for everyone:** the injury-prone floor belongs to the engine's floor only, and a floor he has already saved is left alone.
- **The line for "injury-prone" is 15,** the line Rest's limits already use.
- **League points: the lab's table,** a cell from 3 standard errors, one row for DM and M (C), Purity's rows kept where the lab has no players, and no scaling to the season's length.
- **No injury cost term.**
- **One new line under Rest's game messages,** and the injury-prone clause in the three places that name the floor.
- **The engine-tests profile keeps its 0.30.**

## 11. Testing

- **Role share:** the standard profile's shares are 0.95 and 0.05 and sum to 1 with the consensus share; a file with a share outside 0 to 1 is refused by name; the role score's part of a rating is a sixth of what it was (one test where the role changes the order of two players at 0.30 and not at 0.05, one where it changes neither); the engine-tests and carried-over profiles give the ratings they gave.
- **Emphasis cells:** each of the five position-and-attribute cells has the multiplier in the built weights (read as weight ÷ the foot's weight at the position, over base ÷ the foot's base); a cell not in the table is as before; each malformed case is refused by name; two wide attacking midfielders who differ only in Stamina are now further apart than two who differ only in Balance by the same levels; the port check is unmoved.
- **The floor:** 69% is out and 70% is in at Injury Proneness 14; 74% is out and 75% is in at 15; with the owner's floor at 80% both are out at 79% and in at 80%, and with it at 60% both are in at 60%; a rule's floor below `conditionFloor` changes nothing; a missing Injury Proneness throws, naming the player; all six sentences; Rest lists a player at 72% only when he is injury-prone; the days back to the floor count to the player's own floor; a player the owner picks is still picked; the app's parameters carry the owner's floor into both numbers.
- **League points:** a figure at each new position; a slot of M (C) and DM blends two equal rows; M (L) is still "not measured"; the striker's figure for one level of Pace is 0.28.
- **Words:** the sources name Study 39; the new Rest line prints the parameters.
- **Tests that pin an old figure** (a rating, a floor, a league-points figure) are brought to the new one, and the commit says which. None is deleted to make the suite pass.
- **The scoring tool** is run on the lab's files before the change, where its figures must be sections 6.3's and 6.4's, and after it, where section 8.2's check must pass; Study 38 is scored before and after.
- The engine's suite, `tools/test_app.sh`, the unoptimized app run, the pictures and the scroll check.

## 12. Left to the builder

- The Swift names and shapes (the rule's type, the function for a player's own floor, how the exclusion carries its floor), within section 8's behaviour.
- How the Python scripts share their loading code.
- Which of the three callers of `RiskRules.exclusion` need `try` threaded further.
- **To find and report before changing anything:** every parameter that is a number of rating points or a share of a rating, anything that compares one player's rating under two roles, and any rating kept in the app's saved state. The role share moves the rating's scale and shrinks differences between roles sixfold; a rule that leans on either must be named in the plan's closing sections with what it did on the captured squad. The point scale (`lowered` against `base`) is measured on the squad at hand and follows by itself.

## 13. Limits

- **Two saves, one tactic each.** The four cells and the league points are for these roles in these shapes. Another shape may want other values; the forum's base weights and Purity's rows, from other tactics, are the guard against that.
- **The injuries are the match engine's.** Training injuries, and how long any injury lasts, are not measured. The check against the game was not possible.
- **The league-points figures are for 38 matches.** In a 46-match league a level is worth 1.21 times as much, and the app does not say so.
- **The central attacking midfielder and the wing backs** keep the forum's rows; the lab had 8 slots of the first and none of the second.
- **A weight for each slot is not built.** One level on every attribute measured 1.45 league points a season in a striker (SE 0.16), 1.38 in a wide attacking midfielder, 1.16 in a full back, 1.06 in a centre back and 0.76 in the first layout's central midfielders (SE 0.18). The app counts a rating point the same at every slot. If the difference is real it bears on where the better of two players should stand; it is about 2 standard errors and was not asked for.
- **The lab's finding files keep their wrong "Now (app)" column** until the lab corrects them; they are the lab's. (The lab corrected both on 3 December 2026, after the build, in its commit f0e33b4; sections 6.1 and 6.3 describe the findings as they were when this design was written.)
- **The rating's scale moves** with the role share. Anything shown as a rating is on the new scale from the install on. Whether the app keeps any rating in its saved state, which would then be on the old scale, is for the builder to find and report (section 12).
