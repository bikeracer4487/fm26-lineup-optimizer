# Familiarity as a measured cost, condition lost in a match, and who counts as cover: design

Written 2 December 2026, from the lab studies that finished overnight (FM27 Match Lab's Studies 36, 37 and 38) and the app's own scoring of Study 38's replays. Nothing here is built.

## 1. Intent

The owner asked for a plan to update the app from the studies that finished overnight. Three results are ready to build, and he chose all three on 2 December 2026:

1. **A player out of position costs far less than the app charges.** Three studies agree, and the app's present steps are about fifteen times too harsh against real results.
2. **The condition a match costs is now measured,** where the app has one carried-over figure, one guess and one table with no FM27 evidence.
3. **Who counts as solid and as an option for a slot** follows from the first: the lines the advisors draw at position ratings of 15 and 10 are stricter than the game.

## 2. Goals

- A player's rating at a slot he is not natural in falls by the measured cost of his position rating, and by no more.
- The planner's projected condition after a match uses the measured loss.
- Depth, Training, Scouting, Development and the elevens treat any outfield player as an option at any outfield slot, and call him solid from a position rating of 10.
- The owner sees what changes on the captured squad and on his own before the app is installed.

## 3. Non-goals

- **The role score's share and the emphasis by position.** The app's scoring says the role score earns about 10% of a rating and finds no support for the emphasis, but the lab's attribute-values study (its Study 40, not started) tests the whole profile directly. The owner chose to wait for it.
- **Injury risk.** `conditionFloor` and the rule that rests a player above jadedness 400 wait for the lab's Study 39, which was a third done when this was written.
- **Work Rate in the condition lost** (1% a level, optional in the finding), `jadednessPerMatch` and `sharpnessGainPerMinute` (one match's evidence, which the finding calls weak).
- **The weaker foot.** Nothing measurable in Study 38; the app's foot term is consistent with it.
- **Any change to a screen's layout.**

## 4. Anti-goals

- An outfield player picked in goal, or a goalkeeper picked outfield, because the mild rule reached them.
- A cost charged twice: the lab's "around the slot" terms on top of a slot rule already fitted without them.
- A Depth screen that says a slot is covered by players who are first choice elsewhere or injured. The existing tests for that stay as they are.

## 5. Constraints

- `CLAUDE.md`'s rules for the engine and the app: every tunable number in `EngineParameters` with an evidence label and a source; every rule with a test where it changes an outcome and one where it does not; the same inputs give the same lineup; sentences are the engine's.
- `EngineParameters` stays at or under 1,024 bytes. It is 1,008 now, so there is room for two more parameters. This design adds one.
- The port check holds: the FM26 reference configuration reproduces the old Python's 594 cases, which use the carried-over familiarity steps at every position.
- The lab's data is private to the lab. Figures from it (slopes, costs) go in the notes; nothing about a player does.

## 6. The evidence

### 6.1 The lab's findings (in `~/Github/Fm-Match-Lab/docs/app-findings/`)

- **`2026-12-02-any-slot.md` (Study 38, final).** 39,927 replays of 19 saved matches; each outfield slot took another squad member's attributes, position ratings or both, at random. Out of his group a man costs 0.45 to 1.2 attribute points for his position; Study 35's rule holds at 0.62 of its size (SE 0.06) with its "around the slot" terms; no floor is needed for cover; solid from 10.
- **`2026-12-02-real-swap.md` (Study 37, final)** and **`2026-12-01-position-familiarity-all-ratings.md` (Study 35, final)** agree in direction and are superseded on the size by Study 38.
- **`2026-12-02-condition-loss.md` (Study 36, final).** 8,983 replays, checked against one match the owner played. The stored loss for a whole match is 23.7 points for the average outfield starter; it is a number of points, not a share; Stamina moves it by 2.5% a level; the loads by position are closer together than the app's.

### 6.2 The app's own scoring of Study 38 (`tools/lab_scoring/`, 2 December 2026)

The lab left the app's rating to the app. `tools/lab_scoring` rates each of the 39,927 configurations with the standard profile and fits the result on it, with a constant for each match. A slope of 1 means rating differences are right in size.

| What was fitted | Result |
|---|---|
| The whole rating as the app has it, present steps included | slope 0.085 (SE 0.006): differences are about twelve times too large |
| The present steps' part alone | slope 0.057 (SE 0.006); beside Study 35's slot rule it adds nothing (−0.035, SE 0.033) |
| A slot-only cost for each rating point below 20, held at 5 | **0.047 attribute points (SE 0.005)** beside the standard profile; 0.051 beside the position-blind score |
| The same by band | 18 to 19: 0.11; 15 to 17: 0.18; 12 to 14: 0.46; 9 to 11: 0.73; 6 to 8: 0.81; 1 to 5: 0.69 (SE 0.07 to 0.52) |
| Slots of one position against slots of two | 0.046 and 0.049: no difference |
| The standard profile's attribute part | slope 0.74 (SE 0.05); its position score alone 0.91; its role score alone 0.27 |
| The role score's best share | 0.08 (SE 0.035), against 0.30 now |
| The emphasis by position | slope −0.05 (SE 0.26): not supported, and not ruled out at half size |
| The carried-over profile | slope 0.50: the standard profile is the better of the two |

Two limits of the scoring: the lab's file has no personality attributes, so everyone has Pressure 10; and the roles tested are the saved tactics' twenty.

## 7. Approaches

How a cost in attribute points becomes a share of rating:

1. **His own rating, one point lower (chosen).** The cost E is "how many points lower on every attribute he would have to be to cost the same", so the factor is his rating at the slot with every attribute E lower over his rating as it is, on a straight line from 0 to 1 point. It needs nothing but the player and the slot, so it lives in `RatingEngine` and every caller gets it.
2. **The squad's point scale,** as condition and sharpness use. The scale is measured on the best eleven, which is chosen from ratings that already hold the familiarity factor, so the rating would depend on itself. Every advisor that rates a player would also need a scale.
3. **A fixed rate** (10.5% a point, the captured squad's). It drifts as the squad improves: the lab's squads measure 7.7%.

## 8. The design

### 8.1 Familiarity

**The parameter.** `familiarityCost`, a `FamiliarityCost(perPoint: 0.05, heldAt: 5)`, FM27 measured. Source: Studies 35 and 38, and the app's fit of Study 38's replays (6.2).

**The cost for one phase,** in attribute points: `perPoint × (20 − max(rating, heldAt))`, where the rating is his position rating for that phase's position.

| Position rating | 20 | 18 | 15 | 12 | 10 | 8 | 5 and below |
|---|---|---|---|---|---|---|---|
| Cost, attribute points | 0 | 0.10 | 0.25 | 0.40 | 0.50 | 0.60 | 0.75 |
| Factor on a rating one point is worth 10.5% of (the captured squad) | ×1.00 | ×0.99 | ×0.97 | ×0.96 | ×0.95 | ×0.94 | ×0.92 |
| Factor now (`familiaritySteps`) | ×1.00 | ×1.00 | ×0.95 | ×0.80 | ×0.80 | ×0.60 | ×0.35, ×0.10 below 5 |

**The factor for the phase.** `1 − cost × (1 − lowered ÷ base)`, where `base` is the phase's rating before familiarity and `lowered` is the same with every attribute one point lower, held at 1, the two feet left alone (the point scale's rule). A base of 0 gives a factor of 1. A cost above 1 keeps the first point's fall, and the factor never goes below 0.

**Where the old steps still apply.** `familiaritySteps` stays, carried over, for three cases:

- **The goalkeeper's position.** A striker's values in goal conceded 1.05 more goals a game in Study 38's pilot.
- **A goalkeeper at an outfield position.** The lab has not measured it, and the outfield weights do not see what a goalkeeper lacks. A goalkeeper is a player whose position rating in goal is at least `outOfPositionBelow` (10); a player with no rating in goal on his record is not one.
- **The FM26 reference configuration,** at every position, so the port check holds. `RatingConfiguration` gains `usesFamiliarityCost`, true for `.fm27` and false for `.fm26Reference`.

**What does not change.** `PhaseRating` keeps `familiarity` and `familiarityFactor`, and `value` is still `base × familiarityFactor`. The phase weights stay (`defensivePhaseWeightIP` 0.5, `otherPhaseWeightIP` 0.7): the scoring found slots of two positions cost the same as slots of one. `outOfPositionBelow` stays 10, so a pick below it still carries its warning.

### 8.2 Condition lost in a match

| Parameter | Now | Becomes | Evidence |
|---|---|---|---|
| `matchConditionCost` | 0.25, carried over | 0.237 | FM27 measured, Study 36: the stored loss |
| `staminaCostPerPoint` | 0.015, derived | 0.025 | FM27 measured, Study 36 |
| `positionConditionLoad` goalkeeper | 0.2 | 0.2 | measured 0.21 |
| centre back | 0.8 | 0.9 | measured 0.92 |
| striker | 1.0 | 0.9 | measured 0.90 |
| full backs, wing backs, defensive midfielder | 1.2 | 1.1 | measured 1.00 to 1.11 |
| everyone else | 1.0 | 1.0 | measured 0.96 to 1.10; wide midfielders not in the saved tactics |

The formula in `FitnessProjection.afterMatch` is unchanged: a number of points, which the study confirms. A whole match stays `assumedMinutes` of 90.

### 8.3 Solid, an option, and out of position

- **Solid:** `depthSolidFamiliarity` 15 becomes 10, FM27 measured (a rating of 10 costs 0.5 attribute points).
- **An option:** `depthCoverFamiliarity` 10 becomes 1, FM27 measured, and applies to an outfield player at an outfield slot: anyone is an option. Between goal and outfield the line is `outOfPositionBelow` (10), as now: an outfield player is no option in goal, and a goalkeeper none outfield. One function, `Depth.isOption(_:at:parameters:)`, answers this for Depth's options, Development's "a slot he can play" and Scouting's playable slots.
- **Out of position, the mark:** the elevens' `isOutOfPosition` and Training's caution "He may never become natural there" read `outOfPositionBelow`, not the option line, so both show where they do now.
- **Cover** is unchanged in form: solid, able to step in, and within `depthCoverShare` of the first choice's rating.

### 8.4 What is shown

No sentence and no layout changes. The sentence that states the solid line prints the parameter and so says 10. Lists of options at a slot get longer; the pictures of every screen that lists them are looked at, and the scroll check is run.

### 8.5 The comparison before the app is installed

As for the last two changes: `select`, `plan` and `advise` on the captured squad before and after, and the same from the owner's saved state through a throwaway test that is never committed. The owner sees every eleven that changed, every pick that is now out of position, every slot whose cover count moved and every piece of retraining advice that came or went, and says whether to install.

## 9. Decisions the owner made (2 December 2026)

- Build the familiarity rule, the condition lost in a match and the thresholds now.
- Leave the role score's share until the lab's attribute-values study has run.
- Anyone outfield counts as an option at an outfield slot.

## 10. Calls this design makes, the owner's to change

- **A slot-only rule at 0.05 a point,** the app's own fit, in place of the lab's 0.036 with its "around the slot" terms. The two differ by at most 0.21 attribute points.
- **The cost is read on the player's own rating** (approach 1), so a stronger player loses a smaller share.
- **A goalkeeper is anyone rated 10 or more in goal,** and the old steps hold between goal and outfield.
- **Work Rate is left out** of the condition lost, and `jadednessPerMatch` and `sharpnessGainPerMinute` stay.
- **Training keeps advising retraining,** now towards 10. A retraining gains at most 0.75 attribute points, so whether the advice is still worth its place is the owner's to say once he has seen it.

## 11. Testing

- **Familiarity:** the cost at 20, 18, 15, 10, 5, 4 and 1; the factor against the engine's own rating of the same player one point lower; a natural at exactly ×1; each phase on its own; the feet left alone; attributes at 1 held there; a base of 0; a rule the parameter check rejects; the three cases that keep the steps, with the goalkeeper line at 9 and 10; the port check's 594 cases.
- **Condition:** the new figures at Stamina 1, 10 and 20 and at each load.
- **Thresholds:** a player rated 1 is an option outfield and is not in goal; a goalkeeper is no option outfield; a player rated 12 in both phases is solid and one rated 9 in a phase is not; the marks stay at 10.
- **The whole suites,** the pictures and the scroll check.

## 12. Left to the builder

The names of private helpers; which existing tests pin an old figure and how each is brought to the new one (none is deleted); the layout of the throwaway comparison.

## 13. Limits

- **Two saves, in the lower leagues and the Championship,** and one tactic a save.
- **The rating of attributes is unchanged,** and the scoring says it overstates differences between players by about a quarter while the role score holds 30%. With familiarity mild, that rating now decides who plays where.
- **A copied player is not a real selection** (Study 38's limit), and the assistant took a man out of his group off about ten minutes sooner.
- **Ratings of 6 to 8 are thin in the data** (SE 0.52).
- **A goalkeeper outfield is not measured.**

## 14. After the review (2 December 2026)

The owner made two more choices when the review of the built change came back, and they win over sections 8.3 and 9 where they differ:

- **A player's own slots are those he is rated 10 or more at in both phases** (`Depth.isOwnSlot`, on `outOfPositionBelow`). A Scouting candidate's verdicts, a young player's outlook and the slot a contract's worth is quoted at are judged there only. Depth's lists and the lineup picker still treat every outfield player as an option at every outfield slot.
- **Scouting lets the ratings decide where an outfield place is filled out of position.** The slot is a need only if its first choice rates weak there, and a candidate makes the second eleven only by rating over its second choice. Between goal and outfield a place filled out of position is still a vacancy.
