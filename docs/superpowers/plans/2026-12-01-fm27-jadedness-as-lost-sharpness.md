# Jadedness as Lost Sharpness Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A pick's sharpness factor is read at the sharpness the player kicks off with, which the game lowers for jadedness, and the separate jadedness factor goes.

**Architecture:** One addition that changes nothing on its own (the kick-off rule in `EngineParameters` and the function that applies it), then one switch: `FitnessFactors` loses its jadedness factor and gains the kick-off sharpness, `FitnessModel.factors` reads the sharpness cost there, the selector writes one sharpness line, and the app's pick shows a Jadedness card with no factor. The three callers of `FitnessModel.factors` keep their arguments.

**Tech Stack:** Swift 6, macOS 26, Swift Testing, Foundation only in `LineupEngine/`; SwiftUI and Observation in `LineupApp/`.

**Spec:** `docs/superpowers/specs/2026-12-01-fm27-jadedness-as-lost-sharpness-design.md`. The lab's finding is `~/Github/Fm-Match-Lab/docs/app-findings/2026-12-01-jadedness.md`, with its study page `docs/studies/34-jadedness-and-sharpness.md` there. Read `CLAUDE.md` first: its rules for the engine and the app bind every task.

**How it is run** (the owner's choices of 1 December 2026): in the main session, task by task, with no stop for a review of this plan; a commit after each task on `fm27-native`; a stop at Task 5 Step 3 for the owner's word on the install; a push and `main` moved forward at the end.

## Global Constraints

- No silent defaults. Every tunable number lives in `EngineParameters` with an evidence label and a source. `EngineParameters` stays under 1 KB (three tests hold it at 1,024 bytes; it is 1,008 now).
- Every rule gets a test where it changes an outcome and a test where it does not. The same inputs give the same lineup.
- Sentences are the engine's; the app shows them as written. Every `switch` over an error or warning is exhaustive, with no `default`.
- The rule, copied from the spec: the line 383; 20 jadedness for each percentage point of sharpness; the floor 50%. Above the line, kick-off sharpness is the larger of the floor and sharpness − (jadedness − 383) ÷ 20 points; at or under it, sharpness unchanged, with no lift. Jadedness above `jadednessCeiling` (1,000) reads as the ceiling.
- Not touched: `jadedThreshold`'s value, `RiskRules`, Rest, the jadedness trend, the projection between matches, `sharpnessCost`'s values, `sharpnessCostUntested`, condition, the point scale, familiarity, every screen's layout.
- The names this plan fixes: `KickOffSharpnessRule` (`line`, `jadednessPerPoint`, `floor`), `EngineParameters.kickOffSharpness`, `FitnessModel.kickOffSharpness(sharpness:jadedness:parameters:)`, `FitnessFactors.kickOffSharpness`.
- No existing test is deleted to make the suite pass. A test that pins a jadedness factor, a product or a line is brought to the new figures; a test that needs a marked-down player who can still be picked uses the test-only rule of Task 2.
- Run the engine with `cd LineupEngine && swift test` (`--filter <name>` for one suite) and the app with `tools/test_app.sh` from the repository root. Output is clean: no build warnings.
- Nothing from `~/Library/Application Support` goes into the repository. Task 1's copy lives in the session's scratchpad and is deleted in Task 5.
- `docs/Research/` files are committed when they change and pushed with the rest at the end.

## Review Focus

1. **Jadedness at the line and one over it.** At 383 nothing changes. At 384 a sharp player loses a twentieth of a point, and a player stored at 35% is lifted to 50%: the step is the design's call and is pinned. (Task 2.)
2. **A rested player far below the line.** Jadedness of −500, the game's floor, gives the stored sharpness and no line about kick-off. (Task 2, Task 3.)
3. **Jadedness written above the ceiling.** 1,500 reads as 1,000. (Task 2.)
4. **A rule that cannot be used.** A rate of 0 or below, a floor outside 0 to 1, or a line that is not a finite number is named by `FitnessModel.problems(in:)`; with such a rule the function returns the stored sharpness and does not divide by zero. (Task 2.)
5. **The two percentages print the same.** A player stored at 75% and jadedness 390 kicks off at 74.65%, which prints as 75%: the line is the plain sharpness line, with no "at kick-off" clause. A jaded player stored at exactly 50% the same. (Task 3.)

---

### Task 1: The "before" side of the comparison

Taken first, from the commit the work starts on. Nothing here is committed.

**Files:**
- Create, in the session's scratchpad only: `before/select.txt`, `before/plan.txt`, `before/own-squad.txt`, and `own-state/` (a copy of the app's saved state)
- Create, untracked and never committed: `LineupApp/Tests/LineupAppCoreTests/ThrowawayOwnSquadComparison.swift`

