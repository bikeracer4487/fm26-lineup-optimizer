# Jadedness as lost sharpness: design

Written 1 December 2026. It replaces the jadedness part of `2026-12-01-fm27-lab-fitness-costs-design.md`, built the same morning, and wins over it where they differ. Condition, the sharpness costs, the point scale and everything else in that design stand.

## 1. Intent

The lab found how jadedness acts in a match: the game lowers a jaded player's match sharpness at kick-off, and that lower sharpness is the whole cost that can be measured (`~/Github/Fm-Match-Lab/docs/app-findings/2026-12-01-jadedness.md`, final; Study 34). The app charges jadedness as a factor of its own, multiplied by the sharpness factor. That is right for a sharp player at 500 to 850 and wrong in two cases: it overcharges a player who is jaded and unsharp by 0.73 attribute points (t +5.0), and it charges 1.8 points at 1,000 where one starter measured 1.01.

The owner asked for the change to be designed and built (1 December 2026), and chose how a pick shows it.

## 2. Goals

- A player's sharpness factor is read at the sharpness he kicks off with, worked out from his stored sharpness and his jadedness as the lab measured it.
- There is no jadedness factor.
- A pick says in one line what he kicks off at and why.
- The owner sees what changes on the captured squad and on his own before the app is installed.

## 3. Non-goals

- The rule that leaves a player above 400 out of lesser matches, Rest's advice, the jadedness trend and the projection of jadedness between matches. They rest on recovery and injury, which the lab did not measure.
- The sharpness costs themselves. The lab says to keep Study 31's.
- Condition, the point scale, familiarity.

## 4. Anti-goals

- Charging both. The lab's finding says the lower sharpness already contains the jadedness cost.
- A line the owner cannot follow. A jaded player below 50% sharpness is rated higher than a rested one; the pick must say why.

## 5. Constraints

- The engine's rules: every number in `EngineParameters` with a label and a source; a test where the rule changes an outcome and one where it does not; no silent defaults; `EngineParameters` stays under 1 KB.
- Every word on a pick is the engine's. The app shows it as written.

## 6. Approaches

1. **Kick-off sharpness alone, on the present sharpness costs (chosen).** What the lab recommends. One formula, three measured numbers, one parameter fewer. It is right for the unsharp and jaded player and at 1,000.
2. **Kick-off sharpness and a small jadedness cost for what is left over.** The lab measured what remains at each level once the lower sharpness is counted: 0.02 attribute points at 500, 0.25 at 600, 0.19 at 700, 0.17 at 850 and −0.05 at 1,000, each with a standard error of 0.14. It would bring a sharp player at 600 and 700 closer to what was measured (section 12). Not chosen: no figure is solid, they follow no shape, and all are under the 0.3 points the app treats as a difference.
3. **Keep the two factors and add the measured correction** for the two together. Not chosen: the lab offers it only as a fallback, it keeps a cost at 1,000 that one starter does not show, and a correction that applies below 75% sharpness and above 600 jadedness is a step where the game has a floor.

**How a pick shows it**, the owner's choice of 1 December 2026: one line. The sharpness line carries the whole factor and says what he kicks off at; the jadedness card keeps its figure and has no factor. The other way, two lines with jadedness shown as what the drop takes on top, would have looked unchanged and shown a factor above 1 for a lifted player with no reason given.

## 7. The design

### 7.1 The parameters

`jadednessCost` goes. One parameter comes in its place, a rule of three numbers:

| Part | Value | What it is |
|---|---|---|
| the line | 383 | the jadedness above which the game lowers sharpness at kick-off |
| the rate | 20 | jadedness for each percentage point of sharpness taken off |
| the floor | 50% | no jaded player kicks off below this, and one stored below it is lifted to it |

