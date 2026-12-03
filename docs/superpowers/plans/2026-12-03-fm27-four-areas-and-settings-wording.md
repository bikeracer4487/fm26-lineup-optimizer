# Four Areas in the Top Row, and Settings Wording: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Replace the eight pills and the "More" menu with four areas whose screens are tabs, and make three Settings controls say what the evidence now supports.

**Architecture:** `Navigation.screen` (with `elevensView` and `trainingView`) stays the one truth for what is shown; two new enums in `LineupAppCore`, `Area` and `AreaTab`, work out the pill and tab from it and set it when one is chosen. `RootView` draws the pills in row 1 and the area's tabs in row 2, and each screen gives up its own large title. The Settings sentences move to the engine's `AdvisorText`, built from `EngineParameters`.

**Tech Stack:** Swift 6, SwiftUI and Observation, Swift Testing; the two packages `LineupEngine/` and `LineupApp/`; no third-party code.

**Spec:** `docs/superpowers/specs/2026-12-03-fm27-four-areas-and-settings-wording-design.md`. Read it and `CLAUDE.md` before any task.

## Global Constraints

- Work on branch `fm27-native`. Say why in each commit message.
- The engine decides; the app shows. Every sentence of evidence or advice is the engine's (`AdvisorText`), shown as written. Core holds only plain labels and headings; a view holds layout only.
- Every colour, typeface and measure comes from `Theme`; no view holds a literal.
- No lazy stack holds a screen's rows; the scroll check must pass.
- Nothing the owner reads is an id or a code.
- Every `switch` over an enum of the app or engine is exhaustive, with no `default`.
- Test output is clean: no build warnings.
- No engine figure changes. No screen is merged, split or removed; nothing a screen works out changes.
- What is saved does not change: `TrainingIntensity`'s raw values stay `low`, `medium`, `high`; no saved setting is rewritten on load.
- Nothing in a test or a picture run touches `~/Library/Application Support` or the real clipboard.
- Tests while working: `cd LineupEngine && swift test --filter <name>` and `tools/test_app.sh --filter <name>` (from the repository root). Pictures: the command in `CLAUDE.md`, "Draw the screens without opening a window".

## Review Focus