- [ ] **Step 1: Commit this session's documents**, so the work starts from a clean tree: the three lab study designs, the notes, `CLAUDE.md`, the spec and this plan.
- [ ] **Step 2: The captured squad.** Run `CLAUDE.md`'s `select` and `plan` commands and save their output as `before/select.txt` and `before/plan.txt`. Also a third run that the captured plan may not reach: `select` on the captured squad with nothing changed shows no jaded starter, so the built table of the spec's section 7.3 is held by Task 3's test, not by this output.
- [ ] **Step 3: Copy the owner's saved state** (the JSON files in `~/Library/Application Support/FM27 Lineup Optimizer/`) to `own-state/` in the scratchpad with `cp`.
- [ ] **Step 4: Write the throwaway test** as the fitness-costs plan's Task 1 Step 3 did: `ThrowawayOwnSquadComparison.printsThePlan` opens `AppModel` over a `Store` on a second copy of `own-state/` in a temporary directory, with an environment that reads no clipboard and no FMRTE file. It writes, for each planned fixture: the opponent and date, one line per pick (slot, player, rating, each fitness factor, value, to three decimals, and the pick's reasons), then each omission's reason. The paths come from `OWN_SQUAD_STATE` and `OWN_SQUAD_OUT`; with either unset it does nothing. It reads the factors through a small local function, so that only that function changes when `FitnessFactors` does.
- [ ] **Step 5: Run it** with `OWN_SQUAD_OUT=<scratchpad>/before/own-squad.txt`. Expected: PASS, and every planned fixture listed. `git status --short` shows only the throwaway test, untracked.

---

### Task 2: The rule and the kick-off sharpness

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (the type, the parameter, its entry in the evidence list)
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift` (the function, the checks)
- Modify: `docs/Research/fm27-jadedness-in-a-match.md` (Study 34, spec section 7.6)
- Test: `LineupEngine/Tests/LineupEngineTests/FitnessModelTests.swift`, `EngineParametersTests.swift`

**Interfaces:**
- Produces:
  - `public struct KickOffSharpnessRule: Sendable, Equatable { public let line: Double; public let jadednessPerPoint: Double; public let floor: Double }`, `floor` a fraction of 1.
  - `EngineParameters.kickOffSharpness: Parameter<KickOffSharpnessRule>`, value `(383, 20, 0.50)`, `.fm27Measured`, source naming "FM27 Match Lab, Study 34" and `docs/Research/fm27-jadedness-in-a-match.md`.
  - `public static func kickOffSharpness(sharpness: Double, jadedness: Int, parameters: EngineParameters) -> Double` on `FitnessModel`.
  - Test only: `EngineParameters.withAKickOffDropFrom200`, the standard parameters with the rule's line at 200 and 10 jadedness a point, so a player at 300 kicks off 10 points lower and can still be picked.

- [ ] **Step 1: The research document.** Add Study 34 to `docs/Research/fm27-jadedness-in-a-match.md` as the spec's 7.6 lists. No names from a save.
- [ ] **Step 2: Write the failing tests** in `FitnessModelTests.swift`:

```swift
@Test(arguments: [(1.0, 383, 1.0), (1.0, 384, 0.9995), (1.0, 500, 0.9415), (1.0, 700, 0.8415), (1.0, 1000, 0.6915),
                  (0.75, 700, 0.5915), (0.75, 1000, 0.50), (0.60, 700, 0.50), (0.50, 850, 0.50),
                  (0.35, 600, 0.50), (0.35, 384, 0.50), (0.35, 383, 0.35), (0.35, 300, 0.35), (0.90, -500, 0.90),
                  (1.0, 1500, 0.6915)])
func kickOffSharpness(_ sharpness: Double, _ jadedness: Int, _ expected: Double) {
    #expect(abs(FitnessModel.kickOffSharpness(sharpness: sharpness, jadedness: jadedness, parameters: .fm27) - expected) < 1e-9)
}

