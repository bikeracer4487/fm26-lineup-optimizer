# Familiarity Cost, Condition Loss and Cover Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A player out of position loses the measured cost of his position rating, a match costs the measured condition, and the advisors count any outfield player as an option at any outfield slot and as solid from a rating of 10.

**Architecture:** Three changes, each its own task and commit. The familiarity rule lives in `RatingEngine`, behind one new parameter and one new configuration flag, so every caller of `rating(for:in:)` gets it and the FM26 reference keeps the old steps. The condition figures are three parameter values. The thresholds are two parameter values and one function, `Depth.isOption`, that the three option tests call; the two "out of position" marks move to `outOfPositionBelow` so they show where they do now.

**Tech Stack:** Swift 6, macOS 26, Swift Testing, Foundation only in `LineupEngine/`; SwiftUI and Observation in `LineupApp/`. `tools/lab_scoring/` is a Swift package and a Python script (numpy).

**Spec:** `docs/superpowers/specs/2026-12-02-fm27-familiarity-cost-condition-loss-and-cover-design.md`. The lab's findings are `2026-12-02-any-slot.md`, `2026-12-02-real-swap.md`, `2026-12-01-position-familiarity-all-ratings.md` and `2026-12-02-condition-loss.md` in `~/Github/Fm-Match-Lab/docs/app-findings/`. Read `CLAUDE.md` first: its rules for the engine and the app bind every task.

## Global Constraints

- No silent defaults. Every tunable number lives in `EngineParameters` with an evidence label and a source. `EngineParameters` stays at or under 1,024 bytes (three tests hold it there; it is 1,008 now, and this plan adds one parameter).
- Every rule gets a test where it changes an outcome and a test where it does not. The same inputs give the same lineup.
- Sentences are the engine's; the app shows them as written. Every `switch` over an error or warning is exhaustive, with no `default`.
- The familiarity rule, copied from the spec: cost for a phase = 0.05 × (20 − max(position rating, 5)) attribute points. Factor = 1 − cost × (1 − lowered ÷ base), where `lowered` is the phase's base with every attribute one lower, held at 1, the two feet left alone. A base of 0 gives 1. The factor is never below 0.
- The old steps (`familiaritySteps`, unchanged, its source string unchanged) apply at the goalkeeper's position, to a goalkeeper at an outfield position, and at every position under `.fm26Reference`. A goalkeeper is a player rated `outOfPositionBelow` (10) or more in goal; a player with no rating in goal on his record is not one.
- The condition figures, copied from the spec: `matchConditionCost` 0.237; `staminaCostPerPoint` 0.025; `positionConditionLoad` goalkeeper 0.2, centre back 0.9, striker 0.9, full backs, wing backs and defensive midfielder 1.1, the other six 1.0.
- The thresholds, copied from the spec: `depthSolidFamiliarity` 10; `depthCoverFamiliarity` 1, for an outfield player at an outfield slot; between goal and outfield the option line is `outOfPositionBelow`.
- Not touched: `RatingProfile` (its shares, weights, emphasis and foot term), the phase weights, `outOfPositionBelow`'s value, `conditionFloor`, `jadedThreshold`, `RiskRules`, `assumedMinutes`, `jadednessPerMatch`, `sharpnessGainPerMinute`, the point scale, every screen's layout.
- The names this plan fixes: `FamiliarityCost` (`perPoint`, `heldAt`, `points(at:)`), `EngineParameters.familiarityCost`, `RatingConfiguration.usesFamiliarityCost`, `RatingEngine.isGoalkeeper(_:parameters:)`, `Depth.isOption(_:at:parameters:)`.
- No existing test is deleted to make the suite pass. A test that pins an old factor, loss or threshold is brought to the new figure, and the commit message says which.
- Run the engine with `cd LineupEngine && swift test` (`--filter <name>` for one suite) and the app with `tools/test_app.sh` from the repository root. Output is clean: no build warnings.
- Nothing from `~/Library/Application Support` and nothing from the lab's `runs/` goes into the repository. Task 1's copies live in the session's scratchpad and are deleted in Task 7.

