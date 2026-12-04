# Training and Recovery Save Study Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The app keeps every squad import whole and dated, and a tool sets the app's fitness forecast against three game weeks of daily readings from the owner's save.

**Architecture:** The engine gains one Codable type, `SquadSnapshot`. The app writes one snapshot file for each import under `snapshots/` in its data directory and never reads them. A separate package, `tools/save_study/`, built like `tools/lab_scoring/`, reads the snapshots, the app's confirmed lineups and four hand-written private files, writes one row for each pair of consecutive readings with the engine's forecast beside it, and a Python script fits the rows.

**Tech Stack:** Swift 6, macOS 26, Swift Testing, Foundation only; Python 3 with numpy for the fits.

**Spec:** `docs/superpowers/specs/2026-12-03-fm27-training-and-recovery-save-study-design.md`. Read it and `CLAUDE.md` before any task.

## Global Constraints

- Work on branch `fm27-native`. Commit messages say why and end with `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.
- This repository is public. Nothing from the owner's save is committed: no player, no row, no file from `~/Library/Application Support`. Test data is made up or built from the engine's captures.
- No test, picture run or sample-data run touches `~/Library/Application Support` or the real clipboard.
- Test output is clean: no build warnings.
- The engine is Foundation only, has no UI and reads no files. The app has no third-party code.
- The plan and the jadedness trend must not behave differently: `FitnessState`, `FitnessTrend` and `recordFitness` are not changed.
- The app never reads, thins or deletes a snapshot.
- Days are written as `DayText`/`AdvisorText.shortDay` write them ("Sat 26 Jan"); nothing the owner reads is an id.
- The tool's every path is an argument and lies outside the repository.
- Tasks 1 to 3 are installed before Tasks 4 to 8 are started: the owner is holding the game for them.

## Review Focus

1. **The date moved back, then a refresh.** Snapshots of later days stay, and the earlier day's order goes on from the files already there. Task 1's test `orderGoesOnFromTheFilesThere`; Task 5's `check` names a snapshot whose clock time is earlier than the one before it in day order.
2. **`snapshots` cannot be written** (it is a file, or the disk refuses). The import succeeds, one notice is shown, the heading reads as a first refresh. Task 2's test `aSnapshotThatCannotBeWrittenLeavesTheImportDone`.
3. **Only some squads were fetched** (the U18 tab failed at full time), so the squads' orders differ. The heading takes the highest order written in the run; the tool pairs each player's own readings whatever his squad's order. Task 2's `theHeadingTakesTheHighestOrder`; Task 6's `aSquadWithAMissedRefreshIsPairedAcrossTheGap`.
4. **A player who changes squad during the stint**, or is in two squads' snapshots of one day and order. The tool pairs by `PlayerID` across squads and keeps the first team's, then the U21s', when two hold him at once. Task 6's `aPlayerWhoMovesSquadIsOnePlayer`.
5. **A name in a private file that matches no player, or two.** `check` names it and `intervals` stops with the same sentence; nothing is guessed. Task 5's `anUnknownOrSharedNameIsNamed`.

Also pinned where the code lives: a stray file in `snapshots/` (`.DS_Store`, a half-written temporary) is ignored when the order is worked out (Task 1).

---

### Task 1: The snapshot and its archive

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Planner/SquadSnapshot.swift`
- Create: `LineupEngine/Tests/LineupEngineTests/SquadSnapshotTests.swift`
- Create: `LineupApp/Sources/LineupAppCore/SnapshotArchive.swift`
- Create: `LineupApp/Tests/LineupAppCoreTests/SnapshotArchiveTests.swift`

**Interfaces:**
- Produces (engine):
  ```swift
  public struct SquadSnapshot: Equatable, Codable, Sendable {
      public static let currentVersion = 1
      public var version: Int          // currentVersion when made
      public var squad: Squad
      public var day: Day
      public var order: Int            // 1 for the day's first of this squad
      public var takenAt: Date         // the Mac's clock, ISO 8601 in the file
      public var includes: [FixtureID] // as FitnessReading.includes
      public var players: [Player]
      public init(squad: Squad, day: Day, order: Int, takenAt: Date, includes: [FixtureID], players: [Player])
      public static func fileName(day: Day, squad: Squad, order: Int) -> String   // "2030-01-26-firstTeam-2.json"
      public static func encoder() -> JSONEncoder   // sorted keys, not pretty-printed, ISO 8601 dates
      public static func decoder() -> JSONDecoder   // ISO 8601 dates
  }
  ```