/// The lab's measured mean drop in sharpness points (Study 34 Part 1), by stored sharpness and jadedness.
@Test(arguments: [
    (1.00, [400: 0.6, 500: 5.5, 600: 10.6, 700: 15.8, 850: 23.6, 1000: 30.8]),
    (0.90, [400: 0.7, 500: 5.7, 600: 10.9, 700: 16.3, 850: 23.2, 1000: 30.7]),
    (0.75, [400: 1.1, 500: 6.2, 600: 11.2, 700: 15.4, 850: 23.4, 1000: 25.0]),
    (0.60, [400: 1.3, 500: 5.5, 600: 9.9, 700: 10.0, 850: 10.0, 1000: 10.0]),
    (0.50, [400: 0.0, 500: 0.0, 600: 0.0, 700: 0.0, 850: 0.0, 1000: 0.0]),
    (0.35, [500: -15.0, 600: -15.0, 700: -15.0, 850: -15.0, 1000: -15.0]),
])
func theRuleIsWithinHalfAPointOfEveryCellTheLabRead(_ sharpness: Double, _ drops: [Int: Double]) {
    for (jadedness, measured) in drops {
        let drop = (sharpness - FitnessModel.kickOffSharpness(sharpness: sharpness, jadedness: jadedness, parameters: .fm27)) * 100
        #expect(abs(drop - measured) <= 0.5, "stored \(sharpness) at \(jadedness)")
    }
}
```

  And: `aRuleThatCannotBeUsedIsNamedAndLeavesSharpnessAlone` (a rate of 0, a rate of −5, a floor of 1.2, a floor of −0.1, a line of `.nan`: `problems(in:)` gives, in turn, "kickOffSharpness has a rate that is not above 0" for the first two, "kickOffSharpness has a floor outside 0 to 1" for the next two, "kickOffSharpness has a line that is not a number"; and for each, `kickOffSharpness(sharpness: 0.8, jadedness: 700, …)` is 0.8). In `EngineParametersTests.swift`: the parameter's value, label and the two strings its source contains; the size test still holds.
- [ ] **Step 3: Run them to see them fail** (`swift test --filter FitnessModelTests`): the function and the parameter do not exist.
- [ ] **Step 4: Add the type, the parameter, the function and the checks.** `jadednessCost` stays for now; nothing calls the new function yet.
- [ ] **Step 5: Run the engine's tests.** Expected: all pass, no warnings, one test more than each new `@Test` case adds and no other change.
- [ ] **Step 6: Commit** the research document and the code, saying what the rule is and that nothing reads it yet.

---

### Task 3: The switch

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift` (`FitnessFactors`, `factors`, `scaleDepth`, `problems`; `jadednessCost` the function goes)
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (`jadednessCost` goes; `jadedThreshold`'s and `sharpnessCost`'s sources gain a clause, spec 7.1)
- Modify: `LineupEngine/Sources/LineupEngine/Selection/LineupSelector.swift` (`FactorKind`, `working`, `fitnessPhrase`, `limitingFactor`)
- Modify: `LineupApp/Sources/LineupAppCore/MatchPresentation.swift` (the Jadedness card), `BoardPresentation.swift` (`MarkedReason.marks`)
- Test: the engine's `FitnessModelTests`, `LineupSelectorTests`, `PlannerTests`, `EngineParametersTests`, `ErrorDescriptionsTests`, `PointScaleTests` (the captured squad), and any other that fails; the app's `MatchPresentationTests`, `BoardPresentationTests`, and any other that fails

**Interfaces:**
- Consumes: Task 2's rule and function.
- Produces:
  - `FitnessFactors(condition: Double, sharpness: Double, kickOffSharpness: Double)`; `sharpness` is the factor at the kick-off sharpness; `product` is `condition * sharpness`. No `jadedness` member.
  - `FactorKind` has `condition` and `sharpness` only.
  - `FitnessModel.factors(condition:sharpness:jadedness:scale:parameters:)` keeps its signature.

- [ ] **Step 1: Write the failing tests.**
  - `FitnessModelTests`, on `PointScale.tenth` (a factor is 1 less a tenth of the cost):