## Review Focus

1. **Between goal and outfield.** An outfield player in the goalkeeper's slot and a goalkeeper at centre back keep the old steps and are not options, and the line is exact: rated 9 in goal he is an outfield player, rated 10 a goalkeeper. (Tasks 2 and 4.)
2. **A rating with nothing to lose.** A player whose base at the slot is 0, and one whose attributes are all 1, get a finite factor and no division by zero. (Task 2.)
3. **A slot of two positions with one phase low.** Only that phase's factor falls, and the slot's value falls by that phase's weight. (Task 2.)
4. **A whole squad as options.** With the first team, the U21 and the U18 imported, every outfield slot lists every outfield player. The cover count does not rise for players who are injured or first choice elsewhere, and the screens that list options still scroll. (Tasks 4 and 5.)
5. **A retraining already past 10.** A player the owner is retraining who stands at 10 to 14 is now solid: the tracker says he has arrived and Training does not advise him again. (Task 4.)

---

### Task 1: The start: the documents, the tool and the "before" side

**Files:**
- Commit: `.gitignore`, `CLAUDE.md`, `docs/notes/proposed-changes-from-research.md`, the three lab study designs of 2 December 2026, the spec, this plan, `tools/lab_scoring/Package.swift`, `tools/lab_scoring/Sources/lab-scoring/main.swift`, `tools/lab_scoring/fit.py`
- Create, in the session's scratchpad only: `before/select.txt`, `before/plan.txt`, `before/advise.txt`, `before/own-squad.txt`, `own-state/`
- Create, untracked and never committed: `LineupApp/Tests/LineupAppCoreTests/ThrowawayOwnSquadComparison.swift`

- [ ] **Step 1: Check the tool repeats its figures.** `cd tools/lab_scoring && swift run -q lab-scoring ~/Github/Fm-Match-Lab/runs/study38-any-slot/squads.json <scratchpad>/pieces.json && python3 fit.py <scratchpad>/pieces.json ~/Github/Fm-Match-Lab/runs/study38-any-slot`. Expected: "39927 configurations"; "a rating point below 20, held at  5: 0.0466 (SE 0.0046)"; "the whole rating ... full +0.085 (0.006)". `git status --short tools/` shows no `.build`.
- [ ] **Step 2: Commit the documents and the tool.**
- [ ] **Step 3: The captured squad.** Run `CLAUDE.md`'s `select`, `plan` and `advise` commands and save their output as `before/select.txt`, `before/plan.txt` and `before/advise.txt`.
- [ ] **Step 4: Copy the owner's saved state** (the JSON files in `~/Library/Application Support/FM27 Lineup Optimizer/`) to `own-state/` in the scratchpad with `cp`.
- [ ] **Step 5: Write the throwaway test,** as the last two plans' Task 1 did: `ThrowawayOwnSquadComparison.printsTheSquad` opens `AppModel` over a `Store` on a second copy of `own-state/` in a temporary directory, with an environment that reads no clipboard and no FMRTE file. Paths come from `OWN_SQUAD_STATE` and `OWN_SQUAD_OUT`; with either unset it does nothing. It writes: for each planned fixture, one line a pick (slot, player, both familiarities, rating, value, to three decimals) and each omission's reason; the first and second elevens with their out-of-position marks; for each slot, the cover count, whether it is thin and the names that count as cover; every piece of Training's retraining advice; each planned starter's projected condition at each fixture.
- [ ] **Step 6: Run it** with `OWN_SQUAD_OUT=<scratchpad>/before/own-squad.txt`. Expected: PASS, every planned fixture listed. `git status --short` shows only the throwaway test, untracked.

---

