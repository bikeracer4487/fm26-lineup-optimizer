# Refresh from FMRTE Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One button on the Squad screen copies the three squads, the league table and the next opponent's squad out of FMRTE's window and imports each through the app's existing importers, telling the owner everything that did not come in. The build is signed with the owner's certificate so macOS's Accessibility permission survives reinstalls.

**Architecture:** Core gets a small `FMRTEWindow` protocol (list and select tabs, sections and squad rows, press refresh, copy the grid, keep and restore the clipboard) on `AppEnvironment`, a pure fetcher that makes all five copies through it off the main actor, and a model action that applies the copies through the paste code, split so it takes text. The live implementation of the protocol drives FMRTE through macOS Accessibility and key events, beside `LiveEnvironment` in `LineupAppUI`. Tests, pictures and the sample run use a scripted FMRTE.

**Tech Stack:** Swift 6, macOS 26, SwiftUI and Observation, Swift Testing; ApplicationServices (AXUIElement), CoreGraphics (CGEvent), AppKit (NSPasteboard, NSRunningApplication) in `LineupAppUI` only; bash for `tools/build_app.sh`.

**Spec:** `docs/superpowers/specs/2026-12-02-fm27-refresh-from-fmrte-design.md` (approved by the owner on 2 December 2026, commit 64ebb63). Read it first; section 7 holds what the tests of FMRTE's window found, which the live implementation in Task 6 relies on.

## Global Constraints

- Work in a git worktree of its own (superpowers:using-git-worktrees) on a branch `fm27-refresh-from-fmrte` from `fm27-native`: another session is changing the training files in the main checkout. Do not touch `AppModel+Training.swift`, `IndividualTraining*`, `Retraining*` or `TrainingScreen.swift`. At the end, rebase onto `fm27-native` and move `fm27-native` forward to it with no merge commit.
- CLAUDE.md's rules hold throughout. Chief among them: the engine decides and the app shows; logic for a screen lives in `LineupAppCore` with tests; no lazy stacks; every colour, typeface and measure comes from `Theme`; nothing in a test, a picture run or a sample-data run touches `~/Library/Application Support`, the real clipboard or the real FMRTE.
- The repository is public. The certificate's name (it carries the owner's name and team ID) and any player data copied from FMRTE never go in a commit. `tools/signing-identity` is git-ignored. The dry run (Task 6) prints counts and sentences, never rows.
- The app never sends FMRTE a keystroke but Command-A and Command-C, never presses anything but `btnRefresh`, and never brings FMRTE to the front (spec 4).
- The new sentences live in Core in `RefreshText`, beside the paste's sentences (spec 6.7, a call against "sentences are the engine's" the plan names here). The importers' own refusals stay the engine's sentences, shown as written after the part's name.
- `cd LineupApp && swift build` with no warnings; `tools/test_app.sh` passes after every task. The unoptimized `cd LineupApp && swift test` runs once, in the background, before the work is called finished.

## Review Focus

1. **FMRTE's refresh resetting the squad that is selected.** Not tested on the real window. The run presses refresh *before* it selects the squad row, then copies; the scripted FMRTE resets the row on every refresh, and a test checks the U21 part still copies the U21s (Task 4).
2. **The owner closing a tab, or the screen going to sleep, part-way through a run.** Every part looks its tab up by name again; a tab gone fails that part only, a window gone fails the rest with the window's sentence, and the clipboard and tab are still put back (Task 4).
3. **The run ending early in any way still puts the clipboard and FMRTE's tab and sections back.** The restore sits in a `defer` in the fetcher; tests cover a stop after the clipboard was kept (Task 4).
4. **The club spelled differently in FMRTE and in the app** (capitals, accents, spaces). Every name match goes through `PlayerID.normalise`; a test uses a tab "oxford city" (Task 4).
5. **The app changing during the run**: the next fixture confirmed, deleted or opened for editing while FMRTE is copied. The apply step looks the fixture up again and fails the opponent part with a sentence instead of writing to it (Task 5).

---

### Task 1: Sign the build with the owner's certificate

**Files:**
- Modify: `tools/build_app.sh:125-129` (the `codesign --force --deep --sign -` block)
- Modify: `.gitignore`
- Create (not committed): `tools/signing-identity`
- Modify: `CLAUDE.md` (the line "It is signed for this Mac only.")

- [ ] **Step 1: Make the identity come from the environment or a git-ignored file.** Before the codesign block, set `IDENTITY` from `$LINEUP_SIGNING_IDENTITY`, else the first line of `$ROOT/tools/signing-identity` when the file exists, else empty. With an identity: `codesign --force --deep --sign "$IDENTITY" "$APP"`, on failure print "Signing with \"$IDENTITY\" failed:" and the codesign output, then exit 1. With none: sign ad hoc as now and print "No signing identity set (LINEUP_SIGNING_IDENTITY or tools/signing-identity), so the app is signed ad hoc: macOS will ask for the Accessibility permission again after this install." The `codesign --verify --deep --strict "$INSTALLED"` check further down stays as it is.
- [ ] **Step 2: Ignore the file.** Add to `.gitignore`, under a comment "The certificate the build script signs with (it names the owner)": `tools/signing-identity`.
- [ ] **Step 3: Write the file locally.** `security find-identity -v -p codesigning` and write the full name of the identity whose SHA-1 is `8E6356C14F9C9CE7129AF421C6B6F67D96FC1DB4` (an "Apple Development" one) as the file's only line. Check `git status --short` does not list it.
- [ ] **Step 4: Build and check the signature.** Run `tools/build_app.sh`. Expected: it installs. Then `codesign -dv --verbose=2 "/Applications/FM27 Lineup Optimizer.app" 2>&1 | grep Authority` shows the Apple Development authority, and `codesign -d -r- "/Applications/FM27 Lineup Optimizer.app"` shows a designated requirement naming `local.fm27.lineup-optimizer` and a certificate leaf, not a cdhash. Run the script a second time: the designated requirement is the same.
- [ ] **Step 5: Reword CLAUDE.md.** Replace "It is signed for this Mac only." with: "It is signed with the owner's Apple Development certificate, named in the git-ignored `tools/signing-identity` or in `LINEUP_SIGNING_IDENTITY`, so macOS's Accessibility permission (which Refresh from FMRTE needs) survives a reinstall; with neither it signs ad hoc and says so."
- [ ] **Step 6: Commit** `tools/build_app.sh`, `.gitignore`, `CLAUDE.md`: "Sign the build with the owner's certificate so the Accessibility permission survives a reinstall".