Label: FM27 measured. Source: FM27 Match Lab, Study 34 Part 1 (453 players read after the engine's preparation, every pair of six sharpness levels and eight jadedness levels; the form is points, not a share; residual 0.78 sharpness points), and `docs/Research/fm27-jadedness-in-a-match.md`.

It is one `Parameter` holding the three, not three parameters, so `EngineParameters` does not grow.

- `jadedThreshold` stays 400 and stays the rule's line. Its source gains that the kick-off drop starts at about 383.
- `sharpnessCost` keeps its values. Its source gains that Study 34 measured the curve again on the two clubs' own squads and agrees within about 0.25 attribute points.
- `sharpnessCostUntested` stays. A jaded player never reaches it, since the floor is 50%.
- `FitnessModel.problems(in:)` checks the rule: the rate above 0, the floor from 0 to 1, the line a finite number. It no longer checks `jadednessCost`.

### 7.2 Kick-off sharpness

    if jadedness is above the line:   kick-off sharpness = the larger of the floor and (sharpness − (jadedness − the line) ÷ the rate, in percentage points)
    otherwise:                        kick-off sharpness = sharpness

- The sharpness is the one the app holds: imported from FMRTE, or projected for a later fixture. Both are the stored value, before the drop.
- Jadedness above `jadednessCeiling` (1,000) is read as the ceiling, as now.
- A player at or under the line keeps his sharpness whatever it is. He is not lifted to the floor.
- The goalkeeper follows the same rule, as the lab advises.

`FitnessFactors` becomes: the condition factor, the sharpness factor read at kick-off sharpness, and the kick-off sharpness itself. Its product is the two factors. It has no jadedness factor.

The largest cost any curve can give, which says how deep the point scale is measured, is taken from the condition and sharpness costs only.

### 7.3 What it gives

On the captured squad's scale (×0.898 for one point, ×0.791 for two), worked by hand from the formula and the present costs, and held by the build's test on the captured squad (`PointScaleTests`).

**Revised at the build (1 December 2026).** The built scale gives ×0.98 at 100% and 600 (0.975, where the hand figure of ×0.97 was rounded the wrong way); every other factor stood. "Kicks off at" is now written as the engine writes a percentage, rounded down (76%, where 76.65% had been written 77%).

| Stored sharpness | Jadedness | Kicks off at | Now | New |
|---|---|---|---|---|
| 100% | 500 | 94% | ×0.98 | ×0.99 |
| 100% | 600 | 89% | ×0.93 | ×0.98 |
| 100% | 700 | 84% | ×0.91 | ×0.95 |
| 100% | 850 | 76% | ×0.87 | ×0.91 |
| 100% | 1,000 | 69% | ×0.81 | ×0.87 |
| 75% | 600 | 64% | ×0.83 | ×0.84 |
| 75% | 700 | 59% | ×0.82 | ×0.82 |
| 75% | 1,000 | 50% | ×0.73 | ×0.78 |
| 60% | 700 | 50% | ×0.75 | ×0.78 |
| 60% | 1,000 | 50% | ×0.67 | ×0.78 |
| 35% | 600 | 50% | ×0.66 | ×0.78 |
| 35% | 300 | 35% | ×0.71 | ×0.71 |

"Now" is the sharpness factor times the jadedness factor.

### 7.4 Where it flows

`FitnessModel.factors` is called in three places, as before: twice in `LineupSelector` (`select` and `worth`) and once in `SavingPlayers`. Each takes the same arguments as now and gets the new factors. The planner's projected sharpness and jadedness for a later fixture go through the same formula at that fixture.

`FactorKind` loses its jadedness case: the factor that limits a player is his condition or his sharpness.

### 7.5 What is shown

The engine's lines on a pick, where the sharpness factor prints below ×1.00 (the owner's decision after the review, below; as first written, wherever it was below 1):

- When the kick-off figure prints differently from the stored one: "Sharpness 75%, 59% at kick-off with jadedness 700 (×0.82)". For a later fixture: "Projected sharpness 75%, 59% at kick-off with jadedness 700 (×0.82)".
- Otherwise, as now: "Sharpness 75% (×0.90)".
- There is no jadedness line.

A lifted player reads "Sharpness 35%, 50% at kick-off with jadedness 600 (×0.78)". A fully sharp jaded player reads "Sharpness 100%, 84% at kick-off with jadedness 700 (×0.95)".

