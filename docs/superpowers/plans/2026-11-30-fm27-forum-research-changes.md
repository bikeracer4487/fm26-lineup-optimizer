# FM27 Forum Research Changes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Bring the ten proposals from the FM27 forum research into the app: a rebuilt outfield rating, a league-points figure on Scouting and Contracts, a ceiling on young players' reach, no removal points for Consistency or Important Matches, four passages of text, and a venue on each fixture.

**Architecture:** Six parts in the design's order, each shippable alone. The engine (`LineupEngine/`) gains every rule, number and sentence; the app (`LineupApp/`) stores two new facts (training facilities, a fixture's venue), hands them to the engine and shows what it returns. The new rating is a third `RatingProfile` beside today's, and becomes the standard only after the owner has seen a comparison (Task 4 is a stop).

**Tech Stack:** Swift 6, macOS 26, Swift Testing, Foundation only in the engine; SwiftUI and Observation in the app. No third-party code.

**Spec:** `docs/superpowers/specs/2026-11-30-fm27-forum-research-changes-design.md`. Read it first. The figures come from `docs/Research/fm27-attribute-levels-four-tactics.md`, `fm27-attribute-value-by-position.md` and `fm27-progression-tier-ca-cap.md`.

## Global Constraints

- Read `CLAUDE.md`, and the section of `docs/notes/engine.md` or `docs/notes/app.md` for the area, before changing it. Update that section in the same task.
- No silent defaults: a missing column, unknown role, or blank or out-of-range value is an error naming the player and the column.
- Every tunable number lives in `EngineParameters` or a `RatingProfile`, with an evidence label and a source. `EngineParameters` stays under 1 KB (a test holds it): each new group is one `Parameter<SomeRules>`.
- Every rule gets a test where it changes an outcome and a test where it does not.
- Sums run in a fixed order (`inFixedOrder`), so the same inputs give the same result.
- Every sentence the owner reads is the engine's (`AdvisorText`), shown by the app as written. A view computes nothing.
- No lazy stack holds a screen's rows. Every colour, typeface and measure comes from `Theme`.
- Test output is clean: no build warnings. Every `switch` over errors and warnings is exhaustive, with no `default`.
- A new estimate is labelled: FM27 measured, carried over, or this tool's estimate.
- Engine tests: `cd LineupEngine && swift test --filter <Suite>`. App tests: `tools/test_app.sh --filter <Suite>` from the repository root.
- Work on branch `fm27-native`. Commit after each task; say why in the message. Do not merge or open a pull request.
- Nothing in a test, a picture run or a sample-data run touches `~/Library/Application Support` or the real clipboard.

## Review Focus

1. **A file saved before this change.** `fitness.json` readings with no ability, and fixtures with no venue, load with nothing lost and read as not known. (Tasks 9 and 17.)
2. **A potential of 0, or below current ability.** The ceiling is his ability today, no share is divided by zero, and he is never called stalled. (Tasks 10 and 11.)
3. **A date moved back, or a gap in the readings.** A stall is judged only from readings on or before today; a player with one old reading and nothing for six months is judged on those two points, and a changed potential means no stall. (Task 10.)
4. **Two players with the same attributes, or a figure that rounds to zero.** The line says "about the same", never "+0.0" or "−0.0". (Task 7.)
5. **Training facilities typed outside 1 to 20, or not a number.** Settings refuses it with the engine's sentence and keeps the earlier value. (Task 12.)

## File map

| File | Responsibility | Tasks |
|---|---|---|
| `LineupEngine/Sources/LineupEngine/Resources/rating_profile_fm27_four_tactics.json` (new) | The new profile's numbers | 2 |
| `Rating/RatingProfile.swift`, `Rating/RatingEngine.swift` | The weaker foot; the new profile's builder | 1, 2, 5 |
| `Sources/lineup-cli/main.swift` | `--profile` names, the comparison, `venue` in fixtures | 3, 16 |
| `Advisors/ResultsWorth.swift` (new) | The league-points figure | 6 |
| `Advisors/ScoutingCandidates.swift`, `Advisors/Contracts.swift` | Carry the figure | 7, 8 |
| `Reporting/AdvisorText+Results.swift` (new) | The figure's sentences | 7 |
| `Planner/FitnessReading.swift` | Ability in a reading | 9 |
| `Advisors/Growth.swift` (new) | A stall, a trend, the growth context | 10 |
| `Advisors/Reach.swift` | The ceiling | 11 |
| `Reporting/AdvisorText+Development.swift` | The ceiling's and the stall's sentences | 12 |
| `Advisors/Removal.swift`, `Parameters/EngineParameters.swift` | Removal points to cautions | 13 |
| `Reporting/AdvisorText+Contracts.swift`, `+Offers.swift`, `AdvisorText.swift` | P6 to P9 | 14, 15 |
| `Planner/PlanInputs.swift`, `Advisors/GamePlan.swift` | Venue | 16 |
| `LineupApp/Sources/LineupAppCore/FitnessState.swift`, `StoredTypes.swift`, `AppModel+*.swift`, `*Presentation.swift` | Storage, the context handed to the engine, rows | 9, 12, 14, 15, 17 |
| `LineupApp/Sources/LineupAppUI/Settings/SettingsScreen.swift`, `Fixtures/FixtureEditor.swift`, `Advice/*.swift`, `Tactics/TacticsScreen.swift` | The two controls and the new lines | 12, 15, 17 |

Engine paths below are under `LineupEngine/Sources/LineupEngine/` and tests under `LineupEngine/Tests/LineupEngineTests/` unless they start with `LineupApp/`. Use the helpers in `Tests/LineupEngineTests/Support` and the suites' own player builders.

---

## Part 1. The outfield rating

### Task 1: The weaker foot in a profile and in the position score

**Files:**
- Modify: `Rating/RatingProfile.swift`, `Rating/RatingEngine.swift`
- Test: `RatingEngineTests.swift`