### Task 2: Let the three pastes take text

The paste functions read the clipboard themselves. Split each into reading and taking text, so the refresh shares the second. No behaviour changes for a paste.

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Squad.swift` (`attemptImport`)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+League.swift` (`pasteLeagueTable`)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Opponent.swift` (`pasteOpponentSquad(into:)`)
- Test: `LineupApp/Tests/LineupAppCoreTests/ImportFromTextTests.swift` (new)

**Interfaces:**
- Produces:
  - `func importSquad(text: String, config: Data, as target: Squad, replanning: Bool) -> ImportOutcome` (internal, `AppModel+Squad.swift`): everything `attemptImport` does after reading; with `replanning: false` it does not call `replan()`. `attemptImport` becomes: read, then this with `replanning: true`.
  - `func readLeagueTable(text: String, config: Data) -> String?` (internal, `AppModel+League.swift`): everything `pasteLeagueTable` does after reading; returns nil when the table was taken, else the sentence it also puts in `leaguePasteProblem`.
  - `func readOpponentSquad(text: String, config: Data, into draft: inout FixtureDraft)` (internal, `AppModel+Opponent.swift`): everything `pasteOpponentSquad(into:)` does after reading; the outcome is on the draft (`pasteProblem` nil on success).

- [ ] **Step 1: Write the failing tests** in `ImportFromTextTests` (a `@MainActor @Suite`), using `TestModel` and `Captures`:
  - `squadFromTextImportsWithoutPlanning`: import `Captures.firstTeam` with `Captures.firstTeamGrids` as `.firstTeam`, `replanning: false`. Expect `.imported` with `playerCount` equal to a paste's, `model.squad.importedOn[.firstTeam] == TestModel.today`, and `model.timesPlanned` unchanged from before the call.
  - `squadFromTextPlansWhenAsked`: the same with `replanning: true`; `timesPlanned` goes up by one.
  - `squadFromTextRefusalChangesNothing`: text `"not a grid"`; expect `.failed(.firstTeam, reason:)` with a non-empty reason and `model.players` unchanged.
  - `leagueFromTextKeepsTheTable`: `Captures.leagueTable` with `Captures.leagueTableGrids` after a first-team import; returns nil, `model.league.table?.teams.count == 24`, `model.league.pastedOn == TestModel.today`.
  - `leagueFromTextRefusalSays`: `"not a table"`; returns a sentence equal to `model.leaguePasteProblem`, and the table held is unchanged.
  - `opponentFromTextSetsStrength`: on a draft of a saved fixture, `Captures.u21AtAnotherClub` with `Captures.u21Grids`; the draft's `opponentReading` is set and `pasteProblem` is nil.
- [ ] **Step 2: Run** `tools/test_app.sh --filter ImportFromTextTests`. Expected: FAIL, the functions do not exist.
- [ ] **Step 3: Split the three functions** as the Interfaces block says. The public paste functions keep their signatures and behaviour.
- [ ] **Step 4: Run** `tools/test_app.sh`. Expected: all pass, the new suite among them.
- [ ] **Step 5: Commit**: "Split the three pastes into reading the clipboard and taking text, so a refresh can share the second".

### Task 3: The FMRTE window's interface, the scripted FMRTE, the sentences and the setting

**Files:**
- Create: `LineupApp/Sources/LineupAppCore/FMRTEWindow.swift`
- Create: `LineupApp/Sources/LineupAppCore/ScriptedFMRTE.swift`
- Create: `LineupApp/Sources/LineupAppCore/RefreshText.swift`
- Modify: `LineupApp/Sources/LineupAppCore/AppModel.swift` (`AppEnvironment`)
- Modify: `LineupApp/Sources/LineupAppCore/SampleData.swift` (`ScriptedInput.environment` gains the scripted FMRTE)
- Modify: `LineupApp/Sources/LineupAppCore/StoredTypes.swift` (`AppSettings`), `SettingsPresentation.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/ScriptedFMRTETests.swift`, `SettingsPresentationTests.swift`, `StoreTests.swift`

**Interfaces:**
- Produces, in `FMRTEWindow.swift`:

```swift
public enum FMRTEReadiness: Equatable, Sendable {
    case ready, notRunning, noPermission, windowNotReadable, noTabs, controlsMissing
}

/// FMRTE's window as the refresh drives it. Every call blocks; none is made on the main actor.
public protocol FMRTEWindow: Sendable {
    /// With `askingForPermission`, a missing permission also has macOS show its own prompt.
    func readiness(askingForPermission: Bool) -> FMRTEReadiness
    /// The open tabs' names in the strip's order. Names repeat: tabs are addressed by index.
    func tabs() -> [String]
    func selectedTab() -> Int?
    /// True once that tab is showing.
    func selectTab(at index: Int) -> Bool
    /// The side rail's section titles on the tab showing, and the one showing.
    func sections() -> [String]
    func selectedSection() -> String?
    func selectSection(_ title: String) -> Bool
    /// The squad rows' titles on a club's Squads section ("Oxford City", "Oxford City U21", …).
    func squadRows() -> [String]
    func selectSquadRow(_ title: String) -> Bool
    /// True once `btnRefresh` was pressed and its wait has passed.
    func pressRefresh() -> Bool
    /// The clipboard's text when it changed after Command-A and Command-C were sent to the grid; nil when it did not.
    func copyGrid() -> String?
    /// Keeps every item on the clipboard, every type.
    func keepClipboard()
    /// Puts the kept items back, unless something other than the run wrote to the clipboard since its last copy:
    /// then leaves it and returns false.
    func restoreClipboard() -> Bool
}