1. **A button elsewhere sends the owner to a screen in another area** (a notice's "Go to Tactics" while on Match day): the pill and the tab follow, and that area then remembers the tab. Test in Task 1.
2. **Elevens chosen while the Depth view is showing:** it shows the eleven last looked at (First XI before any), never Depth; and going back to the Squad area returns to Depth if Depth was last. Test in Task 1.
3. **The Contracts count at none, 1 and many** on both the Contracts tab and the Transfers pill, with "1 player" in the singular for assistive technology. Test in Task 1.
4. **A saved Lineup stability between the slider's steps** (0.37 from the old continuous slider): it reads "37%" and stays 0.37 until the slider is moved. Test in Task 6.
5. **The smallest window (760 points):** row 1 falls back to two lines and the Transfers tabs with a count still fit or wrap without clipping. No unit test can see it; the pictures named in Task 4 are looked at.

---

## File structure

| File | Change | Responsibility |
|---|---|---|
| `LineupApp/Sources/LineupAppCore/Area.swift` | create | `Area`, `AreaTab`, their titles, and the titles with the Contracts count |
| `LineupApp/Sources/LineupAppCore/Navigation.swift` | modify | the tab and area shown, choosing one, what each area remembers |
| `LineupApp/Sources/LineupAppCore/Screen.swift` | modify | loses the pill and menu lists; gains `destinationTitle` |
| `LineupApp/Sources/LineupAppCore/ContractsPresentation.swift` | modify | loses `pillTitle(_:count:)` and `pillAccessibilityLabel(_:count:)` |
| `LineupApp/Sources/LineupAppUI/Board/BoardFrame.swift` | modify | `TopRow` draws the area pills and Settings; `MorePill` goes |
| `LineupApp/Sources/LineupAppUI/Board/AreaTabsRow.swift` | create | row 2 |
| `LineupApp/Sources/LineupAppUI/RootView.swift` | modify | places row 2 |
| each screen under `LineupApp/Sources/LineupAppUI/` | modify | gives up its large title |
| `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Settings.swift` | create | the three Settings sentences and the intensity names |
| `LineupApp/Sources/LineupAppCore/SettingsPresentation.swift`, `FixturePresentation.swift` | modify | stability's figure; the intensity names from the engine |
| `LineupApp/Sources/LineupAppUI/Settings/SettingsScreen.swift` | modify | shows the engine's sentences |

---

### Task 1: The areas and tabs in Core

**Files:**
- Create: `LineupApp/Sources/LineupAppCore/Area.swift`
- Modify: `LineupApp/Sources/LineupAppCore/Navigation.swift`, `Screen.swift`, `MatchPresentation.swift:551-560`, `AdvicePresentation.swift:13`
- Test: create `LineupApp/Tests/LineupAppCoreTests/AreaTests.swift`; modify `MatchPresentationTests.swift` and any test that pins the two "Squad screen" sentences or "Go to Squad"

**Interfaces:**
- Consumes: `Screen`, `ElevensView`, `TrainingView`, `Navigation` as they are.
- Produces:

```swift
public enum Area: String, CaseIterable, Identifiable, Sendable {
    case matchDay, squad, training, transfers
    public var title: String          // "Match day", "Squad", "Training", "Transfers"
    public var tabs: [AreaTab]        // in the order of the spec's section 5
}

public enum AreaTab: String, CaseIterable, Identifiable, Sendable {
    case matchSelection, fixtures, league, rest            // Match day
    case players, tactics, elevens, depth                  // Squad
    case retraining, mentoring, individual                 // Training
    case scouting, removal, contracts, offers              // Transfers
    public var title: String    // the screen's `title`; "Players" for .players; "Depth"; the TrainingView's title
    public var area: Area
    public var screen: Screen
    /// The tab that shows this: nil for Settings and for no screen.
    public static func shown(screen: Screen?, elevensView: ElevensView, trainingView: TrainingView) -> AreaTab?
}

extension Navigation {
    public var tab: AreaTab? { get }
    public var area: Area? { get }
    public func show(_ tab: AreaTab)     // sets screen and, for elevens, depth and Training's three, the view
    public func show(_ area: Area)       // the area's remembered tab, else its first
}

extension AppModel {   // in Area.swift; `count` is `contractsCount`
    public static func title(_ tab: AreaTab, count: Int?) -> String               // "Contracts 3"; others their title
    public static func accessibilityLabel(_ tab: AreaTab, count: Int?) -> String  // "Contracts, 3 players"
    public static func title(_ area: Area, count: Int?) -> String                 // "Transfers 3"; others their title
    public static func accessibilityLabel(_ area: Area, count: Int?) -> String    // "Transfers, 3 players on Contracts"
}

extension Screen {
    /// The name a button that leads here uses: the tab's, so "Players" for the Squad screen; else `title`.
    public var destinationTitle: String { get }
}
```

`Screen.isInMenu`, `rowScreens`, `menuScreens`, the three `more…` members, `pillTitle` and `AppModel.pillTitle`/`pillAccessibilityLabel` stay until Task 2 removes them with the views that use them.

- [x] **Step 1: Write the failing tests** in `AreaTests.swift` (`@MainActor` where `Navigation` is used):

```swift
@Test func theAreasHoldTheirTabsInOrder() {
    #expect(Area.allCases.map(\.title) == ["Match day", "Squad", "Training", "Transfers"])
    #expect(Area.matchDay.tabs.map(\.title) == ["Match Selection", "Fixtures", "League", "Rest"])
    #expect(Area.squad.tabs.map(\.title) == ["Players", "Tactics", "Elevens", "Depth"])
    #expect(Area.training.tabs.map(\.title) == ["Retraining", "Mentoring", "Individual"])
    #expect(Area.transfers.tabs.map(\.title) == ["Scouting", "Player Removal", "Contracts", "Offers"])
    #expect(Area.allCases.flatMap(\.tabs) == AreaTab.allCases)
    #expect(AreaTab.allCases.allSatisfy { $0.area.tabs.contains($0) })
}

@Test func everyScreenButSettingsIsUnderATab() {
    #expect(Set(AreaTab.allCases.map(\.screen)) == Set(Screen.allCases).subtracting([.settings]))
    #expect(AreaTab.shown(screen: .settings, elevensView: .first, trainingView: .retraining) == nil)
    #expect(AreaTab.shown(screen: nil, elevensView: .first, trainingView: .retraining) == nil)
}

@Test func theTabShownFollowsTheScreenAndItsView() {
    #expect(AreaTab.shown(screen: .squad, elevensView: .depth, trainingView: .mentoring) == .players)
    #expect(AreaTab.shown(screen: .elevens, elevensView: .first, trainingView: .mentoring) == .elevens)
    #expect(AreaTab.shown(screen: .elevens, elevensView: .second, trainingView: .mentoring) == .elevens)
    #expect(AreaTab.shown(screen: .elevens, elevensView: .depth, trainingView: .mentoring) == .depth)
    #expect(AreaTab.shown(screen: .training, elevensView: .depth, trainingView: .mentoring) == .mentoring)
    #expect(AreaTab.shown(screen: .training, elevensView: .depth, trainingView: .individual) == .individual)
}

@Test func choosingATabSetsTheScreenAndItsView() {
    let navigation = Navigation()
    navigation.show(.depth)
    #expect(navigation.screen == .elevens && navigation.elevensView == .depth && navigation.tab == .depth)
    navigation.show(.individual)
    #expect(navigation.screen == .training && navigation.trainingView == .individual)
    navigation.show(.contracts)
    #expect(navigation.screen == .contracts && navigation.area == .transfers)
}

@Test func elevensShowsTheElevenLastLookedAtNeverDepth() {       // Review Focus 2
    let navigation = Navigation()
    navigation.show(.depth); navigation.show(.elevens)
    #expect(navigation.elevensView == .first)
    navigation.elevensView = .second
    navigation.show(.depth); navigation.show(.elevens)
    #expect(navigation.elevensView == .second)
}

@Test func anAreaRemembersItsLastTab() {
    let navigation = Navigation()                                 // starts on .squad
    navigation.show(.transfers)
    #expect(navigation.tab == .scouting)                          // first tab before any was shown
    navigation.show(.offers); navigation.show(.squad)
    #expect(navigation.tab == .players)
    navigation.show(.depth); navigation.show(.matchDay); navigation.show(.squad)
    #expect(navigation.tab == .depth)                             // Review Focus 2
    navigation.show(.transfers)
    #expect(navigation.tab == .offers)
}

@Test func aScreenSetFromElsewhereIsRememberedByItsArea() {       // Review Focus 1
    let navigation = Navigation(screen: .matchSelection)
    navigation.screen = .tactics                                  // as ShowScreen and a notice's button do
    #expect(navigation.area == .squad && navigation.tab == .tactics)
    navigation.show(.matchDay); navigation.show(.squad)
    #expect(navigation.tab == .tactics)
    navigation.screen = .settings
    #expect(navigation.area == nil && navigation.tab == nil)
    navigation.show(.squad)
    #expect(navigation.tab == .tactics)
}

@Test func theContractsCountIsOnItsTabAndOnTransfers() {          // Review Focus 3
    #expect(AppModel.title(AreaTab.contracts, count: 3) == "Contracts 3")
    #expect(AppModel.title(AreaTab.contracts, count: nil) == "Contracts")
    #expect(AppModel.title(AreaTab.offers, count: 3) == "Offers")
    #expect(AppModel.title(Area.transfers, count: 3) == "Transfers 3")
    #expect(AppModel.title(Area.transfers, count: nil) == "Transfers")
    #expect(AppModel.title(Area.squad, count: 3) == "Squad")
    #expect(AppModel.accessibilityLabel(AreaTab.contracts, count: 1) == "Contracts, 1 player")
    #expect(AppModel.accessibilityLabel(AreaTab.contracts, count: 3) == "Contracts, 3 players")
    #expect(AppModel.accessibilityLabel(Area.transfers, count: 1) == "Transfers, 1 player on Contracts")
    #expect(AppModel.accessibilityLabel(Area.transfers, count: 3) == "Transfers, 3 players on Contracts")
    #expect(AppModel.accessibilityLabel(Area.transfers, count: nil) == "Transfers")
}

@Test func aButtonToTheSquadScreenNamesItsTab() {
    #expect(Screen.squad.destinationTitle == "Players")
    #expect(Screen.allCases.filter { $0.destinationTitle != $0.title } == [.squad])
    #expect(MatchPresentation.goTo(.squad) == "Go to Players")
    #expect(MatchPresentation.goTo(.removal) == "Go to Player Removal")
}
```

- [x] **Step 2: Run them and see them fail.** `tools/test_app.sh --filter AreaTests`. Expected: does not compile (`Area` not found).

- [x] **Step 3: Implement.**
  - `Area.swift`: the two enums and the four `AppModel` functions.
  - `Navigation`: `tab`, `area`, `show(_:)` twice, and two private stores, the tab each area last showed and the eleven last looked at (`.first` or `.second`). Both are recorded whenever `screen`, `elevensView` or `trainingView` changes, by any route, and seeded from the starting screen in `init`. Use `didSet` on the three properties; if the Observation macro refuses observers there, make the three computed over private stored ones.
  - `Screen.destinationTitle`; `MatchPresentation.goTo` uses it.
  - The two sentences: `MatchPresentation.swift:559` becomes "No squad yet. Import your first team on Players, under Squad, to get a lineup." and `AdvicePresentation.swift:13` the same ending "to get advice."

- [x] **Step 4: Run the tests.** `tools/test_app.sh --filter AreaTests`, then `tools/test_app.sh`; correct the tests that pinned the old two sentences and "Go to Squad". Expected: all pass, no warnings.

- [x] **Step 5: Commit** (`Area.swift`, `Navigation.swift`, `Screen.swift`, the two presentation files, the tests). Message: why the areas exist and that the views follow in the next commit.

---

### Task 2: The header, with Match Selection and Rest under it

**Files:**
- Create: `LineupApp/Sources/LineupAppUI/Board/AreaTabsRow.swift`
- Modify: `LineupApp/Sources/LineupAppUI/Board/BoardFrame.swift` (`TopRow`, remove `MorePill`), `RootView.swift`, `Theme.swift`, `Match/MatchSelectionScreen.swift:55`, `Advice/RestScreen.swift`, `Advice/AdviceGate.swift`
- Modify: `LineupApp/Sources/LineupAppCore/Screen.swift`, `ContractsPresentation.swift:261-279`
- Test: `LineupApp/Tests/LineupAppCoreTests/ScreenTests.swift`, `ContractsPresentationTests.swift:461-474`

**Interfaces:**
- Consumes: everything Task 1 produces.
- Produces: `AreaTabsRow(model: AppModel, navigation: Navigation)`, a view; `Theme.AreaTab` (the row's measures); `AdviceGate` no longer draws a screen's title (its `showsHeading` parameter goes, and its `header` is drawn alone).

- [x] **Step 1: Remove the menu from Core and its tests.** Delete `Screen.isInMenu`, `rowScreens`, `menuScreens`, `moreTitle`, `moreAccessibilityLabel`, `morePillTitle(current:)`, `pillTitle`, and `AppModel.pillTitle(_:count:)` and `pillAccessibilityLabel(_:count:)`. In `ScreenTests` delete the tests of those and keep the tests of `title`; in `ContractsPresentationTests` replace the four pill assertions and the one on `model.contractsCount` with the same checks on `AppModel.title(AreaTab.contracts, count:)`.

- [x] **Step 2: Draw row 1.** `TopRow` lists `Area.allCases` as `ScreenPill`s (title and accessibility label from `AppModel.title(_:count:)` and `accessibilityLabel(_:count:)`, current when `navigation.area == area`, action `navigation.show(area)`), then a `ScreenPill` reading `Screen.settings.title`, current on Settings. Keep the `ViewThatFits` fallback as it is. Delete `MorePill`; `PillLabel` keeps `showsChevron` only if something still uses it.

- [x] **Step 3: Draw row 2.** `AreaTabsRow` shows `navigation.area?.tabs` as buttons in the display face at `Theme.TypeSize.title`, the chosen in `Theme.Colour.ink` with a marker-blue underline, the others in `Theme.Colour.mutedInk`; each says to assistive technology whether it is chosen, as `BoardTabs` does, and the Contracts tab carries the count. With no area (Settings) it is `BoardHeading(Screen.settings.title, size: Theme.TypeSize.title)`. It must not look like `BoardTabs`: larger, in the display face. It wraps (`FlowLayout`) when the window is too narrow for one line. Its measures go in a new `Theme.AreaTab`. `RootView` places it between `NoticeNotes` and `ScreenView`.

- [x] **Step 4: Take the large title off Match Selection, Rest and Settings.** Match Selection's not-ready title (`MatchSelectionScreen.swift:55`) goes. `AdviceGate` loses `showsHeading` and both `BoardHeading(screen.title, …)`; its callers that passed `showsHeading: false` drop the argument; the Rest screen then starts with its content. `SettingsScreen.swift:16` goes. The other screens still draw their own titles until Task 4, so each shows its name twice for now.

- [x] **Step 5: Build and test.** `cd LineupApp && swift build`, then `tools/test_app.sh`. Expected: builds with no warnings; all pass.

- [x] **Step 6: Draw the pictures** with the command in `CLAUDE.md` and look at `match-light.png`, `match-narrow-light.png`, `match-empty-light.png`, `rest-light.png`, `rest-small-light.png` and `settings-light.png` in `LineupApp/.build/pictures/`. Check: row 1 is one line at the default window; the tabs row cannot be mistaken for "Team sheet / Starts"; nothing is clipped at the smallest window.

- [x] **Step 7: Commit.**

---

### Task 3: The owner looks at the header

This is a stop. Nothing after it is built until the owner has answered.

- [x] **Step 1: Show the owner** `match-light.png`, `rest-light.png`, `settings-light.png` and `match-narrow-light.png` (open them on the Mac, and send them with SendUserFile). Say whether row 1 fits one line at the default window.
- [x] **Step 2: Ask in a selectable question,** recommended option first: the header as drawn; or, if row 1 did not fit one line, which gives (a taller header, a smaller date note, the tabs sharing row 1 with the pills); or changes he names to the tabs' look.
- [x] **Step 3: Make what he asks for,** draw the pictures again, show them, and commit. Record his answer in the spec under a new heading "What the owner said of the header".

---

### Task 4: The other screens give up their titles

**Files:**
- Modify, each losing `BoardHeading(Screen.<x>.title, size: Theme.TypeSize.title)` and keeping the rest of its first row: `Squad/SquadScreen.swift:23,101`, `Tactics/TacticsScreen.swift:54,73`, `Fixtures/FixturesScreen.swift:36`, `League/LeagueScreen.swift:22`, `Advice/OffersScreen.swift:65`, `Advice/TrainingScreen.swift:50-52`, `Advice/ElevensScreen.swift:67`
- Modify: `LineupApp/Sources/LineupAppCore/AdviceState.swift` (`ElevensView`)
- Test: `LineupApp/Tests/LineupAppCoreTests/ElevensPresentationTests.swift` or `AreaTests.swift`

**Interfaces:**
- Consumes: Tasks 1 and 2.
- Produces: `ElevensView.elevens: [ElevensView]`, `[.first, .second]`, the choices of the Elevens tab's own switch.

- [x] **Step 1: Write the failing test.**

```swift
@Test func theElevensSwitchOffersTheTwoElevens() {
    #expect(ElevensView.elevens == [.first, .second])
    #expect(ElevensView.elevens.map(\.title) == ["First XI", "Second XI"])
}
```

- [x] **Step 2: Run it and see it fail,** then add `ElevensView.elevens`.

- [x] **Step 3: Change the screens.**
  - Training: the title and its `BoardTabs` go; the row keeps Mentoring's squad menu and is not drawn on the other two tabs.
  - Elevens: the switch offers `ElevensView.elevens` and is drawn only on the Elevens tab; on Depth the row is the tactic menu alone.
  - Squad, Tactics, Fixtures, League, Offers: the title goes; what shared its row stays, at the leading edge. A row left empty is not drawn.
  - Scouting, Player Removal, Contracts: already under `AdviceGate`, done by Task 2; check each first row reads well without the title.
  - No screen's content, sentences or controls change otherwise.

- [x] **Step 4: Build and test.** `cd LineupApp && swift build`; `tools/test_app.sh`. Expected: clean; all pass.

- [x] **Step 5: Pictures.** Draw them all. Look at the main and the smallest-window picture of every screen (`squad`, `squad-narrow`, `tactics`, `tactics-small`, `fixtures`, `fixtures-small`, `league`, `league-small`, `match`, `match-narrow`, `elevens`, `elevens-small`, `elevens-depth`, `elevens-depth-small`, `rest`, `rest-small`, `training`, `training-small`, `training-mentoring`, `training-mentoring-small`, `training-individual`, `training-individual-small`, `removal`, `removal-small`, `contracts`, `contracts-small`, `scouting-needs`, `scouting-needs-small`, `scouting-candidates`, `scouting-candidates-small`, `offers`, `offers-small`, `settings`, `settings-narrow`, each `-light.png`). Check on each: one name for the place, in row 2; the screen's own switch looks unlike row 2; at the smallest window the Transfers tabs with the count are whole (Review Focus 5).

- [x] **Step 6: Scroll check.** Run the command in `CLAUDE.md`. Expected: exit 0.

- [x] **Step 7: Commit.**

---

### Task 5: The Settings sentences in the engine

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+Settings.swift`
- Test: create `LineupEngine/Tests/LineupEngineTests/AdvisorTextSettingsTests.swift`

**Interfaces:**
- Consumes: `EngineParameters.fm27` (`trainingIntensityRecovery`, `injuryProneFloor`, `stabilityRecentBonus`, `stabilityAnchorBonus`, `stabilityAnchorRun`), `TrainingIntensity`.
- Produces:

```swift
extension AdvisorText {
    public static func trainingIntensityName(_ intensity: TrainingIntensity) -> String
    public static var trainingIntensityHelp: String { get }
    public static var conditionFloorHelp: String { get }
    public static var lineupStabilityHelp: String { get }
}
```

- [x] **Step 1: Write the failing tests.** Each pins the whole sentence, then shows a figure in it is the engine's.

```swift
@Test func theIntensityNamesAreTheGamesWords() {
    #expect(TrainingIntensity.allCases.map(AdvisorText.trainingIntensityName) == ["Half or less", "Normal", "Double"])
}

@Test func trainingIntensitySaysWhatToSetAndWhatItRestsOn() {
    #expect(AdvisorText.trainingIntensityHelp
        == "Set it to what your players in Good and Excellent condition train at, on the game's Training Intensity tab. "
        + "The plan brings condition back 20% faster between matches at Half or less and 20% slower at Double, and "
        + "jadedness falls the same way for a player whose own rate your imports have not yet measured. These figures "
        + "are carried over from FM26; FM27's testers report the direction, not the size.")
    let recovery = EngineParameters.fm27.trainingIntensityRecovery.value
    #expect(recovery[.low] == 1.2 && recovery[.high] == 0.8)     // the two 20%s
}

@Test func theConditionFloorSaysWhatWasMeasuredAndWhatAnOwnFloorDoes() {
    #expect(AdvisorText.conditionFloorHelp
        == "Players below this condition are left out of every match unless you pick them yourself. In the lab's "
        + "replays about 9 starters in 1,000 were injured in a match when fresh, 13 at 70 to 74% condition, 23 at 65 "
        + "to 69% and 52 at 60 to 64% (FM27 measured). With the engine's floor, a player with Injury Proneness 15 or "
        + "over is left out below 75%; a floor of your own is the floor for everyone, so he loses that higher one.")
    let rule = EngineParameters.fm27.injuryProneFloor.value
    #expect(rule.fromInjuryProneness == 15 && rule.floor == 0.75)
}

