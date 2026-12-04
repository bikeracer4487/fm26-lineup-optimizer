# Save Study Changes and Holiday Note Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The engine projects jadedness, sharpness and training as the owner's save measured, Settings holds the game's table of training by condition band, Studies 44 and 45 are taken in, and the Squad screen says who needs a week's holiday.

**Architecture:** A `TrainingTable` (band to choice) replaces `TrainingIntensity` everywhere one intensity was passed. `FitnessProjection.afterDays` reads each day's band from the condition the player starts it with. Starters of a match played on the plan's first day start the projection as having just played. The holiday note is `Rest.advice` alone, worked out in `LineupAppCore`, with its words in `AdvisorText`.

**Tech Stack:** Swift 6, macOS 26, Swift Testing, SwiftUI; Python 3 for the study's fits.

**Spec:** `docs/superpowers/specs/2026-12-03-fm27-save-study-changes-and-holiday-note-design.md`. Read it, `CLAUDE.md` and `docs/notes/engine.md` ("Planning", "Advisors", "Jadedness trend") before any task.

## Global Constraints

- Branch `fm27-native`. Commit messages say why and end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- No build warnings. Every rule gets a test where it changes an outcome and one where it does not.
- Every tunable number lives in `EngineParameters` with an evidence label and a source. A figure from the save is `.fm27Measured` with a source that names "the owner's save" and `docs/Research/fm27-training-and-recovery-in-the-save.md`.
- `EngineParameters` stays under 1 KB (its test).
- Every word the owner reads is the engine's (`AdvisorText`). Every colour, font and measure comes from `Theme`. No lazy stack holds a screen's rows.
- Nothing from the owner's save is committed. Tests use the captures and made-up players.
- The port check (`RatingReferenceTests`) must pass unchanged.
- Tasks 1 to 9 are built and checked before the install. Task 10's install waits for the owner to see the comparison.

## Review Focus

1. **A settings file saved before this change** (it has `trainingIntensity` and no `training`): it reads with the owner's table, and the next save writes `training` only. Task 1's `anOldSettingsFileReadsWithTheOwnersTable`.
2. **A player whose condition crosses a band line during a projection:** each day takes the band of the condition he starts that day with, not the band he began the walk in. Task 2's `theBandIsReadEachDay`.
3. **A confirmed lineup dated the plan's first day whose squad still awaits an import:** its starters are `played` (they take the match in the projection), not "played today"; only a lineup whose import already holds it marks its starters as having just played. Task 3's `aMatchStillAwaitingItsImportIsPlayedNotJustPlayed`.
4. **Rest cannot be worked out** (parameters with problems, a player without Stamina): the holiday note and the tags show nothing, and the Squad screen still opens. Task 6's `noHolidayNoteWhenRestCannotBeWorkedOut`.
5. **A player at the holiday level who is filtered out of the table** (the table shows the U18s, he is first team): the note still names him. Task 6's `theNoteNamesEverySquad`.

---

### Task 1: The training table and the band lines

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Planner/PlanInputs.swift` (replace `TrainingIntensity`; `PlanSettings.training`)
- Create: `LineupEngine/Sources/LineupEngine/Planner/TrainingTable.swift`
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift` (`conditionBandLines`)
- Modify: `LineupEngine/Sources/LineupEngine/Selection/FitnessModel.swift` (`problems`)
- Test: `LineupEngine/Tests/LineupEngineTests/TrainingTableTests.swift` (new), `PlanInputsTests.swift`

**Interfaces:**
- Produces:
  ```swift
  public enum ConditionBand: String, Codable, CaseIterable, Sendable { case veryPoor, poor, fair, good, excellent }
  public enum TrainingChoice: String, Codable, CaseIterable, Sendable { case none, half, normal, double }
  public struct TrainingTable: Equatable, Codable, Sendable {
      public var choices: [ConditionBand: TrainingChoice]       // every band; Codable as an object keyed by band
      public init(_ choices: [ConditionBand: TrainingChoice])
      public subscript(band: ConditionBand) -> TrainingChoice    // precondition: every band present
      /// The owner's own: none at very poor, poor and fair; normal at good; double at excellent.
      public static let standard: TrainingTable
  }
  public struct ConditionBandLines: Equatable, Sendable { public var poor, fair, good, excellent: Double
      public func band(at condition: Double) -> ConditionBand }  // a line belongs to the band above it
  // EngineParameters
  public var conditionBandLines: Parameter<ConditionBandLines>   // poor 0.55, fair 0.655, good 0.757, excellent 0.860
  // PlanSettings: `trainingIntensity` is replaced by
  public var training: TrainingTable                             // init default .standard
  ```