**Interfaces:**
- Produces, on `RatingProfile`:
  - `public let weakerFootWeights: [Position: Double]` (a position's share for the weaker foot; empty in a profile without one)
  - `public let weakerFootCurve: [CurvePoint]` (level 1...20 to 0...1; empty in a profile without one)
- `RatingEngine.positionScore` adds `weakerFootWeights[position] × curve(min(Left Foot, Right Foot))` to the weighted sum and the weight to the total it divides by.

- [x] **Step 1: Write the failing tests** in `RatingEngineTests.swift`, on a profile built by hand from `carriedOver()` with one position's foot weight set to 0.25 and a straight-line curve:

```swift
@Test func weakerFootRaisesThePositionScoreByItsShare()   // feet 20/20 against 20/1: the scores differ by 100 × 0.25 / (tableTotal + 0.25)
@Test func strongerFootChangesNothing()                   // feet 20/8 and 12/8 rate the same
@Test func profileWithoutAFootWeightIgnoresBothFeet()     // carriedOver(): feet 20/20 and 1/1 rate the same
@Test func missingFootIsAnErrorNamingThePlayerAndTheColumn() // RatingError.missingAttribute(player:, attribute: .leftFoot), only under a profile with a foot weight
```

- [x] **Step 2: Run** `swift test --filter RatingEngineTests`. Expected: the four fail to compile (`weakerFootWeights` unknown).
- [x] **Step 3: Implement.** Add the two properties; `carriedOver()` and `fm27EngineTests()` pass `[:]` and `[]`. In `positionScore`, read both feet only when the position has a foot weight, and evaluate the curve with `FitnessModel.evaluate`.
- [x] **Step 4: Run** `swift test --filter RatingEngineTests` and `--filter RatingReferenceTests`. Expected: pass; the port check is unchanged.
- [x] **Step 5: Commit.** "Carry a weaker-foot weight in a rating profile, for the four-tactic test's finding"

### Task 2: The "FM27 four-tactic tests" profile

**Files:**
- Create: `Resources/rating_profile_fm27_four_tactics.json`
- Modify: `Rating/RatingProfile.swift`
- Test: `RatingProfileTests.swift`

**Interfaces:**
- Consumes: Task 1's two properties.
- Produces: `public static func fm27FourTacticTests() throws -> RatingProfile` (id `"fm27-four-tactic-tests"`, name `"FM27 four-tactic tests"`), `static func fm27FourTacticTests(json: Data, carriedOver: RatingProfile) throws -> RatingProfile`, and `RatingProfile.all()` returning, in order, `fm27EngineTests`, `fm27FourTacticTests`, `carriedOver`. `standard()` is unchanged in this task.

- [x] **Step 1: Write the resource file** with exactly these numbers. Base weights are the mean change in win-rate points from level 1 to 20; slopes are points per level in each band, a negative mean written as 0.

```json
{
  "version": "FM27-v3: harvestgreen22's four-tactic test (27.1.x, about 1.05 million matches), docs/Research/fm27-attribute-levels-four-tactics.md section 2; position emphasis from Purity's outfield campaign, docs/Research/fm27-attribute-value-by-position.md section 2, and from the FM26 tables where Purity had no player; negative band slopes written as 0; design docs/superpowers/specs/2026-11-30-fm27-forum-research-changes-design.md",
  "outfieldBaseWeights": {
    "Pace": 49.8, "Acceleration": 44.4, "Stamina": 31.5, "Jumping Reach": 25.9, "Anticipation": 20.4,
    "Pressure": 20.1, "Strength": 15.5, "Concentration": 15.3, "Balance": 13.0, "Work Rate": 11.3,
    "Dribbling": 9.2, "Finishing": 8.8, "Determination": 7.1, "Long Shots": 6.4, "Agility": 6.1,
    "Composure": 4.6, "Decisions": 4.3, "Vision": 3.7, "First Touch": 2.2
  },
  "weakerFoot": {"weight": 5.3, "slopesPerPoint": [0, 0.55, 0.25, 0.20, 0.45]},
  "curveBands": [[1, 4], [4, 8], [8, 12], [12, 16], [16, 20]],
  "curveSlopesPerPoint": {
    "Pace": [2.55, 3.07, 3.26, 2.18, 2.03], "Acceleration": [2.43, 2.56, 2.63, 2.19, 1.89],
    "Stamina": [2.10, 1.83, 1.75, 1.53, 1.19], "Jumping Reach": [0, 1.67, 1.45, 1.36, 2.13],
    "Anticipation": [1.00, 1.83, 0.79, 1.10, 0.64], "Pressure": [3.30, 1.09, 0.72, 0.78, 0],
    "Strength": [0.96, 1.19, 1.26, 0.53, 0.18], "Concentration": [0.87, 0.99, 0.90, 0.98, 0.30],
    "Balance": [0.74, 1.11, 0.52, 0.51, 0.55], "Work Rate": [2.60, 0.47, 0.57, 0, 0.02],
    "Dribbling": [0.63, 0.25, 0.80, 0.55, 0.22], "Finishing": [0.03, 0.70, 0.42, 0.17, 0.88],
    "Determination": [1.00, 0.15, 0.42, 0.05, 0.42], "Long Shots": [0.30, 0.30, 0.68, 0.12, 0.28],
    "Agility": [0.47, 0.67, 0.47, 0.28, 0], "Composure": [0.33, 0.72, 0.12, 0.03, 0.03],
    "Decisions": [0.20, 0.40, 0.05, 0, 0.47], "Vision": [0.60, 0, 0.50, 0, 0.17],
    "First Touch": [0.23, 0, 0.50, 0.38, 0]
  },
  "fm26Emphasis": {"share": 0.5, "cap": 2.0},
  "measuredEmphasis": {
    "share": 1.0, "cap": 2.0,
    "team": {"Acceleration": 0.34, "Pace": 0.34, "Jumping Reach": 0.22, "Stamina": 0.19, "Anticipation": 0.15, "Strength": 0.14, "Finishing": 0.07},
    "positions": {
      "ST (C)": {"margin": 0.09, "values": {"Acceleration": 0.70, "Pace": 0.90, "Jumping Reach": 0.73, "Stamina": 0.34, "Anticipation": 0.37, "Strength": 0.21, "Finishing": 0.27}},
      "AM (C)": {"margin": 0.06, "values": {"Acceleration": 0.30, "Pace": 0.39, "Jumping Reach": 0.05, "Stamina": 0.20, "Anticipation": 0.15, "Strength": 0.26, "Finishing": 0.14}},
      "WB (L)": {"margin": 0.06, "values": {"Acceleration": 0.33, "Pace": 0.40, "Jumping Reach": 0.10, "Stamina": 0.28, "Anticipation": 0.15, "Strength": 0.15, "Finishing": 0.06}},
      "WB (R)": {"margin": 0.06, "values": {"Acceleration": 0.33, "Pace": 0.40, "Jumping Reach": 0.10, "Stamina": 0.28, "Anticipation": 0.15, "Strength": 0.15, "Finishing": 0.06}},
      "D (C)":  {"margin": 0.05, "values": {"Acceleration": 0.34, "Pace": 0.23, "Jumping Reach": 0.35, "Stamina": 0.14, "Anticipation": 0.14, "Strength": 0.07, "Finishing": 0}},
      "DM":     {"margin": 0.06, "values": {"Acceleration": 0.23, "Pace": 0.11, "Jumping Reach": 0.09, "Stamina": 0.09, "Anticipation": 0.02, "Strength": 0.08, "Finishing": 0.04}}
    }
  },
  "goalkeeper": {
    "pointsPerSeasonPerAttributePoint": {
      "Agility": 0.50, "Reflexes": 0.45, "Aerial Reach": 0.19, "Concentration": 0.13,
      "Acceleration": 0.07, "Command Of Area": 0.07, "Handling": 0.07, "Anticipation": 0.06
    },
    "roleShare": 0
  }
}
```

- [x] **Step 2: Write the failing tests** in `RatingProfileTests.swift` (`let four = try RatingProfile.fm27FourTacticTests()`; `w(p, a)` is `four.tables.positionWeights[p]![a]!`; tolerance 0.001):

```swift
@Test func everyOutfieldPositionSumsToOneWithItsFoot()   // table total + weakerFootWeights[p] == 1 for all thirteen
@Test func strikerEmphasisIsPuritysWhereItClearsTheMargin() {
    // multiplier = (value / (team × level)), level = 3.52 / 1.45; base ratios divide out
    #expect(w(.striker, .finishing) / w(.striker, .pace) == (8.8 * 1.589) / (49.8 * 1.0))
    #expect(w(.striker, .jumpingReach) / w(.striker, .pace) == (25.9 * 1.367) / 49.8)
    #expect(w(.striker, .acceleration) / w(.striker, .pace) == (44.4 * 0.848) / 49.8)
    #expect(w(.striker, .stamina) / w(.striker, .pace) == (31.5 * 0.737) / 49.8)
    #expect(w(.striker, .strength) / w(.striker, .pace) == (15.5 * 0.618) / 49.8)
}
@Test func aCellInsideItsMarginChangesNothing()          // striker Pace and Anticipation, DM everything but Acceleration: ratio to Work Rate equals the base ratio
@Test func defensiveMidfielderOnlyAccelerationMoves()    // w(.defensiveMidfielder, .acceleration) / w(…, .workRate) == (44.4 * 1.486) / 11.3
@Test func centreBackHasNoFinishingWeight()              // positionWeights[.defenderCentral]![.finishing] == nil
@Test func attackingMidfielderAndWingBack()              // AM: Strength ×1.807, Finishing ×1.946, Jumping Reach ×0.221; WB L and R: Stamina ×1.454, Jumping Reach ×0.448
@Test func theOtherSevenPositionsUseTheFM26Emphasis()    // for D (L): w(a)/w(b) == base(a)·m26(a) / (base(b)·m26(b)), m26 = 0.5 + 0.5·min(r, 2), r from carriedOver's tables as fm27EngineTests computes it
@Test func untestedAndUnweightedAttributesHaveNoWeight() // .naturalFitness, .heading, .consistency, .importantMatches, .passing absent at every outfield position
@Test func pressureIsWeighted()                          // w(.midfielderCentral, .pressure) > 0
@Test func curvesRunToTwenty()                           // scaled(20, .pace) == 1; scaled(18, .pace) ≈ 0.918; scaled(12, .workRate) ≈ 0.993; scaled(4, .jumpingReach) == 0
@Test func weakerFootCurveAndShare()                     // weakerFootCurve at 20 == 1, at 4 == 0; weakerFootWeights[.striker]! > 0
@Test func goalkeeperIsAsInTheEngineTestsProfile()       // positionWeights[.goalkeeper] equal in both; weakerFootWeights[.goalkeeper] == nil
@Test func everyTableCarriesAnEvidenceLabel()            // evidence names include outfieldBaseWeights, weakerFoot, curveSlopes (.fm27Measured), measuredEmphasis (.fm27Measured), fm26Emphasis (.carriedOverFM26)
@Test func malformedFilesAreNamedErrors()                // a position not in Position, an attribute in `values` missing from `team`, a margin ≤ 0, five bands with four slopes: CatalogError.malformed naming the section
@Test func allListsThreeProfilesStandardFirst()          // ids: fm27-engine-tests, fm27-four-tactic-tests, carried-over
// and in RatingEngineTests:
@Test func aPlayerWithoutPressureIsAnErrorNamingHimAndTheColumn() // RatingError.missingAttribute(player: "…", attribute: .pressure) under the new profile; no error under fm27EngineTests
```

- [x] **Step 3: Run** `swift test --filter RatingProfileTests`. Expected: fail to compile.
- [x] **Step 4: Implement the builder.** Reuse `curves(slopes:bands:)`, `attributes(_:in:)`, `normalised` and `inFixedOrder`; name `rating_profile_fm27_four_tactics.json` in its errors. The one algorithm:

```
for each outfield position p, in sorted order:
  if p is in measuredEmphasis.positions:
     level = Σ values[a] / Σ team[a]               (the seven, fixed order)
     for each of the seven: expected = team[a] × level
        r = |values[a] − expected| > margin ? max(values[a], 0) / expected : 1
        multiplier(a) = (1 − share) + share × min(r, cap)        (measuredEmphasis share and cap)
     every other attribute: multiplier 1
  else: multiplier(a) as fm27EngineTests computes it from carriedOver's tables (fm26Emphasis share and cap)
  raw(a) = base[a] × multiplier(a), dropped when 0;  foot = weakerFoot.weight (multiplier 1)
  total = Σ raw + foot;  positionWeights[p][a] = raw(a) / total;  weakerFootWeights[p] = foot / total
```

Position, role and consensus shares, the role-score rule and the goalkeeper's shares are those of `fm27EngineTests`. Extract what the two builders share; do not copy it.

- [x] **Step 5: Run** `swift test --filter RatingProfileTests` and `--filter RatingEngineTests`. Expected: pass.
- [x] **Step 6: Update** `docs/notes/engine.md`, "Rating profiles": the third profile, its two sources, the emphasis rule and its margins, what has no weight and why (design, Part 1). **Commit.** "Add the FM27 four-tactic rating profile beside today's, so the two can be compared before a switch"

### Task 3: Compare the profiles from the command line

**Files:**
- Modify: `Sources/lineup-cli/main.swift` (usage text at the top, `profileChoices`, the `select` report)
- Test: the command line has no unit tests; verify by running it.

**Interfaces:**
- `--profile` accepts `fm27` (unchanged), `four-tactic` (`["fm27-four-tactic-tests"]`), `carried-over`, `both` (unchanged) and `compare` (`["fm27-engine-tests", "fm27-four-tactic-tests"]`, `select` only).
- With two profiles, `select` ends with a part headed "Ratings that move most": for each of the club's own outfield players, his best full-fitness rating at a slot of the tactic he can play under each profile, the fifteen largest absolute changes, largest first, ties by name, as `name  slot  old → new  (+x.x)`.

- [x] **Step 1: Implement** the two choices, the usage text and the part.
- [x] **Step 2: Run** the `select` command from `CLAUDE.md` with `--profile compare`. Expected: two elevens, then fifteen lines; running it twice gives identical output.
- [x] **Step 3: Run** `advise` with `--profile fm27` and with `--profile four-tactic` into two scratchpad files and `diff` them. Expected: it runs; the diff is the material for Task 4.
- [x] **Step 4: Update** `docs/notes/engine.md`, "The command line's options", and the `--profile` sentence in `CLAUDE.md`. **Commit.** "Let the command line compare today's rating with the four-tactic profile"

### Task 4: Show the owner who moves (stop here)

No code. This is the design's gate: "A rating change the owner did not see coming" is an anti-goal.

- [x] **Step 1:** From Task 3's outputs on the captured squad, write the owner a short summary: the two first elevens side by side with the slots that change; the fifteen ratings that move most, each with the attribute that explains it (Pressure under 8, a weak foot, Work Rate, Natural Fitness gone, the position's emphasis); who enters or leaves Player Removal's advice; which of Scouting's needs appear or go.
- [x] **Step 2: Stop and ask the owner** whether to make it the standard. Do not start Task 5 without his word. If he wants a number changed (the 2-point line, the measured share, Natural Fitness), change the resource file and Task 2's tests, and show the comparison again.