- Produces (app):
  ```swift
  struct SnapshotArchive: Sendable {
      init(directory: URL)             // the snapshots folder itself
      /// Writes the snapshot as the next order for its day and squad and returns that order. Never overwrites.
      func keep(squad: Squad, day: Day, includes: [FixtureID], players: [Player], takenAt: Date) throws -> Int
      /// "This refresh could not be kept for the save study (<reason>). The import itself went ahead."
      static func notKept(_ reason: String) -> String
  }
  ```

- [ ] **Step 1: Write the failing engine tests** in `SquadSnapshotTests`: `aSnapshotComesBackAsItWent` (encode with `encoder()`, decode with `decoder()`, equal, with a player from the first-team capture so `extras` and `familiarity` are covered); `theFileNameIsDaySquadOrder` (`fileName(day: 26 Jan 2030, squad: .firstTeam, order: 2) == "2030-01-26-firstTeam-2.json"`); `aSnapshotWithNoVersionIsAnError` (decoding JSON without `version` throws).
- [ ] **Step 2: Run** `cd LineupEngine && swift test --filter SquadSnapshotTests`. Expected: FAIL, `SquadSnapshot` not found.
- [ ] **Step 3: Implement `SquadSnapshot`.** Every key is required when read.
- [ ] **Step 4: Run the same filter.** Expected: PASS.
- [ ] **Step 5: Write the failing app tests** in `SnapshotArchiveTests`, each in its own temporary directory: `theFirstOfADayIsOrderOne` (returns 1, the file `2030-01-26-firstTeam-1.json` exists and decodes to the players handed in); `aSecondOnTheDayIsOrderTwoAndTheFirstIsUntouched` (first file's bytes unchanged); `eachSquadCountsItsOwn` (first team twice, then U21 returns 1); `orderGoesOnFromTheFilesThere` (files for orders 1 and 3 exist: the next is 4); `strayFilesAreIgnored` (`.DS_Store`, `notes.txt`, `2030-01-26-firstTeam-x.json` present: the next is still 1); `aFolderThatCannotBeMadeThrows` (a regular file sits where the folder would be).
- [ ] **Step 6: Run** `tools/test_app.sh --filter SnapshotArchiveTests`. Expected: FAIL, `SnapshotArchive` not found.
- [ ] **Step 7: Implement `SnapshotArchive`.** The order is one more than the highest order among file names matching `<day.iso>-<squad.rawValue>-<digits>.json`; the folder is made if missing; the write uses `.withoutOverwriting`.
- [ ] **Step 8: Run both filters.** Expected: PASS.
- [ ] **Step 9: Commit** (`Keep a squad import whole as a snapshot file`).

### Task 2: Every import writes one, and a repeated date shows

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/AppModel.swift` (`AppEnvironment`, `ImportSummary`)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Squad.swift` (`importSquad`)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Refresh.swift` (the report's heading and notes)
- Modify: `LineupApp/Sources/LineupAppCore/RefreshText.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/SnapshotImportTests.swift` (new), `RefreshTests.swift`

**Interfaces:**
- Consumes: `SnapshotArchive.keep`, `SnapshotArchive.notKept` (Task 1).
- Produces:
  - `AppEnvironment.clock: @Sendable () -> Date`, last in `init` with the default `{ Date() }`.
  - `ImportSummary.snapshotOrder: Int?` (nil when the snapshot was not written), last in `init` with no default.
  - `RefreshText.refreshedHeading(_ day: Day, refreshOfDate: Int = 1) -> String`: at 1 as now, "Refreshed from FMRTE, dated Sat 14 Nov"; above 1, "Refreshed from FMRTE, dated Sat 14 Nov (refresh 2 of that date)".
  - `RefreshText.repeatedDate: String` = "An earlier refresh has this date. At full time of a match that is as it should be; otherwise move the date on and refresh again."

- [ ] **Step 1: Write the failing tests.** In `SnapshotImportTests`, on a test model with a set clock:
  - `anImportWritesOneSnapshot`: after importing the first-team capture, `snapshots/` holds one file; it decodes to the squad, `settings.currentDate`, order 1, the clock's time and the book's current players for that squad; the summary's `snapshotOrder == 1`.
  - `theSnapshotIncludesTheFixturesAwaitingTheImport`: confirm a lineup, import: the snapshot's `includes` is that fixture, equal to the fitness reading's `includes` for the day.
  - `aSecondImportOnTheDayIsASecondFile`: order 2, two files, and `fitness.readings` still holds one reading for that day (unchanged behaviour).
  - `aSnapshotThatCannotBeWrittenLeavesTheImportDone`: a regular file named `snapshots` in the data directory; the outcome is `.imported`, `snapshotOrder == nil`, the book holds the players, and `notices` holds `SnapshotArchive.notKept(...)` once after three squads are imported.
  - `aFailedImportWritesNothing`: an unreadable paste leaves `snapshots/` absent.
  In `RefreshTests`: `refreshedHeading(day, refreshOfDate: 2)` equals the sentence above; a scripted refresh run twice on one date gives the first heading, then the second with `repeatedDate` among its notes; `theHeadingTakesTheHighestOrder` (first team at order 2, U18 not fetched in the first run so at order 1: "refresh 2").
- [ ] **Step 2: Run** `tools/test_app.sh --filter SnapshotImportTests` and `--filter RefreshTests`. Expected: FAIL to compile on `clock` and `snapshotOrder`.
- [ ] **Step 3: Implement.** In `importSquad`, after `save(.squad)` and before `recordFitness`, keep the snapshot with the same fixtures `recordFitness` reads (`history` where `awaitingImport` contains the squad), from `store.directory.appendingPathComponent("snapshots")`. A thrown error becomes the notice, not added when a notice with the same text is already showing. The refresh report takes the highest `snapshotOrder` of the run's imported squads.
- [ ] **Step 4: Run both filters, then `tools/test_app.sh`.** Expected: PASS, every test.
- [ ] **Step 5: Commit** (`Write a snapshot at every import and show a repeated date`).

### Task 3: Install the app's part

**Files:**
- Modify: `docs/notes/app.md` (the snapshot under Refresh from FMRTE and the Squad screen; which pictures were looked at)
- Modify: `docs/notes/history.md` (this change's entry, as far as built)

- [ ] **Step 1: Draw the pictures** (the command in `CLAUDE.md`) and look at the Squad screen's refresh report, light and dark. Run a sample-data refresh twice in the running app and read the second heading and note; say what was not checked there.
- [ ] **Step 2: Run** `cd LineupEngine && swift test` and, in the background, `cd LineupApp && swift test`. Expected: PASS, no warnings. Check `uptime` first: a running lab study makes both three to four times slower.
- [ ] **Step 3: Copy the owner's files as they stand,** before installing: `squad.json` and `fitness.json` in `~/Library/Application Support/FM27 Lineup Optimizer/` to `squad.at-install-<day>.json` and `fitness.at-install-<day>.json` beside them, with `cp -n`. Read `importedOn` and confirm with the owner whether the full-time refresh of 26 January was made.
- [ ] **Step 4: Run `tools/build_app.sh`** and tell the owner he can play on, with the routine of the spec's section 6.2.
- [ ] **Step 5: Update the two notes and commit** (`Record the snapshots in the notes`).

### Task 4: The tool's package, its private files and `backfill`

**Files:**
- Create: `tools/save_study/Package.swift` (library `SaveStudy`, executable `save-study`, test target `SaveStudyTests`; the engine by path `../../LineupEngine`)
- Create: `tools/save_study/Sources/SaveStudy/StudyFiles.swift`, `Snapshots.swift`, `Backfill.swift`
- Create: `tools/save_study/Sources/save-study/main.swift` (usage at the top, as `lineup-cli`)
- Create: `tools/save_study/Tests/SaveStudyTests/Support.swift`, `BackfillTests.swift`, `StudyFilesTests.swift`
- Modify: `.gitignore` (`tools/save_study/.build/`)

**Interfaces:**
- Produces:
  ```swift
  public struct StudyError: Error, Equatable, CustomStringConvertible   // one plain sentence, naming the file and the player or day
  public enum Band: String, Codable, CaseIterable { case veryPoor, poor, fair, good, excellent }
  public struct Session: Codable, Equatable { var name: String; var group: String; var condition, fatigue, sharpness: String? }
  public typealias Schedules = [Squad: [Day: [Session]]]             // schedules.json
  public struct Match: Codable, Equatable {                          // matches.json is [Match]
      var squad: Squad; var day: Day; var opponent: String
      var playedAfterOrder: Int?                                     // nil: 1 for the first team, the day's last order for the others
      var players: [Appearance]
  }
  public struct Appearance: Codable, Equatable { var name: String; var minutes: Int; var position: Position? }
  public struct BandSheet: Codable, Equatable { var squad: Squad; var day: Day; var order: Int; var bands: [String: Band] }  // bands.json is [BandSheet]
  public struct Event: Codable, Equatable {                          // events.json is [Event]
      enum Kind: String, Codable { case holiday, rest, injury }
      enum Cause: String, Codable { case training, match }
      var name: String; var kind: Kind; var from: Day; var to: Day; var cause: Cause?
  }
  public struct StudyFiles { var schedules: Schedules; var matches: [Match]; var bands: [BandSheet]; var events: [Event]
      public static func load(from directory: URL) throws -> StudyFiles }   // all four required; an empty list is allowed
  public func loadSnapshots(from directory: URL) throws -> [SquadSnapshot]  // sorted by day, order, squad in Squad.allCases order
  public func backfill(squadFile: URL, which: String, day: Day, order: Int, includes: [FixtureID], into snapshots: URL) throws -> [URL]
  ```
- `schedules.json` is keyed by the squad's raw value, then by the day as `2030-01-27`. If `Day` cannot be a JSON object's key as the engine has it, decode the days as strings and convert, with a `StudyError` for one that is no date; do not change the engine for it.
- `backfill` reads the app's `squad.json` shape (`value.book.current` or `value.book.previous`, each `[Squad: [Player]]`), writes one snapshot for each squad present with `takenAt` the file's modification time, and throws rather than overwrite.
- Command: `save-study backfill <squad file> <current|previous> <day> <order> <snapshots dir> [--includes <id>,<id>]`.

- [ ] **Step 1: Write the failing tests.** `Support.swift` builds made-up players (names "Player A" onward, ids `test:1` onward) with every attribute at 10 and settable condition, sharpness, jadedness, age, Natural Fitness and Stamina. `BackfillTests`: `itWritesOneSnapshotForEachSquadHeld`, `itTakesTheFilesTimeAsTheClockTime`, `itRefusesToOverwrite`, `whichMustBeCurrentOrPrevious`. `StudyFilesTests`: each file decodes from a small literal; `aMissingFileIsNamed` (the error's sentence holds the file's name); `aBandNotOneOfTheFiveIsAnError`; `aPositionNotTheGamesIsAnError`.
- [ ] **Step 2: Run** `cd tools/save_study && swift test`. Expected: FAIL to compile.
- [ ] **Step 3: Implement** the three source files and the command.
- [ ] **Step 4: Run** `swift test`. Expected: PASS, no warnings.
- [ ] **Step 5: Commit** (`Start the save study tool with its files and backfill`).

### Task 5: `check`

**Files:**
- Create: `tools/save_study/Sources/SaveStudy/Check.swift`, `Names.swift`
- Create: `tools/save_study/Tests/SaveStudyTests/CheckTests.swift`
- Modify: `tools/save_study/Sources/save-study/main.swift`

**Interfaces:**
- Consumes: `StudyFiles`, `loadSnapshots` (Task 4); the app's `history.json` as `[{lineup: ConfirmedLineup}]` inside `{"version", "value"}`.
- Produces:
  ```swift
  public struct Roster { public init(_ snapshots: [SquadSnapshot])
      public func id(named name: String) throws -> PlayerID }       // PlayerID.normalise on both sides; none or two is a StudyError naming them
  public func loadLineups(from appDirectory: URL) throws -> [ConfirmedLineup]
  public struct CheckReport: Equatable { public var days: [String]; public var problems: [String] }
  public func check(snapshots: [SquadSnapshot], lineups: [ConfirmedLineup], files: StudyFiles, from: Day, to: Day) -> CheckReport
  ```
- `days` has one line a day: the day and each squad's snapshot count. `problems`, each one sentence:
  - a day in the range with no snapshot of a squad;
  - a squad with two or more snapshots on a day with no first-team lineup or match;
  - a first-team match day whose last snapshot does not include the confirmed fixture, or with no confirmed lineup dated that day;
  - a snapshot whose clock time is earlier than that of the one before it in day and order;
  - a day in the range with no schedule for a squad;
  - a confirmed lineup or a youth fixture day with no entry in `matches.json`;
  - a name in `matches.json`, `bands.json` or `events.json` that is no player's, or two players';
  - for each youth match on a day with two snapshots of its squad: the median condition change of its players across each of the day's intervals, so `playedAfterOrder` can be set.
- Command: `save-study check <app data dir> <study dir> <from day> <to day>`; exits 1 when there are problems.

- [ ] **Step 1: Write the failing tests,** one for each problem above with a case that raises it and a case that does not, and `anUnknownOrSharedNameIsNamed`.
- [ ] **Step 2: Run** `swift test --filter CheckTests`. Expected: FAIL to compile.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `swift test`. Expected: PASS.
- [ ] **Step 5: Commit** (`Check the study's days and files for gaps`).

### Task 6: `intervals`, with the engine's forecast

**Files:**
- Create: `tools/save_study/Sources/SaveStudy/Bands.swift`, `Intervals.swift`, `Forecast.swift`, `CSV.swift`
- Create: `tools/save_study/Tests/SaveStudyTests/BandsTests.swift`, `IntervalsTests.swift`, `ForecastTests.swift`
- Modify: `tools/save_study/Sources/save-study/main.swift`

**Interfaces:**
- Consumes: Tasks 4 and 5; `FitnessProjection.afterMatch`, `afterDays`, `ProjectedFitness`, `SlotID.position`, `EngineParameters.fm27`; the app's `settings.json` (`value.plan.trainingIntensity`).
- Produces:
  ```swift
  public struct BandLines: Equatable { public var lowestOf: [Band: Double] }   // the condition at which each band starts
  public func bandLines(sheets: [BandSheet], snapshots: [SquadSnapshot], roster: Roster) throws -> BandLines
  public enum IntensityGiven: String { case none, normal, double, unknown }
  public enum IntervalKind: String { case match, sameDay, nightAfter, day, matchAndNight, severalDays }
  public struct IntervalRow: Equatable { ... }                                  // the columns below
  public func intervals(snapshots: [SquadSnapshot], lineups: [ConfirmedLineup], files: StudyFiles,
                        intensity: TrainingIntensity, parameters: EngineParameters) throws -> [IntervalRow]
  public func csv(_ rows: [IntervalRow]) -> String
  ```
- **Band lines:** between two neighbouring bands both seen, the line is midway between the highest condition seen in the lower and the lowest in the upper; if they overlap, a `StudyError` naming the two players; a band not seen has no line. A player's band at a snapshot is read from the lines, `nil` where a needed line is missing. Excellent gives `double`, good `normal`, fair and below `none`, no band `unknown`.
- **A player's readings** are his entries in every snapshot, in day and order; where two squads' snapshots of one day and order hold him, the first in `Squad.allCases` order is kept. Each consecutive pair is one row.
- **His matches:** the app knows a start where a confirmed lineup holds him, at `SlotID.position`, on the lineup's date. The study knows an appearance where `matches.json` holds him with minutes above 0; for a first-team starter the lineup's position wins. A match is *after* a snapshot of its day when the snapshot's order is at most the match's `playedAfterOrder`, and *before* it otherwise.
- **Kind:** both ends on one day: `match` if a known match of his lies between, else `sameDay`. The end one day later: `nightAfter` if a known match of his is on the start's day and before the start; `matchAndNight` if one lies between; else `day`. Further apart: `severalDays`.
- **Two forecasts,** by one walk each, differing only in which matches are counted (the app's starts for `plan`; the study's appearances that have a position for `known`):
  ```
  state = ProjectedFitness(the player at the start); daysSinceMatch = days from his last counted match before the start, nil if none
  for each day from the start's to the end's:
      if a counted match of his on this day lies between the two readings: state = afterMatch(state, position)
      if this day is before the end's day:                                  state = afterDays(1, state, intensity)
  ```
  Both are made with `rates: nil`. A row with an appearance that has no position has no `known` forecast.
- **Columns:** `player`, `name`, `squad`, `age`, `naturalFitness`, `stamina`, `injuryProneness`, `startDay`, `startOrder`, `endDay`, `endOrder`, `days`, `kind`, `minutes` (in matches between), `position` (of the last match between), `endDaysSinceMatch`, `endLastMatchMinutes` (both empty with no known match before the end), `startCondition`, `startSharpness`, `startJadedness`, `endCondition`, `endSharpness`, `endJadedness`, `startInjured`, `endInjured`, `event` (the kind of an event of his touching the interval, else empty), `band`, `intensityGiven`, one `sessions_<group>` column for each group in the schedules (the count over the interval's days, start day included and end day excluded), `sessions` (each day's session names, `|` between days), `planCondition`, `planSharpness`, `planJadedness`, `knownCondition`, `knownSharpness`, `knownJadedness`. Condition and sharpness are 0 to 1 as the engine holds them.
- Command: `save-study intervals <app data dir> <study dir> <out dir>` writes `intervals.csv`, `bands.txt` (the lines, in plain words) and `injuries.txt` (each injury in `events.json` with its days and cause, and the count by cause; no rate); it stops with the sentence of the first problem that `check` would name about a name or a missing schedule day.

- [ ] **Step 1: Write the failing tests.**
  - `BandsTests`: `theLineIsMidwayBetweenNeighbours` (good seen at 0.80 to 0.89, excellent at 0.91 to 1.00: excellent starts at 0.90); `overlappingBandsAreAnErrorNamingBothPlayers`; `aBandNotSeenHasNoLineAndGivesUnknown`.
  - `IntervalsTests`: one test for each kind with the readings that make it; `aSquadWithAMissedRefreshIsPairedAcrossTheGap` (kind `severalDays`, `days == 2`); `aPlayerWhoMovesSquadIsOnePlayer`; `aYouthMatchIsAfterTheDaysLastSnapshotUnlessSaid`; `sessionsAreCountedForTheStartDayAndNotTheEndDay`; `anEventTouchingTheIntervalIsNamed`; `aPlayerWithOneReadingHasNoRow`.
  - `ForecastTests`: `aStarterGetsTheEnginesMatchThenItsDays` (the `plan` figures equal `afterMatch` then `afterDays(1)` called directly); `aSubstituteHasNoPlanMatchButAKnownOne`; `aYouthMatchIsDaysOnlyInThePlanForecast`; `anAppearanceWithNoPositionHasNoKnownForecast`; `theDayAfterAMatchDoesNotDecaySharpness` (start `nightAfter`: `planSharpness == startSharpness`); `twoDaysWithAMatchBetweenWalkInOrder`.
- [ ] **Step 2: Run** `swift test`. Expected: FAIL to compile.
- [ ] **Step 3: Implement.** Sums and rows run in a fixed order: players by id, then readings by day and order.
- [ ] **Step 4: Run** `swift test`. Expected: PASS.
- [ ] **Step 5: Commit** (`Pair the readings and set the engine's forecast beside each`).

### Task 7: The fits

**Files:**
- Create: `tools/save_study/fit.py`

**Interfaces:**
- Consumes: `intervals.csv` (Task 6's columns).
- Produces: `python3 fit.py <out dir>` writes `fits.txt`; `python3 fit.py --self-test` exits 0 or names what failed.
- A row is left out of every fit, and counted under its reason, when either end is injured or `event` is not empty. Each fit prints its count, and "too few" in place of figures under 30 rows. A regression is ordinary least squares with the standard error of each coefficient.
  1. **Condition by days since a match:** end readings with `endOrder == 1` and `endDaysSinceMatch` 1, 2, 3, 4 or more, split at `endLastMatchMinutes` 60: count, mean, standard deviation.
  2. **A day's condition:** kind `day`, `endCondition < 1`: the mean change by 5-point band of `startCondition`; then the change regressed on a constant, `1 − startCondition`, `naturalFitness − 10`, `intensityGiven` (normal as the base, `unknown` left out and counted), each `sessions_<group>`, and `startJadedness / 1000`. Rows with `endCondition == 1` are counted as "recovered at least this much", with their mean.
  3. **The match's condition cost:** kind `match` with a position: `startCondition − endCondition` regressed on `minutes / 90` and `stamina − 10`; the mean by position; beside each, the mean `startCondition − knownCondition`.
  4. **Sharpness:** kind `day`, neither end at 1: the mean change by 10-point band of `startSharpness`; the change regressed on a constant, `naturalFitness − 10` and each `sessions_<group>`. Kinds `match` and `matchAndNight`, neither end at 1: the change regressed on `minutes` and `minutes × startSharpness`.
  5. **Jadedness:** neither end at −500. Kinds `match` and `matchAndNight`: the change regressed on a constant, `minutes / 90`, `age`, `naturalFitness − 10`, `stamina − 10`. Kinds `day` and `nightAfter`: the change regressed on a constant, `intensityGiven` and each `sessions_<group>`.
  6. **The forecasts' error:** for `plan` and `known`, each of the three figures: count, mean error (forecast less what happened) and mean absolute error, by kind, and for kinds `day` and `severalDays` by `days` 1, 2, 3 or more.
- The self-test makes 400 rows with a known daily recovery of 0.3 of the gap plus 0.01 for each Natural Fitness point and small noise from a fixed seed, and passes when fit 2 returns both within two standard errors; it also checks that a fit under 30 rows prints "too few" and that injured rows are counted and left out.

- [ ] **Step 1: Write the self-test first,** as functions the script runs under `--self-test`.
- [ ] **Step 2: Run** `python3 tools/save_study/fit.py --self-test`. Expected: FAIL, the fits are not written.
- [ ] **Step 3: Implement the six fits.**
- [ ] **Step 4: Run** the self-test. Expected: exit 0.
- [ ] **Step 5: Commit** (`Fit the daily changes and score the forecast`).

### Task 8: Backfill the owner's first day, the notes, and the finish

**Files:**
- Modify: `CLAUDE.md` (a line in the list of designs and plans; `tools/save_study/` under Tools; the tests' counts)
- Modify: `docs/notes/app.md`, `docs/notes/history.md`
- Modify: this plan (closing sections: what changed during the build, the limits and small faults left)

- [ ] **Step 1: Backfill 26 January** on the owner's data. The morning: `backfill` from `squad.before-mansfield-2030-01-26.json`, `current`, order 1, with the `includes` of that copy's 26 January readings. Full time, if it was refreshed before the install: `backfill` from `squad.at-install-<day>.json`, whichever of `current` and `previous` holds it, order 2, with the `includes` the 26 January readings gained since the morning's copy. Skip a snapshot the installed app already wrote. Say which were written.
- [ ] **Step 2: Make the `study/` folder** beside the app's files with the four files as empty lists, and run `save-study check` over the days played so far. Report its lines to the owner as they stand.
- [ ] **Step 3: Run every test:** `cd LineupEngine && swift test`, `tools/test_app.sh`, `cd LineupApp && swift test` in the background, `cd tools/save_study && swift test`, `python3 tools/save_study/fit.py --self-test`. Expected: PASS, no warnings.
- [ ] **Step 4: Update the notes and `CLAUDE.md`,** and write this plan's closing sections.
- [ ] **Step 5: Look at every unpushed commit** for anything from the owner's save, then commit, push `fm27-native`, and move `main` forward (`git fetch . fm27-native:main && git push origin main`).

## What is not in this plan

The research document, the proposals and the reading of the fits are written when the stint ends on 16 February 2030 in the game (the spec's section 6.7). Transcribing the owner's screenshots into the four private files is done as they arrive, with `tools/read_screenshot.swift`, and is not a build task.

## What changed during the build (3 December 2026)

- **The two refreshes of 26 January were written as snapshots by a script, not by `backfill`.** The owner refreshed at full time with the old app while the new one was still compiling, so both were written from the kept copies of `squad.json` before the install, for the new app to number on from. `check` and `intervals` read them. `backfill` is built and tested and was not needed.
- **The archive writes beside a snapshot's place and moves it there** rather than writing with `.withoutOverwriting`: a half-written file under a snapshot's name would have counted toward the order.
- **A squad pasted and then refreshed on one date counts as a date used again.** Four older refresh tests pinned the first heading on such a run and now expect the second.
- **The tests' helpers that compare every file in the app's folder read its folders too**, since the snapshots folder made them fail.
- **`ScriptedInput.wallClock`** sets the snapshot's time in a test; the plan named only `AppEnvironment.clock`.
- **`CheckReport` has `notes` apart from `problems`**: the median condition change of each match's players across the day's refreshes, for every squad's match, which shows between which refreshes it was played without making `check` exit 1.
- **`check` cannot know a youth fixture day**, there being no youth fixture list in the files. It names instead a squad of which five or more players lost 10 points of condition between two refreshes with no match of theirs in `matches.json`.
- **`intervals` takes `--no-schedules`**, so the forecast can be scored before the calendars are transcribed; the sessions' columns are then empty.
- **A fifth source file, `Outputs.swift`**, holds the plain-words band lines, the injury list and the reading of the app's training intensity.
- **The match-cost fit is on minutes/90 and Stamina × minutes/90, with no constant**, as the engine has the cost, not on Stamina alone.
- **The install went ahead before the unoptimized run**, which was holding the build folder while the owner held the game. It was run after.
- **The first figures**, from the one pair of 26 January: for the confirmed eleven the engine's condition cost was 20.3 points against 20.3 lost (each man within −7.9 to +4.1), and jadedness rose 64.6 (42 to 81) against the fixed 60.

## What the final review found, and what was done (3 December 2026)

A fresh reviewer read the ten commits. Nothing critical; the app's part was found sound. Fixed, each with a test that failed first:

- **Training intensity is read from the good and excellent lines alone** (`BandLines.intensity(at:)`). A man below the good line trains at nothing whichever lower band he is in; before, he was "unknown" unless poor and very poor had both been seen, and left the recovery fit.
- **`check` names more of what breaks the order of a day's refreshes:** a first-team match day whose refresh at or before the match already includes the lineup (the morning's was missed), a third refresh on a match day, squads refreshed a different number of times, a first-team match with no confirmed lineup, and a match with no player's minutes.
- **`intervals` stops at a match the files do not hold** (a confirmed lineup with no entry, or a squad that looks to have played with none), since its rows would be read as days with no match; `--allow-missing-matches` lets it run for a look at the forecast.
- **The forecast as the app plans starts as the app does after an import:** with no match played, so sharpness falls on the night after a full-time refresh. The forecast with the matches known still takes none off that night.
- **The least squares leaves out a column that adds nothing to those before it** and names it, so three sessions every day no longer empties the fits, and a match fit where every man played 90 minutes keeps its level.
- **The fits count the rows left out** for jadedness at −500 and for full sharpness.
- **A failed write's notice names no file:** "the snapshots folder could not be made" or "its file could not be written in the snapshots folder", one notice for the three squads.

Left as they are: a player named in two slots of one confirmed lineup would be counted twice (the app makes no such lineup), and `loadSnapshots` does not refuse a version other than 1 (only 1 exists).

## Limits and small faults left

- **Not checked in the running app:** the new heading and note. They were looked at in `squad-refreshed-light`.
- **The snapshot's clock time is kept to the second.**
- **A lineup confirmed and then a refresh made before the match** would make that refresh the one that includes the fixture, and `check` would pass a day with no full-time refresh. The match's note (where its players' condition fell) shows it.
- **`matches.json` names a first-team starter's position, and the confirmed lineup's wins.** A man moved during the match is still counted at his starting slot.
- **A second match of one squad on one day** shares the day's `playedAfterOrder` rule and is not told apart from the first.
- **The fits' self-test covers the day's recovery, the match's cost, the counts and the too-few rule**, not the sharpness and jadedness regressions, which use the same least-squares function.
- **The installed app is the build before the notice's fix.** It differs only in the words of a failed write's notice. The owner was playing, and an install closes the app.
- **Players out on loan are left out** (added after the review, from the readings of 26 to 28 January). Thirteen of the 69 are away at other clubs; twelve of them played for their loan clubs on 26 January, which was first misread as a youth match, and six did not move at all over two nights. A row of such a player is marked `loanedOut`, the fits leave it out and count it, and `check` does not count him toward a squad that looks to have played.
- **A youth match still needs its line-up from the owner.** FMRTE's appearance counts are senior matches only: they rose for the loaned players and not for the twelve who played the U21s' match on the evening of 26 January. The stint holds four youth matches (U21s on 26 January and 9 February, U18s on 2 and 16 February).
- **`check` does not see a second match of a squad's players in a gap that already holds a match of that squad:** eight of the first team's list played the U21s' match the evening after Mansfield, and the first team's own match hid it. The youth fixture lists are kept beside the study's files for this.
- **The moment of a refresh within its day is not known**, only its order and the Mac's clock: the owner cannot tell which of the day's sessions had run when the game paused. The fits by session are blurred by up to a day's sessions.
- **One match is read.** Mansfield's minutes and full-time hearts are in the private files; the schedules, the youth fixtures and the morning hearts are not.