### Task 2: The familiarity cost

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (the `FamiliarityCost` type beside `FamiliarityStep`; the `familiarityCost` property beside `familiaritySteps`; its value in `fm27`)
- Modify: `LineupEngine/Sources/LineupEngine/Rating/RatingEngine.swift` (`RatingConfiguration`, `phaseRating`, `familiarityFactor`)
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift` (`problems(in:)`)
- Test: `LineupEngine/Tests/LineupEngineTests/RatingEngineTests.swift`, `EngineParametersTests.swift`, and whichever suites pin an old factor

**Interfaces:**
- Produces: `public struct FamiliarityCost: Sendable, Equatable { public let perPoint: Double; public let heldAt: Int; public init(perPoint:heldAt:); public func points(at rating: Int) -> Double }`
- Produces: `EngineParameters.familiarityCost: Parameter<FamiliarityCost>`, value `FamiliarityCost(perPoint: 0.05, heldAt: 5)`, `.fm27Measured`, source naming "FM27 Match Lab, Studies 35 and 38" and "tools/lab_scoring".
- Produces: `RatingConfiguration.usesFamiliarityCost: Bool` (a new argument of its initialiser; `.fm27` true, `.fm26Reference` false, the tests' `.thresholdsOn` as `.fm27`).
- Produces: `static func isGoalkeeper(_ player: Player, parameters: EngineParameters) -> Bool` on `RatingEngine`, internal.

- [ ] **Step 1: Write the failing tests for the parameter** in `EngineParametersTests`:

```swift
@Test(arguments: [(20, 0.0), (18, 0.10), (15, 0.25), (10, 0.50), (5, 0.75), (4, 0.75), (1, 0.75)])
func familiarityCostFollowsTheLineAndIsHeldAtFive(_ rating: Int, _ points: Double) {
    #expect(abs(EngineParameters.fm27.familiarityCost.value.points(at: rating) - points) < 1e-12)
}

@Test func familiarityCostIsMeasuredAndNamesItsStudies() {
    let p = EngineParameters.fm27.familiarityCost
    #expect(p.value == FamiliarityCost(perPoint: 0.05, heldAt: 5))
    #expect(p.evidence == .fm27Measured)
    #expect(p.source.contains("Study 38") && p.source.contains("tools/lab_scoring"))
}
```

Add `"familiarityCost"` to that suite's list of parameters that must carry a source, where `"familiaritySteps"` is.

- [ ] **Step 2: Run them.** `swift test --filter EngineParametersTests`. Expected: FAIL to build, `familiarityCost` unknown.
- [ ] **Step 3: Add the type, the property and the value.** `points(at:)` is `perPoint * Double(20 - max(rating, heldAt))`, never below 0.
- [ ] **Step 4: Run them.** Expected: PASS, and the three size tests still pass.
- [ ] **Step 5: Write the failing tests for the rule** in `RatingEngineTests`. The suite's `engine` is the carried-over profile under `.fm27`, `reference` the same under `.fm26Reference`.

```swift
/// The same player with every attribute one lower, the feet left alone.
func oneLower(_ player: Player) -> Player {
    var lower = player
    for (attribute, value) in player.attributes where attribute != .leftFoot && attribute != .rightFoot {
        lower.attributes[attribute] = max(1, value - 1)
    }
    return lower
}

@Test(arguments: [(18, 0.10), (15, 0.25), (10, 0.50), (5, 0.75), (1, 0.75)])
func outOfPositionCostsThatManyPointsOfHisOwnRating(_ familiarity: Int, _ cost: Double) throws {
    let s = try slot(.D_CL)
    let natural = Player.fixture(all: 12, familiarity: [dc: 20])
    let base = try engine.rating(for: natural, in: s).inPossession.base
    let lowered = try engine.rating(for: oneLower(natural), in: s).inPossession.base
    let r = try engine.rating(for: Player.fixture(all: 12, familiarity: [dc: familiarity]), in: s).inPossession
    #expect(r.familiarity == familiarity && r.base == base)
    #expect(abs(r.value - (base - cost * (base - lowered))) < 1e-9)
}

@Test func aNaturalKeepsHisWholeRating() throws {
    let r = try engine.rating(for: Player.fixture(all: 12, familiarity: [dc: 20]), in: try slot(.D_CL)).inPossession
    #expect(r.familiarityFactor == 1.0 && r.value == r.base)
}