```swift
@Test(arguments: [(1.0, 300, 1.0), (1.0, 500, 0.9883), (1.0, 700, 0.9488), (1.0, 1000, 0.8727),
                  (0.75, 700, 0.8266), (0.75, 1000, 0.79), (0.35, 600, 0.79), (0.35, 300, 0.73)])
func theSharpnessFactorIsReadAtKickOffSharpness(_ sharpness: Double, _ jadedness: Int, _ expected: Double) {
    let f = FitnessModel.factors(condition: 1, sharpness: sharpness, jadedness: jadedness, scale: .tenth, parameters: .fm27)
    #expect(abs(f.sharpness - expected) < 1e-4)
    #expect(f.product == f.condition * f.sharpness)
    #expect(abs(f.kickOffSharpness - FitnessModel.kickOffSharpness(sharpness: sharpness, jadedness: jadedness, parameters: .fm27)) < 1e-12)
}
```

  - `theScaleIsMeasuredOnlyAsDeepAsConditionAndSharpnessCost`: `scaleDepth(for: .fm27)` is 7 (the untested condition cost of 6.7, rounded up).
  - On the captured squad's scale (the inputs `PointScaleTests` uses for its seven figures), the "New" column of the spec's 7.3, each to two decimals: (1.0, 500) 0.99; (1.0, 600) 0.97; (1.0, 700) 0.95; (1.0, 850) 0.91; (1.0, 1000) 0.87; (0.75, 600) 0.84; (0.75, 700) 0.82; (0.75, 1000) 0.78; (0.60, 700) 0.78; (0.60, 1000) 0.78; (0.35, 600) 0.78; (0.35, 300) 0.71. **If a figure differs, the formula is right: restate the spec's table, mark it revised, and show the owner at Task 5.**
  - `LineupSelectorTests`, with a high-importance fixture where the players are above the line:
    - the rule changes an outcome: two strikers alike but for jadedness 700 against 300; the rested one is picked, and the other's omission reason names sharpness "at kick-off with jadedness 700";
    - it does not: the same two at 380 and 300; the order is what it is with both at 0;
    - the lift changes an outcome: two alike at 35% sharpness, jadedness 600 against 300; the one at 600 is picked;
    - the lines, each exactly: "Sharpness 75%, 59% at kick-off with jadedness 700 (×0.83)" and its projected form "Projected sharpness 75%, 59% at kick-off with jadedness 700 (×0.83)" (`PointScale.tenth`); "Sharpness 100%, 84% at kick-off with jadedness 700 (×0.95)"; "Sharpness 35%, 50% at kick-off with jadedness 600 (×0.79)"; the plain "Sharpness 75% (×0.90)" at jadedness 300, at jadedness 390 (prints the same) and at −500; "Sharpness 50% (×0.79)" at jadedness 700; no line starting "Jadedness" or "Projected jadedness" on any pick;
    - after "Left out:": one cause, "sharpness 75%, 59% at kick-off with jadedness 700 lowers him from … to …"; with condition too, "fitness lowers him from … to … (condition 92%; sharpness 75%, 59% at kick-off with jadedness 700)", the parts joined by "; " when the sharpness part has its clause and by ", " as now when it does not.
  - The app: `MatchPresentationTests`, the Jadedness card has its figure, no factor and the unchanged direction, and the Sharpness card's factor is the engine's; `BoardPresentationTests`, the marks follow two fitness lines (a pick with condition and sharpness below 1 and jadedness 700 marks two lines, then the adjustments).
