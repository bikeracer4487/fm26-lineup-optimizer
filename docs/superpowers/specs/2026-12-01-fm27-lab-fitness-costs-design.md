# Condition, sharpness and jadedness from the lab's measured costs: design

Written 1 December 2026, from the owner's decisions of that day. Nothing is built. It takes up P11 and P12 of `docs/notes/proposed-changes-from-research.md`. P13 (position familiarity) is held for a further lab study, `2026-12-01-fm27-position-familiarity-neighbours-lab-study-design.md`. This design replaces section 7 of `2026-11-30-fm27-condition-sharpness-lab-study-design.md` where they differ.

## 1. Intent

When the app picks an eleven it multiplies each player's slot rating by a factor for his condition, one for his match sharpness and one for his jadedness (design section 8.5 of the first design). Those factors were worked out from whole-squad tests and from the old Python. The owner has now measured, in FM27 Match Lab, what one starter at each level costs (Studies 31 and 32). The factors should be what he measured.

The lab gives each cost as **attribute points**: how many points lower on every attribute a starter would have to be to cost the same. That number was the same in every run: at ability 8, 12 and 16, under three tactics and on the owner's own squad. A factor is not the same for every squad, because a point of every attribute is a smaller share of a stronger squad's rating. So the engine keeps the measured points and works the factor out for the squad it is given.

## 2. Goals

- The cost of each level of condition, sharpness and jadedness is the lab's, labelled FM27 measured, in attribute points.
- The factor on a pick is that cost turned into a share of rating for the squad and tactic at hand, and it stays right as the squad changes, with nothing to re-derive by hand.
- The owner sees the lineups before and after, on the captured squad and on his own, before the app is installed.

## 3. Non-goals

- Position familiarity. `familiaritySteps`, `outOfPositionBelow` and the cover levels are not touched.
- Anything between matches: condition lost in a match, recovery, sharpness gain and decay, jadedness per match and per day. The lab did not measure them.
- The rules that leave a player out: the 85% condition floor and the rule that rests a player above 400. Both rest on injury and recovery.
- `assumedMinutes`. The lab found starters play 93.8 minutes, but `matchConditionCost` was set for 90, and raising one without the other would count the extra twice.
- A separate sharpness curve for the owner's tactic (it pays 0.02 to 0.03 points a game more at 60 to 90%).
- Anything new on a screen. The factors already shown on picks change; nothing is added.

## 4. Anti-goals