### Task 5: Make it the standard

**Files:**
- Modify: `Rating/RatingProfile.swift` (`standard()`, `all()` order: four-tactic first), `Sources/lineup-cli/main.swift` (`fm27` means the standard; `engine-tests` names the old one; `compare` and `both` keep their pairs)
- Test: every suite that pins a figure from the captured squad, in both packages.

- [x] **Step 1:** Change `standard()` and `RatingProfileTests`' test of it. Run `cd LineupEngine && swift test`. Expected: failures wherever a test pins a rating, an eleven or a sentence from the captured squad.
- [x] **Step 2: Sort each failure into one of two kinds.** A pinned figure or name (an expected rating, percentage, eleven or sentence read off the captured squad) takes its new value. A rule test (it builds players to make a rule fire or not) must still show both outcomes: change its players, not its assertion. A test that needs neither is suspect; read it before touching it.
- [x] **Step 3:** Run `cd LineupEngine && swift test`, then `tools/test_app.sh`. Expected: both pass with no warnings. Fix the app's pinned figures the same way.
- [x] **Step 4:** Draw the pictures (the command in `CLAUDE.md`) and look at Elevens, Player Removal, Scouting and Contracts, light and dark. Run the scroll check.
- [x] **Step 5: Update** `docs/notes/engine.md` (which profile is standard, test counts), `docs/notes/app.md` (pictures checked), `docs/notes/history.md` (the entry: what the owner saw in Task 4 and said), `CLAUDE.md` (test counts, `--profile`). **Commit.** "Make the four-tactic profile the standard rating, on the owner's word after the comparison"

---

## Part 2. What a player is worth to results

### Task 6: The league-points figure

**Files:**
- Create: `Advisors/ResultsWorth.swift`
- Modify: `Parameters/EngineParameters.swift` (`resultsWorthRules`)
- Test: create `ResultsWorthTests.swift`; `EngineParametersTests.swift`

**Interfaces:**
- Produces:

```swift
public struct ResultsWorthRules: Equatable, Sendable {
    /// League points a season for one level of an attribute in one player at a position.
    public var pointsPerLevel: [Position: [Attribute: Double]]
}
public enum ResultsFigure: Equatable, Sendable { case points(Double), notMeasured }
public enum ResultsWorth {
    /// What `player` adds over `other` at the slot, both taken as familiar and fit.
    /// Throws `RatingError.missingAttribute` naming the player.
    public static func figure(of player: Player, over other: Player, in assignment: SlotAssignment,
                              parameters: EngineParameters) throws -> ResultsFigure
}
```

- `EngineParameters.resultsWorthRules: Parameter<ResultsWorthRules>`, `.fm27Measured`, source: Purity's real-points table for the effects confirmed in his goals table (`fm27-attribute-value-by-position.md`, section 2) and his goalkeeper campaign (`fm27-goalkeeper-attributes.md`), one club and one tactic. Values:

| Position | Points a level |
|---|---|
| `.striker` | Acceleration 0.48, Pace 0.60, Jumping Reach 0.49, Stamina 0.25, Anticipation 0.24, Concentration 0.18, Balance 0.17, Finishing 0.22, Pressure 0.10 |
| `.attackingMidCentral` | Acceleration 0.21, Pace 0.29, Stamina 0.13, Anticipation 0.12, Strength 0.18, Dribbling 0.09, Balance 0.08, Finishing 0.08 |
| `.wingBackLeft`, `.wingBackRight` | Acceleration 0.24, Pace 0.29, Jumping Reach 0.09, Stamina 0.19, Anticipation 0.12, Strength 0.11 |
| `.defenderCentral` | Acceleration 0.24, Pace 0.15, Jumping Reach 0.25, Stamina 0.10, Anticipation 0.09, Determination 0.04 |
| `.defensiveMidfielder` | Acceleration 0.17 |
| `.goalkeeper` | Agility 0.50, Reflexes 0.45, Aerial Reach 0.19, Concentration 0.13 |

- The figure for a slot is `w × f(ipPosition) + (1 − w) × f(oopPosition)`, `w` being the in-possession weight `RatingEngine.rating` uses for that assignment, and `f(p) = Σ (player level − other level) × points`, in fixed order. Either position absent from the table gives `.notMeasured`.

- [x] **Step 1: Write the failing tests** in `ResultsWorthTests.swift`:

```swift
@Test func twoMorePaceAtStrikerIsWorthOnePointTwo()        // both positions .striker, Pace 14 against 12, all else equal: .points(1.20)
@Test func aLowerLevelCountsAgainstHim()                   // Pace +2, Finishing −3 at striker: .points(0.54)
@Test func anAttributeTheTestDidNotConfirmChangesNothing() // Passing 20 against 1 at striker: .points(0)
@Test func defensiveMidfielderCountsAccelerationAlone()    // Acceleration +3, Pace +5: .points(0.51)
@Test func aSlotOfTwoTestedPositionsIsBlendedAsTheRatingIs() // ip .wingBackLeft, oop .defenderCentral, Jumping Reach +4: w × 0.36 + (1 − w) × 1.00, w read from the parameters as RatingEngine does
@Test func eitherPositionUntestedIsNotMeasured()           // ip .attackingMidLeft/oop .midfielderLeft, and ip .wingBackLeft/oop .defenderLeft: .notMeasured
@Test func goalkeeperHasAFigure()                          // Agility +2, Reflexes +1: .points(1.45)
@Test func aMissingAttributeNamesThePlayer()               // RatingError.missingAttribute(player: "…", attribute: .pace)
@Test func theSamePlayerTwiceIsZero()                      // .points(0)
```