- [ ] **Step 2: Run to see them fail** (they do not compile: `kickOffSharpness` is not a member of `FitnessFactors`).
- [ ] **Step 3: Make the switch** in the engine, to the interfaces above and the spec's 7.2 to 7.5. The long line is written when `percent` of the kick-off sharpness differs from `percent` of the stored one.
- [ ] **Step 4: Bring the engine's existing tests to the new figures.** `withAMarkDownFrom200` and `selectorWithAMarkDownFrom200` become Task 2's `withAKickOffDropFrom200`; a test that pinned "Jadedness 300 (×0.90)" pins the sharpness line the new rule gives the same player; `problems(in:)` tests lose `jadednessCost` and keep their other assertions; the evidence list's tests name the new parameter. Where a test's meaning cannot be kept with new figures alone, change its inputs, not what it asserts, and record it for the plan's closing section.
- [ ] **Step 5: Run the engine's tests.** Expected: all pass, no warnings.
- [ ] **Step 6: The app.** The Jadedness card: `factor: nil`, direction `.unchanged`. `marks`: the fitness lines are condition and sharpness. Bring the app's tests to it.
- [ ] **Step 7: Run the app's tests** (`tools/test_app.sh`). Expected: all pass, no warnings.
- [ ] **Step 8: The command line on the captured squad.** Run `CLAUDE.md`'s `select` and `plan`; no line says "Jadedness" with a factor; nothing else in the header changed.
- [ ] **Step 9: The pictures and the scroll check.** Draw the pictures and look at Match Selection's pick detail and every picture that shows a pick's fitness lines, light and dark: the Jadedness card with no factor sits as the Rating card does. If the sample shows no player above the line, the long line is not in any picture: say so in `docs/notes/app.md` and judge its wrapping in the running app at Task 5. Run the scroll check; it exits 0.
- [ ] **Step 10: Commit** the engine and the app together (the app does not build on the engine's change alone), saying why.

---

### Task 4: The notes

**Files:**
- Modify: `docs/notes/engine.md` ("Selection" and "The point scale": how the factors are worked out now; the test count), `docs/notes/app.md` (the pick's cards; which pictures were checked), `docs/notes/history.md` (the entry), `docs/notes/proposed-changes-from-research.md` (P14 built, with the limit), `CLAUDE.md` (a line under "Design and plans"; the test counts)

- [ ] **Step 1: Write them.** The history entry follows the others' form: what the owner asked, the calls that are his to change (the spec's section 9), the limit (its section 12).
- [ ] **Step 2: Commit.**

---

### Task 5: The comparison, the owner's word, the full runs and the install

**Files:**
- Create, in the scratchpad only: `after/select.txt`, `after/plan.txt`, `after/own-squad.txt`
- Delete: the throwaway test; `own-state/`
- Modify: this plan (its closing sections), `docs/notes/history.md` (what the comparison showed)

- [ ] **Step 1: The "after" side.** Repeat Task 1's Steps 2 and 5 into `after/`, with the throwaway test's one function brought to the new `FitnessFactors`.
- [ ] **Step 2: Compare.** For the captured squad and the owner's: every fixture where the eleven changed, with who came in and out and the values behind it; every pick whose value moved; every pick that carries the long line.
- [ ] **Step 3: Show the owner and stop.** The comparison in plain words, largest changes first, with no figure or name from his squad written into the repository. Nothing is installed until he says so.
- [ ] **Step 4: The full runs.** `cd LineupEngine && swift test`; `tools/test_app.sh`; `cd LineupApp && swift test` in the background. All pass with no warnings.
- [ ] **Step 5: Remove the throwaway test and the copy.** `git status --short` prints nothing but this task's edits.
- [ ] **Step 6: Install, on the owner's word.** `tools/build_app.sh` from the repository root. In the running app, look at a pick that carries the long line if his squad has one, and say what was not checked.
- [ ] **Step 7: Close the plan.** Write "What the build showed on the captured squad and the owner's", "What changed during the build" and "Limits and small faults left". Commit.
- [ ] **Step 8: Push.** Look at every unpushed commit, not only the files at the head, for anything from the owner's save. Then `git push origin fm27-native` and `git fetch . fm27-native:main && git push origin main`.

---

## What the build showed on the captured squad and the owner's

Built on 1 December 2026, Tasks 1 to 5, in the main session, with one whole-branch review by a fresh reviewer at the end.

**The captured squad.**

- `select` and `plan` print what they printed before, less the "jaded" column of each pick line. No player in the capture is above the rule's line, in the imported figures or in any of the five fixtures' projections, so no pick's value moved and no eleven changed.
- The design's table of factors (its section 7.3) is held by a test on the captured squad's scale. One figure was restated: ×0.98 at 100% sharpness and jadedness 600, where the hand-worked table had ×0.97.

**The owner's own squad** (a copy of the app's saved state, planned through the app's own model before and after; nothing from it is kept, and no name from it is written here).

- The five planned fixtures are the same to the last decimal: every pick, every value, every reason and every omission. The most jaded player in his squad is under 300, and no projection reaches the line.
- So the change shows nothing on his squad today. It will show when a player passes 383: in a high-importance fixture, where the jaded rule keeps nobody out, and from 384 to 400 in any fixture.

**The runs.** The engine passed 2,063 tests and the app 1,219 before the review, with no warnings; after it, 2,066 and 1,222 (below).

## What changed during the build

- **The command line's pick line lost its "jaded" column.** The plan named no file for it; `Report.swift` printed the factor that no longer exists.
- **The design's table was restated** at one figure (above), and its "Kicks off at" column is written as the engine writes a percentage, rounded down.
- **Percentages are written rounded down,** so the plan's example for Review Focus 5 was wrong: 75% at jadedness 390 kicks off at 74.65% and reads "75%, 74% at kick-off". The rule stands (the long line only when the two print differently); the test uses 75.6% for the case where they print the same.
- **Two strikers who tie exactly are not reported as left out,** since the ideal eleven may hold either. The sentence after "Left out:" is tested with a rival at familiarity 17 and jadedness 850, and the alike pair is tested both ways round for who is picked.
- **The test-only rule takes 5 jadedness a point, not 10.** At 10 a player at 300 would be ×0.98 and would not lose to the familiarity-17 rival the existing tests use.
- **`sharpnessIsTheLimitWhenItTiesJadednessBelowCondition` became `conditionIsTheLimitWhenItTiesSharpness`.** The old tie cannot exist; the new test pins the tie rule that is left (condition first), on sharpness costs set equal to the condition costs.
- **Two tests of removed code were replaced, not brought over:** `jadednessFactor` and `jadednessCost` by `theSharpnessFactorIsReadAtKickOffSharpness` and `kickOffSharpness`. `atFullFitnessTheFactorIsOneWhateverTheScale` now uses jadedness 383, the rule's line: 400 is no longer free.
- **`projectedJadednessIsRoundedForTheSelector`** pins the kick-off sharpness for jadedness 258 to twelve decimals and the clause "at kick-off with jadedness 258", no longer the printed factor.

## Limits and small faults left

- **A sharp starter at jadedness 600 to 700 is charged 0.4 to 0.5 attribute points less than the lab measured for him** (the design's section 12).
- **The long sharpness line is in no picture.** The sample squad has nobody above the line. Lines of its length wrap in the picker and fit in the pick detail at the default size; it has not been seen in the running app.
- **A value a few tenths under the rating with no line.** After the review the owner chose that a sharpness factor printing as ×1.00 has no line (below). The factor still counts, so such a pick's match-day value can be up to half a percent under his rating with nothing among the reasons to say why; his Sharpness card shows "×1.00".
- **Rest still says "No test in any version shows a cost below that"** of the 400 line, beside picks that carry a kick-off clause from about 430. The owner chose to leave it: the lab measured no cost at 400.
- **A `jadednessCeiling` set at or under the rule's line** would switch the rule off without `FitnessModel.problems(in:)` saying so. Nobody sets one.

## After the review

One fresh reviewer read the whole change (read-only, five and a half minutes) and found nothing blocking and seven small points. The owner chose to fix the first and tidy the rest before the install:

- **No sharpness line when its factor prints as ×1.00.** A fully sharp pick at jadedness 384 to about 430 would have read "Sharpness 100%, 99% at kick-off with jadedness 400 (×1.00)", marked as lowered. `FitnessFactors` now says which lines a pick carries (`conditionLineIsWritten`, `sharpnessLineIsWritten`); the selector, the app's marks and the Sharpness card's colour follow it. A stored sharpness just under 100% lost its "(×1.00)" line too, and `percentagesAreRoundedDownSoNoneReachesAHundredUnlessItIs`, which pinned that line, now uses 96.9% for the rounding and pins that 99.9% has no line.
- **Every fault of an unusable rule is named,** and an infinite rate or line is worded as what it is.
- **An app test has a jaded pick:** the Sharpness card shows the stored figure with the engine's factor, the Jadedness card its figure and no factor, and the reasons the kick-off clause. A second holds the card unmarked when the factor prints as ×1.00.
- **`underTheLineJadednessChangesNoOrder` runs both ways round** and checks each striker's worth; the planner's rounding test pins the whole line again.
- **Three comments that named a jadedness factor** were corrected.

The comparison was run again after it. No value moved on either squad. On the owner's five planned fixtures 29 reason lines went, every one a "Projected sharpness 96% (×1.00)" to "99% (×1.00)": the stored-sharpness case of the same line. The captured squad's plan is unchanged.

The engine then passes 2,066 tests and the app 1,222, with no warnings; the app's unoptimized run passes at the final commit (1,222 tests), and the scroll check exits 0 (43 lists). It had exited 3 once during the build, when one list did not settle in 20 seconds on a machine also running the lab's study and two other runs; it passed on each run after.

The owner said to install, and the app was installed on 1 December 2026. Not checked in the running app: the long sharpness line, since nobody in his squad is above the rule's line.