- A rating change the owner did not see coming (the forum-research design's rule).
- A number with the label FM27 measured that the lab did not measure. The ends below 60% condition and 35% sharpness stay derived.
- A factor that differs between two runs on the same inputs.

## 5. Constraints

`CLAUDE.md`'s rules for the engine: no silent defaults; every tunable number in `EngineParameters` with an evidence label and a source; `EngineParameters` under 1 KB; a test where each rule changes an outcome and one where it does not; sums in a fixed order; sentences in the engine.

## 6. Approaches

- **A. New fixed factors.** Convert the lab's costs once, at the captured squad's figure, and store factors as now. Small. But the factor is for today's squad: at 60% condition a squad two attribute points better should read about ×0.62 where the stored value would say ×0.54.
- **B. Store the costs; the engine converts. (The owner's choice.)** Parameters hold attribute points. The engine measures, for the squad and tactic it is given, what attribute points are worth as a share of rating, and turns costs into factors. This is what the lab's finding recommends.
- **C. Re-rate each player as himself, so many points worse.** Dropped. The lab found the truth lies half-way between that and a multiplier, the difference is 0.01 to 0.02 expected points a game for a starter two points above his team-mates, and it needs a second rating of every player at every level.

## 7. The design

### 7.1 The parameters

A new point type, a level and its cost: `CostPoint(x: Double, points: Double)`. `x` is a fraction of 1 for condition and sharpness and the jadedness figure for jadedness; `points` is attribute points. Between points the cost follows a straight line, and it is held at the end values outside them.

`conditionCurve`, `sharpnessCurve`, `jadednessSteps` and `jadednessAbove` go. In their place:

| Parameter | Value | Label | Source |
|---|---|---|---|
| `conditionCost` | 100%: 0; 90%: 1.1; 85%: 1.7; 80%: 2.1; 70%: 3.2; 60%: 4.3 | FM27 measured | FM27 Match Lab, Study 31 (seven runs; standard errors 0.05 to 0.17) |
| `conditionCostUntested` | 0%: 6.7, the cost at which the captured squad's scale gives ×0.30, to one decimal | derived | the first design's guess for 0%, restated in attribute points; the lab tested nothing below 60% |
| `sharpnessCost` | 100%: 0; 90%: 0.2; 75%: 1.0; 60%: 1.7; 50%: 2.1; 35%: 2.7 | FM27 measured | Study 31 (standard errors 0.08 to 0.13) |
| `sharpnessCostUntested` | 0%: 2.8, the cost at which the captured squad's scale gives ×0.70, to one decimal | derived | the first design's guess below 35%, restated; nothing tested below 35% |
| `jadednessCost` | 400: 0; 500: 0.2; 600: 0.7; 700: 0.9; 850: 1.3; 1,000: 1.8 | FM27 measured | FM27 Match Lab, Study 32 (one run, the whole squad at each level, divided by 11) |

- Each cost curve is its measured points with its untested point added, read as one curve.
- Jadedness at or below 400 costs nothing, and above 1,000 costs what 1,000 does (1,000 is the game's top, `jadednessCeiling`).
- `jadedThreshold` stays 400 and stays the rule's line; its source gains that the lab found no match cost up to 400.
- A goalkeeper uses the same curves, as now and as the lab advises.
- `FitnessModel.problems(in:)` checks the new curves as it checked the old: not empty, no two points at one level, and no cost below 0.

### 7.2 The scale

A new value, here called the point scale: for one squad and tactic, the share of rating left when every attribute is so many points lower.

- **Who it is measured on.** The outfield starters of the eleven the selector already calls ideal: everyone not out on loan, at full fitness, no exclusions, no overrides, no adjustments, in the tactic's slots. If that eleven has no outfield starter, its goalkeeper; if it is empty there is nobody to value and no factor is asked for.
- **What is measured.** For each whole number of points k from 1 up to the largest cost in the parameters, rounded up: each of those starters rated again in his slot with every attribute k lower, held at 1, the feet left alone (the lab's shift left them alone too). The scale at k is the sum of those ratings over the sum of their ratings as they are, summed in slot order.
- **How a cost becomes a factor.** The scale at the cost, on a straight line between whole points. A cost of 0 is ×1.00 exactly.
- **On the captured squad:** ×0.898 at one point, ×0.791 at two, ×0.679 at three, ×0.569 at four, ×0.462 at five, ×0.362 at six and ×0.267 at seven. Player by player the one-point figure runs from ×0.88 to ×0.91.
  - **How these were worked out** (1 December 2026, a throwaway calculation that was not kept): the standard profile; `captures/first-team.tsv` and `captures/u21.tsv` read with `captures/first-team.grids.json`; `tactics/sample-4231.json`; own club "Oxford City"; the eleven as defined above (it includes an injured attacking midfielder, since the ideal eleven has no exclusions); the ten outfield starters; the sum of their ratings so many points lower over the sum of their ratings as they are.
  - **If the built scale does not give these figures to three decimals, the definition is right and the figures are wrong.** The builder does not bend the definition to reach them. He restates the figures, the two untested costs and the table below in this document, marks them revised, and shows the owner the table again before going on.

What that gives on the captured squad, for the comparison:

| | Level | Now | New |
|---|---|---|---|
| Condition | 90% | ×0.94 | ×0.89 |
| | 85% | ×0.88 | ×0.82 |
| | 80% | ×0.82 | ×0.78 |
| | 70% | ×0.70 | ×0.66 |
| | 60% | ×0.58 | ×0.54 |
| Sharpness | 90% | ×0.97 | ×0.98 |
| | 75% | ×0.92 | ×0.90 |
| | 60% | ×0.84 | ×0.82 |
| | 50% | ×0.78 | ×0.78 |
| | 35% | ×0.70 | ×0.71 |
| Jadedness | 500 | ×0.70 | ×0.98 |
| | 600 | ×0.70 | ×0.93 |
| | 700 | ×0.70 | ×0.91 |
| | 850 | ×0.40 | ×0.87 |
| | 1,000 | ×0.40 | ×0.81 |

### 7.3 Where it flows

`FitnessModel.factors` is called in three places: twice in `LineupSelector` (`select` and `worth`) and once in `SavingPlayers`. Each is handed the scale.

- **A selection request carries the scale**, and may carry none. With none, the selector measures it from the request's own players and tactic. That is the right answer, only slower, so every existing caller stays correct.
- **The planner measures it once for each distinct tactic** in a plan, from the squad as imported, as it already does for the outlooks, and puts it on every fixture's request (`PlannedFixture.selection`). So the picker's `worth` asks nothing twice, and every fixture of a plan reads one scale even as projected fitness and availability differ.
- **Saving players for a bigger fixture** reads the same scale for the fixture's tactic.

The factors stay a multiplier on the slot rating, and their product multiplies as now.

### 7.4 What is shown

- The lines on picks keep their form: "Condition 90% (×0.89)", "Projected sharpness 60% (×0.82)", "Jadedness 600 (×0.93)". The figures change.
- The command line's header gains one sentence, the engine's: what one attribute point is worth in this squad's ratings (for example "In this squad one point on every attribute is worth 10.2% of a starter's rating."). The app shows nothing new.
- The evidence list (`EngineParameters`' entries) carries the new parameters with their labels and sources.

### 7.5 The research documents

Two, in `docs/Research/`, from the lab's findings files and study pages, with aggregate figures only and no names from the save:

- `fm27-condition-and-sharpness-per-player.md` (the first study design asks for it): method, the table of costs with standard errors, the form (half-way between a multiplier and a fixed cost), no per-position curve, the goalkeeper, what was not tested.
- `fm27-jadedness-in-a-match.md`: the same for Study 32, with its caveat that the cost was measured on the whole squad and divided by eleven.

The parameters' sources name the study and the document.

### 7.6 The comparison before the app is installed

Before `tools/build_app.sh` is run. No code is kept for it: it is a check, done the way the renewal-worth plan checked the owner's squad (its Task 9).

- **The "before" side is taken first**, before any engine code changes, from the commit the work starts on, and saved in the session's scratchpad.
- **On the captured squad:** `lineup-cli select` and `plan` (the commands in `CLAUDE.md`), before and after, with every pick whose value moved and every change of eleven.
- **On the owner's own squad:** the builder copies the app's saved state to the scratchpad, never into the repository, and plans it through a throwaway test that opens the copy with the app's own model (`AppModel` over a `Store` on the copied directory), so the plan is the one the app would show, with the owner's settings and readings. The same test is run before and after. `CLAUDE.md`'s "copy nothing else from there" is about what goes into the repository; nothing from the copy does.
- The throwaway test and the copy are deleted when the comparison has been shown.

The owner says whether to install.

## 8. Decisions the owner made

- Build P11 and P12 before the clean-up; hold P13 for the lab (1 December 2026).
- Approach B: the engine converts.

## 9. Calls this design makes, the owner's to change

- **The scale is measured on the ideal eleven, not the eleven picked on the day.** It does not move with who is injured or tired, so a plan's fixtures share one scale and a factor does not change because a team-mate is out.
- **Outfield starters only.** The lab's costs are for outfield starters, and a goalkeeper's rating is built differently.
- **A straight line between whole points**, measured at each whole point, not one figure for a point. The scale bends a little (10.2% for the first point, about 10.9% for each of the next four), and at 60% condition a single figure would read ×0.55 where the measured scale reads ×0.54.
- **Jadedness is a curve**, not steps. The lab suggested it; steps would charge the top of each step's cost all the way down.
- **The untested ends keep the first design's factors**, restated in points on the captured squad.
- **`jadedThreshold` keeps its label.** It is the rule's line, and the lab's finding is added to its source.
- **The form stays a multiplier.** The lab found the truth half-way to a fixed cost and the difference small.

## 10. Testing

- The scale: on a hand-built squad whose ratings can be worked out, the scale at one and two points; a squad two points better on every attribute gives a milder factor at 60% condition, and that changes a pick in a case built for it; at 100% condition, 100% sharpness and jadedness 400 the factor is ×1.00 whatever the scale.
- The costs: each measured point reads back exactly; between points a straight line; outside them held.
- The request with no scale gives the lineup the same request gives with the scale the planner would measure.
- The same inputs give the same scale and the same lineup, whatever order the players are handed in.
- On the captured squad, the scale's seven figures in 7.2, to three decimals, from the inputs named there. This is the test that holds the comparison table above.
- Every existing test that pins a factor or a value is brought to the new figures, or hands in a scale that makes the old arithmetic plain. None is deleted to make the suite pass.

## 11. Left to the builder

- The type and function names (the point scale, the cost point), and where the scale's code lives.
- Whether the scale is a field on `SelectionRequest` or handed beside it, provided the planner measures it once per tactic and `worth` does not measure it again.
- How far past the largest cost the scale is measured, and what a cost beyond the last measured point reads as, provided it never falls below 0 and is tested.
- The exact values of the two untested points, by the rule in 7.1.
- The sentence in the command line's header.

## 12. Limits

- **Jadedness was measured on the whole squad** and divided by eleven. That costs add up over players was checked for condition and sharpness, not for jadedness.
- **One squad for the scale's test figures.** The captured squad is a lower-league one; the scale for a strong squad is worked out by the same code but has not been looked at.
- **The form.** A better player loses a little less than a multiplier says.
- **The planner will rotate differently.** Condition costs more than it did and jadedness far less. What that does to the plan on the owner's squad is what the comparison in 7.6 is for.
