# Injury Floor, Role Share, Emphasis Cells and League Points Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A tired player is left out only below the measured injury floor (70%, and 75% for the injury-prone), the role score is 5% of an outfield rating, four emphasis cells and the league-points table take the lab's measured figures, and the jadedness rules say what was found.

**Architecture:** Each change is its own task and commit. The rating's two changes are numbers in `rating_profile_fm27_four_tactics.json`, read by `RatingProfile`'s loader, so every caller of the standard profile gets them and the engine-tests and carried-over profiles do not move. The floor is one changed parameter and one new one, read through a single function in `RiskRules` that every comparison with the floor calls. The scoring tool comes first, on the profile as it is, so the design's figures are reproduced by kept code before anything moves and checked by it afterwards.

**Tech Stack:** Swift 6, macOS 26, Swift Testing, Foundation only in `LineupEngine/`; SwiftUI and Observation in `LineupApp/`. `tools/lab_scoring/` is a Swift package and Python scripts (numpy).

**Spec:** `docs/superpowers/specs/2026-12-03-fm27-injury-floor-role-share-and-emphasis-design.md`. The lab's findings are `2026-12-02-injuries.md` and `2026-12-02-saved-tactic-values.md` in `~/Github/Fm-Match-Lab/docs/app-findings/`. Read the spec's sections 6.3 and 8 before any task.

## Global Constraints

- No silent defaults. Every tunable number lives in `EngineParameters` or a `RatingProfile` with an evidence label and a source. `EngineParameters` stays at or under 1,024 bytes: it holds 127 parameters (1,016 bytes) and this plan adds exactly one.
- Every rule gets a test where it changes an outcome and a test where it does not. The same inputs give the same lineup.
- Sentences are the engine's; the app shows them as written. Every `switch` over an error or warning is exhaustive, with no `default`.
- The figures, copied from the spec:
  - Standard profile: `roleShare` 0.05, `positionShare` 0.95, `consensusShare` 0. The engine-tests profile keeps 0.70 and 0.30.
  - `labEmphasis`: AM (L) Stamina 1.5; AM (R) Stamina 1.5; DM Jumping Reach 0.3; DM Acceleration 1.1; D (C) Stamina 0.5. Jumping Reach at M (C) is not touched.
  - `conditionFloor` 0.70. `injuryProneFloor`: from Injury Proneness 15, floor 0.75.
  - `resultsWorthRules`: the table in Task 5.
- The owner's floor in Settings is the floor for everyone: the app hands it to the engine as `conditionFloor` and as the injury-prone rule's floor.
- Not touched: `outfieldBaseWeights`, the curves, the weaker foot, the goalkeeper's table and shares, Purity's `measuredEmphasis` values, `fm26Emphasis`, `jadedThreshold`'s value, `restLimitRules`' values, the carried-over profile, the engine-tests profile's numbers, the port check, every screen's layout.
- A source string that names a `.py` file "(branch customizable-tactics)" is not reworded; text may be added after it.
- No existing test is deleted to make the suite pass. A test that pins an old rating, floor or league-points figure is brought to the new one, and the commit message says which.
- Run the engine with `cd LineupEngine && swift test` (`--filter <name>` for one suite) and the app with `tools/test_app.sh` from the repository root. Output is clean: no build warnings.
- Nothing from `~/Library/Application Support` and nothing from the lab's `runs/` goes into the repository. Copies and tool output live in the session's scratchpad and are deleted in Task 8.
- The names this plan fixes: `InjuryProneFloorRule` (`fromInjuryProneness`, `floor`), `EngineParameters.injuryProneFloor`, `RiskRules.conditionFloor(for:parameters:)`, `Exclusion.belowConditionFloor(condition:floor:injuryProne:)`, the resource keys `roleShare` and `labEmphasis`, the evidence entry `labEmphasis`, the scripts `fit40.py`, `cells40.py` and `worth40.py`, and the tool's first word `study40`.

## Review Focus

1. **A condition that rounds to the floor.** A player at 74.6% with Injury Proneness 15 is below his floor, and the sentence would read "condition 75% is below the 75% floor". It must read as the existing sentence does for 84.6% against 85% (`ErrorDescriptionsTests`, the case at 0.846): the same convention, not a new one. (Task 4.)
2. **A floor the owner saved before this change.** His settings hold 0.85. After the install nobody's floor moves, an injury-prone player's floor is 85% and not 75% or 90%, and no sentence carries the injury-prone clause. (Task 6.)
3. **A profile file without the new keys.** A resource with no `roleShare`, or no `labEmphasis`, fails to load with an error naming the file and the key. An empty `labEmphasis` loads and changes no weight. (Tasks 2 and 3.)
4. **A measured cell beside Purity's.** Setting DM's Jumping Reach and Acceleration must not move DM's other multipliers: Pace against Stamina at DM is the same ratio as before, because Purity's level is still worked out from his own values. (Task 3.)
5. **A projected condition for an injury-prone player.** The planner's saving rule and the selector's projected omission use his own floor: projected to 72% for a later fixture he breaks the rule and a team-mate at Injury Proneness 14 does not. (Task 4.)

---

### Task 1: The start: the scoring tool, the research documents and the "before" side

**Files:**
- Modify: `tools/lab_scoring/Sources/lab-scoring/main.swift`
- Create: `tools/lab_scoring/fit40.py`, `tools/lab_scoring/cells40.py`, `tools/lab_scoring/worth40.py`
- Create: `docs/Research/fm27-injuries-in-a-match.md`, `docs/Research/fm27-attribute-values-in-the-saved-tactic.md`
- Create, in the session's scratchpad only: `study40/` (the tool's output), `before/select.txt`, `before/plan.txt`, `before/advise.txt`, `before/study38.txt`, `before/study40.txt`, `before/own-squad.txt`, `before/report.md`, `own-state/`
- Create, untracked and never committed: `LineupApp/Tests/LineupAppCoreTests/ThrowawayOwnSquadComparison.swift`

**Interfaces:**
- Produces: `swift run -q lab-scoring study40 <lab run folder> <out folder>` writing `rows.f32` and `header.json`; `python3 fit40.py <out folder>`, `python3 cells40.py <out folder>`, `python3 worth40.py <out folder>`. Tasks 2, 3 and 8 run them.