**No line for a factor that prints as ×1.00.** The review found that a fully sharp player a few points over the line (384 to about 430 on the captured squad's scale) would read "Sharpness 100%, 99% at kick-off with jadedness 400 (×1.00)", marked as lowered, and that such players are common in a tired squad. The owner chose to drop that line (1 December 2026). The engine says whether a pick carries a sharpness line (`FitnessFactors.sharpnessLineIsWritten`), and the app's mark and the Sharpness card's colour follow it. The player is still valued at the factor, so his value can sit a few tenths under his rating with no line. The same holds for a stored sharpness just under 100% with no jadedness, which used to read "Sharpness 99% (×1.00)". The condition line is unchanged: it is written whenever its factor is below 1.

The sentence after "Left out:" uses the same words in place of "sharpness 75%" and no longer names jadedness on its own.

In the app, the pick's cards are Rating, Condition, Sharpness and Jadedness as now. The Sharpness card shows the stored figure and the new factor. The Jadedness card shows its figure and no factor, as the Rating card does. The reasons' marks follow the two fitness lines.

The squad table, Rest, the jadedness trend and every sentence about the rule at 400 are unchanged.

### 7.6 The research document

`docs/Research/fm27-jadedness-in-a-match.md` gains Study 34: the reading and its table, the formula, the two fits, the one-starter costs beside Study 32's, the goalkeeper, what the lab changed from the app's study design, and the limit in section 12. Aggregate figures only, no names from a save.

### 7.7 The comparison before the app is installed

As section 7.6 of the fitness-costs design, with nothing kept in the repository:

- The "before" side is taken first, from the commit the work starts on.
- On the captured squad: `lineup-cli select` and `plan`, before and after, with every pick whose value moved and every change of eleven.
- On the owner's own squad: a copy of the app's saved state in the scratchpad, planned through a throwaway test that opens the copy with the app's own model, before and after.
- The throwaway test and the copy are deleted when the comparison has been shown.

The owner says whether to install.

## 8. Decisions the owner made

- Design and build the change (1 December 2026).
- A pick shows it in one line.
- No sharpness line when its factor prints as ×1.00; Rest's sentence about the 400 line stays as it is (both after the review, 1 December 2026).

## 9. Calls this design makes, the owner's to change

- **Approach 1,** following the lab, with the limit in section 12 recorded and not corrected for.
- **The line is 383, a number of its own,** not `jadedThreshold`'s 400. The lab says 400 is close enough; 383 is what it measured, and the rule's line and the drop's line are different things that happen to be near each other.
- **The lift is built as measured.** A jaded player stored below 50% sharpness rates higher than the same player rested. Every such player the lab read kicked off at 50%.
- **A player at or under the line is not lifted,** so a player at 35% sharpness steps up as his jadedness passes 383. The lab read "lifted for some" at 400 and all at 500; the formula takes the step at the line.
- **The long line appears only when the two percentages print differently.** A jaded player already at 50% reads as an ordinary sharpness line. Percentages are written rounded down, so a drop of a third of a point from exactly 75% reads "75%, 74% at kick-off" (found at the build).
- **The Sharpness card shows the stored figure,** the one he sees in the game, with the factor for the kick-off figure. The line beside it explains the difference.

## 10. Testing

- The formula: at or under the line, sharpness unchanged; its own value at 100%, 75%, 60% and 35% stored and 500, 700 and 1,000; the floor; the lift; above the ceiling reads as the ceiling. Against the evidence: within half a sharpness point of the lab's measured mean in every cell of its table (stored 100%, 90%, 75%, 60% and 50% at 400 to 1,000; stored 35% at 500 to 1,000, since at 400 the lab read "lifted for some").
- The factors: a rested player's sharpness factor is what it was; a jaded player's is the sharpness cost at his kick-off sharpness through the scale; the product has two factors.
- The rule changes an outcome: two players alike but for jadedness of 700 against 300, and the rested one is picked. It does not: both at or under the line, and the order is what their ratings give.
- The lift changes an outcome in a case built for it, in a high-importance fixture: of two players at 35% sharpness, the one at jadedness 600 is rated above the one at 300.
- The lines: each of the forms in 7.5, projected and not; no jadedness line; the sentence after "Left out:".
- On the captured squad, the rows of 7.3 to two decimals.
- The app: the Jadedness card has no factor; the Sharpness card's factor is the engine's; the marks follow two fitness lines.
- Every existing test that pins a jadedness factor, a product or a line is brought to the new figures. None is deleted to make the suite pass.
- Both suites, the unoptimized app run once, the pictures of Match Selection looked at, light and dark.

## 11. Left to the builder

- The names of the rule, its parts and the kick-off function.
- Whether the rate is held as jadedness for a point or as its inverse.
- The exact wording after "Left out:" when condition is named beside sharpness, so that the commas read plainly.
- Whether `FitnessFactors` keeps the kick-off sharpness as a fraction or the selector asks for it again when it writes the line.

## 12. Limits

- **A sharp starter at 600 to 700 is charged less than the lab measured for him.** One sharp starter cost 0.79 attribute points at 600 and 0.90 at 700 (standard error 0.14). Kick-off sharpness on the app's costs gives 0.25 and 0.51. Part of that is the app's cost at 90% sharpness, 0.2 from Study 31, where Study 34 measured 0.37 (standard error 0.14); the rest is the lab's left-over terms (approach 2). At 850 the app gives 0.91 against 1.11, and at 1,000 it gives 1.27 against 1.01. The lab judged what is left over not solid. In factors it is about ×0.05 at 600 and ×0.04 at 700, for a player the rule already keeps out of all but high-importance fixtures.
- **Jadedness was written, not earned.** A player written to 700 has not played the matches that would put him there.
- **The lift is the game's, read after preparation.** What it costs was measured in Study 34 with the rest; a player below 50% sharpness and jaded is rare in a real squad.
- **Two saves,** lower leagues and one Championship club.
- **The planner will play a jaded player more readily in a high-importance fixture,** and an unsharp one more readily still. What that does on the owner's squad is what the comparison in 7.7 is for.
