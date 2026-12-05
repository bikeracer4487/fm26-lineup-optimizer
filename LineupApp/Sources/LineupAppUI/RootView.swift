import LineupAppCore
import SwiftUI

/// Shows another screen on the board. `RootView` owns which screen is shown and puts this in the environment, so a
/// button on any screen can go to another.
public struct ShowScreen: Sendable {
    let action: @MainActor @Sendable (Screen) -> Void

    @MainActor public func callAsFunction(_ screen: Screen) {
        action(screen)
    }
}

extension EnvironmentValues {
    @Entry public var showScreen = ShowScreen { _ in }
}

/// The app's window: a board on the wall, with the club's name, the four areas and Settings as pills and the date in
/// the game across the top, the model's notices under them, then the chosen area's tabs, and the chosen screen below. It owns what the owner has chosen to look
/// at, so a choice on a screen survives going to another and back. The board is white whatever the system's
/// appearance, so the window is drawn in the light appearance and the system's controls are drawn for it.
public struct RootView: View {
    let model: AppModel
    let tacticSlot: TacticSlot?
    @State private var navigation: Navigation

    /// - Parameters:
    ///   - screen: the screen the board starts on.
    ///   - tacticSlot: the slot the Tactics editor opens with selected.
    ///   - matchStart: the fixture, pick and view Match Selection opens with.
    ///   - elevensStart: the view and slot the Elevens screen opens with.
    ///   - removalStart: whether the Player Removal screen opens with every row open.
    ///   - fixturesStart: the fixture whose suggestion's reasons the Fixtures screen opens with shown.
    ///   - trainingStart: the tab, the Mentoring tab's squad and what it has open for editing, the Training screen
    ///     opens with.
    ///   - scoutingStart: the tab and the order the Scouting screen opens with, and whether every candidate's row, the
    ///     rest part, every group's "more players" line and the hidden players' list are open.
    ///   - offersStart: the clubs typed in the Offers screen's "To a club" rows, and whether "Earlier offers" is open.
    ///   - contractsStart: whether the Contracts screen's players not recommended for renewal and those not being
    ///     renewed are open.
    public init(model: AppModel, showing screen: Screen = .squad, tacticSlot: TacticSlot? = nil,
                matchStart: MatchStart = MatchStart(), elevensStart: ElevensStart = ElevensStart(),
                removalStart: RemovalStart = RemovalStart(), fixturesStart: FixturesStart = FixturesStart(),
                trainingStart: TrainingStart = TrainingStart(), scoutingStart: ScoutingStart = ScoutingStart(),
                offersStart: OffersStart = OffersStart(), contractsStart: ContractsStart = ContractsStart()) {
        self.model = model
        self.tacticSlot = tacticSlot
        var selection: PickSelection?
        if let slot = matchStart.slot, let plan = MatchPresentation.chosen(matchStart.fixture, in: model.shownPlans) {
            selection = MatchPresentation.selection(at: slot, in: plan)
        }
        let navigation = Navigation(screen: screen, matchFixture: matchStart.fixture, matchSelection: selection,
                                    matchView: matchStart.view)
        navigation.elevensView = elevensStart.view
        navigation.elevensSlot = elevensStart.slot
        if removalStart.allOpen, let report = AdvicePresentation.report(model.adviceState) {
            navigation.removalDisclosure = .allOpen(model.removalSheet(report).rows)
        }
        if let fixture = fixturesStart.reasonsOf {
            navigation.toggleReasons(of: fixture)
        }
        navigation.trainingView = trainingStart.view
        navigation.mentoringSquad = trainingStart.squad
        navigation.mentoringEditing = trainingStart.editing
        navigation.individualHiddenListed = trainingStart.hiddenListed
        navigation.scoutingView = scoutingStart.view
        navigation.scoutingOrder = scoutingStart.order
        if scoutingStart.allOpen {
            navigation.scoutingOpen = model.allCandidateRowIDs(for: nil)
            navigation.scoutingRestOpen = true
        }
        if scoutingStart.allOpen || scoutingStart.moreOpen {
            navigation.scoutingMoreOpen = model.allCandidateGroupIDs(for: nil)
        }
        if scoutingStart.allOpen || scoutingStart.hiddenOpen {
            navigation.scoutingHiddenOpen = true
        }
        navigation.offerClub = offersStart.clubs
        navigation.offersEarlierOpen = offersStart.earlierOpen
        navigation.contractsNotRecommendedOpen = contractsStart.notRecommendedOpen
        navigation.contractsDismissedOpen = contractsStart.dismissedOpen
        _navigation = State(initialValue: navigation)
    }

    public var body: some View {
        let navigation = navigation
        BoardFrame {
            VStack(alignment: .leading, spacing: Theme.Board.rowGap) {
                TopRow(model: model, navigation: navigation)
                NoticeNotes(model: model)
                AreaTabsRow(model: model, navigation: navigation)
                if let screen = navigation.screen {
                    ScreenView(screen: screen, model: model, navigation: navigation, tacticSlot: tacticSlot)
                } else {
                    EmptyState("Choose a screen above.")
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
        }
        .environment(\.showScreen, ShowScreen { navigation.screen = $0 })
        .boardAppearance()
        .frame(minWidth: Theme.Layout.minimumWindow.width, minHeight: Theme.Layout.minimumWindow.height)
    }
}

extension View {
    /// The board's look for anything the system draws: the light appearance, whatever the system is set to, so
    /// fields, menus and pickers are drawn for a white board; marker blue as their accent; the text face.
    public func boardAppearance() -> some View {
        self
            .tint(Theme.Colour.markerBlue)
            .environment(\.colorScheme, .light)
            .preferredColorScheme(.light)
    }
}

/// One screen.
struct ScreenView: View {
    let screen: Screen
    let model: AppModel
    let navigation: Navigation
    let tacticSlot: TacticSlot?

    var body: some View {
        switch screen {
        case .squad: SquadScreen(model: model, navigation: navigation)
        case .tactics: TacticsScreen(model: model, navigation: navigation, startingSlot: tacticSlot)
        case .fixtures: FixturesScreen(model: model, navigation: navigation)
        case .league: LeagueScreen(model: model)
        case .matchSelection: MatchSelectionScreen(model: model, navigation: navigation)
        case .elevens: ElevensScreen(model: model, navigation: navigation)
        case .rest: RestScreen(model: model)
        case .training: TrainingScreen(model: model, navigation: navigation)
        case .removal: RemovalScreen(model: model, navigation: navigation)
        case .contracts: ContractsScreen(model: model, navigation: navigation)
        case .scouting: ScoutingScreen(model: model, navigation: navigation)
        case .offers: OffersScreen(model: model, navigation: navigation)
        case .loans: LoansScreen(model: model)
        case .settings: SettingsScreen(model: model)
        }
    }
}