- `conditionBandLines` is `.fm27Measured`, source: the owner's save, the hearts against the stored condition at five refreshes, about 60 players, no overlap; the poor line 0.55 is this tool's guess, no heart below poor having been read.
- `FitnessModel.problems` adds: the four lines strictly increasing within (0, 1), and every band in a table's `choices` (checked where a table is handed in: Task 2).
- `PlanSettings` decoding: `training` when present; else, when `trainingIntensity` is present, `.standard` (the owner's table; design section 8); every other key as now. Encoding writes `training` and never `trainingIntensity`.

- [ ] **Step 1: Write the failing tests.** `TrainingTableTests`: `theStandardTableIsTheOwners` (none, none, none, normal, double); `bandsAreReadAgainstTheLines` (0.54 → veryPoor, 0.55 → poor, 0.655 → fair, 0.756 → fair, 0.757 → good, 0.86 → excellent, 1.0 → excellent); `aTableComesBackAsItWent` (encode, decode, equal; JSON keys are the band names); `linesOutOfOrderAreAProblem` (fair 0.80 above good 0.757 → `FitnessModel.problems` names `conditionBandLines`) and `theStandardLinesHaveNoProblem`. `PlanInputsTests`: `anOldSettingsFileReadsWithTheOwnersTable` (JSON with `"trainingIntensity": "low"` and no `training` decodes with `.standard`, and encodes without `trainingIntensity`); `aSettingsFileWithATableKeepsIt`.
- [ ] **Step 2: Run** `cd LineupEngine && swift test --filter 'TrainingTableTests|PlanInputsTests'`. Expected: FAIL to compile.
- [ ] **Step 3: Implement** the types, the parameter and the decoding. Leave `TrainingIntensity` in place for now if callers still need it to compile; Task 2 removes it.
- [ ] **Step 4: Run** the filter. Expected: PASS.
- [ ] **Step 5: Commit** (`Add the game's training table by condition band`).

### Task 2: The projection by band, and the jadedness figures

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Planner/FitnessProjection.swift`, `Planner.swift`, `RestBeforeLine.swift`, `SavingPlayers.swift`, `LineupEngine/Sources/LineupEngine/Advisors/Rest.swift`, `Advisors.swift`, `Selection/FitnessModel.swift`, `Parameters/EngineParameters.swift`, `Sources/lineup-cli/main.swift`, `Sources/lineup-cli/Report.swift`
- Modify: every test that names `TrainingIntensity`, `trainingIntensityRecovery` or `jadednessRecoveryPerDay` (`RestTests`, `EngineParametersTests`, `PlanInputsTests`, `SavingPlayersTests`, `FitnessProjectionTests`, `PlannerTests`, `EndToEndTests`, `AdvisorTextSettingsTests`)

**Interfaces:**
- Consumes: Task 1.
- Produces:
  ```swift
  // EngineParameters: removed `jadednessRecoveryPerDay`, `trainingIntensityRecovery`; added
  public var jadednessRecoveryByChoice: Parameter<[TrainingChoice: Double]>  // none 13, half 9.9, normal 6.7, double 4.4
  public var jadednessRecoveryAfterMatch: Parameter<Double>                   // 8
  // conditionRecoveryPerDay's factors × 0.8: 0.0992 at 0.70, 0.06504 at 0.80, 0.022 at 0.90, 0 at 1.00
  // FitnessProjection
  public static func afterDays(_ days: Int, _ fitness: ProjectedFitness, player: Player, training: TrainingTable,
                               rates: JadednessRates? = nil, parameters: EngineParameters) throws -> ProjectedFitness
  /// One night's jadedness: his drift with rates; else `jadednessRecoveryAfterMatch` when `afterMatch`, else the day's
  /// choice's figure. Within the floor and the ceiling.
  public static func jadednessAfterNight(_ jadedness: Double, choice: TrainingChoice, afterMatch: Bool,
                                         rates: JadednessRates?, parameters: EngineParameters) -> Double
  // Every caller's `intensity: TrainingIntensity` becomes `training: TrainingTable` (AdvisorsRequest.training,
  // Rest.advice(..., training:), Planner, SavingPlayers, RestBeforeLine). `TrainingIntensity` is removed.
  ```
- `jadednessRecoveryByChoice` is `.fm27Measured`, source: the owner's save, a day with no match: none −13 (6 rows), normal −6.7 (40), double −4.4 (631); Half is midway between none and normal, this tool's estimate. `jadednessRecoveryAfterMatch`: the night after a match −8 (93 rows). `conditionRecoveryPerDay`: `.fm27Measured`, source: the FM26 curve × 0.8 (the factor the owner's "high" setting applied), off by 0.0 a day on average over 696 days of the owner's save.
- **`afterDays`, each night:** the day's choice is `training[parameters.conditionBandLines.value.band(at: start.condition)]`; condition recovers by the curve × Natural Fitness's scale × `conditionRecoveryByJadedness` (no intensity scale any more); sharpness as now; jadedness by `jadednessAfterNight(start.jadedness, choice:, afterMatch: start.daysSinceMatch == 0, ...)`.
- **`RestBeforeLine`** walks `afterDays` on a `ProjectedFitness` (it has the player), not jadedness alone, for both the starting and the resting projection.
- **`Rest`:** a resting player with no falling drift of his own counts his days to clear by walking `afterDays` a day at a time from his figures until his jadedness is under the line, up to `passDateWithinDays`; nil beyond. A holiday keeps `holidayJadednessRecoveryPerDay`. The evidence for those days is `jadednessRecoveryByChoice`'s and `conditionBandLines`'s in place of `jadednessRecoveryPerDay`'s and `trainingIntensityRecovery`'s.
- **The command line:** `--training none,none,none,normal,double` (very poor to excellent, the choices' raw values) replaces `--intensity`; its absence means `.standard`. The report's heading prints the table.

- [ ] **Step 1: Write the failing tests** in `FitnessProjectionTests`:
  - `theBandIsReadEachDay`: a player at 0.74 condition with the standard table takes "none" on the first night and, once over 0.757, "normal" the next; his jadedness falls 13 then 6.7 (no rates).
  - `doubleTrainingFallsLessThanNone`: two players alike but for condition (0.70 and 0.95) lose 13 and 4.4 in a night.
  - `theNightAfterAMatchIsEightWhateverTheBand`: `daysSinceMatch == 0` at the start of the night → −8 for any choice.
  - `measuredRatesStillWin`: with `JadednessRates`, the drift is used, whatever the choice.
  - `conditionIsAsTodaysHighSetting`: for 0.70, 0.80 and 0.90, one night's condition equals the old curve × 0.8 × Natural Fitness's scale, to 1e-12, and does not depend on the table (a table of all "double" gives the same).
  - In `RestTests`: `daysToClearFollowTheTable` (a resting player at 500 with limit 400, condition 0.95, standard table, no rates: days equal the walk's count at −4.4 a day) and `aHolidayStillTakesFiftyADay`.
  - In `EngineParametersTests`: the new parameters' labels and that the removed ones are gone; the size test still passes.
- [ ] **Step 2: Run** `cd LineupEngine && swift test 2>&1 | tail` and confirm the new tests fail to compile.
- [ ] **Step 3: Implement** the parameters, `afterDays`, `jadednessAfterNight`, and every caller; remove `TrainingIntensity`, `jadednessAfterDays`, `jadednessRecoveryPerDay` and `trainingIntensityRecovery`. Update the older tests that named them to the table (their figures change: write each new expected figure from the new parameters, not by copying the run's output).
- [ ] **Step 4: Run** `cd LineupEngine && swift test`. Expected: PASS, no warnings, `RatingReferenceTests` unchanged.
- [ ] **Step 5: Commit** (`Project jadedness by the day's training band, as the owner's save measured`).

### Task 3: Starters of a match on the plan's first day start as having just played

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Planner/Planner.swift` (`PlanRequest.justPlayed`), `FitnessProjection.swift` (`ProjectedFitness`), `Advisors/Rest.swift`, `Advisors/Advisors.swift`
- Test: `PlannerTests.swift`, `RestTests.swift`, `FitnessProjectionTests.swift`

**Interfaces:**
- Consumes: Task 2.
- Produces:
  ```swift
  // PlanRequest and AdvisorsRequest gain, default []:
  /// Starters of a match played on `asOf` whose import already holds it: each starts the projection having just played.
  public var justPlayed: Set<PlayerID>
  // ProjectedFitness gains
  public init(_ player: Player, justPlayed: Bool)   // daysSinceMatch 0 when true, nil when false
  // Rest.advice gains `justPlayed: Set<PlayerID> = []`
  ```
- The planner's starting figures use `ProjectedFitness(player, justPlayed: request.justPlayed.contains(player.id))`. A player in both `justPlayed` and a `played` lineup dated `asOf` is a caller's mistake; `played` wins (he takes that match).

- [ ] **Step 1: Write the failing tests:** `PlannerTests.aStarterWhoPlayedTodayTakesTheNightAfter` (a player at 0.70 condition in `justPlayed`: his first projected night's jadedness falls 8, not 13, and his sharpness does not fall); `PlannerTests.aMatchStillAwaitingItsImportIsPlayedNotJustPlayed` (the same lineup in `played` dated `asOf` takes the match in the projection; `justPlayed` empty); `RestTests.justPlayedCountsItsFirstNight`; and one where `justPlayed` is empty and nothing changes.
- [ ] **Step 2: Run** the filters. Expected: FAIL to compile.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `cd LineupEngine && swift test`. Expected: PASS.
- [ ] **Step 5: Commit** (`Start a starter of today's match as having just played`).

### Task 4: A match's figures, and the sources from the save and Studies 44 and 45

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift`, `Planner/FitnessProjection.swift`, `Rating/RatingProfile.swift` (the `labEmphasis` source), `Selection/FitnessModel.swift`
- Test: `EngineParametersTests.swift`, `FitnessProjectionTests.swift`

**Interfaces:**
- Produces:
  ```swift
  public var sharpnessDecayHigh: Parameter<SharpnessDecayStep>   // from 0.90, 0.003 a day
  public struct SharpnessDecayStep: Equatable, Sendable { public var from: Double; public var perDay: Double }
  ```
- Values (each `.fm27Measured`, source the owner's save and the research document, with the figure it rests on):
  - `jadednessPerMatch` 60 → 80 (+78, 32 rows);
  - `assumedMinutes` 90 → 96 (stoppage 4 to 8 minutes in five first-team matches; the lab's starter at full condition plays 93.8, Study 31);
  - `sharpnessGainTaper` → points (0.50, 2.28), (0.65, 1.66), (0.80, 1.04), (0.90, 0.63), (1.00, 0.22): the save's fit 4.34 − 4.12 × sharpness (75 rows);
  - `sharpnessDecayHigh` from 0.90 at 0.003 a day (0.28, 189 rows). Above `from`, a day's loss is `perDay` in place of `sharpnessDecayPerDay`; Natural Fitness's cut applies to both.
- Sources gain a sentence, values unchanged: `staminaCostPerPoint` and `positionConditionLoad` (the owner's save found no Stamina effect, −0.18 a point, SE 0.23, 50 rows, and goalkeepers losing 10.0 against 4.9, 5 rows; few rows, so unchanged); `holidayJadednessRecoveryPerDay` (unconfirmed: the save measured no holiday, and a day without training at −13); `familiarityCost` (FM27 Match Lab, Study 44: in play any size from 0.0375 to 0.075 plays the same, smaller sizes lose, 0.025 by 0.012 a game and none by 0.062); `labEmphasis` (Study 44: +0.004 a game, SE 0.003, weak).
- `FitnessModel.problems`: `sharpnessDecayHigh.from` in (0, 1], `perDay` finite and ≥ 0; the taper's x strictly increasing (as now).

- [ ] **Step 1: Write the failing tests:** `aStartFromSixtyFiveGainsAboutSixteen` (0.65 → 0.65 + 0.001 × 96 × 1.66, to 1e-9); `aStartFromNinetyGainsAboutSix`; `aDayAboveNinetyLosesThreeTenths` (0.95, Natural Fitness 10, no match the day before: −0.003); `aDayAtNinetyOrBelowLosesAHalf` (0.85: −0.005); `aStartAddsEighty` (no rates); the parameters' labels and sources in `EngineParametersTests`.
- [ ] **Step 2: Run** the filters. Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `cd LineupEngine && swift test`. Expected: PASS, the port check unchanged.
- [ ] **Step 5: Commit** (`Take a match's jadedness, length and sharpness from the owner's save`).

### Task 5: The words: the table's names, its help, and the holiday note

**Files:**
- Modify: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Settings.swift`, `AdvisorText+Rest.swift`
- Test: `AdvisorTextSettingsTests.swift`, `RestTextTests.swift`

**Interfaces:**
- Produces:
  ```swift
  public static func trainingChoiceName(_ choice: TrainingChoice) -> String
      // "No pitch or gym work", "Half Intensity", "Normal Intensity", "Double Intensity"
  public static func conditionBandName(_ band: ConditionBand) -> String
      // "Very poor condition", "Poor condition", "Fair condition", "Good condition", "Excellent condition"
  public static var trainingTableHelp: String
  public static let holidayNoteHeading = "Send on a week's holiday"
  public static func holidayLine(name: String, jadedness: Int, limit: Int, reason: String?) -> String
      // "Alfie Potter: jadedness 640, his limit 400." then " " + reason when one is given
  public static let needsHolidayStatus = "Needs a holiday"
  ```
- `trainingTableHelp`, printed from `EngineParameters.fm27`: "Set each band as it is on the game's Training Intensity tab. A player's band is read from his condition each day. Jadedness falls by 13 a day with no pitch or gym work, 10 at Half, 7 at Normal and 4 at Double, and by 8 the night after a match, for a player whose own rate your imports have not yet measured (measured in your save; Half is this tool's estimate). Training does not change how fast condition comes back." The figures are rounded to whole numbers from the parameters, not typed.
- `trainingIntensityName` and `trainingIntensityHelp` are removed.

- [ ] **Step 1: Write the failing tests** for each name, the help's figures matching the parameters, and `holidayLine` with and without a reason.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `cd LineupEngine && swift test`. Expected: PASS. Commit (`Word the training table and the holiday note`).

### Task 6: The app's state: the table, just-played starters, the holiday note and tag

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/StoredTypes.swift` (settings), `AppModel+Plan.swift`, `AppModel+Advice.swift`, `AppModel+Settings.swift`, `SquadPresentation.swift`, `FixturePresentation.swift` (remove `TrainingIntensity.displayName`), `SettingsPresentation.swift`
- Create: `LineupApp/Sources/LineupAppCore/HolidayPresentation.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/HolidayNoteTests.swift` (new); update `AdviceStateTests`, `SettingsPresentationTests`, `FixturePresentationTests`, `AppModelTests`, `EndToEndTests`, `PlanStateTests`, `AppModelFitnessTests`

**Interfaces:**
- Consumes: Tasks 1 to 5.
- Produces:
  ```swift
  public struct HolidayNote: Equatable, Sendable { public let heading: String; public let lines: [String] }
  extension AppModel {
      /// The players Rest puts at holiday, from every squad, most urgent first; nil when there are none or Rest cannot
      /// be worked out. Worked out from `Rest.advice` alone, cached until the squad, the history or the settings change.
      public var holidayNote: HolidayNote? { get }
      public var needsHoliday: Set<PlayerID> { get }
      public func setTraining(_ choice: TrainingChoice, for band: ConditionBand)   // saves and replans
      /// Starters of confirmed lineups dated `planStartDay` that await no import.
      var justPlayed: Set<PlayerID> { get }
  }
  // PlayerStatus gains `case needsHoliday`, text AdvisorText.needsHolidayStatus, listed last;
  // PlayerStatus.of(_:loan:needsHoliday:)
  ```
- The plan request and the advisors' request take `settings.plan.training` and `justPlayed`.
- The holiday note's lines: `AdvisorText.holidayLine(name:jadedness:limit:reason:)` with the advice's first reason.

- [ ] **Step 1: Write the failing tests** in `HolidayNoteTests`, on a test model with the first-team capture and one player's jadedness set above his limit + 200 by editing his row in the paste:
  - `aPlayerOverTheHolidayLineIsNamed` (heading and line as the engine words them; his row's statuses end with `.needsHoliday`);
  - `noNoteWhenNobodyIsOver`;
  - `theNoteMatchesTheRestScreen` (the names equal the holiday-level entries of the advice report);
  - `theNoteNamesEverySquad` (a U21 over the line is named while the table shows the first team);
  - `noHolidayNoteWhenRestCannotBeWorkedOut` (parameters with a problem: nil, no tags);
  - `aLoanedOutPlayerIsNotNamed`;
  - `justPlayedIsTodaysImportedStarters` (a lineup dated the import day with no squad awaiting: its starters; one still awaiting: none);
  - `setTrainingSavesAndReplans`.
- [ ] **Step 2: Run** `tools/test_app.sh --filter HolidayNoteTests`. Expected: FAIL to compile.
- [ ] **Step 3: Implement**, and update the older tests to the table.
- [ ] **Step 4: Run** `tools/test_app.sh`. Expected: PASS.
- [ ] **Step 5: Commit** (`Name the players who need a holiday, and train by band`).

### Task 7: The screens

**Files:**
- Modify: `LineupApp/Sources/LineupAppUI/Squad/SquadScreen.swift` (the note), `Settings/SettingsScreen.swift` (five rows), `LineupApp/Sources/LineupAppCore/SampleData.swift` and `LineupApp/Sources/LineupApp/main.swift` (a picture with a player over the holiday line)
- [ ] **Step 1:** The Squad screen shows `model.holidayNote` on a `WarningNote` after the squad's other warnings, heading in the note's heading type, a line each. The Status column already shows the statuses' text.
- [ ] **Step 2:** Settings replaces the Training intensity row with "Training by condition" and `AdvisorText.trainingTableHelp`, then one row a band: the band's name, and `BoardTabs` of the four choices (`AdvisorText.trainingChoiceName`) bound to `setTraining`.
- [ ] **Step 3:** A sample state, `squad-holiday`, with one sample player over his holiday line; and Settings' picture shows the table.
- [ ] **Step 4: Draw the pictures** (the command in `CLAUDE.md`) and look at `squad-holiday-light`, `squad-holiday-narrow-light` (if the narrow form is drawn for it), `settings-light` and their dark forms. Run the scroll check. Expected: pictures as the design describes; scroll check exits 0.
- [ ] **Step 5: Commit** (`Show the holiday note and the training table`).

### Task 8: The save study's tool on the new engine

**Files:**
- Modify: `tools/save_study/Sources/SaveStudy/Forecast.swift`, `Intervals.swift`, `Outputs.swift`, `Sources/save-study/main.swift`; tests `OutputsTests.swift`, `ForecastTests.swift`, `IntervalsTests.swift`
- `loadIntensity` becomes `loadTraining(from:) -> TrainingTable`: `plan.training` when present; `.standard` when the file has only `trainingIntensity`.
- The forecast walks `afterDays(training:)`. A row's `intensityGiven` stays as read from the hearts.
- [ ] **Step 1:** Update the tests to the table (an old settings file reads as `.standard`); run `cd tools/save_study && swift test`: FAIL; implement; PASS; `python3 fit.py --self-test` passes.
- [ ] **Step 2:** On the owner's data (private, nothing committed): `save-study intervals` and `fit.py` on the stint. Record the forecasts' mean errors for jadedness (day, night after, match) and sharpness (match) before and after, for the history entry. Expected: jadedness's day error from about −11 to within ±2; sharpness's match error from −2.7 to within ±1.
- [ ] **Step 3: Commit** (`Run the save study's forecast on the training table`).

### Task 9: The comparison for the owner

- [ ] **Step 1:** On the captured squad (`lineup-cli plan`, the sample fixtures) and on the owner's squad (a copy of his files in the scratchpad, a sample-data style run on them, never his directory): the five fixtures' plans before (at `fm27-native`'s head before Task 1) and after; which starters change and why; Rest's list before and after; who the holiday note would name today.
- [ ] **Step 2:** Show the owner the comparison as a short table, and ask (multiple choice) whether to install.

### Task 10: Notes, the final checks, the install

**Files:** `CLAUDE.md`, `docs/notes/engine.md`, `docs/notes/app.md`, `docs/notes/history.md`, `docs/notes/proposed-changes-from-research.md`, this plan's closing sections.
- [ ] **Step 1:** Notes: the projection by band, just-played starters, Rest's days, the new parameters (engine); the holiday note, Settings' table (app); the entry (history); P24 rewritten with Study 45's six roles and that duty changes nothing, P25 answered by P28, P26 to P30 built and P31 left, the role-name note corrected, a "Read again on 3 December 2026, after Studies 44 and 45" section (proposals); `CLAUDE.md`'s line for this work and its role-name sentence, and the test counts.
- [ ] **Step 2:** Every test: `cd LineupEngine && swift test`, `tools/test_app.sh`, `cd LineupApp && swift test` in the background, `cd tools/save_study && swift test`, `python3 tools/save_study/fit.py --self-test`.
- [ ] **Step 3:** With the owner's yes: `tools/build_app.sh`, then check the installed app opens on his data with his table in Settings and the date still his.
- [ ] **Step 4:** Look at every unpushed commit for anything from the owner's save; push `fm27-native`; move `main` forward.

## What changed during the build (3 and 4 December 2026)

- **Tasks 1 to 4 were built and committed together.** The engine's tests could not compile until every caller of the old intensity moved to the table, and the end-to-end test that pins the captured squad's plan was re-pinned once, after Task 4.
- **The three new figures are one parameter, `trainingRecovery`** (band lines, jadedness by choice, the night after a match): `EngineParameters` was at its 1 KB limit.
- **Settings' five rows are menus,** as the design says, not the plan's tabs.
- **Rest's days to clear walk the projection with no training** (`TrainingTable.noTraining`, 13 a day), the owner's call after the comparison: Rest's sentence tells him to rest a jaded player from training and matches. The design's call 4, following his table, is replaced.
- **Rest's fixed-figure days are not capped by `passDateWithinDays`,** as before; the walk stops if a night stops bringing jadedness down.
- **The comparison was run on a copy of the owner's files** in the scratchpad, with a small harness built against the engine before and after; nothing of it is kept.
- **The review's fixes:** the Rest screen's holiday sentence (it quoted only the old daily sharpness loss), the row's lower-case status taken from the engine, and an app test of an old settings file. Deferred: the `?? 0` in the jadedness lookup (guarded by the parameters' checks), no upper bound on Rest's walk (unreachable with the app's figures), and a player in both `justPlayed` and a same-day `played` (the app cannot pass both).

## Limits and small faults left

- **A start adds 80 whatever the minutes,** and substitutes add nothing: the forecast's jadedness after a match is 9.5 too high for starters it knows (some were taken off) and 6.9 too low as it plans (substitutes and youth matches missed).
- **Half Intensity's 9.9 and the poor band's line are guesses;** nobody in the save trained at Half and no heart below poor was read.
- **`justPlayed` is all or nothing for a lineup:** if one squad's refresh at full time fails, none of its starters count as having just played.
- **Not checked in the running app:** the Settings menus and the holiday note.
