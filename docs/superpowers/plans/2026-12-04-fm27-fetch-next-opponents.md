# Fetch the next five or ten opponents: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Two buttons on the Squad screen, "Fetch next 5 opponents" and "Fetch next 10 opponents", that copy each coming opponent's squad from its tab open in FMRTE and read it onto that opponent's fixtures.

**Architecture:** The fetcher (`RefreshFetcher`) gains a second entry point that copies a list of clubs' squads, using the same `Run` steps as Refresh's opponent part (readiness, clipboard kept, tab found by name, section, FMRTE's refresh, first squad row, copy, everything put back). The model gains `fetchNextOpponents`, which picks the fixtures, runs the fetcher off the main actor, reads each copy onto its fixtures through the paste's `readOpponentSquad`, writes them all and replans once. The report is Refresh's `RefreshReport` on the same note.

**Tech Stack:** Swift 6, macOS 26, SwiftUI and Observation, Swift Testing; `LineupApp/` only. The engine does not change.

**Spec:** `docs/superpowers/specs/2026-12-04-fm27-fetch-next-opponents-design.md`

## Global Constraints

- The engine decides; the app shows. These sentences are Core's (`RefreshText`), as Refresh's are: they are about FMRTE's window.
- Every colour, typeface and measure comes from `Theme`; no view holds a literal. Views hold layout only; any `if` about data lives in Core with a test.
- Nothing in a test, a picture run or a sample-data run touches `~/Library/Application Support`, the real clipboard or the real FMRTE.
- No lazy stack holds a screen's rows; the scroll check passes after the Squad screen changes.
- Refresh from FMRTE is unchanged: its tests pass as they are, and it still resets the next fixture's importance to the suggestion.
- No squad import, no snapshot, no "already has a refresh" question from fetching opponents.
- Test output is clean: no build warnings.
- Work on `fm27-native`; say why in commit messages; end each with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **A club met twice among the fixtures** (a league match and a cup tie): it is copied once and read onto both fixtures. Test in Task 2.
2. **FMRTE's window going mid-run:** every club left fails with the stop's sentence, and the clubs already copied are still read. Test in Task 1.
3. **A fixture deleted, confirmed, given another opponent or opened in the editor during the run:** left alone with Refresh's sentence for it, the other fixtures read. Test in Task 2.
4. **The advice not ready when the copies are applied** (no suggestion): each strength is still read, and every importance stays as it was. Test in Task 2.
5. **A press of Refresh, of the other fetch button or of a paste while a fetch goes:** ignored, as during a refresh. Test in Task 2.

---

### Task 1: The fetcher copies a list of opponents

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/RefreshFetcher.swift`
- Modify: `LineupApp/Sources/LineupAppCore/RefreshText.swift`
- Modify: `LineupApp/Sources/LineupAppCore/ScriptedFMRTE.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/OpponentsFetcherTests.swift` (new)

**Interfaces:**
- Produces:
  - `public struct OpponentToFetch: Sendable, Equatable { public let club: String; public let date: Day }`: `date` is the club's earliest fixture among those fetched, used in the no-tab sentence.
  - `public struct OpponentCopies: Sendable, Equatable { public var texts: [String: String]; public var failures: [String: String]; public var clipboardLeftAlone: Bool }`, both dictionaries keyed by the club as given in `OpponentToFetch.club`.
  - `public enum OpponentsFetch: Sendable, Equatable { case stopped(FMRTEReadiness); case fetched(OpponentCopies) }`
  - `public static func RefreshFetcher.fetchOpponents(_ clubs: [OpponentToFetch], from window: any FMRTEWindow, progress: @Sendable (_ index: Int, _ club: String) -> Void) -> OpponentsFetch`: `index` counts from 1 over `clubs`.
  - `public static func RefreshText.sameRowsAsOpponent(_ club: String, sameAs earlier: String) -> String`
  - `static func ScriptedFMRTE.opponentTab(_ club: String, repositoryRoot: URL) throws -> Tab`: a club tab with one squad, the first-team capture with the club's name in place of the owner's and each man's name suffixed with the club's name, so each club's copy is a different text and no man is the owner's.

- [ ] **Step 1: Write the failing tests** in `OpponentsFetcherTests` (`@Suite struct`, the helpers as `RefreshFetcherTests` has them):
  - `copiesEachOpenOpponent`: tabs `[club tab, league, opponentTab("Opponent A"), opponentTab("Opponent B")]`, selected 1; fetch A and B; `texts.keys == ["Opponent A", "Opponent B"]`, each equal to its tab's squad copy; `failures.isEmpty`; progress reported `[(1, "Opponent A"), (2, "Opponent B")]`; FMRTE shows tab 1 and its section again; `clipboardRestored`.
  - `missingTabFailsAloneWithItsSentence`: fetch A, C, B with no tab for C; A and B copied; `failures["Opponent C"] == RefreshText.noOpponentTab("Opponent C", on: <C's date>)`.
  - `tabMatchedAfterNormalising`: the club asked for as `"opponent a"` finds the tab `"Opponent A"`; the text is keyed `"opponent a"`.
  - `sameCopyAsAnEarlierClubIsRefused`: B's tab given A's squad text; `failures["Opponent B"] == RefreshText.sameRowsAsOpponent("Opponent B", sameAs: "Opponent A")`; A copied.
  - `windowGoingFailsEveryClubLeft`: the scripted window's readiness turns `.windowNotReadable` after A's copy; A copied, B and C each fail with `RefreshText.windowNotReadable`.
  - `stopsBeforeTouchingWhenNotReady`: readiness `.noPermission`, `fetchOpponents` returns `.stopped(.noPermission)`, nothing selected, clipboard untouched.
  - `emptyListTouchesNothing`: `[]` returns `.fetched(OpponentCopies())` and selects no tab.

- [ ] **Step 2: Run them and see them fail**

  Run: `tools/test_app.sh --filter OpponentsFetcherTests` (from the repository root)
  Expected: build failure, `fetchOpponents` not defined.

- [ ] **Step 3: Implement `fetchOpponents`** in `RefreshFetcher.swift`. Reuse `Run`'s steps (`show`, `refresh`, `copy`, `fail`, `putBack`, the readiness check, `keepClipboard`, the start tab) rather than copying them. How `Run` is made to serve both entry points is the implementer's choice, but Refresh's behaviour, sentences and tests stay as they are. The rules:
  - Readiness checked first, with `askingForPermission: true`; anything but `.ready` returns `.stopped` before the clipboard is kept or a tab selected.
  - Each club, in order: progress reported, then the same steps as `copyOpponent`, with `RefreshText.noOpponentTab(club, on: date)` for a missing tab and the opponent's own name in every part sentence.
  - The duplicate check: a copy equal to an earlier club's text in this run fails with `sameRowsAsOpponent(club, sameAs: earlierClub)`.
  - Once a failed step finds FMRTE no longer ready, every club left fails with the stop's sentence, as `stopSentence` does for Refresh's parts.
  - FMRTE's tabs, sections and the clipboard are put back on every way out; `clipboardLeftAlone` as Refresh sets it.

  The sentence: `"FMRTE copied the same rows for \(club) as for \(earlier), so \(club)'s squad was not fetched."`

- [ ] **Step 4: Run the suite and Refresh's suites, and see them pass**

  Run: `tools/test_app.sh --filter "OpponentsFetcherTests|RefreshFetcherTests|RefreshTests"`
  Expected: all pass, no warnings.

- [ ] **Step 5: Commit**: "Let the fetcher copy a list of opponents' squads from FMRTE", saying why (the owner's side grows stronger through the season, so readings taken weeks ago undersell it).

### Task 2: The model fetches the next opponents and reads them onto their fixtures

**Files:**
- Create: `LineupApp/Sources/LineupAppCore/AppModel+Opponents.swift`
- Modify: `LineupApp/Sources/LineupAppCore/AppModel.swift` (the progress property), `AppModel+Opponent.swift` (`readOpponentSquad`), `AppModel+Fixtures.swift` (`update`), `FixturePresentation.swift` (`save`), `RefreshPresentation.swift` (`isRefreshing`, the lines), `RefreshText.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/FetchOpponentsTests.swift` (new)

**Interfaces:**
- Consumes: Task 1's `fetchOpponents`, `OpponentToFetch`, `OpponentsFetch`, `OpponentCopies`.
- Produces:
  - `public func AppModel.fetchNextOpponents(_ count: Int, editing: @escaping @MainActor () -> FixtureID?) async`
  - `public internal(set) var AppModel.opponentsProgress: RefreshProgress?`, built with `RefreshProgress(part: .opponent, index:, count:, opponent: club)`, so its `line` is "Fetching Wycombe's squad from FMRTE (3 of 10). Don't click…".
  - `AppModel.isRefreshing` becomes `refreshProgress != nil || opponentsProgress != nil`.
  - `func AppModel.fixturesToCome(_ count: Int) -> [StoredFixture]`: the first `count` fixtures on or after `settings.currentDate` with no confirmed record, in `fixtures`' order (the same rule as `nextFixtureToCome`, which becomes `fixturesToCome(1).first`).
  - `public var AppModel.opponentsLine: String`: `opponentsProgress?.line ?? RefreshText.opponentsFetchesLine`.
  - `RefreshText`: `fetchNextOpponentsTitle(_ count: Int) -> String` ("Fetch next 5 opponents"), `opponentsFetchesLine` ("Fetches the squads of the coming opponents from their tabs open in FMRTE. Open each club's tab in FMRTE first."), `opponentsFetchedHeading(_ day: Day) -> String` ("Opponents fetched from FMRTE, dated Fri 13 Nov"), `opponentsNotFetchedHeading` ("Not fetched").
  - `readOpponentSquad(text:config:into:keepingHandSetImportance: Bool = false)`; `update(_ fixture: StoredFixture, replanning: Bool = true)`; `save(_ draft: FixtureDraft, replanning: Bool = true) -> FixtureID?`.

- [ ] **Step 1: Write the failing tests** in `FetchOpponentsTests` (`@MainActor @Suite`, a `model(tabs:)` helper as `RefreshTests` has it, with fixtures against Opponents A, B and C on today + 1, + 4, + 8 and the tabs `[club, league, opponentTab(A), opponentTab(B), opponentTab(C)]`):
  - `readsEachOpponentOntoItsFixture`: `fetchNextOpponents(5)`; each fixture has an `opponentReading`; `lastRefresh.heading == "Opponents fetched from FMRTE, dated Fri 13 Nov"`; `fetched == ["Opponent A: their squad read for Sat 14 Nov", …]` in date order; `notFetched.isEmpty`; no squad's `importedOn` changed; no snapshot written (`ScoutingSetup.storeFiles` shows no new file under `snapshots/`); `timesPlanned == before + 1`; `!isRefreshing`; `clipboardRestored`.
  - `takesOnlyTheCountGiven`: with the three fixtures, `fetchNextOpponents(2)` reads A and B, not C.
  - `skipsPlayedAndPastFixtures`: a fixture yesterday and one confirmed are not fetched and not counted.
  - `clubMetTwiceIsCopiedOnce`: a fourth fixture against A on today + 10; A's tab is selected once (the scripted window's selection log) and both A fixtures carry the reading.
  - `missingTabListedUnderNotFetched`: no tab for B; A and C read; `notFetched == [RefreshText.noOpponentTab("Opponent B", on: <B's date>)]`; `notFetchedHeading == "Not fetched"`.
  - `nothingFetchedHeadsNotFetched`: no opponent tab open; heading `"Not fetched"`, `notFetchedHeading == nil`, a sentence for each club.
  - `noFixtureToCome`: no fixtures; `notFetched == [RefreshText.noFixture]`; FMRTE untouched.
  - `suggestedImportanceMoves`: B's importance set to its current suggestion before the run, and the new reading changes the suggestion; afterwards B's importance equals the new suggestion.
  - `handSetImportanceKept`: B's importance set to one that is not its suggestion; afterwards it is unchanged, and its strength and reading are the new ones.
  - `adviceNotReadyKeepsEveryImportance` (Review Focus 4).
  - `fixtureOpenInEditorSkipped`: `editing` returns B's id at the press; B not fetched, with `RefreshText.opponentOpenForEditing("Opponent B")`; A and C read.
  - `fixtureChangedDuringRunLeftAlone` (Review Focus 3): `editing` returns nil at the press and C's id when applied, and A's fixture is deleted mid-run (from the scripted window's copy hook, as `RefreshTests` does it); A and C each have their sentence (`opponentGone`, `opponentOpenForEditing`); B read.
  - `otherPressesIgnoredWhileFetching` (Review Focus 5): during the run `refreshFromFMRTE`, `pressRefresh`, `fetchNextOpponents(10)` and `importSquad(.firstTeam)` do nothing.
  - `stoppedRunSaysWhy`: readiness `.noPermission` gives `RefreshReport.stopped(RefreshText.noPermission, needsPermission: true)`; the club unknown gives `clubUnknown`.
  - `progressNamesTheClub`: the line reported while B is fetched is `"Fetching Opponent B's squad from FMRTE (2 of 3). Don't click in FMRTE, copy anything or switch to Football Manager until it's done."`
  - `refreshStillResetsImportance`: Refresh from FMRTE still sets the next fixture's importance to the suggestion, even one set by hand.

- [ ] **Step 2: Run them and see them fail**

  Run: `tools/test_app.sh --filter FetchOpponentsTests`
  Expected: build failure, `fetchNextOpponents` not defined.

- [ ] **Step 3: Implement** in `AppModel+Opponents.swift`, following `refreshFromFMRTE`'s shape:
  - Guard `!isRefreshing`; bump `refreshRun`; set `opponentsProgress` at once, before the first wait.
  - Club unknown, or FMRTE's settings file unreadable: `finishRefresh(.stopped(…))` with Refresh's sentences, and clear `opponentsProgress` (`finishRefresh` clears both progress properties).
  - The fixtures: `fixturesToCome(count)`; none gives `.stopped(RefreshText.noFixture)` without touching FMRTE. A fixture whose id is `editing()` at the press is dropped with `opponentOpenForEditing`. The rest are grouped by `PlayerID.normalise(opponent)`, in order of first fixture, into `[OpponentToFetch]` (the first fixture's spelling and date).
  - `Task.detached { RefreshFetcher.fetchOpponents(…) }`, with progress sent to the main actor and shown only while the same run goes (as `showProgress`).
  - Applying, on the main actor, with `editing()` asked again: for each fixture in date order whose club was copied, the checks of `readRefreshedOpponent` (gone, confirmed, another opponent, open in the editor), then `readOpponentSquad(…, keepingHandSetImportance: true)` and `save(draft, replanning: false)`; then, if any fixture was written, one `replan()`. A failed club gives its fetcher sentence once, not once per fixture.
  - `keepingHandSetImportance`: before the new strength is set, `let before = suggestion(for: draft)?.importance`; after it, the draft takes the new suggestion only when `!keepingHandSetImportance || draft.importance == before`.
  - `replanning: false` on `save` and `update` writes and saves the fixtures without calling `replan()`; everything else is as now.
  - The report: heading `opponentsFetchedHeading(settings.currentDate)` when anything was read, else `notRefreshedHeading` replaced by `opponentsNotFetchedHeading`; `fetched` lines from `RefreshText.fetchedOpponent`; the clipboard note as Refresh's; `needsPermission` for `.noPermission`.

- [ ] **Step 4: Run the new suite and every refresh suite, and see them pass**

  Run: `tools/test_app.sh --filter "FetchOpponentsTests|OpponentsFetcherTests|RefreshFetcherTests|RefreshTests|Fixture"`
  Expected: all pass, no warnings.

- [ ] **Step 5: Commit**: "Fetch the next opponents' squads onto their fixtures, keeping hand-set importances", with why.

### Task 3: The buttons on the Squad screen, the sample and the pictures

**Files:**
- Modify: `LineupApp/Sources/LineupAppUI/Squad/RefreshPanel.swift`
- Modify: `LineupApp/Sources/LineupAppCore/SampleData.swift`, `ScriptedFMRTE.swift`
- Modify: `LineupApp/Sources/LineupApp/main.swift` (sample states, pictures, the usage comment at the top)
- Test: `LineupApp/Tests/LineupAppCoreTests/FetchOpponentsTests.swift` (sample tests)

**Interfaces:**
- Consumes: Task 2's `fetchNextOpponents`, `opponentsLine`, `isRefreshing`, `RefreshText.fetchNextOpponentsTitle`.
- Produces: `SampleData.modelDuringOpponentsFetch(repositoryRoot:)` (fetching the second of five) and `SampleData.modelAfterOpponentsFetch(repositoryRoot:)` (the next five fetched: four read, the fourth fixture's opponent with no tab open); `ScriptedFMRTE.sampleTabsWithOpponents(repositoryRoot:)`, the sample tabs plus a tab for each sample fixture's opponent but the fourth's, used by `interactiveModel`, so the sample window can try both buttons. `sampleTabs` itself is unchanged.

- [ ] **Step 1: Write the failing tests**: `sampleAfterOpponentsFetchReadsFourAndMissesOne` (the report's four fetched lines and one not-fetched sentence, for the sample's fourth opponent) and `sampleDuringOpponentsFetchShowsProgress` (`opponentsLine` names the second club, "(2 of 5)", and `isRefreshing`).

- [ ] **Step 2: Run them and see them fail**: `tools/test_app.sh --filter FetchOpponentsTests`, a build failure.

- [ ] **Step 3: Implement the sample models and `sampleTabsWithOpponents`.** Run the tests; they pass.

- [ ] **Step 4: Lay out the panel.** Under the Refresh row, a second row in the same `HStack` shape: "Fetch next 5 opponents" and "Fetch next 10 opponents" with `.buttonStyle(.secondary)`, `.fixedSize()`, disabled while `model.isRefreshing`, each calling `model.fetchNextOpponents(n, editing: { navigation.fixtureEditing?.draft.id })` in a `Task`; then `model.opponentsLine` in the caption size and muted ink, up to the reading width, as `refreshLine` is. Spacing from `Theme`. The paste's and refresh's disabling elsewhere already reads `isRefreshing`.

- [ ] **Step 5: Add the pictures.** Sample states `duringOpponentsFetch` and `afterOpponentsFetch`; pictures `squad-fetching-opponents-…` and `squad-opponents-fetched-…`, light and dark, and `squad-opponents-fetched-narrow-…` in the narrow window, beside the refresh's; the usage comment at the top of `main.swift` names them.

- [ ] **Step 6: Draw the pictures and look at them**

  Run (from the repository root): `swift run --package-path LineupApp --scratch-path LineupApp/.build/tests -Xswiftc -O -q LineupApp --sample-data "$(pwd)" --pictures "$(pwd)/LineupApp/.build/pictures"`
  Expected: the new pictures and every `squad-…` picture show both rows of buttons unclipped in the default and narrow windows, the progress line on the second row only, and the note's lines as the tests give them. Record which were looked at for `docs/notes/app.md`.

- [ ] **Step 7: Run the scroll check**

  Run: `swift run --package-path LineupApp --scratch-path LineupApp/.build/tests -Xswiftc -O -q LineupApp --sample-data "$(pwd)" --scroll-check`
  Expected: exit 0.

- [ ] **Step 8: Commit**: "Add the two Fetch next opponents buttons to the Squad screen", with why.

### Task 4: The dry run fetches a list of opponents

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/LaunchOptions.swift`, `LineupApp/Sources/LineupApp/main.swift`
- Test: the `LaunchOptions` tests (`LaunchOptionsTests.swift`)

**Interfaces:**
- Produces: `FMRTEDryRun.opponentsOnly: Bool`, set by `--opponents-only`, which requires at least one `--opponent`; `--opponent` may then be given more than once (`FMRTEDryRun.opponents: [String]`, with `opponent` the first, so a refresh dry run is unchanged).

- [ ] **Step 1: Write the failing tests**: `--fmrte-dry-run --club X --opponents-only --opponent A --opponent B` parses to `opponents == ["A", "B"]`, `opponentsOnly == true`; `--opponents-only` with no `--opponent` throws "--opponents-only needs at least one --opponent."; two `--opponent` without `--opponents-only` throws "--opponent was given twice." as now.
- [ ] **Step 2: Run them and see them fail**: `tools/test_app.sh --filter LaunchOptions`.
- [ ] **Step 3: Implement**, and in `runFMRTEDryRun` call `RefreshFetcher.fetchOpponents` when `opponentsOnly`, printing the seconds at each club's start, each club's row and field counts or its sentence, what FMRTE showed before and after, the clipboard's line and the time taken. Never a row.
- [ ] **Step 4: Run the tests and see them pass**; commit: "Let the dry run fetch a list of opponents, to time a fetch of ten".

### Task 5: Notes, the full run, the owner's check and the install

**Files:**
- Modify: `docs/notes/app.md` (a new bold entry under "Squad: Refresh from FMRTE", and "Pictures checked for fetching the next opponents"), `docs/notes/history.md` (the entry), `CLAUDE.md` (one line in the list of designs and plans; the test count for `tools/test_app.sh`)

- [ ] **Step 1: Write the notes**: what the buttons do, the importance rule and why, one replan, no snapshot, the sentences, the pictures looked at and what was not checked in the running app.
- [ ] **Step 2: Run the unoptimized suite in the background**: `cd LineupApp && swift test`. Expected: every test passes with no warnings; record the count.
- [ ] **Step 3: Ask the owner** to open the tabs of his next opponents in FMRTE with the game loaded, then run the dry run with their names: `cd LineupApp && swift run LineupApp --fmrte-dry-run --club "<his club>" --opponents-only --opponent "<name>" …`. Expected: each club's rows, FMRTE put back, the clipboard put back; note the seconds a club takes.
- [ ] **Step 4: Commit** the notes; then, with the owner's go-ahead, install with `tools/build_app.sh` and have him press each button in the real app.
- [ ] **Step 5: When he is content**, check every unpushed commit for player data, push `fm27-native` and move `main` forward (`git fetch . fm27-native:main && git push origin main`).

## What changed during the build (4 December 2026)

- **The fetcher's `Run` serves both entry points.** The refresh-only steps take the request as a parameter, and `currentOpponent` (set from the refresh's opponent, or the club a fetch has reached) replaced the worked-out `opponentName`. Refresh's behaviour, sentences and tests are unchanged; the final review checked this line by line.
- **The importance rule is applied after every strength is written, not as each fixture is read.** A suggestion depends on the next match's strength too (a bigger match following cuts it), so the plan's per-fixture comparison left a fixture with a cut it no longer had when the side after it was read weaker. The final review found it; `suggestionsAreWorkedOutWithEveryNewStrength` reproduces it. `readOpponentSquad`'s flag became `keepingImportance` (leave it as it is), and `applyOpponents` works out every "before" first and every "after" last.
- **A club met twice is named in each fetched line by its first fixture's spelling**, the key of its one copy.
- **The club-met-twice test counts FMRTE's refresh presses**, not tab selections: putting a tab's section back selects the tab again.
- **The importance tests add the starter tactic** to the test model: with no tactic there is no advice and no suggestion.
- **The dry run's usage sentences name `--opponents-only`**, so two existing tests' expected sentences changed.

## Limits and small faults left

- **A fixture not read whose next match was read** (its tab not open, or open in the editor) keeps its importance though its suggestion moved, and later fetches take it for one set by hand.
- **"Set by hand" means "not the suggestion as it stands"**: an importance taken from an older suggestion that the day's imports have since moved reads as set by hand, and one set by hand that happens to equal the suggestion is moved. The spec makes this the owner's rule.
- **The first club fetched has no duplicate guard** against the rows FMRTE's grid showed before (Refresh's opponent is checked against the owner's squads copied in the same run); the live window waits for the grid's texts to change, which makes it unlikely.
- **With `--opponents-only`, the dry run requires `--club` and ignores `--league-tab`.**
- **With every fixture to come skipped** (the only one open in the editor), the progress line shows "the opponent's squad (1 of 1)" for an instant.
- **Not checked in the running app:** the buttons, the progress line moving and the note after a real fetch.