@Test func lineupStabilitySaysHowMuchItAdds() {
    #expect(AdvisorText.lineupStabilityHelp
        == "At Full, a player who held a slot in his last start is rated 2% higher there, and 5% higher when he held "
        + "it in each of his last 3 starts. A lower setting gives that share of it. Off picks the best eleven each time.")
    let parameters = EngineParameters.fm27
    #expect(parameters.stabilityRecentBonus.value == 0.02 && parameters.stabilityAnchorBonus.value == 0.05
        && parameters.stabilityAnchorRun.value == 3)
}
```

- [x] **Step 2: Run them and see them fail.** `cd LineupEngine && swift test --filter AdvisorTextSettingsTests`. Expected: does not compile.

- [x] **Step 3: Implement.** Every figure but the four injury counts is printed from `EngineParameters.fm27` (the percentages from the recovery factors and the two bonuses, 15 and 75% from the rule, 3 from the run). The injury counts are a measurement, written as `conditionFloor`'s source writes them (8.7, 13.0, 23, 52 per 1,000).

- [x] **Step 4: Run them, then the engine's suite.** `swift test --filter AdvisorTextSettingsTests`; `swift test`. Expected: all pass, no warnings.

- [x] **Step 5: Commit.**

---

### Task 6: Settings shows them

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/SettingsPresentation.swift`, `FixturePresentation.swift:9-17`, `LineupApp/Sources/LineupAppUI/Settings/SettingsScreen.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/SettingsPresentationTests.swift`