@Test func theCostFallsOnThePhaseItBelongsTo() throws {
    // AM_L slot: in possession AM (L), out of possession M (L)
    let both = Player.fixture(familiarity: [aml: 20, ml: 20]), ipOnly = Player.fixture(familiarity: [aml: 20, ml: 9])
    let a = try engine.rating(for: both, in: try slot(.AM_L)), b = try engine.rating(for: ipOnly, in: try slot(.AM_L))
    #expect(b.inPossession.value == a.inPossession.value)
    #expect(b.outOfPossession.familiarityFactor < 1 && b.outOfPossession.familiarityFactor > 0.9)
    #expect(abs((a.value - b.value) - 2 * (1 - a.ipWeight) * (a.outOfPossession.value - b.outOfPossession.value)) < 1e-9)
}

@Test func theFeetAreLeftAloneWhenTheCostIsRead() throws {
    let s = try slot(.D_CL)
    let natural = Player.fixture(attributes: [.leftFoot: 6, .rightFoot: 20], familiarity: [dc: 20])
    let base = try footEngine.rating(for: natural, in: s).inPossession.base
    let lowered = try footEngine.rating(for: oneLower(natural), in: s).inPossession.base
    let out = Player.fixture(attributes: [.leftFoot: 6, .rightFoot: 20], familiarity: [dc: 10])
    #expect(abs(try footEngine.rating(for: out, in: s).inPossession.value - (base - 0.5 * (base - lowered))) < 1e-9)
}

@Test func aRatingOfNothingLosesNothing() throws {
    let r = try engine.rating(for: Player.fixture(all: 1, familiarity: [dc: 1]), in: try slot(.D_CL)).inPossession
    #expect(r.base == 0 && r.familiarityFactor == 1.0 && r.value == 0)
}

@Test(arguments: [(20, 1.0), (12, 0.80), (9, 0.60), (1, 0.10)])
func theGoalkeepersPositionKeepsTheSteps(_ familiarity: Int, _ factor: Double) throws {
    let p = Player.fixture(familiarity: [.goalkeeper: familiarity])
    #expect(try engine.rating(for: p, in: try slot(.GK)).inPossession.familiarityFactor == factor)
}

@Test func aGoalkeeperOutfieldKeepsTheStepsAndTheLineIsTen() throws {
    let s = try slot(.D_CL)
    let keeper = Player.fixture(familiarity: [.goalkeeper: 10, dc: 1]), almost = Player.fixture(familiarity: [.goalkeeper: 9, dc: 1])
    let unrated = Player.fixture(familiarity: [dc: 1])
    #expect(try engine.rating(for: keeper, in: s).inPossession.familiarityFactor == 0.10)
    #expect(try engine.rating(for: almost, in: s).inPossession.familiarityFactor > 0.9)
    #expect(try engine.rating(for: unrated, in: s).inPossession.familiarityFactor
            == engine.rating(for: almost, in: s).inPossession.familiarityFactor)
}