- [x] **Step 2: Run** `swift test --filter ResultsWorthTests`. Expected: fail to compile.
- [x] **Step 3: Implement.** Share the in-possession weight with `RatingEngine` through one helper so the two cannot drift. Add a check to `FitnessModel.problems(in:)`: no negative value, and no position with an empty table.
- [x] **Step 4: Run** `swift test --filter ResultsWorthTests` and `--filter EngineParametersTests` (the size test). Expected: pass.
- [x] **Step 5: Commit.** "Add a league-points figure from Purity's confirmed effects, so spending can be weighed by position"

### Task 7: The figure on Scouting

**Files:**
- Create: `Reporting/AdvisorText+Results.swift`
- Modify: `Advisors/ScoutingCandidates.swift` (`CandidateSlot`, `slotsToday`), `Reporting/AdvisorText+Scouting.swift` (`todayLines`, `otherSlotLines`)
- Test: `ScoutingCandidatesTests.swift`, `ScoutingTextTests.swift`; `LineupApp/Tests/LineupAppCoreTests/ScoutingPresentationTests.swift`

**Interfaces:**
- Consumes: `ResultsWorth.figure`.
- Produces:

```swift
public struct ResultsComparison: Equatable, Sendable {
    public let slot: SlotID
    public let against: PlayerID
    public let againstName: String
    public let figure: ResultsFigure
    public let isGoalkeeperSlot: Bool
    /// Contracts only: he is first choice there and `against` is the next best.
    public let againstIsNextBest: Bool
}
// CandidateSlot gains:
public let results: ResultsComparison?   // against `firstChoice`; nil when there is none
// AdvisorText gains:
public static func resultsLine(_ comparison: ResultsComparison) -> String
```

- `resultsLine`, to one decimal, the figure rounded first:
  - `+0.1` or more: "Worth about +1.8 league points a season over Fernando Forestieri (FM27 measured on one tactic)."
  - `−0.1` or less: "Worth about 0.6 league points a season less than Sam Reed (FM27 measured on one tactic)."
  - rounds to 0.0: "Worth about the same as Sam Reed in league points a season (FM27 measured on one tactic)."
  - `.notMeasured`: "Not measured at left back: the FM27 test had no player there." (the slot through `PositionText.plain`)
  - goalkeeper's slot: the bracket reads "(FM27 measured on one goalkeeper)".
  - `againstIsNextBest`: "… over Zac McEachran, the next best at striker (FM27 measured on one tactic)."
- `todayLines` and `otherSlotLines` end with the line when `results` is not nil. `laterLines` is unchanged.

- [x] **Step 1: Write the failing tests.**

```swift
// ScoutingCandidatesTests
@Test func aCandidateAtATestedSlotCarriesTheFigureAgainstTheFirstChoice() // against == firstChoice.player; figure == ResultsWorth.figure(of: candidate, over: that player, …)
@Test func aSlotWithNoFirstChoiceCarriesNoFigure()                        // results == nil
@Test func anUntestedSlotIsNotMeasured()                                  // figure == .notMeasured
@Test func theFigureDoesNotChangeHisLevelOrTheOrder()                     // CandidatesReport equal but for `results` with the rules' table emptied of one attribute
// ScoutingTextTests: one test per wording above, asserting the whole sentence, plus
@Test func aFigureThatRoundsToZeroNeverPrintsASign()                      // .points(0.04) and .points(-0.04): "about the same", no "+0.0", no "−0.0"
@Test func theLaterVerdictHasNoFigure()
```

- [x] **Step 2: Run** `swift test --filter Scouting`. Expected: fail to compile.
- [x] **Step 3: Implement.** `slotsToday` finds the first choice's `Player` in `squad` by id.
- [x] **Step 4: Run** `swift test --filter Scouting`. Expected: pass.
- [x] **Step 5: App.** Read how `ScoutingPresentation` builds a candidate's lines. If it takes them from `todayLines`/`otherSlotLines`, add a test that a sample candidate's row holds the sentence and change nothing else; if it lists fields itself, add the line there. Run `tools/test_app.sh --filter Scouting`. Draw the pictures and look at Scouting's candidates, light and dark; run the scroll check.
- [x] **Step 6: Update** `docs/notes/engine.md` ("Scouting", "A pasted player") and `docs/notes/app.md`. **Commit.** "Show on Scouting what a candidate would add in league points, the owner's request of 30 November"

### Task 8: The figure on Contracts

**Files:**
- Modify: `Advisors/Contracts.swift` (`ContractEntry`, `report`), `Reporting/AdvisorText+Contracts.swift`
- Test: `ContractsTests.swift`, `AdvisorTextContractsTests.swift`; `LineupApp/Tests/LineupAppCoreTests/ContractsPresentationTests.swift`

**Interfaces:**
- Consumes: `ResultsComparison`, `ResultsWorth.figure`, `AdvisorText.resultsLine`.
- Produces: `ContractEntry.results: ResultsComparison?`, at `worth.slot`, against the best other player of the whole squad there in `depth`'s order: the first choice when he is not it, else the next best with `againstIsNextBest` true. Nil with no worth or nobody else listed at the slot.

- [x] **Step 1: Write the failing tests** in `ContractsTests.swift`:

```swift
@Test func aFirstChoiceIsMeasuredAgainstTheNextBest()   // against == depth's second at the slot; againstIsNextBest
@Test func anotherPlayerIsMeasuredAgainstTheFirstChoice() // againstIsNextBest == false; the figure may be negative
@Test func nobodyElseAtTheSlotGivesNoFigure()
@Test func noWorthGivesNoFigure()
@Test func theFigureMovesNoPlayerBetweenListsAndReordersNone() // listed, notRecommended, dismissed ids as before
```
and in `AdvisorTextContractsTests.swift` one test of the "next best at striker" sentence.