/// No FMRTE: what the app's environment has until the live one is given.
public struct NoFMRTE: FMRTEWindow { … every call answers "not running", empty or false }
```

- `AppEnvironment` gains `public var fmrte: any FMRTEWindow`, an init parameter `fmrte: any FMRTEWindow = NoFMRTE()` after `fmrteConfig`, so existing callers compile unchanged.
- `ScriptedFMRTE` (internal `final class`, `Sendable` through a `Mutex`, as `ScriptedInput` is), in `ScriptedFMRTE.swift`:

```swift
struct Tab: Sendable {
    var name: String
    var sections: [String]          // a club: ["Information", "Squads", …]; a competition: […, "Stages / Fixtures"]
    var section: String             // the one showing
    var squads: [(title: String, copy: String)]   // in the list's order; empty for a competition
    var standings: String?          // what the Information section copies on a competition's tab
}
init(tabs: [Tab], selected: Int, readiness: FMRTEReadiness = .ready)
// Scripted faults
var copyNeverArrives: Set<String>           // squad titles, or "standings"
var ownerCopiesDuringRun: Bool              // restoreClipboard returns false
var closeTab: (named: String, afterCopies: Int)?
var windowGoesAfterCopies: Int?             // readiness becomes .windowNotReadable and every call fails
// Recorded
var selectedRow: String?                    // reset to the first squad by every pressRefresh, as FMRTE may
var copiesWithoutRefresh: Int               // copies with no refresh since the tab was selected
var refreshPresses: Int
var clipboardKept: Bool, clipboardRestored: Bool
var selected: Int                           // the tab showing
```

  `copyGrid` returns the selected squad's text on a "Squads" section, `standings` on a competition's "Information" section, else nil. `static func sample(repositoryRoot: URL) throws -> ScriptedFMRTE` builds the sample's FMRTE from the engine's captures: a club tab named for the sample's club with the first team, U21 and "<club> U18" (the U21 capture again) squads, a "Sky Bet League One" competition tab with the league capture, and a tab named for the sample's first fixture's opponent ("Opponent A") whose only squad is `u21AtAnotherClub`, plus a second tab of the same club.

- `RefreshText` (public `enum`, `RefreshText.swift`): the sentences of spec 6.2 and 6.6, as static lets and funcs, each the spec's words with names filled in. Among them:
  - `buttonTitle = "Refresh from FMRTE"`
  - `func fetchesLine(opponent: String?) -> String` → "Fetches the three squads, the league table and Wycombe's squad from the tabs open in FMRTE." / "… and the league table from the tabs open in FMRTE." with none.
  - `func progressLine(_ part: RefreshPart, index: Int, of count: Int) -> String` → "Fetching the U21s from FMRTE (2 of 5). Don't click in FMRTE or copy anything until it's done."
  - stops: `notRunning` "FMRTE is not running. Open it and load your game, then refresh again."; `noPermission` "The app needs the Accessibility permission to copy from FMRTE. Turn it on for FM27 Lineup Optimizer in System Settings › Privacy & Security › Accessibility, then refresh again."; `windowNotReadable` "FMRTE's window can't be read: it may be minimised, on another desktop, or the screen may be asleep. Show FMRTE's window, then refresh again."; `noTabs` "FMRTE has no game loaded. Load your game in FMRTE, then refresh again."; `controlsMissing` "FMRTE's window isn't laid out as this app expects; FMRTE may have changed. Use the paste buttons until the app is updated."; `clubUnknown` "The club is not known yet. Import a squad by pasting it first, or set the club in Settings."
  - per part, the spec's examples word for word (6.2), plus `func notReadable(_ part: RefreshPart, reason: String) -> String` → "U21s: " + the importer's sentence, and `func foundLeague(_ tab: String) -> String` → "Found the league as Sky Bet League One in FMRTE; it is kept in Settings.", and `clipboardLeftAlone` "You copied something during the refresh, so the clipboard has your copy, not what it held before."
  - `accessibilitySettingsURL = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"`, `openSettingsTitle = "Open Accessibility settings"`.