**Interfaces:**
- Consumes: Task 5's four members.
- Produces: `AppSettings.stabilityText(_ value: Double) -> String`; `TrainingIntensity.displayName` returns `AdvisorText.trainingIntensityName(self)`; `AppSettings.conditionFloorExplanation` is deleted.

- [x] **Step 1: Write the failing tests** in `SettingsPresentationTests`; delete `theConditionFloorSaysWhatItDoes`, which Task 5's test replaces.

```swift
@Test func stabilityReadsOffOrItsShare() {                        // Review Focus 4
    #expect(AppSettings.stabilityText(0) == "Off")
    #expect(AppSettings.stabilityText(0.5) == "50%")
    #expect(AppSettings.stabilityText(0.37) == "37%")
    #expect(AppSettings.stabilityText(1) == "100%")
}

@Test func aSavedStabilityBetweenStepsIsLeftAsItIs() throws {     // Review Focus 4
    var settings = AppSettings(currentDate: today)
    settings.plan.stability = 0.37
    let read = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
    #expect(read.plan.stability == 0.37)
}

@Test func theIntensityChoicesAreTheEngines() {
    #expect(TrainingIntensity.allCases.map(\.displayName) == ["Half or less", "Normal", "Double"])
    #expect(TrainingIntensity.high.rawValue == "high")            // what is saved does not change
}
```