- [x] **Step 1: Add the `study40` mode.** The throwaway program is Appendix A. In `main.swift`, when the first argument is `study40`, run it with the next two arguments; with any other first argument, or `study38` followed by the two paths, run the existing Study 38 code unchanged. Share `labPosition`, `labAttribute` (Appendix A's has the personality names added) and `curveValue`. Update the comment at the top of the file with both commands.
- [x] **Step 2: Add the three scripts** from Appendices B, C and D, as written.
- [x] **Step 3: Run the tool on the profile as it is.**

  ```bash
  cd tools/lab_scoring && swift run -c release -q lab-scoring study40 ~/Github/Fm-Match-Lab/runs/study40-tactic-values <scratchpad>/study40
  python3 fit40.py <scratchpad>/study40 | tee <scratchpad>/before/study40.txt
  python3 worth40.py <scratchpad>/study40 >> <scratchpad>/before/study40.txt
  python3 cells40.py <scratchpad>/study40 >> <scratchpad>/before/study40.txt
  ```

  Expected, among the lines printed:
  - `wrote 39960 rows; role fallbacks: []`
  - `rebuild check: max |rebuilt - engine| position score = 0.00000`
  - `the whole rating as the app gives it ... share 0.03422  +1.037 (0.028)`
  - `position and role, each free ... pos +0.915 (0.025)  role +0.039 (0.025)`
  - `best share: 0.041 (SE 0.025)`
  - `ST (C) ... Pace 0.28 (11.6), Jumping Reach 0.24 (10.0), Acceleration 0.20 (8.4)`
  - the multiplier rows `DM  1.00  1.49  1.00  1.00 ...` and `AM (L)  1.14  1.10  0.69  0.87 ...`
  - `AM (L)/AM (R)  Stamina  now 0.69/0.69  best 1.60  (1.45 to 1.80)`

  A figure that differs is a fault in the copy; fix it before going on. `git status --short tools/` shows no `.build` and no output file.
- [x] **Step 4: Score Study 38 on the profile as it is,** with `CLAUDE.md`'s two commands for it, into `before/study38.txt`. Expected: "39927 configurations" and the standard profile's line at `attr +0.74`.
- [x] **Step 5: Write the two research documents,** each a summary of the lab's finding with the finding named as its source, in the layout of `docs/Research/fm27-jadedness-in-a-match.md`:
  - `fm27-injuries-in-a-match.md`: the spec's section 6.1 in full (the bands, Injury Proneness, jadedness, sharpness, age, substitutes), the lab's season figures, what was not measured, that it was not checked against the game, and that the finding's step for `restLimitRules` is put as a condition limit where the app's are jadedness limits.
  - `fm27-attribute-values-in-the-saved-tactic.md`: the spec's sections 6.2 to 6.4 in full, with every table, and plainly where the finding's "Now (app)" column is wrong.
  No player's name and no line of the lab's files.
- [x] **Step 6: Find and report (the spec's section 12).** Into `before/report.md` in the scratchpad: every parameter that is a number of rating points or a share of a rating, with where it is used; anything that compares one player's rating under two roles; any rating kept in the app's saved state (`StoredTypes.swift`). For each, one line on whether the role share or the cells could change what it does. This goes into the plan's closing sections in Task 8; if anything found needs a change this plan does not make, stop and say so before Task 2.
- [x] **Step 7: The captured squad.** Run `CLAUDE.md`'s `select`, `plan` and `advise` commands and save their output as `before/select.txt`, `before/plan.txt` and `before/advise.txt`.
- [x] **Step 8: The owner's squad.** Copy the JSON files in `~/Library/Application Support/FM27 Lineup Optimizer/` to `own-state/` in the scratchpad with `cp`. Write the throwaway test as the last three plans' Task 1 did: `ThrowawayOwnSquadComparison.printsTheSquad` opens `AppModel` over a `Store` on a second copy of `own-state/` in a temporary directory, with an environment that reads no clipboard and no FMRTE file. Paths come from `OWN_SQUAD_STATE` and `OWN_SQUAD_OUT`; with either unset it does nothing. It writes: whether the saved settings hold a condition floor and what it is; for each planned fixture, one line a pick (slot, player, rating and value to three decimals, condition, Injury Proneness) and each omission's reason; the first and second elevens; every outfield player's rating at his first-choice slot; Rest's list with each reason; and, for Scouting's and Contracts' rows, each league-points line. Run it with `OWN_SQUAD_OUT=<scratchpad>/before/own-squad.txt`. Expected: PASS, every planned fixture listed; `git status --short` shows the throwaway test untracked and nothing else unexpected.
- [x] **Step 9: Commit** the tool, the scripts and the two research documents (this plan is already committed). The message says the tool is added before the change so that the design's figures are reproduced by kept code.

---

### Task 2: The role score's share

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Resources/rating_profile_fm27_four_tactics.json`
- Modify: `LineupEngine/Sources/LineupEngine/Rating/RatingProfile.swift` (`fm27FourTacticTests(json:carriedOver:)`, `commonParameters`)
- Test: `LineupEngine/Tests/LineupEngineTests/RatingProfileTests.swift`

**Interfaces:**
- Produces: the standard profile's `roleShare.value == 0.05` and `positionShare.value == 0.95`, both `.fm27Measured`. The resource key `roleShare` (top level, a number).

- [x] **Step 1: Write the failing tests** in `RatingProfileTests`, beside the four-tactic profile's:

  ```swift
  @Test func theStandardProfilesRoleShareIsFivePercent() throws {
      let standard = try RatingProfile.standard()
      #expect(standard.roleShare.value == 0.05)
      #expect(standard.positionShare.value == 0.95)
      #expect(standard.consensusShare.value == 0)
      #expect(standard.roleShare.evidence == .fm27Measured)
      #expect(standard.positionShare.evidence == .fm27Measured)
      #expect(standard.roleShare.source.contains("Studies 38 and 40"))
      #expect(standard.roleShare.source.contains("docs/Research/fm27-attribute-values-in-the-saved-tactic.md"))
      // A goalkeeper's shares do not move.
      #expect(standard.goalkeeperRoleShare.value == 0)
      #expect(standard.goalkeeperPositionShare.value == 1)
  }

  @Test func theOtherProfilesKeepTheirShares() throws {
      #expect(try RatingProfile.carriedOver().roleShare.value == 0.35)
      // The engine-tests profile, through the loader its tests use.
      #expect(try <the helper this suite already uses to build the engine-tests profile from its fixture, through `RatingProfile.fm27EngineTests(json:carriedOver:)`>.roleShare.value == 0.30)
  }

  @Test func aRoleShareOutsideZeroToOneOrMissingIsRefusedByName() {
      expectMalformed("roleShare", detail: "1.2") { try loadFour { $0["roleShare"] = 1.2 } }
      expectMalformed("roleShare", detail: "-0.1") { try loadFour { $0["roleShare"] = -0.1 } }
      expectMalformed("roleShare") { try loadFour { $0["roleShare"] = nil } }
  }
  ```

  And one pair on a rating: two outfield players at one slot who differ only in the role's key attributes that the position's weights do not hold (Passing and Tackling will do at a central midfielder's role that keys them). Under a profile loaded with `roleShare` 0.30 the one strong in them rates higher than a third player who is one level better at Pace alone; under the standard profile he rates lower. A second pair, who differ only in Pace, are in the same order under both.
- [x] **Step 2: Run them to see them fail.** `cd LineupEngine && swift test --filter RatingProfileTests`. Expected: FAIL, shares 0.30 and 0.70.
- [x] **Step 3: Add `"roleShare": 0.05`** to the resource's top level and read it in `fm27FourTacticTests(json:carriedOver:)`: required, from 0 to 1, else `CatalogError.malformed` in the goalkeeper's form ("…'s outfield roleShare must be from 0 to 1, not 1.2"). `commonParameters` takes the outfield role share and its evidence and source for this profile; the engine-tests profile's call keeps "recommendation C" and 0.30. The standard profile's source for both shares: "the app's scoring of FM27 Match Lab's Studies 38 and 40 (tools/lab_scoring): the role score's best share is 0.08 (SE 0.035) and 0.04 (SE 0.025); docs/Research/fm27-attribute-values-in-the-saved-tactic.md".
- [x] **Step 4: Run the suite.** `cd LineupEngine && swift test`. The new tests pass. Tests that pin a rating, an order or a lineup under the standard profile now fail: bring each to its new figure after checking the move is the role share's (the rating's position score is unchanged; only the blend moved). Keep a list for the commit message.
- [x] **Step 5: Run `tools/test_app.sh`** and bring the app's pinned figures to the new ones the same way.
- [x] **Step 6: Score Study 40.** Rerun Task 1's Step 3 commands into `<scratchpad>/after-role/`. Expected: the whole rating at a share of about 0.0375 and a slope of about 0.96 (the design had 0.03752 and 0.960 without the familiarity factors).
- [x] **Step 7: Commit.** The message gives the two studies' figures and lists the tests brought to new figures.

---

### Task 3: Four measured emphasis cells

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Resources/rating_profile_fm27_four_tactics.json`
- Modify: `LineupEngine/Sources/LineupEngine/Rating/RatingProfile.swift` (`fm27FourTacticTests(json:carriedOver:)`)
- Test: `LineupEngine/Tests/LineupEngineTests/RatingProfileTests.swift`

**Interfaces:**
- Consumes: Task 2's resource layout.
- Produces: the resource section `"labEmphasis": {"<position>": {"<attribute>": <multiplier>}}` and the evidence entry named `labEmphasis`.

- [x] **Step 1: Write the failing tests.** A helper reads the built multiplier: `(w(position, attribute) / four.weakerFootWeights[position]!) / (base[attribute] / 5.3)`, with `base` from `Figures`.

  ```swift
  @Test func theLabsCellsReplaceTheMultiplier() throws {
      #expect(abs(built(.attackingMidLeft, .stamina) - 1.5) < 1e-9)
      #expect(abs(built(.attackingMidRight, .stamina) - 1.5) < 1e-9)
      #expect(abs(built(.defensiveMidfielder, .jumpingReach) - 0.3) < 1e-9)
      #expect(abs(built(.defensiveMidfielder, .acceleration) - 1.1) < 1e-9)
      #expect(abs(built(.defenderCentral, .stamina) - 0.5) < 1e-9)
  }

  @Test func aCellNotInTheTableIsAsBefore() throws {
      // Review Focus 4: DM's other cells keep Purity's multipliers, his level worked out from his own values.
      #expect(abs(built(.defensiveMidfielder, .pace) - 1.0) < 1e-9)
      #expect(abs(built(.defensiveMidfielder, .stamina) - 1.0) < 1e-9)
      #expect(abs(built(.defenderCentral, .jumpingReach) - Figures().multiplier(.defenderCentral, "Jumping Reach")) < 1e-9)
      // M (C) is left alone, and so is every position the table does not name.
      let without = try loadFour { $0["labEmphasis"] = [String: Any]() }
      for position in [Position.midfielderCentral, .striker, .defenderLeft, .wingBackLeft, .attackingMidCentral] {
          #expect(four.tables.positionWeights[position] == without.tables.positionWeights[position])
      }
  }

  @Test func anEmptyTableChangesNoWeightAndAMissingOneIsRefused() throws {
      let without = try loadFour { $0["labEmphasis"] = [String: Any]() }
      #expect(abs(multiplier(of: without, .attackingMidLeft, .stamina) - 0.69) < 0.005)
      expectMalformed("labEmphasis") { try loadFour { $0["labEmphasis"] = nil } }
  }

  @Test func aDamagedLabEmphasisIsRefusedByName() {
      expectMalformed("labEmphasis", detail: "Nowhere") { try loadFour { $0["labEmphasis"] = ["Nowhere": ["Stamina": 1.0]] } }
      expectMalformed("labEmphasis", detail: "GK") { try loadFour { $0["labEmphasis"] = ["GK": ["Agility": 1.0]] } }
      expectMalformed("labEmphasis", detail: "Stamna") { try loadFour { $0["labEmphasis"] = ["DM": ["Stamna": 1.0]] } }
      expectMalformed("labEmphasis", detail: "Passing") { try loadFour { $0["labEmphasis"] = ["DM": ["Passing": 1.0]] } }   // no base weight
      expectMalformed("labEmphasis", detail: "-0.5") { try loadFour { $0["labEmphasis"] = ["DM": ["Stamina": -0.5]] } }
  }

  @Test func aZeroCellRemovesTheAttributeThere() throws {
      let zero = try loadFour { $0["labEmphasis"] = ["DM": ["Jumping Reach": 0.0]] }
      #expect(zero.tables.positionWeights[.defensiveMidfielder]?[.jumpingReach] == nil)
  }
  ```

  And one on a rating, at AM (L) under a role that keys neither attribute: three players alike but that one is four levels better at Stamina (8 to 12) and one four levels better at Jumping Reach (8 to 12). Under the standard profile the Stamina man rates higher than the Jumping Reach man; loaded with an empty `labEmphasis` he rates lower (the two weights were 21.7 and 22.5 before, and are 47.3 and 22.5 now). His gain over the unchanged man is more than twice what it is with the empty table. A fourth player, four levels better at Pace, gains the same share more than the unchanged man under both to within the renormalising of the weights: he stays ahead of both others either way. If the engine's own figures put the first two the other way round before the change, keep the gain assertion, drop the order one, and say so in the closing sections. The evidence list holds an entry named `labEmphasis`, `.fm27Measured`, whose source contains "Study 40". 
- [x] **Step 2: Run them to see them fail.** `swift test --filter RatingProfileTests`.
- [x] **Step 3: Add the section and read it.**

  ```json
  "labEmphasis": {
    "AM (L)": {"Stamina": 1.5}, "AM (R)": {"Stamina": 1.5},
    "DM": {"Jumping Reach": 0.3, "Acceleration": 1.1},
    "D (C)": {"Stamina": 0.5}
  }
  ```

  In the weights loop, a cell in the table takes its multiplier in place of the one from `measuredMultipliers` or `fm26`; nothing else in the loop changes. Sums stay in the fixed order. The checks and their messages follow `measuredEmphasis`' ("… names a position the emphasis does not cover in labEmphasis: Nowhere"; "… gives DM a value for Passing in labEmphasis, which has no base weight"; "… gives DM a multiplier of -0.5 for Stamina in labEmphasis; it must be 0 or more"). The evidence entry `labEmphasis`, `.fm27Measured`: "FM27 Match Lab, Study 40 (39,960 replays of the owner's two saves, one tactic each): each cell more than 2.5 standard errors from the profile's former multiplier, set where the lab's ratio and the app's own fit agree; docs/Research/fm27-attribute-values-in-the-saved-tactic.md". Update the resource's `version` line to name the lab's cells and the role share.
- [x] **Step 4: Run the suite and `tools/test_app.sh`,** bringing pinned ratings at AM (L), AM (R), DM and D (C) to their new figures as in Task 2. The port check (`RatingReferenceTests`) must pass untouched.
- [x] **Step 5: The check.** Rerun Task 1's Step 3 commands into `<scratchpad>/after/`. Expected: the whole rating's slope from 0.95 to 1.00 (the design had 0.974) and its share from 0.0383 to 0.0387; `cells40.py`'s table shows 1.50, 0.30, 1.10 and 0.50 in the four cells. Outside that range, stop: do not adjust the cells to reach it.
- [x] **Step 6: Score Study 38 again** into `<scratchpad>/after/study38.txt`. Compare "the standard profile (position and role)" with `before/study38.txt`: the share must not be lower. Note both lines for Task 7.
- [x] **Step 7: Commit.** The message gives the before and after figures on both studies.

---

### Task 4: The condition floor

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Selection/RiskRules.swift`, `Selection/LineupSelector.swift` (`exclusion(for:…)`, `leftOutText`), `Selection/FitnessModel.swift` (`problems`)
- Modify: `LineupEngine/Sources/LineupEngine/Planner/SavingPlayers.swift` (`breaksRiskRule`), `Advisors/Depth.swift`, `Advisors/Rest.swift` (`advice`, `daysToFloor`)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/ErrorDescriptions.swift` (`describe(_ exclusion:)`)
- Test: `RiskRulesTests.swift`, `ErrorDescriptionsTests.swift`, `LineupSelectorTests.swift`, `LineupSelectorWorthTests.swift`, `SavingPlayersTests.swift`, `DepthTests.swift`, `RestTests.swift`, `EngineParametersTests.swift`, `EvidenceTests.swift`

**Interfaces:**
- Produces:

  ```swift
  public struct InjuryProneFloorRule: Sendable, Equatable {
      public let fromInjuryProneness: Int
      public let floor: Double
      public init(fromInjuryProneness: Int, floor: Double)
  }
  // EngineParameters
  public var injuryProneFloor: Parameter<InjuryProneFloorRule>
  // RiskRules
  /// The condition below which this player is left out: the standard floor, or the injury-prone floor when his
  /// Injury Proneness is at or over the rule's line and that floor is the higher.
  public static func conditionFloor(for player: Player, parameters: EngineParameters) throws -> (floor: Double, injuryProne: Bool)
  public static func exclusion(for player: Player, loan: LoanStatus, importance: Importance,
                               isNextFixture: Bool, parameters: EngineParameters) throws -> Exclusion?
  // Exclusion
  case belowConditionFloor(condition: Double, floor: Double, injuryProne: Bool)
  ```

  `injuryProne` is true only when the rule's floor is the one that applied. Task 6 sets both parameters from the app.

- [x] **Step 1: Write the failing tests.**

  `RiskRulesTests`:

  ```swift
  @Test func theFloorIsSeventyAndSeventyFiveForTheInjuryProne() throws {
      #expect(try exclusion(.fixture(condition: 0.69, injuryProneness: 14)) == .belowConditionFloor(condition: 0.69, floor: 0.70, injuryProne: false))
      #expect(try exclusion(.fixture(condition: 0.70, injuryProneness: 14)) == nil)
      #expect(try exclusion(.fixture(condition: 0.74, injuryProneness: 15)) == .belowConditionFloor(condition: 0.74, floor: 0.75, injuryProne: true))
      #expect(try exclusion(.fixture(condition: 0.75, injuryProneness: 15)) == nil)
      #expect(try exclusion(.fixture(condition: 0.69, injuryProneness: 20)) == .belowConditionFloor(condition: 0.69, floor: 0.75, injuryProne: true))
  }

  @Test func aRuleFloorNoHigherThanTheStandardOneChangesNothing() throws {
      var p = EngineParameters.fm27
      p.conditionFloor = Parameter(0.80, .derived, source: "test")
      p.injuryProneFloor = Parameter(InjuryProneFloorRule(fromInjuryProneness: 15, floor: 0.80), .derived, source: "test")
      #expect(try exclusion(.fixture(condition: 0.79, injuryProneness: 20), parameters: p) == .belowConditionFloor(condition: 0.79, floor: 0.80, injuryProne: false))
      #expect(try exclusion(.fixture(condition: 0.80, injuryProneness: 20), parameters: p) == nil)
      p.conditionFloor = Parameter(0.60, .derived, source: "test")
      p.injuryProneFloor = Parameter(InjuryProneFloorRule(fromInjuryProneness: 15, floor: 0.60), .derived, source: "test")
      #expect(try exclusion(.fixture(condition: 0.60, injuryProneness: 20), parameters: p) == nil)
  }

  @Test func aPlayerWithNoInjuryPronenessIsAnErrorThatNamesHim() {
      #expect(throws: RatingError.missingAttribute(player: "<the fixture's name>", attribute: .injuryProneness)) {
          try exclusion(.fixture(condition: 0.9, withoutAttribute: .injuryProneness))
      }
  }
  ```

  The existing order test stands (injured, loan, ban, condition, jaded), and the existing cases at 0.84 move to 0.69. Extend the suite's fixture helper with the two parameters shown, and give the `exclusion` helper defaults of `.medium` importance and `EngineParameters.fm27` where it has none.

  `ErrorDescriptionsTests`:

  ```swift
  let p = EngineParameters.fm27
  #expect(ErrorDescriptions.describe(Exclusion.belowConditionFloor(condition: 0.68, floor: 0.70, injuryProne: false), parameters: p)
          == "condition 68% is below the 70% floor")
  #expect(ErrorDescriptions.describe(Exclusion.belowConditionFloor(condition: 0.72, floor: 0.75, injuryProne: true), parameters: p)
          == "condition 72% is below the 75% floor for Injury Proneness 15 or over")
  #expect(ErrorDescriptions.describe(Exclusion.belowConditionFloor(condition: 0.72, floor: 0.75, injuryProne: true), parameters: p, projected: true)
          == "projected condition 72% is below the 75% floor for Injury Proneness 15 or over")
  ```

  Review Focus 1: the existing case at 0.846 against 85% is kept at its figures by passing `floor: 0.85`, and a new case at 0.746, `floor: 0.75`, `injuryProne: true` expects the same convention with the clause appended.

  `LineupSelectorTests` (the left-out line, next fixture, condition as imported): "below the 70% condition floor at 68%" and "below the 75% condition floor for Injury Proneness 15 or over at 72%".

  `LineupSelectorTests` (the owner's pick): a player the owner picks at 66% is still picked, his warning `.overridesRule(.belowConditionFloor(condition: 0.66, floor: 0.70, injuryProne: false))`, and `RiskRules.canBeOverridden` is true for the case in both forms.

  `RestTests`: a player at 72% and Injury Proneness 15 is listed with the reason "Condition 72% is below the 75% floor for Injury Proneness 15 or over", his `days` counted to 75%, and `injuryProneFloor`'s evidence among those weighed; the same player at Injury Proneness 14 is not listed for condition; a player at 68% and 14 is listed with "Condition 68% is below the 70% floor".

  `SavingPlayersTests` and `LineupSelectorTests` (Review Focus 5): two starters projected to 72% for a later fixture, Injury Proneness 15 and 14. The first breaks the risk rule and is an omission with "projected condition 72% is below the 75% floor for Injury Proneness 15 or over"; the second is picked.

  `EngineParametersTests` / `EvidenceTests`: `conditionFloor` is 0.70, `.fm27Measured`, its source contains "Study 39" and "docs/Research/fm27-injuries-in-a-match.md" and no longer "fm_match_ready_selector.py"; `injuryProneFloor` is `InjuryProneFloorRule(fromInjuryProneness: 15, floor: 0.75)`, `.derived`, its source contains "Study 39"; the size test still holds at 1,024; `FitnessModel.problems` reports a rule floor outside 0 to 1 and a line outside 1 to 20, and nothing for the standard parameters.
- [x] **Step 2: Run them to see them fail** (they will not compile until Step 3's types exist; add the types first if the runner needs it, with the old behaviour, and see the assertions fail).
- [x] **Step 3: Implement.**
  - The parameters, with the sources of the spec's section 8.4. `conditionFloor`'s old two references are dropped.
  - `RiskRules.conditionFloor(for:parameters:)` reads Injury Proneness from `player.attributes` and throws `RatingError.missingAttribute` when it is absent. `exclusion` calls it and becomes throwing; thread `try` through `LineupSelector.exclusion(for:…)`, `SavingPlayers.breaksRiskRule` and `Depth`, and their callers.
  - `ErrorDescriptions.describe` prints the floor the exclusion carries and, when `injuryProne`, appends " for Injury Proneness N or over" with N from `parameters.injuryProneFloor`. `LineupSelector.leftOutText` and Rest's reason gain the same clause in their own shapes (the spec's table in 8.4).
  - `Rest.advice` and `daysToFloor` use the player's own floor; when the injury-prone floor applied, `injuryProneFloor`'s evidence is appended beside `conditionFloor`'s.
  - Every `switch` over `Exclusion` stays exhaustive.
- [x] **Step 4: Run the suite and `tools/test_app.sh`.** Tests that pinned 85% (a floor, a sentence, a player left out at 78% to 84%) are brought to the new figures: where the test's point is "a player below the floor is left out", move his condition below 70%; where it is the sentence, the new sentence. Keep the list.
- [x] **Step 5: Commit.** The message gives Study 39's bands and lists the tests brought to new figures.

---

### Task 5: League points, and the jadedness rules' stated reasons

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (`resultsWorthRules`, the sources of `jadedThreshold` and `restLimitRules`)
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Rest.swift` (`gameMessages`)
- Test: `ResultsWorthTests.swift`, `EngineParametersTests.swift`, `RestTextTests.swift`

- [x] **Step 1: Write the failing tests.**

  `ResultsWorthTests`: the table is exactly

  ```swift
  .striker: [.pace: 0.28, .jumpingReach: 0.24, .acceleration: 0.20, .stamina: 0.14, .anticipation: 0.11, .balance: 0.10, .concentration: 0.10, .finishing: 0.22],
  .attackingMidLeft: [.pace: 0.27, .stamina: 0.20, .acceleration: 0.20, .dribbling: 0.11, .jumpingReach: 0.08, .finishing: 0.22],
  .attackingMidRight: /* the same as the left */,
  .defenderLeft: [.pace: 0.24, .acceleration: 0.17, .stamina: 0.16, .jumpingReach: 0.15, .balance: 0.10, .anticipation: 0.08, .dribbling: 0.07, .composure: 0.06],
  .defenderRight: /* the same as the left */,
  .defenderCentral: [.jumpingReach: 0.24, .acceleration: 0.20, .pace: 0.13, .balance: 0.09],
  .defensiveMidfielder: [.pace: 0.22, .acceleration: 0.19, .stamina: 0.14, .anticipation: 0.10],
  .midfielderCentral: /* the same as the defensive midfielder */,
  .attackingMidCentral, .wingBackLeft, .wingBackRight, .goalkeeper: /* as they are now */
  ```

  with no row for `.midfielderLeft` or `.midfielderRight`. Then: one level of Pace in a striker is `.points(0.28)`; a slot that is M (C) in possession and DM out of it gives a player one level better at Stamina `.points(0.14)`; a slot that is AM (C) in possession and M (C) out of it blends Purity's row and the lab's by the rating's phase weight (work the expected figure out from the two rows and `RatingEngine.inPossessionWeight`); a slot at M (L) is `.notMeasured`; the sentence for a full back now reads "Worth about +0.5 league points a season over A (FM27 measured on one tactic)." for two levels of Pace. The source contains "Study 40" and still names Purity; `ResultsWorth.problems` finds nothing.

  `EngineParametersTests`: `jadedThreshold` is still 400 and its source contains "Study 39" and "not on injury"; `restLimitRules`' values are unchanged, its source still begins with the `.py` reference word for word and contains "Study 39".

  `RestTextTests`: `gameMessages` has four lines; the new one, third, is exactly "In a match, a player is injured more often when he kicks off tired, and steeply so below 70% condition; jadedness barely moves the risk. (FM27 measured)", and it still says 70% when the parameters passed carry a floor of 0.85.
- [x] **Step 2: Run them to see them fail.**
- [x] **Step 3: Implement.** The table as above. `resultsWorthRules`' source: "FM27 Match Lab, Study 40, fitted at the app's positions with the rating's phase weights (tools/lab_scoring/worth40.py): the striker, the centre back, D (L), D (R), AM (L), AM (R), and one row for DM and M (C); a cell from 3 standard errors, Finishing in real points; expected points a 38-match season; docs/Research/fm27-attribute-values-in-the-saved-tactic.md. " followed by the present text for Purity's rows, which now names the central attacking midfielder, the wing backs and the goalkeeper. The two sources gain the sentences of the spec's section 8.5. The new line prints `EngineParameters.fm27.conditionFloor.value`.
- [x] **Step 4: Run the suite and `tools/test_app.sh`,** bringing pinned league-points lines (Scouting, Contracts) to the new figures.
- [x] **Step 5: Commit.**

---

### Task 6: The app

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Plan.swift` (`planParameters`)
- Modify: `LineupApp/Sources/LineupAppCore/SettingsPresentation.swift` (`conditionFloorExplanation`)
- Test: `LineupApp/Tests/LineupAppCoreTests/PlanStateTests.swift`, `SettingsPresentationTests.swift`

**Interfaces:**
- Consumes: Task 4's `InjuryProneFloorRule` and `EngineParameters.injuryProneFloor`.

- [x] **Step 1: Write the failing tests.**

  `PlanStateTests`:
  - With no floor set, `planParameters.conditionFloor.value == 0.70` and `planParameters.injuryProneFloor.value == InjuryProneFloorRule(fromInjuryProneness: 15, floor: 0.75)`.
  - With `settings.conditionFloor = 0.80`, both are 0.80 (`fromInjuryProneness` still 15), and both sources are "the owner's setting in the app".
  - Review Focus 2: with `settings.conditionFloor = 0.85`, a player at 80% with Injury Proneness 15 and one at 80% with 14 are both left out, each omission's reason is the plain sentence with 85% and no "Injury Proneness" in it, and a player at 86% with Injury Proneness 20 is not left out for condition.
  - With `settings.conditionFloor = 0.60`, a player at 65% with Injury Proneness 20 is not left out for condition.

  `SettingsPresentationTests`: `engineConditionFloorTitle == "Use the engine's 70%"`; `conditionFloorExplanation == "Players below this condition are left out of every match unless you pick them yourself. With the engine's floor, a player with Injury Proneness 15 or over is left out below 75%."`, the two numbers read from `EngineParameters.fm27`.
- [x] **Step 2: Run them to see them fail.** `tools/test_app.sh --filter PlanStateTests`, then `--filter SettingsPresentationTests`.
- [x] **Step 3: Implement.** `planParameters` sets both parameters when a floor is set. `conditionFloorExplanation` becomes a computed static built from the engine's figures. No view changes: the views already show these two strings.
- [x] **Step 4: Run `tools/test_app.sh`.** All pass.
- [x] **Step 5: Draw the pictures** with `CLAUDE.md`'s command and look at Settings, Rest, Fixtures, Match Selection, Scouting and Contracts, light and dark: the Settings button and explanation fit their row at the smallest window; the longer injury-prone sentences wrap and do not clip; the league-points lines appear at full back, wide attacking midfield and central midfield. Run the scroll check. Expected: exit 0.
- [x] **Step 6: Commit.**

---

### Task 7: The notes

**Files:**
- Modify: `docs/notes/engine.md`, `docs/notes/app.md`, `docs/notes/history.md`, `docs/notes/proposed-changes-from-research.md`, `CLAUDE.md`

- [x] **Step 1: `docs/notes/engine.md`.** List its areas with `CLAUDE.md`'s `grep` and change only the lines for: Rating profiles (the role share, `labEmphasis`, what the scoring of Studies 38 and 40 gives before and after, from Tasks 1 and 3), Selection (the floor, a player's own floor, the three sentences), Rest (low condition against a player's own floor; the new game-messages line), league points (the table and its two sources), what the engine has built and its test counts, and the tools (`study40` and the three scripts).
- [x] **Step 2: `docs/notes/app.md`.** Settings' sentence; that the owner's floor is the floor for everyone; which pictures were checked for this change.
- [x] **Step 3: `docs/notes/proposed-changes-from-research.md`.** Under "Read again on 3 December 2026", say that P16, P17 and P21 are built, by this plan.
- [x] **Step 4: `CLAUDE.md`.** One line for this design and plan after "Retraining by choice"; the engine's and the app's test counts; the `tools/lab_scoring/` line gains Study 40's command and scripts; the sentence about Studies 39 and 40 ("running at 08:00 that day", "not started then") says both are final and built.
- [x] **Step 5: `docs/notes/history.md`.** The entry: what the owner asked, the four decisions and this design's calls, and a place for what the comparison showed (Task 8 fills it).
- [x] **Step 6: Commit.**

---

### Task 8: The comparison, the owner's word, the full runs and the install

**Files:**
- Create, in the scratchpad only: `after/select.txt`, `after/plan.txt`, `after/advise.txt`, `after/own-squad.txt`
- Delete: the throwaway test; `own-state/`; `study40/` and the other scratchpad output
- Modify: this plan (its closing sections), `docs/notes/history.md` (what the comparison showed)

- [x] **Step 1: The "after" side.** Repeat Task 1's Steps 7 and 8 into `after/`.
- [x] **Step 2: Compare,** for the captured squad and the owner's:
  - every eleven that changed, with who came in and out and the ratings behind it;
  - the ten ratings that rose most and the ten that fell most, and how far the squad's mean rating moved;
  - every player now pickable between 70% and 85% condition, every one the injury-prone floor leaves out, and whether the owner's saved settings hold a floor of his own (if they do, say that nobody's floor moves until he presses "Use the engine's 70%");
  - every change in Rest's list;
  - every league-points line that appeared, and the strikers' lines before and after.
- [x] **Step 3: Show the owner and stop.** The comparison in plain words, largest changes first, with Task 1's find-and-report and the two studies' before and after figures. No figure or name from his squad is written into the repository. Nothing is installed until he says so.
- [x] **Step 4: The full runs.** `cd LineupEngine && swift test`; `tools/test_app.sh`; `cd LineupApp && swift test` in the background (eight to twelve minutes). All pass with no warnings.
- [x] **Step 5: Remove the throwaway test and the copies.** `git status --short` prints nothing but this task's edits.
- [x] **Step 6: Install, on the owner's word.** `tools/build_app.sh` from the repository root. In the running app, look at Settings, the elevens, Rest, Scouting and Contracts, and say what was not checked.
- [x] **Step 7: Close the plan.** Write "What the build showed on the captured squad and the owner's", "What changed during the build" and "Limits and small faults left" below, and fill the history entry. Commit.
- [x] **Step 8: Push.** Look at every unpushed commit, not only the files at the head, for anything from the owner's save or the lab's runs. Then `git push origin fm27-native` and `git fetch . fm27-native:main && git push origin main`.

---

## What the build showed on the captured squad and the owner's

- **The scoring.** On Study 40 the whole rating predicted at 1.037 (SE 0.028) with a share of 0.03422 before and at 0.973 (SE 0.024) with 0.03850 after, inside the check's range. On Study 38, which had no part in choosing the cells, the standard profile went from 0.746 (SE 0.050) with 0.01047 to 0.920 (SE 0.058) with 0.01139.
- **The captured squad.**
  - The first eleven changes at three slots: Canice Carroll is a first-choice centre-back and Ludwig Francillette is not in it; Dejan Tetek and Josh Ashby are the defensive midfielders; Ellis Brown starts at left attacking midfield in `select`.
  - Each centre-back slot has two who count as cover, and neither is thin. Scouting's depth needs move to the two defensive midfield slots and left back, the next best 4.4% to 6.4% under the first choice (they were at the centre-back slots and left back, 8.4% to 18.0% under).
  - The five U21 players at 76 to 82% condition are no longer left out or listed by Rest, so the plain sample's Rest list holds only the two regulars to watch.
  - The plan's high fixture is no longer the strongest eleven by the sum of full-fitness ratings: the low fixture before it totals 0.3 more, because a player the high fixture leaves out for his projected sharpness starts the low one.
- **The owner's squad** (from his saved state through the throwaway test; no name of his is written here).
  - His settings hold no floor of his own, so the new floors apply.
  - The first eleven is the same eleven; the second changes at three slots.
  - Between two and five picks change in each of the five planned fixtures. In one, with a centre-back banned and a right back injured, a defender moves to his natural side and a striker with a position rating of 1 at centre-back starts there.
  - No pick is under 85% condition, nobody is left out for either floor, and Rest lists one player fewer (he was at 83%).
  - Individual training advice changes for 24 of the 56 players he had marked as set, mostly wide players' roles; they reappear on the Individual tab.
  - Player Removal changes for three players, none a sale, a release or a termination. No slot becomes thin.
  - Contracts: all 34 rows have a league-points figure where 24 said "not measured"; figures against a striker roughly halve; his first-choice goalkeeper moves from not recommended to recommended, through `ratingAbilityOffset`.
- **The owner's word (3 December 2026):** `ratingAbilityOffset` at 90, by its rule (offered: hold at 70); install and push.
- **Installed** on 3 December 2026. The bundle carries the new profile. The running app's window was not looked at by this tool.

## What changed during the build

- **`ratingAbilityOffset` was fitted again, 70 to 90.** Its own test holds it within 10 of the captured squads' fit, which moved from a = 54.4, b = 0.805 (R² 0.85) to a = 61.0, b = 0.686 (R² 0.72) when the role score's share fell. The plan had not foreseen it; the owner chose 90 when shown.
- **Tasks 2 and 3 landed as one commit,** and the app's pinned sample figures were brought up once, in Task 6. Every one of them moved again with each engine task, so the app's suite was red between the rating commit and Task 6's; the engine's was green at every commit.
- **The floor is read only for a player whom injury, a loan or a ban has not already ruled out.** Reading it first made a squad wholly out on loan, whose test players carry no Injury Proneness, an error.
- **The tests of the floor use a cover at 4 throughout and a control selector with no floor.** At 69% the first choice's cut rating is already below a cover at 8, so the floor would have changed nothing.
- **The app's samples were re-tuned,** which the plan had not foreseen: nobody in the captured squads is below 70% condition. The captured squads stay as captured; the Rest samples make the U21 15 points more tired, one of them prone to injury; the contracts sample has a new renew-anyway player, a first choice made 34 so he is still not recommended, and a new stalled young player; the young players sample raises one potential; the scouting sample's starter is natural at central attacking midfield.
- **Pictures added:** `rest-levels-tall-*`, `rest-levels-small-tall-*`, and after the review `match-floor-*` and `match-floor-small-*` from a new sample with a first choice prone to injury and tired.
- **Two tests were loosened to follow a figure:** the captured plan's strength check exempts the first fixture (above), and a player rejected for one match may start the next at any slot (rested, he now starts it at another).
- **The gain test for the wide attacking midfielders' Stamina** asserts between 1.9 and 2.17 times, not more than twice: 1.5 over 0.69 is 2.17 times the weight before the position's weights are divided by their larger sum.
- **Not added:** the plan's test that the other profiles keep their shares, which the suite already holds.

**Find and report (the design's section 12), as found before anything changed:**

- **Numbers in rating points.** `ratingAbilityOffset` (above); `omissionReasonMinimumLoss`, 1.0 rating point, below which an adjustment is not named as the reason a player was left out (the scale moved by under 2%, so it does as it did); `savingCostCeiling`, 1,000, far from binding; `emptyRoleScore`, whose effect shrinks with the share. Depth's "next best, 6.7 lower" and the tiers' advantage are rating points with no fixed line.
- **Shares of a rating** (`depthCoverShare`, `retrainingMinimumShare`, `markedlyLowerShare`, Removal's weakest share, the candidate and contract margins, the match-day multipliers) follow by themselves. `scoutingWeakShare` (0.95) was set from the spread of first choices on the captured squad: it marks no slot weak there now, where it marked one.
- **One player under two roles.** Nothing rates a player under a role the tactic does not use. Through the blended rating: who stands in which of two slots at one position; individual training advice, where each attribute's worth is the rating with it one higher less the rating as it is, so the position's weights now drive which role and focus are advised (on the owner's squad, 24 of 56); the retraining table's columns; and the best-slot picks in Removal, Development, Scouting, Contracts and the renewal worth.
- **Ratings in the app's saved state:** none. Saved choices that came from ratings are individual training marks (compared with fresh advice, above), planned and confirmed elevens (ids only) and retraining choices.

## After the review

One fresh reviewer read the whole range, read-only. No critical finding; all five points of the Review Focus held.

- **Acted on:** the comparison for the owner gained Contracts' lists, Player Removal's actions, Depth and Scouting's needs on his squad, and the offset was put to him as a choice; a sample and two pictures show the longest new sentence on Match Selection ("Left out: projected condition 67% is below the 75% floor for Injury Proneness 15 or over", two lines at the smallest window); four wrong statements this work wrote were corrected (a doc comment above the wrong type, a stale example, a script's note, run times recorded from a busy Mac).
- **Left:** the two in the next section.

## Limits and small faults left

- **A striker can start at centre-back.** With a position rating costing what the lab measured (2 December 2026) and the rating now nearly all position score, a quick, tall striker rated 1 at centre-back out-rates a full back played out of position. The lab's swaps support a small cost; the owner saw the case on his own squad before the install.
- **Individual training advice follows the position's weights,** not the tactic's role, since it is worked out from the rating. Whether that is what the owner wants from that tab is his to say.
- **The injured first choice with no Injury Proneness** would be an error in the saving rule, which clears the injury before it asks. An import always carries the attribute.
- **Not seen:** the selector's own left-out line for a condition as imported with the injury-prone clause (every sample's next match is a day after its import); Scouting's league-points lines in a picture; anything in the running app's window.
- **The figures for league points are for 38 matches** and are not scaled to the league's length.
- **`EngineParameters` is exactly 1,024 bytes.** The next parameter fails the size test unless one is folded into another.
- **The suites ran slowly on the day** (the engine's in about three minutes, the app's script in about two, the unoptimized run in half an hour) while other work was using the Mac. `CLAUDE.md` keeps the earlier figures; they should be timed again on a quiet machine.
- **The lab's two findings misstated the app when this plan closed, and were corrected in the lab the same day** (3 December 2026, its commit f0e33b4, with the study pages and the index). Its finding for Study 40 now compares the emphasis on the app's footing, dividing by the position's level and setting the full backs against D (L) and D (R): the striker and the full backs agree with the app, and what differs is the four cells this plan set. Its finding for Study 39 now reads `restLimitRules` as jadedness limits and puts the injury-prone step on the condition floor.
- The design's section 13 lists the limits known before the build.

---

## Appendix A: the throwaway program that rates Study 40 (for Task 1, Step 1)

Written on 3 December 2026 in the design session's scratchpad and run there; its output gave the spec's figures. It is a whole `main.swift`. In the kept tool its body becomes the `study40` mode, sharing `labPosition`, `labAttribute` and `curveValue` with the Study 38 code.

```swift
import Foundation
import LineupEngine

// Throwaway: rates every configuration of FM27 Match Lab's Study 40 with the app's standard profile.
//   s40 <lab run folder> <out folder>
struct Squads: Decodable {
    struct PhaseSlot: Decodable { let position: String; let role: String }
    struct Slot: Decodable { let place: Int; let group: String; let in_possession: PhaseSlot; let out_of_possession: PhaseSlot }
    struct Man: Decodable {
        let number: Int; let starts: Bool; let slot: Int?
        let attributes: [String: Double]; let personality: [String: Double]; let ratings: [String: Int]
        let weaker_foot: String; let age: Int; let current_ability: Int
    }
    struct Match: Decodable { let match: Int; let slots: [Slot]; let players: [Man] }
    let matches: [Match]
}
let labPosition: [String: Position] = [
    "GK": .goalkeeper, "DL": .defenderLeft, "DC": .defenderCentral, "DCL": .defenderCentral, "DCR": .defenderCentral,
    "DR": .defenderRight, "WBL": .wingBackLeft, "WBR": .wingBackRight, "DM": .defensiveMidfielder,
    "DMC": .defensiveMidfielder, "DML": .defensiveMidfielder, "DMR": .defensiveMidfielder,
    "ML": .midfielderLeft, "MC": .midfielderCentral, "MCL": .midfielderCentral, "MCR": .midfielderCentral,
    "MR": .midfielderRight, "AML": .attackingMidLeft, "AMC": .attackingMidCentral, "AMCL": .attackingMidCentral,
    "AMCR": .attackingMidCentral, "AMR": .attackingMidRight, "ST": .striker, "STL": .striker, "STR": .striker, "STC": .striker,
]
let labAttribute: [String: Attribute] = [
    "Crossing": .crossing, "Dribbling": .dribbling, "Finishing": .finishing, "Heading": .heading, "LongShots": .longShots,
    "Marking": .marking, "OffTheBall": .offTheBall, "Passing": .passing, "PenaltyTaking": .penaltyTaking,
    "Tackling": .tackling, "Vision": .vision, "Handling": .handling, "AerialReach": .aerialReach,
    "CommandOfArea": .commandOfArea, "Communication": .communication, "Kicking": .kicking, "Throwing": .throwing,
    "Anticipation": .anticipation, "Decisions": .decisions, "OneOnOnes": .oneOnOnes, "Positioning": .positioning,
    "Reflexes": .reflexes, "FirstTouch": .firstTouch, "Technique": .technique, "LeftFoot": .leftFoot,
    "RightFoot": .rightFoot, "Flair": .flair, "Corners": .corners, "Teamwork": .teamwork, "WorkRate": .workRate,
    "LongThrows": .longThrows, "Eccentricity": .eccentricity, "RushingOut": .rushingOutTendency,
    "TendencyToPunch": .punchingTendency, "Acceleration": .acceleration, "FreeKickTaking": .freeKickTaking,
    "Strength": .strength, "Stamina": .stamina, "Pace": .pace, "JumpingReach": .jumpingReach, "Leadership": .leadership,
    "Dirtiness": .dirtiness, "Balance": .balance, "Bravery": .bravery, "Consistency": .consistency,
    "Aggression": .aggression, "Agility": .agility, "ImportantMatches": .importantMatches,
    "InjuryProneness": .injuryProneness, "Versatility": .versatility, "NaturalFitness": .naturalFitness,
    "Determination": .determination, "Composure": .composure, "Concentration": .concentration,
    "Adaptability": .adaptability, "Ambition": .ambition, "Loyalty": .loyalty, "Pressure": .pressure,
    "Professionalism": .professionalism, "Sportsmanship": .sportsmanship, "Temperament": .temperament,
    "Controversy": .controversy,
]
func curveValue(_ curve: [CurvePoint], at x: Double) -> Double {
    let points = curve.sorted { $0.x < $1.x }
    guard let first = points.first, let last = points.last else { return 1 }
    if x <= first.x { return first.factor }
    if x >= last.x { return last.factor }
    for (low, high) in zip(points, points.dropFirst()) where x <= high.x {
        return low.factor + (high.factor - low.factor) * (x - low.x) / (high.x - low.x)
    }
    return last.factor
}

let lab = CommandLine.arguments[1], out = CommandLine.arguments[2]
let squads = try JSONDecoder().decode(Squads.self, from: Data(contentsOf: URL(fileURLWithPath: lab + "/squads.json")))
let catalog = try RoleCatalog.fm27()
let parameters = EngineParameters.fm27
let standard = try RatingProfile.standard()
let engine = RatingEngine(profile: standard, parameters: parameters, configuration: .fm27)
var fallbacks = Set<String>()

@MainActor func role(_ name: String, _ phase: Phase, _ position: Position) throws -> Role {
    let fixed = name.replacingOccurrences(of: "Box-to-Box", with: "Box-To-Box")
    if let found = try? catalog.role(named: fixed, phase: phase, at: position) { return found }
    if let found = catalog.allRoles.first(where: { $0.name == fixed && $0.phase == phase }) {
        fallbacks.insert("\(name) \(phase.rawValue) at \(position.rawValue): taken from another position"); return found
    }
    if let found = catalog.allRoles.first(where: { $0.name == fixed }) {
        fallbacks.insert("\(name) \(phase.rawValue) at \(position.rawValue): taken from the other phase"); return found
    }
    throw CatalogError.unknownRole(name: name, phase: phase, position: position)
}

@MainActor func baseAttributes(_ man: Squads.Man) -> [Attribute: Int] {
    var attributes: [Attribute: Int] = [:]
    for (name, value) in man.attributes {
        guard let attribute = labAttribute[name] else { fatalError("unknown attribute \(name)") }
        attributes[attribute] = Int(value.rounded())
    }
    for (name, value) in man.personality {
        guard let attribute = labAttribute[name.prefix(1).uppercased() + name.dropFirst()] else { fatalError("unknown personality \(name)") }
        attributes[attribute] = Int(value.rounded())
    }
    if attributes[.controversy] == nil { attributes[.controversy] = 10 }
    return attributes
}
@MainActor func player(_ man: Squads.Man, _ attributes: [Attribute: Int]) -> Player {
    var familiarity: [Position: Int] = [:]
    for (name, rating) in man.ratings { familiarity[labPosition[name]!] = rating }
    return Player(id: PlayerID(key: "n\(man.number)"), name: "n\(man.number)", squad: .firstTeam, age: man.age, positionsText: "",
                  currentAbility: man.current_ability, potentialAbility: man.current_ability, attributes: attributes,
                  familiarity: familiarity, condition: 1, sharpness: 1, jadedness: 0, isInjured: false, isBanned: false,
                  club: nil, loanedTo: nil, contractType: .fullTime, monthsLeft: nil, wagePerWeek: 0, askingPrice: nil,
                  nationalities: [], extras: [:])
}

// The base attributes the standard profile weighs, in a fixed order.
let weighed: [Attribute] = Array(Set(standard.tables.positionWeights.filter { $0.key != .goalkeeper }.flatMap { $0.value.keys }))
    .sorted { $0.rawValue < $1.rawValue }
let perSlot = 2 * weighed.count + 6

struct Prepared {
    let men: [Int: Squads.Man]          // by slot place
    let base: [Int: [Attribute: Int]]
    let assignments: [Int: SlotAssignment]
    let baseline: [Int: SlotRating]
}
var prepared: [Int: Prepared] = [:]
var matchesOut: [[String: Any]] = []
for match in squads.matches {
    var assignments: [Int: SlotAssignment] = [:], men: [Int: Squads.Man] = [:], base: [Int: [Attribute: Int]] = [:]
    var baseline: [Int: SlotRating] = [:]
    var slotsOut: [[String: Any]] = []
    for man in match.players { guard man.starts, let s = man.slot else { continue }; men[s] = man; base[s] = baseAttributes(man) }
    for slot in match.slots {
        let ip = labPosition[slot.in_possession.position]!, oop = labPosition[slot.out_of_possession.position]!
        let a = SlotAssignment(
            slot: SlotID.allCases.first { $0.position == ip }!, ipPosition: ip,
            ipRole: try role(slot.in_possession.role, .inPossession, ip),
            oopSlot: SlotID.allCases.first { $0.position == oop }!, oopPosition: oop,
            oopRole: try role(slot.out_of_possession.role, .outOfPossession, oop))
        assignments[slot.place] = a
        let man = men[slot.place]!
        let r = try engine.rating(for: player(man, base[slot.place]!), in: a)
        baseline[slot.place] = r
        var lowered = base[slot.place]!
        for (k, v) in lowered where k != .leftFoot && k != .rightFoot { lowered[k] = max(1, v - 1) }
        let low = try engine.rating(for: player(man, lowered), in: a)
        slotsOut.append([
            "place": slot.place, "group": slot.group, "ip": ip.rawValue, "oop": oop.rawValue, "ipWeight": r.ipWeight,
            "value": r.value, "lowered": low.value, "ipRole": slot.in_possession.role, "oopRole": slot.out_of_possession.role,
            "ipFam": r.inPossession.familiarityFactor, "oopFam": r.outOfPossession.familiarityFactor,
            "levels": Dictionary(uniqueKeysWithValues: weighed.map { ($0.rawValue, base[slot.place]![$0]!) }),
        ])
    }
    prepared[match.match] = Prepared(men: men, base: base, assignments: assignments, baseline: baseline)
    matchesOut.append(["match": match.match, "slots": slotsOut])
}

var positionWeights: [String: [String: Double]] = [:]
for (position, table) in standard.tables.positionWeights {
    positionWeights[position.rawValue] = Dictionary(uniqueKeysWithValues: table.map { ($0.key.rawValue, $0.value) })
}
var footWeights: [String: Double] = [:]
for (position, weight) in standard.weakerFootWeights { footWeights[position.rawValue] = weight }
var curves: [String: [Double]] = [:]
for a in weighed { curves[a.rawValue] = (1...20).map { standard.scaled($0, for: a) } }

let text = try String(contentsOf: URL(fileURLWithPath: lab + "/configs.jsonl"), encoding: .utf8)
var floats: [Float] = []
var count = 0
for line in text.split(separator: "\n") {
    guard let c = try JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any] else { continue }
    let k = c["match"] as! Int, p = prepared[k]!
    let changes = c["changes"] as! [String: [String: Any]]
    func num(_ key: String) -> Float { Float((c[key] as! NSNumber).doubleValue) }
    var row: [Float] = [Float(k), num("xPts"), num("xGF"), num("xGA"), num("GF"), num("GA")]
    var gk: Float = 0
    var slotRows: [Float] = []
    for place in 0...10 {
        let man = p.men[place]!
        var attributes = p.base[place]!
        for (name, raw) in changes[String(place)] ?? [:] {
            let delta = (raw as! NSNumber).intValue
            if name == "WeakerFoot" {
                let foot: Attribute = man.weaker_foot == "left" ? .leftFoot : .rightFoot
                attributes[foot] = min(20, max(1, attributes[foot]! + delta)); continue
            }
            guard let attribute = labAttribute[name] else { fatalError("unknown change \(name)") }
            attributes[attribute] = min(20, max(1, attributes[attribute]! + delta))
        }
        let r = try engine.rating(for: player(man, attributes), in: p.assignments[place]!), b = p.baseline[place]!
        if place == 0 { gk = Float(r.value - b.value); continue }
        let old = p.base[place]!
        for a in weighed { slotRows.append(Float(standard.scaled(attributes[a]!, for: a) - standard.scaled(old[a]!, for: a))) }
        for a in weighed { slotRows.append(Float(attributes[a]! - old[a]!)) }
        let weaker = { (t: [Attribute: Int]) in Double(min(t[.leftFoot]!, t[.rightFoot]!)) }
        slotRows.append(Float(curveValue(standard.weakerFootCurve, at: weaker(attributes)) - curveValue(standard.weakerFootCurve, at: weaker(old))))
        slotRows.append(Float(r.inPossession.roleScore - b.inPossession.roleScore))
        slotRows.append(Float(r.outOfPossession.roleScore - b.outOfPossession.roleScore))
        slotRows.append(Float(r.inPossession.positionScore - b.inPossession.positionScore))
        slotRows.append(Float(r.outOfPossession.positionScore - b.outOfPossession.positionScore))
        slotRows.append(Float(r.value - b.value))
    }
    row.append(gk); row += slotRows
    floats += row
    count += 1
}
floats.withUnsafeBufferPointer { try! Data(buffer: $0).write(to: URL(fileURLWithPath: out + "/rows.f32")) }
let header: [String: Any] = [
    "weighed": weighed.map(\.rawValue), "perSlot": perSlot, "rowLength": 7 + 10 * perSlot, "rows": count,
    "positionShare": standard.positionShare.value, "roleShare": standard.roleShare.value,
    "positionWeights": positionWeights, "footWeights": footWeights, "curves": curves,
    "fallbacks": fallbacks.sorted(), "matches": matchesOut,
]
try JSONSerialization.data(withJSONObject: header, options: [.sortedKeys]).write(to: URL(fileURLWithPath: out + "/header.json"))
print("wrote \(count) rows; role fallbacks: \(fallbacks.sorted())")
```

## Appendix B: `tools/lab_scoring/fit40.py`

```python
"""Sets the app's rating against the results of FM27 Match Lab's Study 40 (attribute values in the saved tactic).

    python3 fit40.py <the folder lab-scoring study40 wrote>

Each configuration's change in rating is turned into expected points a game (rating points x 0.0338 / the rating points
one attribute point is worth in that match) and the result is fitted on it with a constant for each saved match. A
slope of 1 means the rating is right in size. Needs numpy. Writes derived.npz beside the rows.
"""
import json, sys
import numpy as np
D = sys.argv[1].rstrip('/') + '/'
H = json.load(open(D + 'header.json'))
A = H['weighed']; nA = len(A); PER = H['perSlot']; RL = H['rowLength']
R = np.fromfile(D + 'rows.f32', dtype=np.float32).reshape(-1, RL).astype(np.float64)
n = len(R); ks = R[:, 0].astype(int); xpts = R[:, 1]; xgf = R[:, 2]; xga = R[:, 3]; gf = R[:, 4]; ga = R[:, 5]; gk = R[:, 6]
pts = np.where(gf > ga, 3.0, np.where(gf == ga, 1.0, 0.0))
B = R[:, 7:].reshape(n, 10, PER)
S = B[:, :, :nA]; L = B[:, :, nA:2 * nA]; foot = B[:, :, 2 * nA]; rIP = B[:, :, 2 * nA + 1]; rOOP = B[:, :, 2 * nA + 2]
pIP = B[:, :, 2 * nA + 3]; pOOP = B[:, :, 2 * nA + 4]; val = B[:, :, 2 * nA + 5]
POINT = 0.0338
M = {m['match']: {s['place']: s for s in m['slots']} for m in H['matches']}
d = {k: np.mean([s['value'] - s['lowered'] for p, s in sl.items() if p]) for k, sl in M.items()}
print('rows', n, '; weighed attributes', nA)
print('One attribute point = %.2f rating points (%.2f to %.2f by match); mean outfield rating %.1f'
      % (np.mean(list(d.values())), min(d.values()), max(d.values()), np.mean([s['value'] for sl in M.values() for p, s in sl.items() if p])))
sc = np.array([POINT / d[k] for k in ks])
w = np.array([[M[k][j]['ipWeight'] for j in range(1, 11)] for k in ks])
ipPos = np.array([[M[k][j]['ip'] for j in range(1, 11)] for k in ks]); oopPos = np.array([[M[k][j]['oop'] for j in range(1, 11)] for k in ks])
grp = np.array([[M[k][j]['group'] for j in range(1, 11)] for k in ks])
PW, FW = H['positionWeights'], H['footWeights']
POS = sorted(p for p in PW if p != 'GK')

def table(weights, footw):
    """position -> vector over A, and foot weight."""
    return {p: np.array([weights[p].get(a, 0.0) for a in A]) for p in POS}, footw

def posscore(Wt, Fw, X=S):
    """Rebuilt change in the blended position score for each config and slot."""
    out = np.zeros((n, 10))
    for p in POS:
        for which, mask_w in ((ipPos, w), (oopPos, 1 - w)):
            m = which == p
            if not m.any(): continue
            sc_ = 100 * (X @ Wt[p] + Fw[p] * foot)
            out += np.where(m, 2 * mask_w * sc_, 0.0)
    return out

Wapp, Fapp = table(PW, FW)
rebuilt = posscore(Wapp, Fapp); engine = 2 * (w * pIP + (1 - w) * pOOP)
print('rebuild check: max |rebuilt - engine| position score = %.5f' % np.abs(rebuilt - engine).max())
role = 2 * (w * rIP + (1 - w) * rOOP)

def demean(X, y):
    X = X.copy(); y = y.copy()
    for k in np.unique(ks):
        s = ks == k; X[s] -= X[s].mean(0); y[s] -= y[s].mean()
    return X, y

def fit(cols, y=xpts, label=None, names=None):
    X = np.column_stack(cols); X, yy = demean(X, y)
    b = np.linalg.lstsq(X, yy, rcond=None)[0]; e = yy - X @ b; df = n - X.shape[1] - len(np.unique(ks))
    cov = (e @ e / df) * np.linalg.pinv(X.T @ X); se = np.sqrt(np.diag(cov)); r2 = 1 - e @ e / (yy @ yy)
    if label: print('%-58s share %.5f  ' % (label, r2) + '  '.join('%s%+.3f (%.3f)' % ((nm + ' ') if names else '', bi, si) for nm, bi, si in zip(names or [''] * len(b), b, se)))
    return b, se, r2, cov

tot = lambda x: (x.sum(1)) * sc
PS, RS = H['positionShare'], H['roleShare']
print('\nxPts on the app\'s rating (slope 1 = right in size; share = share of variance within a match):')
fit([tot(val)], label='the whole rating as the app gives it')
fit([tot(PS * engine + RS * role)], label='position 0.70 + role 0.30 (no familiarity)')
fit([tot(engine)], label='position score alone')
fit([tot(role)], label='role score alone')
fit([tot(engine), tot(role)], label='position and role, each free', names=['pos', 'role'])
# blind: same weights everywhere = mean of app's tables
base = {a: np.mean([PW[p].get(a, 0) for p in POS]) for a in A}
Wb = {p: np.array([base[a] for a in A]) for p in POS}; Fb = {p: np.mean(list(FW.values())) for p in POS}
blind = posscore(Wb, Fb)
fit([tot(blind)], label='position score with one table for every position')
fit([tot(blind), tot(engine - blind)], label='one table, and what the emphasis adds', names=['blind', 'emphasis'])
fit([tot(blind), tot(engine - blind), tot(role)], label='one table, emphasis, role', names=['blind', 'emphasis', 'role'])
print('\nThe role score\'s share, (1 - s) x position + s x role:')
for s in (0, 0.05, 0.10, 0.15, 0.20, 0.30, 0.40, 0.50, 1.0):
    b, se, r2, _ = fit([tot((1 - s) * engine + s * role)]); print('  s %.2f: slope %.3f (SE %.3f), share %.5f' % (s, b[0], se[0], r2))
b, se, r2, cov = fit([tot(engine), tot(role)]); share = b[1] / (b[0] + b[1]); g = np.array([-b[1] / (b[0] + b[1]) ** 2, b[0] / (b[0] + b[1]) ** 2])
print('  best share: %.3f (SE %.3f)' % (share, float(np.sqrt(g @ cov @ g))))
print('\nBy group (emphasis part and role part beside the one-table score):')
for gname in ['FB', 'CB', 'MC/DM', 'DM', 'DM/MC', 'AMC/MC', 'W', 'ST']:
    m = grp == gname; t = lambda x: (np.where(m, x, 0).sum(1)) * sc
    fit([t(blind), t(engine - blind), t(role)], label=gname, names=['blind', 'emphasis', 'role'])
print('\nGoalkeeper: xPts and real points on the app\'s goalkeeper rating change (rating points)')
fit([gk], label='GK rating, xPts'); fit([gk], y=pts, label='GK rating, real points')
fit([tot(val)], y=pts, label='outfield whole rating, real points')
np.savez(D + 'derived.npz', blind=blind, engine=engine, role=role)

# Ceiling: free value per level for every group x attribute (linear in levels), and in the app's curve space
print('\nCeilings (in-sample and 2-fold out-of-sample share of variance):')
groups = ['FB', 'CB', 'MC/DM', 'DM', 'DM/MC', 'AMC/MC', 'W', 'ST']
def design(X):
    cols = []
    for gname in groups:
        m = (grp == gname)[:, :, None]; cols.append(np.where(m, X, 0).sum(1))
    return np.hstack(cols)
rng = np.random.default_rng(1); half = rng.random(n) < 0.5
def oos(X, y=xpts):
    X, yy = demean(X, y); r = []
    for tr in (half, ~half):
        b = np.linalg.lstsq(X[tr], yy[tr], rcond=None)[0]; e = yy[~tr] - X[~tr] @ b; r.append(1 - e @ e / (yy[~tr] @ yy[~tr]))
    b = np.linalg.lstsq(X, yy, rcond=None)[0]; e = yy - X @ b
    return 1 - e @ e / (yy @ yy), np.mean(r)
for nm, X in (('free value a level, group x attribute (152 terms)', design(L)), ('free value in curve space, group x attribute', design(S)),
              ('free value a level, team (19 terms)', L.sum(1)), ('free value in curve space, team (19 terms)', S.sum(1)),
              ('the app: one slope on the whole rating', tot(val)[:, None]), ('the app: position, role free', np.column_stack([tot(engine), tot(role)])),
              ('one table', tot(blind)[:, None])):
    a, b_ = oos(X); print('  %-52s in %.5f  out %.5f' % (nm, a, b_))
```

## Appendix C: `tools/lab_scoring/cells40.py`

The base weights and the foot's weight are copied from `rating_profile_fm27_four_tactics.json`; they are not changed by this plan.

```python
"""The app's multiplier for each position and attribute, and the best value for each cell the design names.

    python3 cells40.py <the folder lab-scoring study40 wrote>

The best value is found by trying every 0.05 with the role share at 0.05 and the rating taken as it is (slope 1); the
range is where the squared error is within one error variance of the least. Needs numpy. Writes nothing.
"""
import json, sys, copy
import numpy as np
D = sys.argv[1].rstrip('/') + '/'
H = json.load(open(D + 'header.json'))
A = H['weighed']; nA = len(A); PER = H['perSlot']; RL = H['rowLength']
R = np.fromfile(D + 'rows.f32', dtype=np.float32).reshape(-1, RL).astype(np.float64)
n = len(R); ks = R[:, 0].astype(int); xpts = R[:, 1]
B = R[:, 7:].reshape(n, 10, PER)
S = B[:, :, :nA]; foot = B[:, :, 2 * nA]; rIP = B[:, :, 2 * nA + 1]; rOOP = B[:, :, 2 * nA + 2]
M = {m['match']: {s['place']: s for s in m['slots']} for m in H['matches']}
d = {k: np.mean([s['value'] - s['lowered'] for p, s in sl.items() if p]) for k, sl in M.items()}
sc = np.array([0.0338 / d[k] for k in ks])
w = np.array([[M[k][j]['ipWeight'] for j in range(1, 11)] for k in ks])
ipPos = np.array([[M[k][j]['ip'] for j in range(1, 11)] for k in ks]); oopPos = np.array([[M[k][j]['oop'] for j in range(1, 11)] for k in ks])
PW, FW = H['positionWeights'], H['footWeights']
POS = sorted(p for p in PW if p != 'GK')
base = {"Pace": 49.8, "Acceleration": 44.4, "Stamina": 31.5, "Jumping Reach": 25.9, "Anticipation": 20.4, "Pressure": 20.1, "Strength": 15.5, "Concentration": 15.3, "Balance": 13.0, "Work Rate": 11.3, "Dribbling": 9.2, "Finishing": 8.8, "Determination": 7.1, "Long Shots": 6.4, "Agility": 6.1, "Composure": 4.6, "Decisions": 4.3, "Vision": 3.7, "First Touch": 2.2}
key = {a: next(k for k in A if k.lower().replace(' ', '') == a.lower().replace(' ', '')) for a in base}
FOOT = 5.3
mult = {p: {a: (PW[p].get(key[a], 0) / FW[p]) / (base[a] / FOOT) for a in base} for p in POS}
used = sorted(set(ipPos.flatten()) | set(oopPos.flatten())); print('positions in the two tactics:', used)
print("The app's multiplier on each base weight, by position (weight / the foot's weight at the position, over base / the foot's base):")
print('%-8s' % '' + ' '.join('%6s' % a[:6] for a in base))
for p in used: print('%-8s' % p + ' '.join('%6.2f' % mult[p][a] for a in base))
def score(mult):
    out = np.zeros((n, 10))
    for p in used:
        raw = {a: base[a] * mult[p][a] for a in base}; total = sum(raw.values()) + FOOT
        W = np.zeros(nA)
        for a, v in raw.items(): W[A.index(key[a])] = v / total
        sc_ = 100 * (S @ W + FOOT / total * foot)
        for which, mw in ((ipPos, w), (oopPos, 1 - w)):
            out += np.where(which == p, 2 * mw * sc_, 0.0)
    return out
role = 2 * (w * rIP + (1 - w) * rOOP)
yd = xpts.copy()
for k in np.unique(ks): yd[ks == k] -= yd[ks == k].mean()
def sse1(x):
    X = x.sum(1) * sc
    for k in np.unique(ks): X[ks == k] -= X[ks == k].mean()
    e = yd - X; return e @ e          # the rating taken as it is (slope 1)
sig2 = None
def scan(ps, a, m0):
    global sig2
    grid = np.round(np.arange(0.0, 2.55, 0.05), 2); vals = []
    for g in grid:
        m = copy.deepcopy(m0)
        for p in ps: m[p][a] = g
        vals.append(sse1(0.95 * score(m) + 0.05 * role))
    vals = np.array(vals); i = int(vals.argmin())
    if sig2 is None: sig2 = vals.min() / (n - 40)
    inside = grid[vals <= vals.min() + sig2]            # one-SE range: SSE within sigma^2 of the minimum
    return grid[i], inside.min(), inside.max()
cells = [(['AM (L)', 'AM (R)'], 'Stamina'), (['DM'], 'Jumping Reach'), (['M (C)'], 'Jumping Reach'), (['DM', 'M (C)'], 'Jumping Reach'), (['D (C)'], 'Stamina'), (['DM'], 'Acceleration')]
print('Best multiplier for each cell, the others as now, role share 0.05 (range within one SE):')
for ps, a in cells:
    b, lo, hi = scan(ps, a, mult); print('  %-16s %-14s now %s  best %.2f  (%.2f to %.2f)' % ('/'.join(ps), a, '/'.join('%.2f' % mult[p][a] for p in ps), b, lo, hi))
m1 = copy.deepcopy(mult)
for it in range(2):
    for ps, a in [c for c in cells if c[0] != ['DM', 'M (C)']]:
        b, lo, hi = scan(ps, a, m1)
        for p in ps: m1[p][a] = b
        if it == 1: print('  jointly: %-16s %-14s best %.2f (%.2f to %.2f)' % ('/'.join(ps), a, b, lo, hi))
```

## Appendix D: `tools/lab_scoring/worth40.py`

```python
"""League points a 38-match season for one level of each attribute at the app's positions, from Study 40.

    python3 worth40.py <the folder lab-scoring study40 wrote>

Each starter's change in levels counts at a position by the share of his slot the position holds (the rating's phase
weight). Needs numpy. Writes nothing.
"""
import json, sys
import numpy as np
D = sys.argv[1].rstrip('/') + '/'
H = json.load(open(D + 'header.json'))
A = H['weighed']; nA = len(A); PER = H['perSlot']; RL = H['rowLength']
R = np.fromfile(D + 'rows.f32', dtype=np.float32).reshape(-1, RL).astype(np.float64)
n = len(R); ks = R[:, 0].astype(int); xpts = R[:, 1]; gf = R[:, 4]; ga = R[:, 5]
pts = np.where(gf > ga, 3.0, np.where(gf == ga, 1.0, 0.0))
B = R[:, 7:].reshape(n, 10, PER); L = B[:, :, nA:2 * nA]
M = {m['match']: {s['place']: s for s in m['slots']} for m in H['matches']}
w = np.array([[M[k][j]['ipWeight'] for j in range(1, 11)] for k in ks])
ipPos = np.array([[M[k][j]['ip'] for j in range(1, 11)] for k in ks]); oopPos = np.array([[M[k][j]['oop'] for j in range(1, 11)] for k in ks])
tables = {'full back: D (L), D (R)': ['D (L)', 'D (R)'], 'D (C)': ['D (C)'], 'central midfield: DM, M (C)': ['DM', 'M (C)'],
          'AM (L), AM (R)': ['AM (L)', 'AM (R)'], 'AM (C)': ['AM (C)'], 'ST (C)': ['ST (C)']}
cols = []; names = []
for t, ps in tables.items():
    share = sum(np.where(ipPos == p, w, 0) + np.where(oopPos == p, 1 - w, 0) for p in ps)     # n x 10
    cols.append((share[:, :, None] * L).sum(1)); names += [(t, a) for a in A]
X = np.hstack(cols)
for k in np.unique(ks): X[ks == k] -= X[ks == k].mean(0)
def fit(y):
    y = y.copy()
    for k in np.unique(ks): y[ks == k] -= y[ks == k].mean()
    b = np.linalg.lstsq(X, y, rcond=None)[0]; e = y - X @ b
    se = np.sqrt(np.diag((e @ e / (n - X.shape[1] - 19)) * np.linalg.pinv(X.T @ X))); return b * 38, se * 38
bx, sx = fit(xpts); bp, sp = fit(pts)
print('League points a 38-match season for one level, at the app\'s positions (expected points; t in brackets); cells with t >= 2.5, and Finishing in real points:')
for t in tables:
    cells = []; 
    for i, (tt, a) in enumerate(names):
        if tt != t: continue
        if bx[i] / sx[i] >= 2.5: cells.append((bx[i], '%s %.2f (%.1f)' % (a, bx[i], bx[i] / sx[i])))
        if a == 'Finishing': fin = 'Finishing, real points %.2f (SE %.2f)' % (bp[i], sp[i])
    print('  %-30s SE about %.3f: ' % (t, np.mean([sx[i] for i, (tt, a) in enumerate(names) if tt == t])) + ', '.join(c for _, c in sorted(cells, reverse=True)) + ' | ' + fin)
```