- `RefreshPart` (public `enum: Int, CaseIterable, Sendable`, in `RefreshText.swift`): `firstTeam, u21, u18, leagueTable, opponent`, with `name` ("First team", "U21s", "U18s", "League table", and for the opponent the club's name passed in) and `squad: Squad?`.
- `AppSettings.fmrteLeagueTab: String?` (nil at first and in older files) and `fmrteLeagueTabText` in `SettingsPresentation.swift`, blank meaning nil, as `fmrteConfigPathText` does.

- [ ] **Step 1: Write the failing tests.**
  - `ScriptedFMRTETests.copyFollowsSelection`: on `ScriptedFMRTE.sample`, select the club tab and "Squads", press refresh, select the U21 row; `copyGrid()` equals `Captures.u21`; `copiesWithoutRefresh == 0`.
  - `ScriptedFMRTETests.refreshResetsTheRow`: select the U21 row, press refresh; `selectedRow` is the first team's title.
  - `ScriptedFMRTETests.competitionCopiesStandings`: on the competition tab's "Information", `copyGrid()` equals `Captures.leagueTable`.
  - `SettingsPresentationTests.leagueTabBlankIsNil`: setting `fmrteLeagueTabText` to `"  "` leaves `fmrteLeagueTab` nil; `"Sky Bet League One"` keeps it.
  - `StoreTests.settingsWithoutLeagueTabLoad`: a settings file written before the field (take an existing saved-settings JSON in the tests, without the key) loads with `fmrteLeagueTab == nil` and no notice.
- [ ] **Step 2: Run** `tools/test_app.sh --filter "ScriptedFMRTETests|SettingsPresentationTests|StoreTests"`. Expected: FAIL to compile.
- [ ] **Step 3: Write** `FMRTEWindow.swift`, `ScriptedFMRTE.swift`, `RefreshText.swift`, the `AppEnvironment` parameter, the setting, and `ScriptedInput` holding an optional `ScriptedFMRTE` that its `environment` passes on.
- [ ] **Step 4: Run** `tools/test_app.sh`. Expected: all pass.
- [ ] **Step 5: Commit**: "Describe FMRTE's window as an interface the refresh can drive, with a scripted FMRTE for tests and pictures".

### Task 4: The fetcher: five copies, the league search, and things put back

**Files:**
- Create: `LineupApp/Sources/LineupAppCore/RefreshFetcher.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/RefreshFetcherTests.swift`

**Interfaces:**
- Consumes: `FMRTEWindow`, `FMRTEReadiness`, `RefreshPart`, `RefreshText` (Task 3).
- Produces:

```swift
public struct RefreshRequest: Sendable {
    public let club: String
    public let leagueTab: String?          // the setting; nil or a tab not open: search
    public let opponent: OpponentTarget
}
public enum OpponentTarget: Sendable, Equatable {
    case fetch(fixture: FixtureID, club: String, date: Day)
    case skip(reason: String)              // no fixture to come, or the fixture is open for editing
}
public enum RefreshFetch: Sendable, Equatable {
    case stopped(FMRTEReadiness)
    case fetched(RefreshCopies)
}
public struct RefreshCopies: Sendable, Equatable {
    public var texts: [RefreshPart: String]
    public var failures: [RefreshPart: String]   // the sentence for each part not copied
    public var foundLeagueTab: String?           // set when the league was found by searching
    public var clipboardLeftAlone: Bool
}
public enum RefreshFetcher {
    public static func fetch(_ request: RefreshRequest, from window: any FMRTEWindow,
                             progress: @Sendable (RefreshPart) -> Void) -> RefreshFetch
}
```

How `fetch` runs (spec 6.1 to 6.5; the order in one part is this plan's, see "Decisions" at the end):

1. `readiness(askingForPermission: true)`; anything but `.ready` returns `.stopped` with nothing touched.
2. Keep the clipboard and the tab showing. A `defer` puts back, in this order: each tab whose section the run changed, to the section it showed (select the tab, then the section); the tab showing at the start; the clipboard (`clipboardLeftAlone` is `!restoreClipboard()`).
3. For each part, in order, report `progress(part)`, then: find the tab by name afresh (`PlayerID.normalise`; the first of several), select it, select its section if another shows ("Squads" for squads and the opponent, "Information" for the league), press refresh, select the squad row for squads (club, club + " U21", club + " U18", by normalised title; the opponent's first row), then `copyGrid()`. A step that fails puts the part's sentence in `failures` and goes on to the next part. When the window stops being readable (`readiness(askingForPermission: false) != .ready` after a failed step), every part left gets `RefreshText.windowNotReadable`.
4. The three squad parts share one tab: no club tab gives one sentence on the first team ("No FMRTE tab for Oxford City is open, so none of the three squads was fetched. …") and the U21s and U18s carry no failure of their own (the report shows the one line).
5. League: with `leagueTab` naming an open tab, use it. Otherwise search the tabs whose `sections()` include "Stages / Fixtures", in strip order: select, "Information", refresh, copy, and keep the first whose copy's lines contain the club's normalised name in a field. Set `foundLeagueTab`. None: the part's sentence "No open FMRTE tab shows a league table with Oxford City in it, so the league table was not fetched. Open the league in FMRTE, or name its tab in Settings."

- [ ] **Step 1: Write the failing tests** in `RefreshFetcherTests`, each on `ScriptedFMRTE.sample` or a variant, with the club "Oxford City" (the sample's):
  - `allFiveCopy`: `.fetched` with five texts equal to the captures, no failures, `refreshPresses == 5`, `copiesWithoutRefresh == 0`, the starting tab showing at the end, `clipboardRestored`.
  - `refreshBeforeTheRow`: the scripted FMRTE resets the row at each refresh; the U21 text still equals `Captures.u21` (Review Focus 1).
  - `sectionsPutBack`: the club's tab starting on "Finances" and the league's on "Prize Money"; both show those again at the end.
  - `noClubTab`: no club tab; one failure on `.firstTeam` with the spec's sentence, none on `.u21` or `.u18`, league and opponent copied.
  - `noU18Row`: the club with no U18 row; `.u18` fails with "FMRTE shows no Oxford City U18 squad; the U18s were not fetched."
  - `copyNeverArrives`: for "Oxford City U21"; `.u21` fails with "FMRTE did not copy the U21s' rows; they were not fetched." and the others copy.
  - `leagueFoundBySearching`: `leagueTab: nil`; `foundLeagueTab == "Sky Bet League One"`. With a second competition tab whose table lacks the club, before it in the strip, the right one is still found.
  - `leagueSettingForAClosedTab`: `leagueTab: "Old League"`; the search runs and finds it.
  - `opponentTabMissing` and `opponentSkipped`: `.fetch` for a club with no tab gives "No FMRTE tab for Wycombe is open, so their squad was not fetched for the match on Sat 21 Nov."; `.skip(reason:)` puts that reason as the failure and presses nothing for it.
  - `duplicateOpponentTabs`: two tabs of the opponent; the first is used.
  - `nameMatchIgnoresCase` (Review Focus 4): the club tab named "oxford city", squads "OXFORD CITY U21"; all copy.
  - `tabClosedMidRun` (Review Focus 2): `closeTab: ("Sky Bet League One", afterCopies: 3)`; the league fails with its no-tab sentence, the opponent copies.
  - `windowGoesMidRun` (Review Focus 2 and 3): `windowGoesAfterCopies: 2`; the U18s, league and opponent fail with `RefreshText.windowNotReadable`, `clipboardRestored` is true.
  - `stopsBeforeTouching`: each of `.notRunning`, `.noPermission`, `.windowNotReadable`, `.noTabs`, `.controlsMissing` returns `.stopped(that)` with `clipboardKept == false` and no tab selected.
  - `ownerCopied`: `ownerCopiesDuringRun`; `clipboardLeftAlone == true`.
- [ ] **Step 2: Run** `tools/test_app.sh --filter RefreshFetcherTests`. Expected: FAIL to compile.
- [ ] **Step 3: Write `RefreshFetcher.fetch`** as described above.
- [ ] **Step 4: Run** `tools/test_app.sh`. Expected: all pass.
- [ ] **Step 5: Commit**: "Fetch the five grids from FMRTE's window, each part failing on its own, and put FMRTE and the clipboard back".

### Task 5: The model's action, its progress and its report

**Files:**
- Create: `LineupApp/Sources/LineupAppCore/AppModel+Refresh.swift`
- Modify: `LineupApp/Sources/LineupAppCore/AppModel.swift` (state), `AppModel+Squad.swift` (`importSquad` clears `lastRefresh` and does nothing while refreshing), `AppModel+League.swift` and `AppModel+Opponent.swift` (their pastes do nothing while refreshing)
- Create: `LineupApp/Sources/LineupAppCore/RefreshPresentation.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/RefreshTests.swift`

**Interfaces:**
- Consumes: Task 2's three text functions; Task 3's types; `RefreshFetcher.fetch` (Task 4).
- Produces:

```swift
// AppModel
public internal(set) var refreshProgress: RefreshProgress?     // nil when no run is going
public internal(set) var lastRefresh: RefreshReport?
public var isRefreshing: Bool { refreshProgress != nil }
public func refreshFromFMRTE(editing: FixtureID?) async        // `editing`: the fixture the editor has open
public func dismissRefresh()
public var refreshFetchesLine: String                           // RefreshText.fetchesLine for the next fixture's opponent

public struct RefreshProgress: Equatable, Sendable { public let part: RefreshPart; public let index: Int; public let count: Int
    public var line: String }                                   // RefreshText.progressLine
public struct RefreshReport: Equatable, Sendable {
    public let heading: String          // "Refreshed from FMRTE, dated Fri 14 Nov" (DayText.short); "Not refreshed" when stopped
    public let fetched: [String]        // "First team: 38 players, 12 out on loan", "U21s: 18 players", "League table: 24 teams", "Wycombe: their squad read for Sat 21 Nov"
    public let notFetched: [String]
    public let notes: [String]          // found league, clipboard left alone
    public let warnings: [String]       // each squad's ImportSummary.warnings, in part order, without repeats
    public let needsPermission: Bool    // shows the button that opens Accessibility settings
}
```

What `refreshFromFMRTE(editing:)` does, on the main actor except the fetch:

1. Do nothing when `isRefreshing`. Set `refreshProgress` to part 1 of 5 at once, so the buttons disable before the first await.
2. Stop with a report holding one line in `notFetched` (and nothing changed) when `ownClub` is nil (`RefreshText.clubUnknown`), or FMRTE's settings file cannot be read (`describeConfigFailure`). The file is read once here and its data used for every part.
3. The opponent: the earliest saved fixture on or after `settings.currentDate` with no confirmed record (the fixture Match Selection opens on, worked out from the fixtures so that it does not depend on the plan being ready). None: `.skip(RefreshText.noFixtureToCome)`; it is `editing`: `.skip(RefreshText.openForEditing(...))`.
4. `await Task.detached { RefreshFetcher.fetch(request, from: environment.fmrte) { part in Task { @MainActor in self.refreshProgress = … } } }.value`.
5. Apply, in this order: the three squads through `importSquad(text:config:as:replanning: false)`; the league through `readLeagueTable(text:config:)`; then `replan()` once when anything was imported; then the opponent, after looking its fixture up again by id: gone, confirmed in the meantime, or now open in the editor fails the part (Review Focus 5); else `fixtureDraft(for:)`, `readOpponentSquad(text:config:into:)`, `save(_:)`. A refusal becomes `RefreshText.notReadable(part, reason:)`.
6. Save `foundLeagueTab` into `settings.fmrteLeagueTab` through `update(_:)`.
7. Set `lastRefresh`, set `lastImport = nil`, set `refreshProgress = nil`.

- [ ] **Step 1: Write the failing tests** in `RefreshTests` (`@MainActor`, async), with `TestModel` whose input holds `ScriptedFMRTE.sample`, the settings file `Captures.firstTeamGrids`-style config that reads all three grids (build it by merging the grid layouts of the first team, U21 and league captures, as `Captures.grids` does), and the sample fixtures saved:
  - `refreshImportsEverything`: after a first paste of the first team (so the club is known), `await refreshFromFMRTE(editing: nil)`; all three squads have `importedOn == today`, `league.table` has 24 teams, the first fixture has an `opponentReading`, `lastRefresh?.notFetched` is empty, `lastImport` is nil, `refreshProgress` is nil, and `timesPlanned` rose by exactly 2 (the one replan, then the opponent's save).
  - `partFailureKeepsTheRest`: no U18 row; the U18s' `importedOn` is unchanged, the others imported, `notFetched` holds the U18 sentence.
  - `refusedCopyNamesThePart`: the scripted U21 copy is `"not a grid"`; `notFetched` has a line beginning "U21s: ".
  - `clubUnknownStops`: no squad imported and no club set; `notFetched == [RefreshText.clubUnknown]` and the scripted FMRTE recorded no call.
  - `permissionStops`: readiness `.noPermission`; `needsPermission == true`, nothing imported.
  - `leagueSettingSaved`: `settings.fmrteLeagueTab == "Sky Bet League One"` after a run that searched; and a note says so.
  - `openFixtureSkipped`: `editing:` the first fixture's id; its reading is unchanged and `notFetched` says it was open.
  - `fixtureConfirmedDuringRunIsLeftAlone` (Review Focus 5): a scripted FMRTE whose `copyGrid` for the opponent confirms the first fixture on the main actor first is awkward; instead call the apply step directly (make it `func applyRefresh(_ copies: RefreshCopies, request: RefreshRequest, config: Data, editing: FixtureID?)`, internal) after confirming the fixture; the fixture is unchanged and the opponent's line says it was confirmed.
  - `pastesWaitDuringARun`: with `refreshProgress` set, `importSquad(.u21)` changes nothing and `lastImport` stays nil.
  - `pasteClearsTheReport`: after a refresh, a paste sets `lastRefresh` to nil.
- [ ] **Step 2: Run** `tools/test_app.sh --filter RefreshTests`. Expected: FAIL to compile.
- [ ] **Step 3: Write** `AppModel+Refresh.swift` and `RefreshPresentation.swift` (the report's lines and the fetches line) as above, and the guards in the three pastes.
- [ ] **Step 4: Run** `tools/test_app.sh`. Expected: all pass.
- [ ] **Step 5: Commit**: "Refresh the squads, the league table and the opponent from FMRTE in one action, reporting each part".

### Task 6: The live FMRTE, through Accessibility, and a dry run against the real window

**Files:**
- Create: `LineupApp/Sources/LineupAppUI/LiveFMRTE.swift`
- Modify: `LineupApp/Sources/LineupAppUI/LiveEnvironment.swift` (`make()` passes `fmrte: LiveFMRTE()`)
- Modify: `LineupApp/Sources/LineupAppCore/LaunchOptions.swift`, `LineupApp/Sources/LineupApp/main.swift` (the `--fmrte-dry-run` option and its usage line)
- Test: `LineupApp/Tests/LineupAppCoreTests/LaunchOptionsTests.swift`

**Interfaces:**
- Consumes: `FMRTEWindow` (Task 3), `RefreshFetcher` (Task 4).
- Produces: `public final class LiveFMRTE: FMRTEWindow` (`Sendable`; its little state, the kept clipboard and the last change count of its own copy, in a `Mutex`).

How each call works is spec section 7; the facts it rests on:

- FMRTE is the running app with bundle id `com.braca.fmrte27`. Readiness: not running; `AXIsProcessTrustedWithOptions` with the prompt option set to `askingForPermission`, false: `.noPermission`; the app element has no `AXWindow` child: `.windowNotReadable`; no element with `AXIdentifier` `MainTabStrip` or `btnRefresh`: `.controlsMissing`; no tabs: `.noTabs`.
- Walk the window's tree, skipping `AXMenuBar`. Tabs: `AXRow` titled `Fmrte.Mvvm.ViewModels.MainTabItemViewModel`, name = first `AXValue` string below it. Select by setting `AXSelected` true (never `AXPress`, which does nothing). Sections: `AXRadioButton`s, title = name, showing = the one with a descendant whose identifier is `PART_SelectedPipe`; select by setting `AXSelected`. Squad rows: `AXRow`s whose `AXTitle` is not the tab row's title, inside the tab's content. Refresh: `AXPress` on `btnRefresh`.
- Waits are conditions polled every 100 ms up to a limit, never bare sleeps, except after the refresh press, where nothing marks it done: `static let refreshSettle: Duration = .seconds(6)` (what the test used; a shorter wait was not tried). After selecting a tab, wait until it reports selected and its content has a grid or rail (limit 5 s); after a section or row, until it shows as selected (limit 5 s).
- Copy: set `AXFocused` on the first `AXCell` of the grid (`AXIdentifier` `dataGrid` if there is one, else the first `AXGrid`), post Command-A then Command-C (key codes 0 and 8, `.maskCommand`, key down and up) with `CGEvent.postToPid`, wait up to 3 s for `NSPasteboard.general.changeCount` to move, and record the new count as the run's own.
- Keep: every `NSPasteboardItem`'s every type as data, and the change count. Restore: when the change count is the run's last own one (or the kept one if nothing was copied), clear and write the kept items back and return true; else false.
- `--fmrte-dry-run --club <name> [--league-tab <name>] [--opponent <name>]`: runs `RefreshFetcher.fetch` against `LiveFMRTE` and prints, for each part, its row count or its sentence, then whether the clipboard was put back. It imports nothing, opens no window, reads no app files, and prints no row.

- [ ] **Step 1: Write the failing tests** in `LaunchOptionsTests`: `dryRunTakesItsNames` (`--fmrte-dry-run --club "Oxford City" --opponent Wycombe` gives those values and no league tab) and `dryRunNeedsAClub` (without `--club`, the options' error says "--fmrte-dry-run needs --club <name>").
- [ ] **Step 2: Run** `tools/test_app.sh --filter LaunchOptionsTests`. Expected: FAIL.
- [ ] **Step 3: Write** `LiveFMRTE`, the launch option and the dry run in `main.swift`; pass `LiveFMRTE()` in `LiveEnvironment.make()`.
- [ ] **Step 4: Run** `tools/test_app.sh`. Expected: all pass.
- [ ] **Step 5: Dry run against the real FMRTE**, with the owner's game loaded and FMRTE's window on screen, from the repository root (the terminal holds the Accessibility permission): `swift run --package-path LineupApp -q LineupApp --fmrte-dry-run --club "Oxford City" --opponent "<the next opponent>"`. Expected: the first team, U21s and U18s with row counts (38, 18 and 14 on 2 December 2026, give or take the owner's changes), 24 league rows, the opponent's rows, the clipboard put back, and FMRTE on the tab it showed before. Note the time it took. Run it again with `--league-tab "Sky Bet League One"` and compare the time. Nothing it prints goes in a commit.
- [ ] **Step 6: Commit**: "Drive FMRTE's window through Accessibility for the refresh, with a dry run that imports nothing".

### Task 7: The button, the progress line, the report and the setting on screen

**Files:**
- Create: `LineupApp/Sources/LineupAppUI/Squad/RefreshPanel.swift`
- Modify: `LineupApp/Sources/LineupAppUI/Squad/ImportPanel.swift` (the refresh above the cards; the report in the note's place when it is the latest; the Import buttons disabled while refreshing), `SquadScreen.swift` (the empty state shows the panel too, as now)
- Modify: `LineupApp/Sources/LineupAppUI/Settings/SettingsScreen.swift` (a row "League's tab in FMRTE")
- Modify: the league paste button (`LineupApp/Sources/LineupAppUI/League/LeagueScreen.swift`) and the opponent paste button (`LineupApp/Sources/LineupAppUI/Fixtures/FixtureEditor.swift`): disabled while `model.isRefreshing`
- Modify: `LineupApp/Sources/LineupAppCore/SampleData.swift` (three states), `LineupApp/Sources/LineupApp/main.swift` (`SampleState` cases, the pictures and the usage comment)
- Test: `LineupApp/Tests/LineupAppCoreTests/RefreshTests.swift` (the sample states build)

**Interfaces:**
- Consumes: Task 5's model API; `RefreshText.buttonTitle`, `openSettingsTitle`, `accessibilitySettingsURL`.
- Produces: `SampleData.modelDuringRefresh`, `modelAfterRefreshWithFailures`, `modelWithoutAccessibility` (each `(repositoryRoot: URL) throws -> AppModel`, the last two after an awaited run on a scripted FMRTE missing the U18s and the opponent's tab, and with `.noPermission`); pictures `squad-refreshing-…`, `squad-refreshed-…`, `squad-no-permission-…`, light and dark.

Layout (spec 6.6): the button (`.buttonStyle(.primary)`) with the fetches line beside it, above the cards; while refreshing, the progress line in its place and the button disabled; after a run, `lastRefresh` on the pink note where `lastImport`'s is, with its heading, the fetched lines, a "Not fetched" heading and its lines, the notes, the warnings, "Dismiss" (`dismissRefresh()`), and, when `needsPermission`, a button that opens `accessibilitySettingsURL` with `NSWorkspace`. The button's action: `Task { await model.refreshFromFMRTE(editing: navigation.fixtureEditing?.draft.id) }`. The paste instruction under the cards stays. Settings: the row's explanation "Found by itself at the first refresh from FMRTE. Change it if the league's tab has another name."

- [ ] **Step 1: Write the failing test** `RefreshTests.sampleStatesBuild`: each of the three sample functions returns a model; the first has `isRefreshing`, the second a `lastRefresh` with two `notFetched` lines, the third `needsPermission`.
- [ ] **Step 2: Run** `tools/test_app.sh --filter RefreshTests`. Expected: FAIL.
- [ ] **Step 3: Write** the sample states, the views and the pictures as above.
- [ ] **Step 4: Run** `tools/test_app.sh`. Expected: all pass.
- [ ] **Step 5: Draw the pictures** (the command in CLAUDE.md) and look at `squad-*`, `squad-refreshing-*`, `squad-refreshed-*`, `squad-no-permission-*`, `settings-*`, light and dark, and the narrow ones. Check: the button and line sit above the cards, nothing overlaps, the note's lines wrap, the colours are `Theme`'s.
- [ ] **Step 6: Run the scroll check** (the command in CLAUDE.md). Expected: exit 0.
- [ ] **Step 7: Commit**: "Put Refresh from FMRTE on the Squad screen, with its progress, its report and the league's tab in Settings".

### Task 8: Notes, the full run, the install and the owner's checks

**Files:**
- Modify: `CLAUDE.md` (this design and plan in the list), `docs/notes/app.md` (the Squad screen, the Settings row, the pictures checked, the tests' run times), `docs/notes/history.md` (the entry), `docs/superpowers/plans/2026-12-02-fm27-refresh-from-fmrte.md` (closing sections: what changed during the build, the limits and small faults left)

- [ ] **Step 1: Run the unoptimized tests in the background**: `cd LineupApp && swift test`. Expected: all pass, no warnings.
- [ ] **Step 2: Write the notes** listed above. The history entry says what the owner asked (the five grids, each failing on its own, FMRTE's refresh before each copy, the certificate) and what the dry run showed on the real save (counts and time only).
- [ ] **Step 3: Commit**: "Record Refresh from FMRTE in the notes".
- [ ] **Step 4: Install** with `tools/build_app.sh`; open the app; press Refresh; macOS asks for the Accessibility permission; the owner grants it in System Settings and presses Refresh again.
- [ ] **Step 5: The owner's checks (spec 9),** on their Mac with the game running: (1) all five come in, the clipboard is as it was, FMRTE shows its tab and section; (2) with the opponent's tab closed, its line says not found and the other four come in; (3) after a day in the game without touching FMRTE, the league table and condition change; (4) after `tools/build_app.sh` again, Refresh works without granting the permission again. Report each to the owner as seen.
- [ ] **Step 6: Finish the branch** (superpowers:finishing-a-development-branch): look at every commit not yet pushed for player data or the certificate's name, rebase onto `fm27-native`, move `fm27-native` forward, and push and move `main` only when the owner says so.

## Decisions this plan makes

- **Refresh before the squad row, not after** (the spec's 6.1 has the row first). Pressing FMRTE's refresh may reset which squad is selected, which was not tested; selecting the row after the press means the copy is always of the row asked for.
- **No separate shape check of a copy** (spec 8 left it open). The importers already refuse text that is not a known FMRTE grid with their own sentence, which the report shows after the part's name. A shape check would not catch the one case left, the owner copying another FMRTE squad during the run, either; the progress line asks them not to.
- **The next fixture is worked out from the fixtures,** the earliest from today with no confirmed record, not from the plan, so a plan stopped by a missing tactic does not stop the opponent part. It is the fixture Match Selection opens on whenever the plan is ready.
- **The run will take about 40 seconds, not 20** (spec 3): five refresh presses, each followed by the tested 6-second wait. Task 6's dry run measures it; if the owner finds it too slow, a shorter wait is a later change that needs its own test against the real window.
- **A dry run against the real FMRTE** (`--fmrte-dry-run`) is added, so the live code can be checked on the owner's save without changing the app's files.

---

## What changed during the build (2 December 2026)

Built task by task, each task by a fresh worker and reviewed before the next; the rulings below were made on the way, in the order they were made.

- **Ruling A. The fetcher wrote the sentences Task 3 had not listed** (the league not found, a copy that never arrived, a section or a squad missing, the refresh button not pressed, the club's tab closed part-way through), in the shape of the spec's section 6.2.
- **Ruling B. A part's name is worked out, not stored** (`RefreshPart.name(opponent:)`), since the opponent's part is named after the club and a case of an enum cannot hold it.
- **Ruling C. The scripted FMRTE's U18 squad is the U21 capture cut to its last two players.** The engine has no U18 capture, and importing the whole U21 capture as the U18s would have moved every U21 player.
- **Ruling D. Applying the copies is its own function** (`applyRefresh`), called after the fetch, so the tests can apply copies to a fixture that changed while FMRTE was copied.
- **Ruling E. Progress is shown only while the run that sent it is still going,** so a late update cannot show a part being fetched over the finished report.
- **Ruling F. The sample states run the scripted fetch and apply its copies with no waiting,** since the sample functions are not asynchronous; the state during a run sets the progress directly. Amended: they show the report through the same step the real run ends with.
- **Ruling G. Task 1 did not run `tools/build_app.sh`,** since it installs over the app in `/Applications`, which may hold another session's build; it checked the signing on a scratch copy of a bundle. The real build and install are Task 8's.
- **Rulings H and I. The scripted FMRTE's opponent squad is the first-team capture with the club renamed and every player's name changed,** so it reads with the same settings file as the squads and is not taken for the owner's own players (the renamed capture alone was refused as "your own players", and the capture keyed by id needs another settings file). One settings file, the capture of the first team and the league, reads all five sample copies for the sample, the tests and the pictures.
- **Ruling J. The scripted FMRTE records every tab it selects, puts the clipboard back only if it was kept,** and the league-not-found sentence names the club and says to open the league in FMRTE or name its tab in Settings.
- **Rulings K and L. The fixture open in the editor is asked for twice,** at the press and again when the copies are applied, through a closure that reads the editor's live state. Ruling K's first answer, disabling the editor's buttons during a run, was dropped for it, so no button is disabled for this and the rule is in Core with a test.
- **Ruling M. The progress line also asks the owner to stay out of Football Manager** ("Don't click in FMRTE, copy anything or switch to Football Manager until it's done."), and the window's sentence names Football Manager in front on its own desktop as a cause. The dry run lost FMRTE's window twice when the game came to the front on its own full-screen desktop.
- **Ruling N. The sample window refreshes from the scripted FMRTE,** so the button can be tried with `--sample-data` without FMRTE (the spec's section 6.7); the pictures and the scroll check keep no FMRTE.
- **Ruling O. This task's worker wrote the notes and ran the full tests only.** The install, the owner's checks and finishing the branch are left to the end, after the review of the whole branch and a rebase onto the current `fm27-native`, so the installed app does not roll back the other session's committed work.
- **Beyond the rulings:**
  - **A squad whose club tab closes after the first team was copied fails with its own sentence** ("The FMRTE tab for Oxford City was closed during the refresh, so the U21s were not fetched."), where the first draft said that none of the three squads was fetched.
  - **A fixture given another opponent during the run is left alone** with its own sentence, beside one confirmed or deleted.
  - **A run that fetched nothing is headed "Not refreshed",** as a stopped one is.
  - **The live FMRTE waits for the tab's content to change and for the grid to show the new squad** before copying, with time limits, so the league search does not read the last tab's side rail and the U21s are not copied from the first team's grid. It does not write the clipboard back when nothing was copied.
  - **The opponent's progress line reads "Fetching Wycombe's squad from FMRTE".**
  - **The notes in the report sit after what came in, apart from "Not fetched",** so the line saying where the league was found does not read as a failure. Core gives the lines in order with their kinds (`RefreshReport.noteLines`).
- **Ruling P. The league search reads every competition's tab and keeps the table with the most teams,** where it kept the first tab whose copy had a field equal to the club's name, which a cup's group table would also pass. The model hands the fetcher a check (`RefreshRequest.leagueTeams`): the league table's own importer, with the run's FMRTE settings file, the club and the paste's parameters, giving the number of teams when the copy reads as a table with the club in it. The first of two tables of one size is kept; no tab that reads gives the no-league sentence; a tab named in Settings is still copied without searching. The model keeps the found tab in Settings, and says so, only when the table's importer accepted its copy, so a refused copy leaves the next run to search again. The dry run reads FMRTE's settings file for the same check.
- **Ruling Q. The final review's other findings were fixed:**
  - **A copy that is the same text as an earlier part's is refused,** with "FMRTE copied the same rows for the U21s as for the first team, so the U21s were not fetched." (`RefreshText.notTheGrid`, reworded). The live window takes a squad row as showing once the grid's first 400 texts change, so a grid that redrew for another reason could still show the squad before, and the three squads share one shape, so the importer would have read the first team as the U21s, moving 38 players and ending their individual-training settings. The opponent's copy is checked against the squads' the same way. This replaces the decision above that no check of a copy was needed for the case of the grid.
  - **A keyboard layout that does not type "a" and "c" on key codes 0 and 8 stops the run before anything is touched** (`FMRTEReadiness.keyboardLayoutUnsupported`, "Your keyboard layout isn't one the app can copy with, so nothing was fetched from FMRTE. Switch to a layout with A and C where British and U.S. keyboards have them, then refresh again."). The keys are sent by position: on AZERTY code 0 is Q, and Command-Q would quit FMRTE. The live window reads the layout with Command held and without, on the main thread as the input source functions require, before the run and again before each copy; a layout switched during a run fails every part left with that sentence, as a window that goes fails them with its own.
  - **Scouting's "Paste players" does nothing and is disabled during a run,** as the other pastes are.
  - **A sentence given for more than one part is shown once** in the report (the window's, when it goes part-way), and **a club's tab with no Squads section gives one line for the three squads,** as a missing tab does ("FMRTE's Oxford City tab shows no Squads section, so none of the three squads was fetched.").
  - **The comment on the 2-second Accessibility limit says it bounds calls on FMRTE's application element only.**

## Limits and small faults left

- **A run takes about 33 seconds, not the design's 20:** five parts of about 6.6 seconds each, almost all of it the 6 seconds left after each refresh press. A shorter wait needs its own test against the real window.
- **A run with the league's tab named in Settings was not timed;** the dry runs all found it by searching. It should take about the same.
- **The install and the owner's four checks** (the spec's section 9) are still to come.
- **The signing identity is read from the file's first line untrimmed;** a stray space fails the signing loudly.
- **The test of the opponent's paste from text checks only a squad that reads.**
- **The scripted FMRTE keeps two near-duplicate records of the clipboard being kept,** and closing the tab showing leaves its selected squad row as it was.
- **A part that never reaches FMRTE reports no progress,** so the count in the progress line can skip a number.
- **The league search selects every tab in turn and refreshes every competition, since it reads them all to keep the biggest table;** it could skip the club's and the opponent's tabs. With the first match kept it found the league in 6.6 seconds on the owner's save; reading every competition adds about 6.6 seconds for each other competition's tab open, which was not timed. Naming the league's tab in Settings, which the first run does, avoids the search. A tab closing during the search can make it miss the next tab. A tab named in Settings is copied without checking that the club is in its table.
- **A refused league copy also shows on the League screen,** as a refused paste does.
- **Not caught during a run:** the date moving past the next fixture, or the owner saving an edit to it (a deleted, confirmed or renamed fixture is caught).
- **Not pinned by a test:** that the progress is cleared after a stop for the club, the settings file or the permission, and that a run counts as going before its first wait.
- **Progress updates are not certain to arrive in order,** and one could replace a later one.
- **The live FMRTE:** the 2-second limit on each Accessibility call is set on the app's element only; a copy is read as soon as the clipboard's count moves, so a copy written in two steps could be read empty; a copy that arrives after the 3-second limit makes the clipboard's restore take it for the owner's; any titled radio button in a tab's content is taken for a section; two small limits (the first 400 texts compared to see a tab change, and 200 steps up from the focus to find the grid) are not named.
- **The paste's note stays beside the cards during a run** until the report replaces it, and in the narrow window a report with long warnings runs past the bottom and scrolls.
- **"Not found yet",** the Settings field's prompt, is the builder's wording.
- **The fetch blocks one thread of Swift's cooperative pool for the run's length** (about 33 seconds), the known anti-pattern for a detached task; harmless on this Mac, where nothing else waits on that pool for long.
- **Quitting the app during a run leaves FMRTE's rows on the clipboard and FMRTE on the last tab the run used,** since the putting back runs at the run's end.
- **An importance the owner saves on the next fixture during a run is replaced by the suggested one** when the opponent's squad is read onto it, as after a paste of their squad.
- **Two squads with no players would copy the same text,** so the second would be refused as a copy of the first; neither the owner's U21s nor U18s has ever been empty.
- **The keyboard layout check has not been run:** no test reaches the live window, and neither the app nor the dry run was run against FMRTE after it was added; that the owner's layout passes it and AZERTY fails it rests on the layouts' published key positions. A layout that types "a" and "c" there only with Command held (such as Dvorak with QWERTY under Command) is refused, the safe side.
- **Not checked in a picture:** Scouting's paste button disabled during a run, the League screen's and the fixture editor's paste buttons disabled during a run, and the look in a running window (the buttons enabling again, hover). The light and dark pictures are byte-identical on every screen, as before this change.