- [x] **Step 2: Run** `swift test --filter Contracts`. Expected: fail to compile.
- [x] **Step 3: Implement.**
- [x] **Step 4: Run** `swift test --filter Contracts`. Expected: pass.
- [x] **Step 5: App.** `ContractsPresentation`: the row shows `AdvisorText.resultsLine` under the worth line, in all three lists. Test in `ContractsPresentationTests`. Run `tools/test_app.sh --filter Contracts`; pictures of Contracts, light and dark; scroll check.
- [x] **Step 6: Update** `docs/notes/engine.md` ("Contracts and the wage range"), `docs/notes/app.md`, `docs/notes/history.md` (Part 2's entry). **Commit.** "Show on Contracts what a player adds over the next best at his slot"

---

## Part 3. Young players' growth

### Task 9: Ability in every reading, kept long enough to see a stall

**Files:**
- Modify: `Planner/FitnessReading.swift`, `Parameters/EngineParameters.swift` (`growthRules`), `LineupApp/Sources/LineupAppCore/FitnessState.swift`, `Sources/lineup-cli/main.swift` (usage text for `--fitness-readings`)
- Test: `FitnessTrendTests.swift` or `FitnessReadingsFixtureTests.swift` (coding), `LineupApp/Tests/LineupAppCoreTests/FitnessStateTests.swift`

**Interfaces:**
- Produces:
  - `FitnessReading.currentAbility: Int?`, `FitnessReading.potentialAbility: Int?`; `init(day:player:includes:)` fills both; the memberwise initialiser takes them with a default of nil. They decode with `decodeIfPresent` and are written only when not nil. Every other key stays required. `replacing(_:)` keeps this reading's own.
  - `EngineParameters.growthRules: Parameter<GrowthRules>` (`.derived`; source: the caps are FM27 read from save files, the tier table and the score carried over from FM24 and a video, `fm27-progression-tier-ca-cap.md`; the stall's six months and the 400 days are this tool's estimate):

```swift
public struct GrowthRules: Equatable, Sendable {
    public var caps: [Double]            // [0.70, 0.75, 0.85, 0.95, 1.00]
    public var tierChances: [[Int]]      // 20 rows, score 1...20, percent for tiers 1...5: the table in the research document, section 2
    public var neutralFacilities: Int    // 10
    public var stallDays: Int            // 183
    public var stallWithinPoints: Int    // 2
    public var stallUpToAge: Int         // 24
    public var abilityKeptDays: Int      // 400
}
```

  - `FitnessState.record(_:on:including:keptDays:abilityKeptDays:)`: readings within `keptDays` are kept as now; older ones are kept only when they hold an ability, are within `abilityKeptDays`, and are the earliest reading of their calendar month.

- [x] **Step 1: Write the failing tests.**

```swift
// engine
@Test func aReadingWithoutAbilityDecodesAsNotKnown()        // today's JSON shape: both nil, and it encodes back without the keys
@Test func aReadingKeepsAbilityThroughCoding()
@Test func growthRulesRowsEachSumToOneHundred()             // all 20 rows; row 13 == [2, 5, 55, 30, 8]
// app, FitnessStateTests
@Test func readingsPastTheTrendWindowAreThinnedToOneAMonth() // imports on 1, 10, 20 Aug and 1 Dec: after the last, of August only the 1st remains
@Test func readingsPastFourHundredDaysAreDropped()
@Test func aReadingWithNoAbilityIsNotKeptPastTheTrendWindow()
@Test func theTrendWindowIsUnchanged()                      // every reading within 120 days survives
@Test func aFileSavedBeforeThisChangeLoadsWhole()           // a fitness.json fixture in today's shape: same players, same readings, abilities nil
```

- [x] **Step 2: Run** the two suites. Expected: fail to compile.
- [x] **Step 3: Implement.** Add `growthRules` problems to `FitnessModel.problems(in:)`: five caps rising to 1, twenty rows of five summing to 100, positive days.
- [x] **Step 4: Run** `swift test --filter Fitness`, `--filter EngineParametersTests`, `tools/test_app.sh --filter Fitness`. Expected: pass; `FitnessTrend` results unchanged.
- [x] **Step 5: Commit.** "Keep ability and potential at each import, one reading a month for 400 days, so a stall can be seen"

### Task 10: A stall, and the growth context

**Files:**
- Create: `Advisors/Growth.swift`
- Test: create `GrowthTests.swift`

**Interfaces:**
- Consumes: `FitnessReading`'s abilities, `growthRules`.
- Produces:

```swift
public struct GrowthStall: Equatable, Sendable {
    public let capShare: Double   // the highest of 0.70, 0.75, 0.85, 0.95 he is within the points of, or above
    public let isAtCap: Bool      // within `stallWithinPoints` of it; false when he sits above it, between two caps
    public let since: Day         // the reading he has not grown since
}
public enum GrowthTrend: Equatable, Sendable {
    case stalled(GrowthStall)
    case growing(points: Int, since: Day)
    case unknown
}
/// What is known about growth beyond the paste. `.unknown` is the command line's and a pasted candidate's.
public struct GrowthContext: Equatable, Sendable {
    public var trainingFacilities: Int?            // 1...20; nil until the owner types it
    public var trends: [PlayerID: GrowthTrend]
    public static let unknown = GrowthContext(trainingFacilities: nil, trends: [:])
}
public enum Growth {
    public static func trend(of player: Player, readings: [FitnessReading], asOf: Day,
                             parameters: EngineParameters) -> GrowthTrend
    public static func context(players: [Player], readings: [PlayerID: [FitnessReading]], trainingFacilities: Int?,
                               asOf: Day, parameters: EngineParameters) -> GrowthContext
}
```

- The rule. Use only readings with both abilities and `day <= asOf`. The baseline is the latest of them at or before `asOf − stallDays`, else the earliest. No baseline, or a potential of 0 or less: `.unknown`. Ability today above the baseline's: `.growing(points:since:)`. Otherwise `.stalled` when all hold: the baseline is at least `stallDays` old; his age is `stallUpToAge` or under; his potential equals the potential in every reading from the baseline on; and some cap `c` under 1.00 has `ability >= c × potential − stallWithinPoints`. Else `.unknown`.

- [x] **Step 1: Write the failing tests** (potential 100 unless said; today 1 December 2026):

```swift
@Test func sixMonthsAtEightyFiveIsAStallAtTheCap()      // readings 1 May 85, 1 Sep 85; today 85: .stalled(capShare 0.85, isAtCap true, since 1 May)
@Test func withinTwoPointsCounts()                      // 83 throughout: stalled at 0.85; 82 throughout: stalled at 0.75, isAtCap false
@Test func aboveACapBetweenTwoIsAStallNotAtTheCap()     // 80 throughout: capShare 0.75, isAtCap false
@Test func underEveryCapIsNotAStall()                   // 60 throughout: .unknown
@Test func fiveMonthsIsNotYetAStall()                   // earliest reading 1 July: .unknown
@Test func anyGrowthSinceTheBaselineIsGrowing()         // 1 May 80, today 83: .growing(points: 3, since: 1 May)
@Test func aChangedPotentialIsNotAStall()               // potential 100 in May, 104 today: .unknown
@Test func twentyFiveIsTooOldToBeCalledStalled()        // .unknown at 25, .stalled at 24
@Test func readingsAfterTodayAreIgnored()               // a reading dated 1 January 2027 changes nothing
@Test func oneOldReadingAndNothingSinceIsJudgedOnTheTwoPoints() // 1 March 85, nothing after, today 85: .stalled
@Test func potentialOfZeroOrBelowAbilityIsNeverAStall() // potential 0: .unknown; ability 90 of potential 80, unchanged for six months: .unknown
@Test func readingsWithoutAbilityAreSkipped()
@Test func contextHoldsATrendForEveryPlayerGiven()
```

A player at or above his potential is never called stalled: with no growth, `ability >= potential` gives `.unknown`. That guard is part of the rule.

- [x] **Step 2: Run** `swift test --filter GrowthTests`. Expected: fail to compile.
- [x] **Step 3: Implement.**
- [x] **Step 4: Run** `swift test --filter GrowthTests`. Expected: pass.
- [x] **Step 5: Commit.** "Tell a stalled young player from a growing one by his kept readings"

### Task 11: The ceiling on a young player's reach

**Files:**
- Modify: `Advisors/Reach.swift`, and every caller, each gaining `growth: GrowthContext = .unknown`: `Development.outlooks` (`Advisors/Development.swift`), `Renewal.worths` (`Advisors/RenewalWorth.swift`), `Removal.report` (`Advisors/Removal.swift`), `Scouting.needs` and the own-player reaches in `Advisors/Scouting.swift`, `Contracts.report` (`Advisors/Contracts.swift`), and `PlanRequest` (a `growth` field the planner hands to `Development.outlooks`). `Scouting.candidates` takes it too but uses only `trainingFacilities` for a pasted player.
- Test: `ReachTests.swift`; one test each in `DevelopmentTests.swift`, `RenewalWorthTests.swift`, `PlannerTests.swift` that the context arrives.

**Interfaces:**
- Consumes: `GrowthContext`, `GrowthTrend`, `growthRules`.
- Produces:

```swift
public static func estimate(for player: Player, parameters: EngineParameters,
                            growth: GrowthContext = .unknown) throws -> ReachEstimate
// ReachEstimate gains:
public let ceiling: Double                  // what `bySeason` never passes; never below `current`
public let score: Double?                   // nil when stalled or at or past his potential
public let likelyCaps: [(share: Double, ability: Double)]   // the two likeliest counted caps, likeliest first; empty when stalled
public let facilitiesAssumed: Bool          // the context had none, so `neutralFacilities` was used
public let stall: GrowthStall?
// and `reachesPotential` is renamed `reachesCeiling`: the ceiling, not his rate of growth, limits him.
```
(`ReachEstimate`'s `==` compares `likelyCaps` element by element.)

- The ceiling:
  - stalled in `growth.trends`: `current`.
  - `potential <= current`: `current`.
  - else `score = clamp((Professionalism + Ambition + Determination) / 3 − 4 + facilities / 4, 1...20)`, facilities being the context's or `neutralFacilities`. For a whole score's row, count only caps with `cap × potential > current`; the row's expected cap is their chance-weighted mean, or 1.00 when their chances sum to 0. The expected cap at `score` is the straight line between the rows of `floor(score)` and `ceil(score)`. `ceiling = max(current, expected cap × potential)`.
  - `likelyCaps`: from the row of `score` rounded to the nearest whole number, the two counted caps with the highest chance, ties to the lower cap.

- [x] **Step 1: Write the failing tests** in `ReachTests.swift` (age 18, so growth is not what limits him, unless said):

```swift
@Test func aTypicalScoreStopsHimAtAboutEightyEightPercent()  // P 14, A 13, D 12, facilities 16, current 60, potential 100: score 13, ceiling 88.4, reach 88.4, reachesCeiling
@Test func theScoreIsReadBetweenWholeRows()                  // facilities 18: score 13.5, ceiling 88.8
@Test func facilitiesNotTypedCountAsTenAndSaySo()            // context .unknown: score 9 + 2.5 = 11.5, ceiling 87.2, facilitiesAssumed
@Test func onlyCapsAboveHisAbilityAreCounted()               // P, A, D 12, facilities 8 (score 10), current 88, potential 100: ceiling ≈ 96.67; likelyCaps [(0.95, 95), (1.00, 100)]
@Test func aStalledPlayerStaysWhereHeIs()                    // trends[id] = .stalled(…): ceiling == current, bySeason all == current, stall != nil, likelyCaps empty
@Test func potentialAtOrBelowAbilityGivesHisAbility()        // potential 0 and potential 80 with current 90: ceiling == current, no error, no NaN
@Test func aSlowGrowerUnderTheCeilingIsUnchangedByIt()       // age 22, low Professionalism: bySeason equals the estimate with caps all 1.00; reachesCeiling false
@Test func likelyCapsAreTheTwoLikeliest()                    // score 13, current 60 of 100: [(0.85, 85), (0.95, 95)]
@Test func theScoreIsClampedToOneAndTwenty()
```

- [x] **Step 2: Run** `swift test --filter ReachTests`. Expected: fail to compile.
- [x] **Step 3: Implement** the ceiling in `Reach.estimate`, then thread `growth:` through the callers. Each caller passes what it was given; none builds its own.
- [x] **Step 4: Run** `cd LineupEngine && swift test`. Expected: the new tests pass. Tests that pinned a young player's reach at his potential fail: give each its new figure, as in Task 5, Step 2.
- [x] **Step 5: Commit.** "Stop a young player's reach at an estimate of his ceiling, as FM27's save files show growth stops"

### Task 12: The ceiling's words, and the facts from the app

**Files:**
- Modify: `Reporting/AdvisorText+Development.swift` (`reachWorking`, `youngLines`), `Reporting/ErrorDescriptions.swift` if a new error is needed; `LineupApp/Sources/LineupAppCore/StoredTypes.swift` (`AppSettings.trainingFacilities: Int?`, `decodeIfPresent`), `AppModel+Fitness.swift` (a `growthContext` worked out with the trends), `AppModel+Plan.swift`, `AppModel+Scouting.swift`, `AppModel+Contracts.swift` (pass it), `SettingsPresentation.swift`, `LineupApp/Sources/LineupAppUI/Settings/SettingsScreen.swift`
- Test: `AdvisorTextTests.swift`; `LineupApp/Tests/LineupAppCoreTests/SettingsPresentationTests.swift`, `AppModelFitnessTests.swift`, `StoreTests.swift`

**Interfaces:**
- Consumes: `ReachEstimate`'s new fields, `Growth.context`.
- Produces, in `AdvisorText`:
  - `reachWorking(_:)` gains, after its present working, for a player with a score: "Players with his personality most often stop at 85% or 95% of their potential (85 or 95). This tool takes about 88 (its own estimate; the score is carried over from FM24)." With `facilitiesAssumed` it adds: "Training facilities are not set in Settings, so 10 of 20 is used."
  - `stallLine(_ stall: GrowthStall) -> String`: at a cap, "His growth seems to have stopped at 85% of his potential (no growth in his readings since 1 May 2026; the caps are FM27, read from save files)." Between caps, "His growth seems to have stopped: he is above the 75% cap and has not grown since 1 May 2026." `youngLines` shows it before the reach line.
  - `trainingFacilitiesHelp: String` (where to read it: FMRTE's club view, 1 to 20) and `trainingFacilitiesRefused(_ typed: String) -> String` ("Training facilities must be a whole number from 1 to 20, not …").
- App: `AppModel.setTrainingFacilities(_ typed: String)` keeps the earlier value and shows the refusal for anything else; an empty field clears it.

- [x] **Step 1: Write the failing tests.** Engine: one per sentence above, asserting it whole, and one that a stalled player's `youngLines` has the stall line and no "most often stop" sentence. App:

```swift
@Test func settingsFileWithoutFacilitiesLoadsAsNotSet()
@Test func typingFourteenStoresItAndTheAdviceIsWorkedOutAgain()
@Test func zeroTwentyOneAndTextAreRefusedAndTheOldValueKept()   // "0", "21", "good", "14.5"
@Test func clearingTheFieldSetsItBackToNotSet()
@Test func theContextHandedToTheEngineHoldsTheFacilitiesAndEveryTrend() // through a sample model with readings six months apart
```

- [x] **Step 2: Run** `swift test --filter AdvisorTextTests` and `tools/test_app.sh --filter Settings`. Expected: fail to compile.
- [x] **Step 3: Implement.** The Settings field follows the screen's other typed numbers (`TypedNumber`).
- [x] **Step 4: Run** `cd LineupEngine && swift test`, `tools/test_app.sh`. Expected: pass.
- [x] **Step 5:** Pictures: Settings, Player Removal's Young players part, Scouting's later verdicts, Contracts, light and dark. Scroll check.
- [x] **Step 6: Update** `docs/notes/engine.md` ("Advisors": young players' reach; "Jadedness trend": what a reading holds and how long), `docs/notes/app.md` (Settings), `docs/notes/history.md` (Part 3's entry). **Commit.** "Say where a young player's ceiling comes from, and take training facilities in Settings"

---

## Part 4. Player Removal's points

### Task 13: Consistency and Important Matches become cautions

**Files:**
- Modify: `Parameters/EngineParameters.swift` (`RemovalRules`, `LoanReviewRules`), `Advisors/Removal.swift` (lines 383–390 and 568–573), `Reporting/AdvisorText.swift`, `Reporting/AdvisorText+Scouting.swift` (`caution`)
- Test: `RemovalTests.swift`, `ScoutingTextTests.swift`, `EngineParametersTests.swift`

**Interfaces:**
- `RemovalRules` loses `consistencyLowPoints`, `consistencyFairUpTo`, `consistencyFairPoints` and `importantMatchesPoints`; the loan review's rules lose `consistencyLowPoints` and `importantMatchesPoints`. `consistencyLowBelow` (8) and `importantMatchesBelow` (8) stay, relabelled: the line is carried over from FM26, and that neither earns points is FM27 measured (`fm27-attribute-levels-four-tactics.md`, `fm27-learning-a-tactic-and-form-attributes.md`, `fm27-attribute-value-by-position.md`).
- `AdvisorText.cautionNote(_ attribute: Attribute, value: Int) -> String`:
  - Consistency: "Consistency 6: a caution, not counted. It shows most in cups and against weak sides (FM27 tests found its effect small)."
  - Important Matches: "Important Matches 5: a caution, not counted. It shows most in big league matches against strong sides (FM27 tests found its effect small)."
- Player Removal and the loan review add these as reasons at 0 points. `AdvisorText.caution(_:)` on Scouting returns the same sentence for these two attributes and is unchanged for the others.

- [x] **Step 1: Write the failing tests** in `RemovalTests.swift`:

```swift
@Test func lowConsistencyAddsNoPointsAndOneCaution()        // Consistency 5 against 12, all else equal: same score, same level and action; reasons hold the caution at 0 points
@Test func lowImportantMatchesAddsNoPointsAndOneCaution()
@Test func consistencyOfEightIsNoLongerNamed()              // no reason mentions Consistency
@Test func theLoanReviewGivesNoPointsForEither()            // same verdict and score
@Test func aPlayerOnceAdvisedToLeaveOnThesePointsAloneIsKept() // a player whose other points sum under the line: action keep
@Test func injuryPronenessStillEarnsItsPoints()             // unchanged: 25 above 14
```

- [x] **Step 2: Run** `swift test --filter RemovalTests`. Expected: fail.
- [x] **Step 3: Implement.**
- [x] **Step 4: Run** `cd LineupEngine && swift test`, `tools/test_app.sh`. Expected: pass after pinned scores on the captured squad take their new values (Task 5, Step 2's rule).
- [x] **Step 5:** Pictures of Player Removal and Scouting's cautions, light and dark.
- [x] **Step 6: Update** `docs/notes/engine.md` ("Advisors": Player Removal; "Scouting": cautions), `docs/notes/history.md` (who on the captured squad is no longer advised to leave). **Commit.** "Give no removal points for Consistency or Important Matches: three FM27 tests found both small"

---

## Part 5. Four passages of text

### Task 14: Contracts says a renewal rolls a young player's tier again

**Files:**
- Modify: `Advisors/Contracts.swift` (`ContractEntry`), `Reporting/AdvisorText+Contracts.swift`, `LineupApp/Sources/LineupAppCore/ContractsPresentation.swift`
- Test: `ContractsTests.swift`, `AdvisorTextContractsTests.swift`, `LineupApp/Tests/LineupAppCoreTests/ContractsPresentationTests.swift`

**Interfaces:**
- Consumes: `Contracts.report`'s `growth:` (Task 11), `growthRules.stallUpToAge` (24).
- Produces: `ContractEntry.tierRoll: GrowthTrend?`, set for a player of 24 or under (his trend, `.unknown` when he has none), nil for anyone older; `ContractEntry.canGainFromCaptaincy: Bool` (Leadership 9 or more); `AdvisorText.tierRollLines(_ entry: ContractEntry) -> [String]`:
  - every case opens: "A new contract rolls his growth tier again on the day it starts (carried over from FM24)."
  - `.stalled`: "His growth has stalled, so a new roll is a chance of a higher ceiling."
  - `.growing`: "He is growing (3 points since 1 May 2026), so a new roll is a risk: it can lower his ceiling as well as raise it."
  - `.unknown`: "It can raise or lower his ceiling; there are too few readings to say which he has more to gain or lose from."
  - then: "The best time is when his morale is high." and, with Leadership 9 or more, "Making him captain or vice-captain first also helps."

- [x] **Step 1: Write the failing tests:** one per trend asserting the lines whole; `tierRoll` nil at 25; the captaincy sentence present at Leadership 9 and absent at 8; the lines move nobody between lists.
- [x] **Step 2: Run** `swift test --filter Contracts`. Expected: fail to compile.
- [x] **Step 3: Implement**; the app row shows the lines after the results line.
- [x] **Step 4: Run** `swift test --filter Contracts`, `tools/test_app.sh --filter Contracts`. Pictures of Contracts; scroll check.
- [x] **Step 5: Update** the notes for Contracts. **Commit.** "Say on Contracts that a renewal rolls a young player's growth tier again"

### Task 15: Offers, Training and Tactics

**Files:**
- Modify: `Reporting/AdvisorText+Offers.swift`, `Reporting/AdvisorText.swift`; `LineupApp/Sources/LineupAppCore/OffersPresentation.swift`, `TrainingPresentation.swift`, the Tactics screen's presentation in `BoardPresentation.swift` or `TacticDraft.swift` (whichever holds the screen's text today); `LineupApp/Sources/LineupAppUI/Advice/TrainingScreen.swift`, `Advice/OffersScreen.swift` or `OfferPlayerBlock.swift`, `Tactics/TacticsScreen.swift`
- Test: `OffersTextTests.swift`, `AdvisorTextTests.swift`; `LineupApp/Tests/LineupAppCoreTests/OffersPresentationTests.swift`, `TrainingPresentationTests.swift`

**Interfaces:**
- Produces, in `AdvisorText`, each sentence exact:
  - `developmentLoanListing`: "Offer him to clubs directly rather than loan-listing him in the game: being listed can only lower his growth tier (carried over from FM24)." Shown in a loan's terms when its `LoanPurpose` is development, beside the present line about transfer-listing (`AdvisorText+Offers.swift:318`), for no other purpose.
  - `tacticalTrainingLines: [String]`:
    1. "Keep Chance Creation and Pressing Intensity at 51 or more for every regular starter, then Out-of-Possession Shape. The other five tactical areas matter little (FM27, read from the game's code and simulated)."
    2. "Letting either fall to 20 cost about 0.07 points a game in tests; raising them to 80 added at most 0.02."
    3. "Second-hand, from one small test: at least 8 tactical sessions a month for seniors and none for under-18s, run training yourself, and rest the day after a match."
    4. "This app cannot read these values: check them in the game."
  - `unlearnedTacticLine`: "A tactic the squad has not learned wins about 10 fewer matches in 100 at first, and learning it wins back about 8 (FM27 measured, one club)."
- App: `TrainingPresentation.tacticalTraining: [String]` and the Tactics presentation's `unlearnedTactic: String`, each the engine's text unchanged. The Training passage sits under the screen's heading, above the cards, in the style of the screen's present evidence note; the Tactics sentence sits under the tactic's name. Neither is in a lazy stack.

- [x] **Step 1: Write the failing tests:** each sentence asserted whole in the engine; the loan line present for a development loan and absent for another purpose and for a sale; the two presentations carry the engine's text.
- [x] **Step 2: Run** `swift test --filter OffersTextTests`, `--filter AdvisorTextTests`. Expected: fail to compile.
- [x] **Step 3: Implement.**
- [x] **Step 4: Run** both packages' tests. Pictures of Offers (a development loan), Training and Tactics, light and dark, default and smallest window; scroll check.
- [x] **Step 5: Update** `docs/notes/app.md` and `docs/notes/history.md` (Part 5's entry). **Commit.** "Add the research's advice on loan-listing, tactical training and an unlearned tactic"

---

## Part 6. The fixture's venue

### Task 16: Venue in the engine

**Files:**
- Modify: `Planner/PlanInputs.swift` (`Venue`, `Fixture.venue`), `Advisors/GamePlan.swift`, `Parameters/EngineParameters.swift` (`GamePlanRules.awaySteps`), `Reporting/AdvisorText.swift` (`gamePlanSentences`), `Sources/lineup-cli/main.swift` (fixtures JSON: `"venue"?: "home|away"`, usage text)
- Test: `GamePlanTests.swift`, `PlanInputsTests.swift`, `AdvisorTextTests.swift`

**Interfaces:**
- Produces:

```swift
public enum Venue: String, Codable, CaseIterable, Sendable { case home, away }
// Fixture gains `public var venue: Venue?` (initialiser default nil).
// GamePlanRules gains `public var awaySteps: Int` (1; this tool's estimate: fm27-match-engine-internals.md gives about 0.2 xG a game at a full 60,000 ground, fm27-form-value-weight-by-match.md a form weight moved by about 1 in 20, and stadium size is not pasted).
public static func advise(against strength: OpponentStrength?, venue: Venue? = nil,
                          parameters: EngineParameters) throws -> GamePlanAdvice
// GamePlanAdvice gains:
public let venue: Venue?
public let readAs: OpponentStrength?   // the strength the rule was chosen for
public let steppedForAway: Bool        // readAs is stronger than `strength` because the match is away
```

- Away with a strength set moves it `awaySteps` towards `.muchStronger`, stopping there. `isMeasured` is true only when `strength == .muchStronger` (set by the owner, not reached by the step); stepped advice takes the weaker of the rule's evidence and `.derived`. Home, no venue, or no strength: as today.
- `gamePlanSentences` adds, when away: stepped, "Away from home the crowd lifts the home side, so this reads them a step stronger than you set (this tool's estimate)."; already much stronger, "Away from home the crowd lifts the home side further."; no strength set, nothing.

- [x] **Step 1: Write the failing tests** in `GamePlanTests.swift`:

```swift
@Test func awayReadsEachStrengthOneStepStronger()      // muchWeaker→weaker, weaker→similar, similar→stronger, stronger→muchStronger: use/avoid equal advise(against: the stepped strength)
@Test func awayAgainstMuchStrongerStaysAndIsStillMeasured()
@Test func strongerAwayIsNotLabelledMeasured()         // readAs .muchStronger, isMeasured false, basis the weaker label
@Test func homeAndNoVenueAreAsToday()                  // equal to advise(against:) for all five strengths and nil
@Test func noStrengthAwayIsAsToday()
@Test func awayStepsOfZeroTurnsItOff()
```
`PlanInputsTests`: the fixtures JSON with and without `"venue"`, and an unknown value is an error naming the fixture. `AdvisorTextTests`: the three sentence cases.

- [x] **Step 2: Run** `swift test --filter GamePlanTests`. Expected: fail to compile.
- [x] **Step 3: Implement.** `ImportanceAdvisor` does not read the venue.
- [x] **Step 4: Run** `cd LineupEngine && swift test`. Expected: pass.
- [x] **Step 5: Commit.** "Record a fixture's venue and read an away opponent a step stronger in the game plan"

### Task 17: Venue in the app

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/StoredTypes.swift` (`StoredFixture.venue`, its `CodingKeys` and decoder, `decodeIfPresent`), `AppModel+Fixtures.swift` and the fixture draft (a `venue` the editor sets), `AppModel+Advice.swift:99` (hand it to `Fixture`), `MatchPresentation.swift:384` (hand it to `GamePlanAdvisor.advise`), `FixturePresentation.swift` (the control's three labels from `AdvisorText`: "Home", "Away", "Not set"), `LineupApp/Sources/LineupAppUI/Fixtures/FixtureEditor.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/StoreTests.swift`, `FixturePresentationTests.swift`, `MatchPresentationTests.swift`

- [x] **Step 1: Write the failing tests:**

```swift
@Test func aFixtureSavedBeforeVenuesLoadsAsNotSet()       // a fixtures file in today's shape
@Test func venueSurvivesSavingAndLoading()
@Test func settingAwayChangesTheGamePlanNoteAndNotTheImportanceSuggestion()
@Test func settingItBackToNotSetRestoresTheNote()
@Test func anUnknownVenueInTheFileGivesANoticeAndKeepsTheFileAside() // the store's rule for an unreadable file
```

- [x] **Step 2: Run** `tools/test_app.sh --filter Fixture`. Expected: fail to compile.
- [x] **Step 3: Implement.** The control matches the editor's other pickers (competition, opponent's strength).
- [x] **Step 4: Run** `tools/test_app.sh`. Pictures of the fixture editor and Match Selection's game-plan note for an away match, light and dark; scroll check.
- [x] **Step 5: Update** `docs/notes/engine.md` (game plans), `docs/notes/app.md` (Fixtures), `docs/notes/history.md` (Part 6's entry). **Commit.** "Let a fixture be marked home or away"

---

## Closing

### Task 18: Notes, the full run and the installed app

- [x] **Step 1:** `docs/notes/proposed-changes-from-research.md`: mark each of P1 to P10 built, with its task, and Q1 as left open. `CLAUDE.md`: test counts for both packages, the `--profile` sentence, and the forum-research line in "Design and plans" now naming the plan and that it is built.
- [x] **Step 2:** This plan's closing sections, as the earlier plans have: the decisions that changed during the build, and the limits and small faults left.
- [x] **Step 3:** Run `cd LineupEngine && swift test` and, in the background, `cd LineupApp && swift test` (the unoptimized run, eight to twelve minutes). Expected: both pass with no warnings.
- [x] **Step 4 (run on 30 November 2026, after the owner ran the script himself and then restored his administrator's rights; the reviewed build is installed):** Ask the owner before running `tools/build_app.sh`: it closes the open app and replaces `/Applications/FM27 Lineup Optimizer.app`. Say what was not checked in the running app.
- [x] **Step 5: Commit.** "Close the forum-research plan: notes, counts and what is left"


## Decisions that changed during the build

1. The plan's test for thinning kept readings used dates inside the 120-day window (10 and 20 August against 1 December). The test uses a last import on 1 January 2027 instead. The rule is unchanged.
2. Readings past the window keep the earliest reading of each month that holds an ability, not the month's earliest reading. That is what serves the stall.
3. The plan's file list for the growth context missed `AdvisorsRequest` and `Advisors.report`, through which the app reaches Player Removal. Task 12 threaded them, and the app passes one context at every call.
4. A cap with no chance in a player's row is never listed as likely.
5. `Development.band` still says "Possible" when a young player's potential would rate at least the first choice, even when his ceiling falls short. The level and the planner's favour follow the capped reach. The words say so: "Possible only if his growth is not capped: his likely ceiling, about N, is below X's ability, M." A stalled player reads "Possible only if he grows again: his ability, N, is below X's ability, M."
6. A stall is judged as of the latest import day, not today's date in the game. The player's ability is from the last import, and judging against today shortened the six months by the gap and let screens disagree.
7. The plan's ceiling sentence, "This tool takes about N", could sit beside "could reach about M" with a different figure. It now reads "This tool takes his ceiling as about N".
8. A stalled player's working is one line: his ability, his potential, then the stall line. The stall line is not repeated in the young player's lines.
9. Training facilities outside 1 to 20 never reach the engine. Settings refuses them, a saved figure outside the range is left out of the context, and the context itself refuses one.
10. Task 5, the switch of the standard rating, was built after Parts 2 and 3, once the owner had seen the comparison and said "Proceed with your recommendation for task 5". The comparison is recorded in the history entry.
11. With Pressure in the rating, a paste missing a mentoring attribute stops all advice, not only Mentoring.
12. The five-fixture plan's test compared fixtures' totals of full-fitness ratings, a rough measure that had been passing by 0.2. The first fixture is now left out of that comparison and both totals are pinned. The planner fields the same elevens under both ratings.
13. With the points for Consistency and Important Matches gone, a loanee in the first eleven can no longer reach "end early" in the loan review (he tops out at 20 against 50). A needed loanee in the second eleven still can (65). Tests cover both under the shipped rules.
14. On Scouting, cautions are shown as a column of lines, not a flow, so that the two caution sentences fit.
15. The tier-roll lines on Contracts are shown on every young player's row in all three lists, whatever the tool's verdict on renewing him.
16. The away step is its own parameter, `gamePlanAwaySteps`, labelled this tool's estimate, not a field of the game-plan rules, which are carried over from FM26.
17. The plan's sentence for the away step ("reads them a step stronger than you set") was replaced by one that names both strengths and is true for any count: "You set them as similar. Away from home the crowd lifts the home side, so this reads them as stronger (this tool's estimate)." It comes first when the step is made.
18. "Not set" in the venue menu is Core's shared label, as for the competition and the opponent's strength. Only "Home" and "Away" come from the engine.
19. The command line's `--profile fm27` means the standard (the four-tactic profile). `engine-tests` names the old one, and `compare` prints the standard first.
20. The interface line for Task 8 was wrong: Contracts' league-points figure took as its partner the first option in Depth's order (the top rated player at the slot), who can be first choice at another slot. The partner is now the slot's first choice in the elevens (the one Scouting and the row's standing line name); the first choice himself is compared with `SlotDepth.nextBest`, the player Depth's own "Next best" sentence names, and `againstIsNextBest` is true for him only.
21. This corrects item 6. A stall is judged from the day of the player's own latest reading that holds both abilities and is dated on or before `asOf`, not from `asOf` and not from the latest import of any squad. A squad imported earlier than another was judged on less than six months; the engine now counts the six months from each player's own data, so every caller is right. The app still passes the latest import day as `asOf`, which only bounds the readings used.
22. The stall's two sentences now carry the label the design requires, "(this tool's estimate; the caps are FM27, read from save files)", and the between-caps one says "in his readings" as the at-cap one does. The "unknown" tier-roll line no longer says there are too few readings, which is not always true: it says "It can raise or lower his ceiling; his readings do not show whether he is growing or has stalled." The away game-plan sentence carries "(this tool's estimate)".

## Limits and small faults left

For the owner:

- **Q1 is still open.** Whether out-of-possession familiarity counts in the match engine has no primary source.
- **The league-points figure covers six positions:** striker, central attacking midfield, wing-back, centre-back, defensive midfield and goalkeeper. In the sample 4-2-3-1, both full-backs and both wide attackers read "not measured", and a defensive midfielder's figure rests on Acceleration alone.
- **The position emphasis comes from one tactic with a back three, applied in full.** Centre-backs fell about 7 points on the captured squad. The share is one number in the profile.
- **Some rules still read a young player's potential and not his ceiling:** the band's "Possible", Player Removal's room and false-prospect rules, and the planner's headroom check.
- **The loan review:** a loanee in the first eleven can no longer reach "end early"; a needed loanee in the second eleven still can.
- **On Scouting, a closed one-line row now has a second line**, so that it can be opened, and the points figure shows only when it is open.
- **Under the new standard, the reason shown for leaving Ewan Clark out of the sample's high fixture names the goalkeeper** ("Keegan Bloom is preferred"), because the cheapest way to fit him in would be in goal. This plan did not cause it.
- **Nothing was checked in the running app.** The screens were judged from the pictures and the scroll check, and the installed app was not rebuilt.

Small faults:

- The pictures named "-dark" are the same as the "-light" ones, because the board look is forced light. The plan's light-and-dark checks were of one look.
- The Training passage has no heading of its own and sits on the Retraining tab.
- The loan-listing note repeats on every later proposal of the same development loan.
- "He is growing (1 point since ...)" reads strongly for a small gain over a long span.
- No command of the command line prints the game-plan advice, so there the venue is only carried on the fixture.
- Several implementers wrote tests alongside the code and recorded no failing run first (Tasks 2, 6, 7, 8, 9 and 13).

Left by the whole-branch review (30 November 2026):

1. Two more rules still read a young player's potential and not his ceiling: Training's learnability (room to grow) and Player Removal's "Aged 24 with little room to grow", which can sit beside Contracts' "His growth has stalled" for a 24-year-old.
2. A stalled 24-year-old shows the stall on Contracts but not on Player Removal: the stall is judged up to 24, and Player Removal's Young players part goes up to 23.
3. A training-facilities figure outside 1 to 20 in a hand-edited settings file shows in the Settings field while the advice treats it as not set; no notice is given when the file is loaded.
4. If the league-points figure cannot be worked out for one player, the whole Contracts or Scouting list fails rather than that row; every attribute it reads is one the rating already requires, so it cannot happen with a paste the rating accepts. Two "cannot happen" cases there stop the app rather than give an error sentence.
5. The command line's comparison of two profiles leaves out without a word a player who can play no slot under one of them, and its unknown-venue error has no automated test.
6. Small test gaps left: no case of an untested in-possession position with a tested out-of-possession one for the figure; the stall rule's rounding tolerance is not pinned by a test; the tie to the lower cap at a half score is not tested.

Left by the re-review of those fixes (30 November 2026):

1. On Contracts, a second choice gets no league-points line when the first choice at his slot is out of position there (familiarity under 10), since Depth does not list such a first choice among the slot's players. A missing line, not a wrong one.
2. One stall test's name, "one old reading and nothing since", no longer fits its first case, which now has a reading on the day it is judged.