@Test func aRuleTheCheckRejectsCostsNothing() throws {
    var parameters = EngineParameters.fm27
    parameters.familiarityCost = Parameter(FamiliarityCost(perPoint: -1, heldAt: 5), .derived, source: "test")
    #expect(FitnessModel.problems(in: parameters).contains { $0.contains("familiarityCost") })
    let broken = RatingEngine(profile: Self.carried, parameters: parameters, configuration: .fm27)
    #expect(try broken.rating(for: Player.fixture(familiarity: [dc: 1]), in: try slot(.D_CL)).inPossession.familiarityFactor == 1.0)
}
```

Move the two existing tests of the steps to the reference engine, with their figures unchanged: `familiarityStepsApplyPerPhase` and `familiarityFactorAtEachStep` rate with `reference` in place of `engine`, their assertions unchanged. If `Player.fixture` gives no way to leave the goalkeeper rating off the record, build `unrated` by removing the entry.

- [ ] **Step 6: Run them.** `swift test --filter RatingEngineTests`. Expected: FAIL: `usesFamiliarityCost` unknown, then, once the flag exists, the new tests fail on the factor (0.80 where about 0.95 is expected).
- [ ] **Step 7: Implement.** In `phaseRating`, the factor is the steps' when the configuration does not use the cost, when `position == .goalkeeper`, or when `isGoalkeeper(player, parameters:)`; otherwise the rule of Global Constraints, with `lowered` worked out by the same code that works out `base` (shares, consensus and threshold factor included) on the player one lower, and only when the cost is above 0. `FitnessModel.problems(in:)` names `familiarityCost` when `perPoint` is negative or not finite or `heldAt` is outside 1...20; with such a rule the cost is 0.
- [ ] **Step 8: Run the rating tests.** `swift test --filter RatingEngineTests` and `swift test --filter RatingReferenceTests`. Expected: PASS; the 594 reference cases unchanged.
- [ ] **Step 9: Run the whole engine suite** and bring each test that pinned an old factor to the new figure. Expected failures are in suites that put a player out of position on purpose (`LineupSelectorTests`, `ElevensTests`, `DepthTests`, `TrainingTests`, `ScoutingCandidatesTests`, `ScoutingNeedsTests`, the planner's suites, `EndToEndTests`). For each: if the test's point was "an out-of-position player is passed over", make the natural better by more than the new cost and keep the assertion; if it pinned a number, work the number out from the rule. `aPairingWorthZeroStillFillsASlot` needs nothing: goal keeps the steps. Expected at the end: PASS, no warnings.
- [ ] **Step 10: Commit.** The message names each test whose figures moved.

---

### Task 3: The condition a match costs

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (`matchConditionCost`, `staminaCostPerPoint`, `positionConditionLoad` in `fm27`)
- Test: `LineupEngine/Tests/LineupEngineTests/FitnessProjectionTests.swift`, `EngineParametersTests.swift`

- [ ] **Step 1: Bring the three projection tests to the measured figures** (they fail until Step 3). Rename `aFullMatchCostsAQuarterOfConditionAtAverageStamina` to `aFullMatchCostsTheMeasuredConditionAtAverageStamina`.

```swift
#expect(abs(try match(fitness(), .midfielderCentral).condition - 0.763) < 1e-9)
#expect(abs(try match(fitness(), .midfielderCentral, stamina: 20).condition - 0.82225) < 1e-9)
#expect(abs(try match(fitness(), .midfielderCentral, stamina: 1).condition - 0.709675) < 1e-9)
#expect(abs(try match(fitness(), .defenderLeft).condition - 0.7393) < 1e-9)
#expect(abs(try match(fitness(), .goalkeeper).condition - 0.9526) < 1e-9)
#expect(abs(try match(fitness(), .defenderCentral).condition - 0.7867) < 1e-9)
#expect(abs(try match(fitness(), .striker).condition - 0.7867) < 1e-9)
#expect(abs(try match(fitness(), .wingBackRight).condition - 0.7393) < 1e-9)
#expect(abs(try match(fitness(), .attackingMidLeft).condition - 0.763) < 1e-9)
```

And in `EngineParametersTests`:

```swift
@Test func theConditionAMatchCostsIsMeasured() {
    let p = EngineParameters.fm27
    for (evidence, source) in [(p.matchConditionCost.evidence, p.matchConditionCost.source),
                               (p.staminaCostPerPoint.evidence, p.staminaCostPerPoint.source),
                               (p.positionConditionLoad.evidence, p.positionConditionLoad.source)] {
        #expect(evidence == .fm27Measured && source.contains("Study 36"))
    }
    #expect(Set(p.positionConditionLoad.value.keys) == Set(Position.allCases))
}
```

- [ ] **Step 2: Run them.** `swift test --filter FitnessProjectionTests` and `--filter EngineParametersTests`. Expected: FAIL on the figures (0.75 where 0.763 is expected) and on the evidence.
- [ ] **Step 3: Change the three values,** each `.fm27Measured`, source "FM27 Match Lab, Study 36" with what was measured: the stored loss of 23.7 points for the average outfield starter over a whole match (the game adds 6 points to the engine's figure after the match); 2.5% of the stored loss for each level of Stamina; the stored loss by position over the outfield average, with wide midfielders taken as the rest because the saved tactics have none.
- [ ] **Step 4: Run the whole engine suite** and bring each test that pinned a projected condition to the new figure (the planner's suites, `SavingPlayersTests`, the Rest suites and `EndToEndTests` are the likely ones). Expected at the end: PASS, no warnings.
- [ ] **Step 5: Commit.**

---

### Task 4: Solid, an option, and out of position

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (`depthSolidFamiliarity`, `depthCoverFamiliarity` in `fm27`, and their doc comments)
- Modify: `LineupEngine/Sources/LineupEngine/Advisors/Depth.swift` (`isOption`; the options guard), `Development.swift` (the "slot he can play" test near line 287), `Scouting.swift` (`playableSlots`), `Elevens.swift` (`isOutOfPosition`), `Training.swift` (the caution near line 431)
- Test: `DepthTests.swift`, `ElevensTests.swift`, `DevelopmentTests.swift`, `ScoutingCandidatesTests.swift`, `TrainingTests.swift`, `RetrainingTrackerTests.swift`, `EngineParametersTests.swift`

**Interfaces:**
- Consumes: `RatingEngine.isGoalkeeper(_:parameters:)` from Task 2.
- Produces: `static func isOption(_ player: Player, at assignment: SlotAssignment, parameters: EngineParameters) throws -> Bool` on `Depth`: at an outfield slot (both positions outfield) for a player who is not a goalkeeper, both familiarities at or over `depthCoverFamiliarity`; otherwise both at or over `outOfPositionBelow`. Throws `RatingError.missingFamiliarity` as the call sites do now.

- [ ] **Step 1: Write the failing tests.** In `DepthTests`, with that suite's own helpers for players and the sample tactic:

```swift
@Test func anyOutfieldPlayerIsAnOptionAtAnOutfieldSlot() throws      // rated 1 at both of the slot's positions: listed in its options
@Test func anOutfieldPlayerIsNoOptionInGoal() throws                 // rated 9 in goal: not in the GK slot's options; rated 10: listed
@Test func aGoalkeeperIsNoOptionOutfield() throws                    // rated 20 in goal and 1 at D (C): not in D_CL's options
@Test func solidStartsAtTen() throws                                 // 10 and 10: isSolid; 10 and 9: not solid, still an option
@Test func anOptionWhoIsNotSolidDoesNotCountAsCover() throws         // rated 1, rating above the cover share: countsAsCover false
@Test func coverDoesNotRiseForTheInjuredOrFirstChoiceElsewhere() throws   // the whole squad as options; cover as before for those two
```

In `EngineParametersTests`: `depthSolidFamiliarity` is 10 and `depthCoverFamiliarity` 1, both `.fm27Measured`, sources containing "Study 38". In `ElevensTests`: a place rated 9 in a phase is marked out of position and one rated 10 in both is not (the mark where it is now). In `TrainingTests`: the caution "He may never become natural there" is given at a current familiarity of 9 and not at 10. In `RetrainingTrackerTests`: a retraining whose latest reading is 12 has arrived. In `TrainingTests`: a player rated 12 at a thin slot's position is not advised for retraining there, because he is solid. In `DevelopmentTests` and `ScoutingCandidatesTests`: a young player and a candidate rated 1 at a slot's positions have that slot among those they can play, and neither has the goalkeeper's.

- [ ] **Step 2: Run them.** Expected: FAIL on each (a player rated 1 is not listed; solid needs 15; the parameters hold 15 and 10).
- [ ] **Step 3: Implement.** The two values, `.fm27Measured`, sources "FM27 Match Lab, Studies 35 and 38": a rating of 10 costs 0.5 attribute points; any outfield player covers any outfield slot at 0.75 or less. `Depth.isOption` as its interface says, called by Depth's options loop, Development and `Scouting.playableSlots` in place of their own comparisons. `Elevens.isOutOfPosition` and Training's caution compare with `outOfPositionBelow`. Then `grep -rn depthCoverFamiliarity LineupEngine/Sources LineupApp/Sources`: every use left is the parameter itself, `Depth.isOption`, an evidence list or a comment brought up to date.
- [ ] **Step 4: Run the whole engine suite** and bring each test that pinned 15 or the old option line to the new one. Expected at the end: PASS, no warnings.
- [ ] **Step 5: Commit.**

---

### Task 5: The app

**Files:**
- Modify, only where a test pins an old figure: `LineupApp/Tests/LineupAppCoreTests/*.swift`
- Read: `LineupApp/Sources/LineupAppCore/TrainingPresentation.swift`, `SampleData.swift` (both read `depthSolidFamiliarity`)

- [ ] **Step 1: Run the app's tests.** `tools/test_app.sh`. Bring each test that pinned an old rating, factor, condition or threshold to the new figure. Expected at the end: PASS, no warnings.
- [ ] **Step 2: Check what is stored.** `grep -n -i "rating" LineupApp/Sources/LineupAppCore/StoredTypes.swift LineupApp/Sources/LineupAppCore/EarlierMatches.swift` and read what a confirmed match and an earlier match keep. If a stored rating is shown beside a fresh one anywhere, say so in the notes; change nothing.
- [ ] **Step 3: Draw the screens** with `CLAUDE.md`'s `--pictures` command and look at every picture of Depth, Training, Scouting, the elevens, Player Removal, Match Selection and Rest, light and dark, default and smallest window. Each list of options is readable at its new length; nothing is cut off; no sentence still says 15.
- [ ] **Step 4: Run the scroll check** with `CLAUDE.md`'s `--scroll-check` command. Expected: exit 0.
- [ ] **Step 5: Commit** if anything changed.

---

### Task 6: The notes

**Files:**
- Modify: `docs/notes/engine.md` ("Rating profiles" and "Selection": the familiarity rule and where the steps still hold; "Planning": the condition figures; "Advisors": solid, an option and the two marks; the test count), `docs/notes/app.md` (which pictures were checked), `docs/notes/history.md` (the entry), `docs/notes/proposed-changes-from-research.md` (P13 and P15 built), `CLAUDE.md` (a line under "Design and plans"; the test counts; `tools/lab_scoring` under "Tools")

- [ ] **Step 1: Write them.** The history entry follows the others' form: what the owner asked, what he decided (the spec's section 9), the calls that are his to change (section 10), the limits (section 13).
- [ ] **Step 2: Commit.**

---

### Task 7: The comparison, the owner's word, the full runs and the install

**Files:**
- Create, in the scratchpad only: `after/select.txt`, `after/plan.txt`, `after/advise.txt`, `after/own-squad.txt`
- Delete: the throwaway test; `own-state/`
- Modify: this plan (its closing sections), `docs/notes/history.md` (what the comparison showed)

- [ ] **Step 1: The "after" side.** Repeat Task 1's Steps 3 and 6 into `after/`.
- [ ] **Step 2: Compare.** For the captured squad and the owner's: every eleven that changed, with who came in and out and the ratings behind it; every pick that is now out of position; every slot whose cover count or thin mark moved; every piece of retraining advice that came or went; the largest moves in projected condition.
- [ ] **Step 3: Show the owner and stop.** The comparison in plain words, largest changes first, with no figure or name from his squad written into the repository. Nothing is installed until he says so.
- [ ] **Step 4: The full runs.** `cd LineupEngine && swift test`; `tools/test_app.sh`; `cd LineupApp && swift test` in the background. All pass with no warnings.
- [ ] **Step 5: Remove the throwaway test and the copy.** `git status --short` prints nothing but this task's edits.
- [ ] **Step 6: Install, on the owner's word.** `tools/build_app.sh` from the repository root. In the running app, look at the elevens, Depth and Training, and say what was not checked.
- [ ] **Step 7: Close the plan.** Write "What the build showed on the captured squad and the owner's", "What changed during the build" and "Limits and small faults left". Commit.
- [ ] **Step 8: Push.** Look at every unpushed commit, not only the files at the head, for anything from the owner's save or the lab's runs. Then `git push origin fm27-native` and `git fetch . fm27-native:main && git push origin main`.

---

## What the build showed on the captured squad and the owner's

- **The captured squad.** The eleven picked for a high-importance match is the same. Depth's thin slots are the same four, with smaller drops to the next best. Training suggests a centre-back retraining it did not before and a different player for left back. The five-fixture plan fields the same strength of eleven at the high fixture, with a different stand-in in goal.
- **The owner's squad.** Between one and six picks change in each of the five planned fixtures, and no starter has a position rating under 10. A striker rated 12 at left attacking midfield starts there in three fixtures ahead of the natural. The first eleven changes at three slots and one pick carries the out-of-position mark. No slot was thin before and none is after; every outfield slot lists every outfield player, and cover counts rise. Training recommended four retrainings and recommends none. No figure or name from his squad is in the repository.
- **The pictures.** No view changed. A slot's list in Depth holds every outfield player and scrolls; the scroll check passed on all 43 lists.

## What changed during the build

- **Tasks 2 to 4 are one commit, not three.** Each of the three engine changes moves the same pinned outcomes on the captured squad, which were rewritten once.
- **Not every test was brought to the new figures.** The advisors' scenario suites keep the old two lines as test parameters (`Support/ScenarioLines.swift`), the scouting-needs suites a steep test-only cost (`Support/SpecialistParameters.swift`), and four app tests the option line at 10 (`OptionLineAtTen.swift`): their squads need a player who is no option, or nobody worth a place out of position, which the shipped figures never give. The shipped figures are held by `RatingEngineTests`, `DepthTests`, `ElevensTests`, `RetrainingTrackerTests`, `EngineParametersTests`, `ShippedLinesTests` and the captured squads.
- **Scenarios that used a position rating to make a rival much weaker** build him from attributes, or from the rating that costs the same now (11 for a rival 5% weaker at 10 throughout).
- **New outcomes pinned as they are:** in a Sharpness fixture a sharp first choice's own markdown explains his omission, and an unsharp player is fielded out of position ahead of him; a player overridden out of his slot plays elsewhere; a two-striker shape on the fixture squad is thin at one striker slot.
- **The contracts sample** sets aside a different player and raises a second attribute of its loaned player, because the tool's recommendations moved.

## After the review

One fresh reviewer read the whole change and found nothing wrong in the arithmetic, the goalkeeper cases, the call sites or the order of sums. The owner chose two things it raised, built in one pass with tests that failed first (`ShippedLinesTests`):

- **Scouting lets the ratings decide** where an outfield place is filled out of position, in place of treating it as a vacancy.
- **A player's own slots are those he is rated 10 or more at** (`Depth.isOwnSlot`), for a candidate's verdicts, a young player's outlook and the slot a contract's worth is quoted at. Depth's lists and the picker still range over every outfield slot. This wins over the design's section 8.3 for those three.

## Limits and small faults left

- **Every retraining card carries "He may never become natural there",** since every candidate is now under 10.
- **The weeks a retraining is estimated to take** were not shortened for the nearer target of 10, and the head start for a player already at 10 to 14 no longer applies to a recommendation.
- **The planner favours a retraining player from 10 up to 18,** while the tracker says he has arrived at 10.
- **Training tells a goalkeeper by its own line** (`depthSolidFamiliarity`), the rating by `outOfPositionBelow`; both are 10.
- **An outfield player rated 10 or more in goal** keeps the old steps at outfield positions.
- **The average a contract's worth and a weak need are measured against** still leaves out a first choice who is out of position.
- **The Training tests the plan named** for the caution at 9 and 10 were not written on the shipped lines, where the caution is on every card.
- **Not looked at in the pictures:** the dark and small variants, Removal, Rest and Match Selection.
- **The design's limits** (its section 13) stand.
