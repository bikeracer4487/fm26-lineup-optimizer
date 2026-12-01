# Condition, Sharpness and Jadedness from the Lab's Costs Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A pick's condition, sharpness and jadedness factors come from the costs the owner measured in FM27 Match Lab, kept in attribute points and turned into a share of rating for the squad and tactic at hand.

**Architecture:** Two additions that change nothing on their own (the point scale, which says what attribute points are worth in a squad's ratings, and the cost curves in `EngineParameters`), then one switch that makes `FitnessModel.factors` read both and removes the four old parameters. The planner measures the scale once for each tactic and puts it on every fixture's selection request; a request with none has it measured by the selector. The owner sees the lineups before and after before the app is installed.

**Tech Stack:** Swift 6, macOS 26, Swift Testing, Foundation only in `LineupEngine/`; SwiftUI and Observation in `LineupApp/`.

**Spec:** `docs/superpowers/specs/2026-12-01-fm27-lab-fitness-costs-design.md`. The lab's findings are `~/Github/Fm-Match-Lab/docs/app-findings/2026-12-01-condition-sharpness.md` and `2026-12-01-jadedness.md`, with their study pages `docs/studies/31-player-condition-sharpness.md` and `32-jadedness.md` there. Read `CLAUDE.md` first: its rules for the engine and the app bind every task.

## Global Constraints

- No silent defaults. Every tunable number lives in `EngineParameters` with an evidence label and a source. `EngineParameters` stays under 1 KB (a test holds it at 1,024 bytes).
- Every rule gets a test where it changes an outcome and a test where it does not. The same inputs give the same lineup: sums run in a fixed order (slot order here).
- Sentences are the engine's. Every `switch` over an error or warning is exhaustive, with no `default`.
- Not touched: `familiaritySteps`, `outOfPositionBelow`, the cover levels, `conditionFloor`, the rule that rests a player above `jadedThreshold`, `assumedMinutes`, anything between matches, and every screen's layout.
- The costs, copied from the spec. Condition: 100% 0, 90% 1.1, 85% 1.7, 80% 2.1, 70% 3.2, 60% 4.3; untested, 0% 6.7. Sharpness: 100% 0, 90% 0.2, 75% 1.0, 60% 1.7, 50% 2.1, 35% 2.7; untested, 0% 2.8. Jadedness: 400 0, 500 0.2, 600 0.7, 700 0.9, 850 1.3, 1,000 1.8.
- The captured squad's scale, copied from the spec: ×0.898 at one point, 0.791, 0.679, 0.569, 0.462, 0.362, 0.267 at seven. Inputs: the standard profile; `captures/first-team.tsv` and `captures/u21.tsv` read with `captures/first-team.grids.json`; `tactics/sample-4231.json`; own club "Oxford City". **If the built scale does not give these to three decimals, the spec's definition is right and the figures are wrong.** Do not bend the definition. Restate the figures, the two untested costs and the spec's comparison table in the spec, mark them revised, and stop to show the owner the table.
- The names this plan fixes: `CostPoint`, `PointScale`, `conditionCost`, `conditionCostUntested`, `sharpnessCost`, `sharpnessCostUntested`, `jadednessCost`. `Worth` is taken (`LineupSelector.worth`, `SlotWorth`).
- No existing test is deleted to make the suite pass. A test that pins a factor is brought to the new figure, or hands in `PointScale.tenth` (Task 2) so its arithmetic stays plain.
- Run the engine with `cd LineupEngine && swift test` (`--filter <name>` for one suite) and the app with `tools/test_app.sh` from the repository root. Output is clean: no build warnings. Commit after each task, saying why.
- Nothing from `~/Library/Application Support` goes into the repository. Task 1's and Task 7's copy lives in the session's scratchpad and is deleted in Task 7. Those two tasks, and any step that removes a directory, are run in the main session, not by a background agent.
- `docs/Research/` files are committed and pushed when they change (the owner's standing rule).

## Review Focus

1. **Nobody to measure on.** A squad that is empty, or whose every player is out on loan, has no ideal eleven. The scale is still defined, nothing divides by zero, and `select` and `worth` return as they do today. (Task 2.)
2. **A player already at 1 or 2 on an attribute.** A shift cannot take him below 1, so the scale's shares never rise as points fall, and never go below 0. (Task 2.)
3. **A cost beyond what was measured.** An owner-changed parameter with a cost larger than the scale's depth reads a factor that is not negative and not above the last measured share. (Task 2.)
4. **A tiny squad.** A test squad with only a goalkeeper, or two outfield players, gives a scale from who it has. (Task 2.)
5. **Two tactics in one plan.** Each fixture's request carries its own tactic's scale, and the saving rule reads the later fixture's. (Task 4.)

---

### Task 1: The "before" side of the comparison

Taken first, from the commit the work starts on. Nothing here is committed.

**Files:**
- Create, in the session's scratchpad only: `before/select.txt`, `before/plan.txt`, `before/own-squad.txt`, and `own-state/` (a copy of the app's saved state)
- Create, untracked and never committed: `LineupApp/Tests/LineupAppCoreTests/ThrowawayOwnSquadComparison.swift`

**Interfaces:**
- Produces: the three `before/` files, and the throwaway test, which Task 7 runs again unchanged.

- [ ] **Step 1: The captured squad.** Run `CLAUDE.md`'s `select` and `plan` commands for the captured squad and save their output as `before/select.txt` and `before/plan.txt`.

- [ ] **Step 2: Copy the owner's saved state.** Copy the fifteen JSON files in `~/Library/Application Support/FM27 Lineup Optimizer/` to `own-state/` in the scratchpad with `cp`. The app is closed (the owner said so on 1 December 2026); check with `pgrep -f "FM27 Lineup Optimizer"` that it prints nothing.

- [ ] **Step 3: Write the throwaway test.** One Swift Testing test, `ThrowawayOwnSquadComparison.printsThePlan`, that opens `AppModel(store: Store(directory:), environment:)` on a second copy of `own-state/` made in a temporary directory (so the model's saves never touch the first copy), with an environment that reads no clipboard and no FMRTE file, as `SampleData` builds one. It plans and writes, for each planned fixture in order: the opponent and date, then one line per pick with the slot, the player, the rating, the three fitness factors and the value, each to three decimals, then each omission's reason. The output path comes from the environment variable `OWN_SQUAD_OUT`; with it unset the test does nothing, so a stray run is harmless.

- [ ] **Step 4: Run it.**

Run: `OWN_SQUAD_OUT=<scratchpad>/before/own-squad.txt tools/test_app.sh --filter ThrowawayOwnSquadComparison`
Expected: PASS, and the file lists every planned fixture with eleven picks each (fewer only where the app itself shows an unfilled slot).

- [ ] **Step 5: Check nothing is staged.** `git status --short` shows only `?? LineupApp/Tests/LineupAppCoreTests/ThrowawayOwnSquadComparison.swift`. Do not add it.

---

### Task 2: The point scale

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Selection/PointScale.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Selection/LineupSelector.swift` (one new public method)
- Create: `LineupEngine/Tests/LineupEngineTests/PointScaleTests.swift`, `LineupEngine/Tests/LineupEngineTests/Support/PointScaleFixture.swift`

**Interfaces:**
- Produces:

```swift
/// For one squad and tactic: the share of rating left when every attribute is so many points lower.
public struct PointScale: Sendable, Equatable {
    /// `shares[k]` is the share left at k points lower. `shares[0]` is 1. Never empty.
    public let shares: [Double]
    public init(shares: [Double])
    /// The share left at `pointsLower`, on a straight line between whole points. 0 or less gives 1 exactly.
    /// Past the last measured point it keeps the last step's fall, and never reads below 0.
    public func factor(pointsLower: Double) -> Double
    /// Each starter rated again in his slot with every attribute k lower, held at 1, the two feet left alone,
    /// for k from 1 to `depth`; `shares[k]` is the sum of those ratings over the sum as they are, in the order given.
    static func measure(over starters: [(player: Player, assignment: SlotAssignment)], engine: RatingEngine,
                        depth: Int) throws -> PointScale
}

extension LineupSelector {
    /// The scale for this tactic and squad, measured on the outfield starters of the ideal eleven.
    public func pointScale(tactic: Tactic, players: [Player], ownClub: String?, depth: Int) throws -> PointScale
}
```

- Produces, in the tests' support: `PointScale.tenth`, shares `1, 0.9, 0.8, …, 0.3` (a tenth of the rating for each point, to seven points).

Who `pointScale` measures on, in this order:

1. The outfield starters (`assignment.ipPosition != .goalkeeper`) of the ideal eleven as `select` defines it: players sorted by id key, those out on loan (`LoanStatus.of`) left out, no exclusions, each at his rating, solved with `AssignmentSolver.maximise`.
2. If that eleven has no outfield starter, its goalkeeper.
3. If that eleven is empty, every player handed in, loans included, each in the slot of the tactic he rates highest in (ties to the earlier slot). `worth` rates a player out on loan, so he needs a scale.
4. With no players at all, `PointScale(shares: [1])`: nobody is valued, and `factor` reads 1.

- [ ] **Step 1: Write the failing tests** in `PointScaleTests.swift`:

```swift
@Test func aCostOfNothingIsExactlyOne() {
    #expect(PointScale.tenth.factor(pointsLower: 0) == 1)
    #expect(PointScale.tenth.factor(pointsLower: -2) == 1)
}
@Test func betweenWholePointsItIsAStraightLine() {
    let scale = PointScale(shares: [1, 0.9, 0.7])
    #expect(abs(scale.factor(pointsLower: 1.5) - 0.8) < 1e-12)
    #expect(scale.factor(pointsLower: 1) == 0.9)
}
@Test func pastTheLastPointItKeepsFallingAndStopsAtNothing() {
    let scale = PointScale(shares: [1, 0.9, 0.7])
    #expect(abs(scale.factor(pointsLower: 3) - 0.5) < 1e-12)
    #expect(scale.factor(pointsLower: 40) == 0)
    #expect(PointScale(shares: [1]).factor(pointsLower: 5) == 1)
}
@Test func theCapturedSquadsScale() throws {
    // The spec's inputs: standard profile, first-team.tsv and u21.tsv with first-team.grids.json, sample-4231.json, "Oxford City".
    let scale = try capturedSquadScale(depth: 7)
    let expected = [1, 0.898, 0.791, 0.679, 0.569, 0.462, 0.362, 0.267]
    #expect(scale.shares.count == 8)
    for (got, want) in zip(scale.shares, expected) { #expect(abs(got - want) < 0.0005) }
}
@Test func aBetterSquadHasAMilderScale() throws      // every attribute of the captured squad +2: shares[4] is above the captured squad's
@Test func theSharesNeverRiseAndNeverGoBelowNothing() throws   // a hand-built eleven with attributes of 1 and 2, depth 7
@Test func theOrderPlayersAreHandedInDoesNotMatter() throws    // the captured squad reversed gives == shares
@Test func withNoOutfieldStarterItIsTheGoalkeepers() throws    // a squad of one goalkeeper: shares[1] below 1
@Test func withEveryoneOutOnLoanItIsMeasuredOnThem() throws    // two players, both loaned out: shares[1] below 1
@Test func withNobodyItHasOnePoint() throws                    // no players: shares == [1]
@Test func theFeetAreLeftAlone() throws   // two squads that differ only in Left Foot and Right Foot give scales that differ, and
                                          // lowering only the feet of the shifted copy by hand is what the measure does not do:
                                          // measure(depth: 1) equals a hand shift of every attribute but the feet
```

- [ ] **Step 2: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter PointScaleTests`
Expected: FAIL to build, "cannot find 'PointScale' in scope".

- [ ] **Step 3: Write `PointScale.swift` and `LineupSelector.pointScale`** to the interfaces above. A share is the ratio of two sums taken in the order the starters are given; `pointScale` gives them in slot order. `measure` with no starters returns `PointScale(shares: [1])`.

- [ ] **Step 4: Run the tests**

Run: `cd LineupEngine && swift test --filter PointScaleTests`
Expected: PASS. If only `theCapturedSquadsScale` fails, follow the Global Constraints' rule for it: the definition wins, and the owner sees the restated table before Task 4.

- [ ] **Step 5: Commit**

```bash
git add LineupEngine/Sources/LineupEngine/Selection/PointScale.swift LineupEngine/Sources/LineupEngine/Selection/LineupSelector.swift LineupEngine/Tests/LineupEngineTests/PointScaleTests.swift LineupEngine/Tests/LineupEngineTests/Support/PointScaleFixture.swift
git commit -m "Measure what attribute points are worth in a squad's ratings" -m "<why: the lab's costs are in attribute points and are the same for every squad; a factor is not>"
```

---

### Task 3: The research documents and the cost curves

**Files:**
- Create: `docs/Research/fm27-condition-and-sharpness-per-player.md`, `docs/Research/fm27-jadedness-in-a-match.md`
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift` (the new type, the cost functions, the checks), `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (five new parameters beside the four old)
- Test: `LineupEngine/Tests/LineupEngineTests/FitnessModelTests.swift`, `EngineParametersTests.swift`

**Interfaces:**
- Produces:

```swift
/// A level and what it costs, in attribute points. `x` is a fraction of 1 for condition and sharpness, the figure for jadedness.
public struct CostPoint: Sendable, Equatable {
    public let x: Double
    public let points: Double
    public init(x: Double, points: Double)
}

extension FitnessModel {
    /// The cost at `x` on a straight line between neighbouring points, held at the end values outside them. No points: 0.
    static func cost(_ curve: [CostPoint], at x: Double) -> Double
    static func conditionCost(_ condition: Double, parameters: EngineParameters) -> Double   // measured and untested points as one curve
    static func sharpnessCost(_ sharpness: Double, parameters: EngineParameters) -> Double
    static func jadednessCost(_ jadedness: Int, parameters: EngineParameters) -> Double
    /// The largest cost any curve can give, rounded up, and at least 1: how deep a scale must be measured.
    public static func scaleDepth(for parameters: EngineParameters) -> Int
}
```

- Produces, in `EngineParameters`: `conditionCost`, `conditionCostUntested`, `sharpnessCost`, `sharpnessCostUntested`, `jadednessCost`, each a `Parameter<[CostPoint]>`, with the Global Constraints' values. Labels: the two untested ones derived, the other three FM27 measured. Sources name the study ("FM27 Match Lab, Study 31", "Study 32"), what was run, the standard errors, and the research document.

- [ ] **Step 1: Write the two research documents.** From the lab's findings files and study pages, in the form of `docs/Research/fm27-progression-tier-ca-cap.md`: what was asked, the method, the tables with standard errors or t, how sure, what was not tested. Aggregate figures only: no player, manager or club names from a save ("the owner's squad"). The first also records the form (half-way between a multiplier and a fixed cost), that no position has its own curve, the goalkeeper, the minutes played, and the tactic difference in sharpness. The second records that the cost was measured on the whole squad and divided by eleven, and what it does not say about resting. Each ends with what the app does with it, pointing at the spec.

- [ ] **Step 2: Commit and push the documents**

```bash
git add docs/Research/fm27-condition-and-sharpness-per-player.md docs/Research/fm27-jadedness-in-a-match.md
git commit -m "Write up the lab's condition, sharpness and jadedness studies" -m "<why: the parameters' sources name them>"
git push origin fm27-native
```

- [ ] **Step 3: Write the failing tests.** In `FitnessModelTests.swift`:

```swift
@Test(arguments: [(1.0, 0.0), (0.95, 0.55), (0.90, 1.1), (0.85, 1.7), (0.80, 2.1), (0.75, 2.65), (0.70, 3.2), (0.60, 4.3), (0.30, 5.5), (0.0, 6.7)])
func conditionCost(_ condition: Double, _ expected: Double) {
    #expect(abs(FitnessModel.conditionCost(condition, parameters: .fm27) - expected) < 1e-9)
}
@Test(arguments: [(1.0, 0.0), (0.90, 0.2), (0.75, 1.0), (0.60, 1.7), (0.50, 2.1), (0.35, 2.7), (0.0, 2.8)])
func sharpnessCost(_ sharpness: Double, _ expected: Double)
@Test(arguments: [(-500, 0.0), (200, 0.0), (400, 0.0), (450, 0.1), (500, 0.2), (600, 0.7), (700, 0.9), (850, 1.3), (1000, 1.8), (1500, 1.8)])
func jadednessCost(_ jadedness: Int, _ expected: Double)
@Test func aCostCurveIsHeldBeyondItsEnds()            // cost([(0.5, 2), (1, 0)], at: 0.2) == 2, at: 1.3 == 0
@Test func unsortedCostPointsAreSortedBeforeEvaluation()
@Test func theScaleDepthIsTheLargestCostRoundedUp() { #expect(FitnessModel.scaleDepth(for: .fm27) == 7) }
@Test func problemsReportACostCurveThatIsEmptyRepeatsALevelOrGoesBelowNothing()
    // "conditionCost is empty"; "sharpnessCost has two points at the same level"; "jadednessCost has a cost below 0"
```

In `EngineParametersTests.swift`: the five are listed in `all` with a source; `conditionCost`, `sharpnessCost` and `jadednessCost` are `.fm27Measured` and their sources contain "FM27 Match Lab" and the research document's name; the two untested ones are `.derived`.

- [ ] **Step 4: Run them to see them fail**

Run: `cd LineupEngine && swift test --filter FitnessModelTests`
Expected: FAIL to build, "cannot find 'CostPoint'" or no member `conditionCost`.

- [ ] **Step 5: Add the type, the functions, the five parameters and the checks.** `problems(in:)` checks each of the three curves as measured and untested points together, and names the measured parameter. The four old parameters and `FitnessModel.factors` are not touched in this task.

- [ ] **Step 6: Run the engine's tests**

Run: `cd LineupEngine && swift test`
Expected: PASS, with the size test holding (`EngineParameters` grows by 40 bytes here and shrinks by 32 in Task 4). If the size test fails, do not raise its limit: fold this task's parameter step into Task 4 and say so in the closing sections.

- [ ] **Step 7: Commit**

```bash
git add LineupEngine
git commit -m "Add the lab's costs for condition, sharpness and jadedness, in attribute points" -m "<why; that nothing reads them yet>"
```

---

### Task 4: The switch

One change, because removing the old parameters breaks every caller at once.

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift` (`factors`; remove `JadednessStep`, `jadednessFactor` and the old checks), `Selection/LineupSelector.swift` (`SelectionRequest`, `select`, `worth`), `Planner/Planner.swift` (the scale for each tactic), `Planner/SavingPlayers.swift` (`LaterFixture`, `product`), `Parameters/EngineParameters.swift` (the four old parameters go; `jadedThreshold`'s source), `Sources/lineup-cli/main.swift` (if it names a removed parameter)
- Test: `FitnessModelTests.swift`, `LineupSelectorTests.swift`, `LineupSelectorWorthTests.swift`, `PlannerTests.swift`, `PlannerScenarioTests.swift`, `SavingPlayersTests.swift`, `EndToEndTests.swift`, `EngineParametersTests.swift`, `ErrorDescriptionsTests.swift`, and any other the build or the run names

**Interfaces:**
- Consumes: `PointScale`, `LineupSelector.pointScale`, `PointScale.tenth` (Task 2); the cost functions and `FitnessModel.scaleDepth` (Task 3).
- Produces:

```swift
extension FitnessModel {
    public static func factors(condition: Double, sharpness: Double, jadedness: Int, scale: PointScale,
                               parameters: EngineParameters) -> FitnessFactors
}
// SelectionRequest gains, last in its init with a default of nil:
public var pointScale: PointScale?     // nil: the selector measures it from this request's players and tactic
// LaterFixture gains, in its init:
public var scale: PointScale           // for that fixture's tactic
```

- `conditionCurve`, `sharpnessCurve`, `jadednessSteps` and `jadednessAbove` no longer exist. `CurvePoint` stays (rating profiles and the recovery curves use it).

- [ ] **Step 1: Write the failing tests.**

In `FitnessModelTests.swift`, replacing the three factor tests (`conditionFactor`, `sharpnessFactor`, `jadednessFactor`) one for one, on `PointScale.tenth` so the arithmetic is the cost times a tenth:

```swift
@Test(arguments: [(1.0, 1.0), (0.90, 0.89), (0.85, 0.83), (0.80, 0.79), (0.70, 0.68), (0.60, 0.57)])
func conditionFactor(_ condition: Double, _ expected: Double) {
    let f = FitnessModel.factors(condition: condition, sharpness: 1, jadedness: 0, scale: .tenth, parameters: .fm27)
    #expect(abs(f.condition - expected) < 1e-9)
}
@Test(arguments: [(1.0, 1.0), (0.90, 0.98), (0.75, 0.90), (0.60, 0.83), (0.50, 0.79), (0.35, 0.73)])
func sharpnessFactor(_ sharpness: Double, _ expected: Double)
@Test(arguments: [(-500, 1.0), (400, 1.0), (500, 0.98), (600, 0.93), (700, 0.91), (850, 0.87), (1000, 0.82), (1500, 0.82)])
func jadednessFactor(_ jadedness: Int, _ expected: Double)
@Test func atFullFitnessTheFactorIsOneWhateverTheScale()   // .tenth and PointScale(shares: [1, 0.5]) both give product == 1
@Test func aMilderScaleGivesAMilderFactor()                 // 60% condition: shares [1, 0.95, 0.9, 0.85, 0.8, 0.75] reads above .tenth
```

In `LineupSelectorTests.swift`:

```swift
@Test func aRequestWithNoScaleIsPlannedAsWithTheScaleTheSelectorMeasures() throws
    // the captured squad with three players tired: select(request) == select(request with pointScale: selector.pointScale(...))
@Test func theScaleDecidesACloseCall() throws
    // conditionFloor lowered to 0.5 in the parameters, since the 85% floor would leave him out. A first choice at 60%
    // condition and a backup at 100% who rates 60% of him. With .tenth (×0.57) the backup starts;
    // with shares [1, 0.95, 0.9, 0.85, 0.8, 0.75] (×0.785) the first choice does.
@Test func atFullFitnessTheScaleChangesNothing() throws     // the same two scales, everyone fit: the same lineup, the same values
```

In `PlannerTests.swift`:

```swift
@Test func everyFixtureOfATacticCarriesThatTacticsScale() throws
    // two fixtures on sample-4231 and one on a second tactic: the first two requests' pointScale are equal and equal
    // selector.pointScale(tactic:players:ownClub:depth:) for it; the third's is the second tactic's
@Test func theScaleIsMeasuredOnTheSquadAsImportedNotAsProjected() throws
    // the scale on the last fixture's request equals the first's, though projected fitness differs
```

In `SavingPlayersTests.swift`: `theSavingRuleReadsTheLaterFixturesScale`, two later fixtures identical but for `scale` give different costs.

- [ ] **Step 2: Run to see them fail**

Run: `cd LineupEngine && swift test --filter FitnessModelTests`
Expected: FAIL to build, "extra argument 'scale' in call".

- [ ] **Step 3: Make the switch.**

- `FitnessModel.factors`: each factor is `scale.factor(pointsLower:)` of that level's cost.
- `LineupSelector.select` and `worth`: use `request.pointScale`, or measure it with `pointScale(tactic:players:ownClub:depth:)` at `FitnessModel.scaleDepth(for: parameters)`. In `select` the ideal eleven is worked out once and used both for the scale and for the omissions.
- `Planner.plan`: one scale for each distinct tactic among the plan's fixtures, measured from `request.players` as handed in (not the projected players), kept beside `outlooksByTactic` in the same way; it goes on each fixture's `SelectionRequest` and each `LaterFixture`.
- `SavingPlayers.product` reads the later fixture's scale.
- The four old parameters, `JadednessStep`, `jadednessFactor` and their checks are removed. `jadedThreshold`'s source gains: "FM27 Match Lab, Study 32, found no cost in a match up to 400".

- [ ] **Step 4: Bring the existing tests to the new figures.** For each failing test: if it tests a rule other than the fitness factors and only needs a tired player's value, hand in `PointScale.tenth` and restate the expected value from the costs; if it tests the captured squad end to end, restate the expected figures from the run and check each against the spec's table. `EngineParameters.withAMarkDownFrom200` becomes a jadedness cost above 0 from 200 (points `(200, 0)` and `(400, 2)`). The messages in `PlannerTests`, `ErrorDescriptionsTests` and the two app tests become "conditionCost is empty" and "jadednessCost is empty". Keep a list, for the closing sections, of every test whose expected outcome (not just a figure) changed, with why.

- [ ] **Step 5: Run the engine's tests**

Run: `cd LineupEngine && swift test`
Expected: PASS, no warnings. Note the count.

- [ ] **Step 6: Commit**

```bash
git add LineupEngine
git commit -m "Read condition, sharpness and jadedness from the lab's costs and the squad's scale" -m "<why; what moved on the captured squad>"
```

---

### Task 5: The command line's sentence and the app

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText.swift` (the sentence), `LineupEngine/Sources/lineup-cli/Report.swift` and `main.swift` (the header prints it)
- Modify: app tests that fail (`LineupApp/Tests/LineupAppCoreTests/PlanStateTests.swift`, `AdviceStateTests.swift`, and any the run names)
- Test: `LineupEngine/Tests/LineupEngineTests/AdvisorTextTests.swift`

**Interfaces:**
- Consumes: `PointScale` (Task 2).
- Produces: `AdvisorText.pointScale(_ scale: PointScale) -> String`, for example "In this squad one point on every attribute is worth 10.2% of a starter's rating." With a scale of one point only (`shares == [1]`): "There is nobody to measure what an attribute point is worth on."

- [ ] **Step 1: Write the failing test**

```swift
@Test func thePointScalesSentence() {
    #expect(AdvisorText.pointScale(PointScale(shares: [1, 0.898, 0.791])) == "In this squad one point on every attribute is worth 10.2% of a starter's rating.")
    #expect(AdvisorText.pointScale(PointScale(shares: [1])) == "There is nobody to measure what an attribute point is worth on.")
}
```

- [ ] **Step 2: Run it to see it fail**, then write the sentence and print it in the command line's header, after the "Own club" lines, for `select`, `plan`, `advise` and `scout`.

Run: `cd LineupEngine && swift test --filter AdvisorTextTests`
Expected: PASS.

- [ ] **Step 3: The command line on the captured squad.** Run `CLAUDE.md`'s `select` command.
Expected: the header carries "In this squad one point on every attribute is worth 10.2% of a starter's rating." and a pick's line reads, for example, "Sharpness 54% (×0.80)" with the new figure.

- [ ] **Step 4: The app's tests**

Run: `tools/test_app.sh`
Expected: PASS after the two message strings are changed. A test that fails on a figure is brought to the new figure as in Task 4, Step 4.

- [ ] **Step 5: The pictures.** Draw them with `CLAUDE.md`'s picture command and look at every picture that shows a pick's fitness line (Match Selection, Fixtures, the picker, Rest), light and dark. The layout must be as before; only figures differ. List the pictures looked at for `docs/notes/app.md`.

- [ ] **Step 6: Commit**

```bash
git add LineupEngine LineupApp
git commit -m "Say what an attribute point is worth in the command line's header" -m "<why; the app's tests and pictures>"
```

---

### Task 6: The notes

**Files:**
- Modify: `docs/notes/engine.md` (the "Selection" bullet's jadedness passage; "Planning" where it speaks of the factors; the command line's options), `docs/notes/app.md` (pictures checked), `docs/notes/history.md` (a new last entry), `docs/notes/proposed-changes-from-research.md` (P11 and P12 built), `CLAUDE.md` (the "Design and plans" line; the test counts)

- [ ] **Step 1: `docs/notes/engine.md`.** In "Selection": the passage "Jadedness rates a player at ×1.00 up to 400 … carried over from FM26" is replaced by how the factors are worked out now (the costs, the scale, who it is measured on, the labels), keeping the sentence on the rule that leaves a player above 400 out and the history of the ×0.90 removal. A new bullet, "**The point scale**", says what it is and where it flows.
- [ ] **Step 2: The other notes**, as listed under Files. The history entry follows the others' form: what the owner asked, what it showed on the captured squad and his own, the calls that are his to change (the spec's section 9).
- [ ] **Step 3: Commit**

```bash
git add CLAUDE.md docs/notes
git commit -m "Record how the fitness factors are worked out now" -m "<why>"
```

---

### Task 7: The comparison, the owner's word, the full runs and the install

Run in the main session.

**Files:**
- Create, in the scratchpad only: `after/select.txt`, `after/plan.txt`, `after/own-squad.txt`
- Delete at the end: `LineupApp/Tests/LineupAppCoreTests/ThrowawayOwnSquadComparison.swift`, the scratchpad's `own-state/`
- Modify: this plan (its closing sections), `CLAUDE.md` (the counts)

- [ ] **Step 1: The "after" side.** Repeat Task 1's Steps 1 and 4 into `after/`.

- [ ] **Step 2: Compare.** For the captured squad and for the owner's: every fixture where the eleven changed, with who came in and out and the values behind it; every pick whose value moved by 1% or more; and the factor table as built against the spec's. A change the costs do not explain is a fault to find before going on.

- [ ] **Step 3: Show the owner and stop.** The comparison, in plain words, with the largest changes first. Nothing is installed until he says so.

- [ ] **Step 4: The full runs.** `cd LineupEngine && swift test`; `tools/test_app.sh`; `cd LineupApp && swift test` in the background (eight to twelve minutes). All pass with no warnings. The scroll check is not owed: no screen changed.

- [ ] **Step 5: Remove the throwaway test and the copy.** Delete the test file; remove `own-state/` from the scratchpad; `git status --short` prints nothing but this task's edits.

- [ ] **Step 6: Install, on the owner's word.** `tools/build_app.sh` from the repository root.
Expected: it ends by printing `/Applications/FM27 Lineup Optimizer.app`.

- [ ] **Step 7: Close the plan.** Write "What the build showed on the captured squad and the owner's", "What changed during the build" and "Limits and small faults left"; update `CLAUDE.md`'s counts and its "Design and plans" line; commit and push.

```bash
git add CLAUDE.md docs
git commit -m "Close the lab fitness costs plan" -m "<what the comparison and the runs showed>"
git push origin fm27-native
```

---

## What the build showed on the captured squad and the owner's

Built on 1 December 2026, Tasks 1 to 7, by a fresh implementer for each of Tasks 2 to 6 with a review after each, and a whole-branch review at the end.

**The captured squad.**

- The built scale gave the design's seven figures to three decimals at the first run (×0.898 at one point to ×0.267 at seven), so the design's table of factors stands as written.
- The header of every command reads "In this squad one point on every attribute is worth 10.2% of a starter's rating."
- The eleven for the high fixture keeps the same ten outfield players but one: Alfie Potter starts at right attacking midfield, and Brayden Daniel, who started there, goes in goal. Its total value is 1,101.3, from 1,097.6.
- The planner rotates more before the high fixture. Under the lab's costs, 95% condition costs 0.55 points and one match's sharpness gain at 50 to 60% is worth 0.3 to 0.4, so three days after a start nearly every first-eleven player is judged better rested. The saving rule now changes picks on 14 and 17 November, where before it changed none before the high fixture.
- The captured squad has no fit goalkeeper, so an outfield player stands in goal in every fixture, before and after. Who it is now differs from fixture to fixture, because a start in goal costs little condition and the planner uses it for a player it wants fresh.

**The owner's own squad** (a copy of the app's saved state, planned through the app's own model before and after; nothing from it is kept, and no figure from it is written here).

- Each of the five planned fixtures changes by one or two players, all close calls: the players swapped are within about 3% of each other in value.
- The first fixture, a medium one, shows the change most: a first-choice full back a little under full condition, who had started the last two matches, is rested for his cover and kept for the high fixture that follows. Its total falls by about 1%. The four high fixtures' totals each rise by under half of one percent.
- No starter in any of the five fixtures is above jadedness 400, so the jadedness change moved nothing there.
- The factors on his squad are milder than the captured squad's at the same level, as the design intends for a stronger squad.

The owner saw the comparison and said to install.

**The runs.** The engine passes 2,050 tests and the app 1,218, with no warnings; the app's unoptimized run passes at the final commit.

## What changed during the build

- **Task 3's code was committed with Task 4.** With the five new parameters beside the four old, `EngineParameters` was 1,040 bytes against its limit of 1,024. The plan's own rule (Task 3, Step 6) was followed: the limit was not raised, the code was reviewed from the working tree, and Task 4's commit carries it. With the old four gone the size is 1,008 bytes.
- **An empty ideal eleven gives a scale of one point.** Task 2 said that when every player is out on loan the scale is measured on them. The design says that when the eleven is empty there is nobody to value, and the whole-branch review found that the plan's version could make a selection fail where it used to return an empty lineup. The design won (the fix wave).
- **Three existing tests kept their meaning by a change of inputs, not of expectations:** `aPlayerDisplacedByYourOverrideIsToldSo` (his condition from 95% to 97%), `whenTheSavingRuleBrokeARiskRuleAtTheRestRulesFixtureButNamedAnotherOnlyOneCostIsKept` (a closer second-choice striker), and `sharpnessIsTheLimitWhenItTiesJadednessBelowCondition` (inputs that tie exactly again, and the test now asserts the tie). `EndToEndTests.theRealSquadPlansFiveFixtures` was restated from the run.
- **`theScaleIsMeasuredOnTheSquadAsImportedNotAsProjected` was renamed** `everyFixtureOfATacticCarriesTheScaleOfTheSquadHandedIn`. Ratings do not depend on fitness, so it could not tell imported from projected; it pins that every fixture of one tactic carries one scale, the one measured on the squad handed to the planner.
- **The two app tests' message strings changed in Task 5**, not Task 4, where the plan named both.
- **The throwaway test took the state directory from a second environment variable**, `OWN_SQUAD_STATE`, as well as the output path.
- **The pictures' "dark" variants look like the light ones.** That is the visual direction's rule (the board is white whatever the system's appearance), not a fault.

## What the whole-branch review found

No Critical and no Important finding. It confirmed that every fitness factor is worked out from a scale measured for the same tactic, squad and rating profile as the rating it multiplies; that the scale is measured once for each tactic in a plan; that sums run in a fixed order; and that nothing saved by the app is affected. Its four small findings were fixed in one wave, with a re-check: the fallback above; a parameter's source that named a fixed factor (`sharpnessNeedStrengthLow`); figures from the owner's own squad in the history note (four total lineup values, with no names), replaced by percentages in the next commit; and the proposals note overstating which questions were settled.

## Limits and small faults left

- **`EngineParameters` has 16 bytes of headroom** (1,008 of 1,024). The next parameter added will need something folded.
- **With two rating profiles on the command line** (`--profile both`), the header's sentence is the first profile's scale and does not say so. Each profile's lineup is worked out with its own scale.
- **No test covers the command line's header** carrying the sentence. The sentence itself is tested, and the header was read in real output.
- **`FitnessModel.evaluate` and `FitnessModel.cost`** are the same interpolation over two point types.
- **A scale's share reads 1 when the ratings it is measured on sum to 0.** It cannot happen with real ratings, and the doc comment says so.
- **The planner sends a first-eleven outfield player to stand in goal** when a squad has no fit goalkeeper and it wants him fresh. It did so before; the larger condition costs make it choose differently from fixture to fixture.
- **Jadedness's cost was measured on the whole squad** and divided by eleven; that the costs add up over players was not checked for jadedness.
- **The scale for a much stronger squad** than the captured one is worked out by the same code but has not been looked at.
- **Position familiarity is as it was.** It waits for the lab study designed in `docs/superpowers/specs/2026-12-01-fm27-position-familiarity-neighbours-lab-study-design.md`.
- **Nothing was checked in the running app** beyond what the pictures and the comparison show.
- **One commit on the pushed branch holds four total lineup values from the owner's own squad.** They were written into the history note in commit `45bb606` and removed in `6fcd6b2`, but the branch was pushed with both commits, so they can be read in the earlier one. No file at the branch's head holds them and they name nobody. The owner was told on 1 December 2026 and chose to leave the history as it is.