- [x] **Step 2: Run them and see them fail.** `tools/test_app.sh --filter SettingsPresentationTests`.

- [x] **Step 3: Implement in Core,** then in `SettingsScreen`:
  - Training intensity's explanation is `AdvisorText.trainingIntensityHelp`.
  - Lineup stability: `step: 0.05`, `low: "Off"`, `high: "Full"`, `readout: AppSettings.stabilityText`, explanation `AdvisorText.lineupStabilityHelp`. The setting is not rounded when read; only a move of the slider changes it.
  - Condition floor's explanation is `AdvisorText.conditionFloorHelp`.

- [x] **Step 4: Build and test.** `cd LineupApp && swift build`; `tools/test_app.sh`. Expected: clean; all pass.

- [x] **Step 5: Pictures.** Draw them; look at `settings-light.png`, `settings-narrow-light.png` and `settings-tall-light.png`: the three intensity choices fit their row, each explanation wraps inside the reading width, and stability has its figure.

- [x] **Step 6: Commit.**

---

### Task 7: The notes, the proposal, and the last checks

**Files:**
- Modify: `docs/notes/proposed-changes-from-research.md`, `docs/notes/app.md`, `docs/notes/history.md`, `CLAUDE.md`, this plan (its closing sections)

- [x] **Step 1: Add the proposal** after P21 in `docs/notes/proposed-changes-from-research.md`, as **P22. Condition recovery measured from the imports**: what the spec's section 7.2 says, that the lab cannot measure it (it plays matches only), that each `FitnessReading` holds the day, the condition and the matches since, that the rate depends on condition so whether the readings can fit it is not checked, and that Training intensity could then go. Not built, not decided.
- [x] **Step 2: `docs/notes/app.md`.** Rewrite "The top row and the More menu" as "The top row: areas and tabs" (the table of the spec's section 5, how the tab is worked out, what an area remembers, the count); correct each screen's section where it describes a title row; add the Settings wording to its section; add "Pictures checked" for this change, naming those of Tasks 2, 4 and 6 and what was not checked in the running app.
- [x] **Step 3: `docs/notes/history.md`.** One entry: what the owner asked, the three directions and his choice, what he said at Task 3, the Settings check's table and his three choices, the calls that are his to change (the spec's section 5 list and 7.1's band call).
- [x] **Step 4: `CLAUDE.md`.** Add the design and plan to the list in the order built; change 'the top row and the "More" menu' in the pointer to `docs/notes/app.md`; correct the two test counts from the runs below.
- [x] **Step 5: The full runs.** `cd LineupEngine && swift test`; `tools/test_app.sh`; `cd LineupApp && swift test` in the background (eight to twelve minutes); the scroll check. Expected: all pass, exit 0, no warnings.
- [x] **Step 6: Close this plan** with two sections, "Decisions that changed during the build" and "Limits and small faults left", as the earlier plans do.
- [x] **Step 7: Commit.** Then ask the owner, in a selectable question, whether to install (`tools/build_app.sh`, which replaces the real app) and whether to push; before a push look at every unpushed commit, then move `main` forward as `CLAUDE.md` says.

---

## Decisions that changed during the build

- **The proposal is P25, not P22.** P22 to P24 were taken by the reading of Studies 41 to 43.
- **`AdviceGate` lost its `screen` parameter** (Task 4). It wrote the title and nothing else with it; nine call sites changed.
- **Mentoring's squad menu sits at the start of its row.** It was at the far end of the title's row; alone on a row, a control at the far end read as stranded in the picture.
- **The tabs row needed no change after the owner's look** (Task 3): he chose it as drawn, at 28 points.
- **One more test changed than the plan named:** `FixtureWordsTests.eachImportanceAndIntensityHasItsName` pinned "Low", "Medium", "High".
- **Tests added beyond the plan's:** that a Training tab chosen on the screen is remembered by its area, that the sample's count is on the Transfers pill, and that the floor's sentence gives the counts its parameter's source gives.
- **The README's list of screens was rewritten** by area; the plan did not name the README.

## After the review (3 December 2026)

One fresh reviewer read the whole change (7333a47 to 2947698) and found nothing critical or important. It confirmed that every screen is reachable, that the pill and tab chosen are worked out from the screen and cannot disagree with it, that the observers on `Navigation` behave as the code assumes, and that the three sentences say what the engine does. Of its nine minor points the owner chose to fix four:

- **The test of what an area remembers** started on Match day's first tab, so it passed with the start not remembered. It starts on League now, and was seen to fail with `remember()` taken out of `Navigation.init`.
- **That a slider saves only when a drag ends somewhere new** was in the view and untested. It is `SliderDraft` in Core, with a test: a slider never dragged saves nothing, which is what keeps a saved value between the steps as it was (Review Focus 4).
- **The `rest-more` pictures** were still drawn, under a comment naming the "More" pill. They and the comment are gone.
- **The scroll check** opened Elevens on First XI only. It opens Depth too (46 lists).

## Limits and small faults left

- **From the review, not fixed:** a saved stability under 0.5% reads "0%" while still applied; the slider's end words "Off" and "Full" are literals in the view, not tied to the engine's sentence that names them; a missing entry in `trainingIntensityRecovery` would print "0% faster" in the sentence (the planner treats one the same way, and `FitnessModel` reports it); the Contracts count is read twice a pass, by the pills and by the tabs (it is read from the kept report); and "Choose a screen above." in `RootView` can no longer be reached.

- **At the smallest window (760 points) Transfers' four tabs take two lines,** "Offers" on the second. The owner saw it and kept the size.
- **Which condition bands to read for Training intensity is a guess** (Good and Excellent), and the setting's figures are still carried over from FM26. P25 would replace them with a rate measured from the imports.
- **What an area remembers is lost when the app closes,** and the app always opens on Players.
- **`Screen.title` for the Squad screen is still "Squad"** while its tab reads "Players"; `Screen.destinationTitle` is what a button uses. Nothing else shows `Screen.squad.title` to the owner.
- **Not checked in the running app:** the pills and tabs under the pointer and the keyboard, VoiceOver's reading of the labels (the chosen tab also carries the header trait), and the stability slider snapping to its steps when dragged, or drawing a saved value between steps a little off before it is touched. The pictures checked are listed in `docs/notes/app.md`.
- **The long explanations above some screens' content are as they were.**

