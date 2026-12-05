import Foundation
import LineupEngine
import Observation

/// A fixture being added or changed in the Fixtures editor, kept until it is saved or cancelled.
public struct FixtureEditing: Identifiable, Equatable, Sendable {
    /// A new one for each opening of the editor.
    public let id: UUID
    public var draft: FixtureDraft

    public init(draft: FixtureDraft) {
        self.id = UUID(); self.draft = draft
    }
}

/// What the Mentoring tab has open for editing: a squad's hierarchy, a group being added or changed, or the arrows of
/// three players being recorded.
public enum MentoringEditing: Identifiable, Equatable, Sendable {
    case hierarchy(Squad)
    case group(MentoringGroupDraft)
    case arrows(ArrowsDraft)

    public var id: String {
        switch self {
        case .hierarchy(let squad): "hierarchy-\(squad.rawValue)"
        case .group(let draft): "group-\(draft.id.uuidString)"
        case .arrows(let draft): "arrows-\(draft.id.uuidString)"
        }
    }
}

/// What the owner has chosen to look at, kept while the app is open so it survives a change of screen: the screen,
/// Match Selection's fixture, selected pick and view, the squad table's filter, search and sort, the tactic shown,
/// a fixture being edited and the fixture whose suggested importance's reasons are shown, the Elevens screen's view,
/// tactic and slot, the Player Removal screen's filter and the rows opened or closed, and the Training screen's tab,
/// the squad its Mentoring tab shows and what that tab has open for editing, the Scouting screen's tab, tactic,
/// order, opened rows and rest part, the Contracts screen's "Not renewing" part, and the Offers screen's typed clubs,
/// earlier offers and round being recorded.
@MainActor @Observable public final class Navigation {
    public var screen: Screen? { didSet { remember() } }
    /// The fixture shown. While nil, or once it has left the plan, `MatchPresentation.initialFixture`.
    public var matchFixture: FixtureID?
    /// Holds only while its fixture is shown and the same player is in its slot (`MatchPresentation.selectedSlot`).
    public var matchSelection: PickSelection?
    public var matchView: MatchView
    /// Nil: every squad.
    public var squadShown: Squad?
    public var squadSearch: String
    /// Nil: the primary tactic.
    public var tacticID: UUID?
    public var squadSort = SquadSort()
    /// Nil: the editor is closed.
    public var fixtureEditing: FixtureEditing?
    /// The fixture whose suggested importance's reasons are shown under its row; nil: none. One at a time.
    public private(set) var fixtureReasons: FixtureID?
    /// The Elevens screen's view, its tactic (nil: the primary) and the slot chosen in Depth (nil: none chosen).
    public var elevensView: ElevensView = .first { didSet { remember() } }
    public var elevensTacticID: UUID?
    public var elevensSlot: SlotID?
    /// The Player Removal screen's filter, and the rows the owner has opened or closed.
    public var removalFilter: RemovalFilter = .all
    public var removalDisclosure = RemovalDisclosure()
    /// The Training screen's tab, the squad the Mentoring tab is asked to show (`MentoringPresentation.squadShown`
    /// decides the one shown), and what it has open for editing (nil: nothing).
    public var trainingView: TrainingView = .retraining { didSet { remember() } }
    /// Whether the Individual tab lists the players hidden as set.
    public var individualHiddenListed = false
    public var mentoringSquad: Squad = .firstTeam
    public var mentoringEditing: MentoringEditing?
    /// The Scouting screen's tab, its tactic (nil: the primary), the order of its candidates, the candidates' rows
    /// opened to show their other slots, whether the rest part is open, the groups whose "more players" line is open
    /// (by the group's id, so a change of order or tactic leaves a group's line as it was), and whether the hidden
    /// players' list is open. All closed at every launch.
    public var scoutingView: ScoutingView = .needs
    public var scoutingTacticID: UUID?
    public var scoutingOrder: CandidateOrder = .today
    public var scoutingOpen: Set<PlayerID> = []
    public var scoutingRestOpen = false
    public var scoutingMoreOpen: Set<String> = []
    public var scoutingHiddenOpen = false
    /// Whether the Contracts screen's "Not renewing" part is open. In memory only: closed at every launch.
    public var contractsDismissedOpen = false
    /// Whether the Contracts screen's "Not recommended for renewal" part is open. In memory only: closed at every
    /// launch.
    public var contractsNotRecommendedOpen = false
    /// The Offers screen's club typed in each player's "To a club" row, whether "Earlier offers" is open, and the round
    /// being recorded (nil: none). In memory only: empty and closed at every launch.
    public var offerClub: [PlayerID: String] = [:]
    public var offersEarlierOpen = false
    public var offerEditor: OfferRoundDraft?
    /// The tab each area last showed, and the eleven last looked at on the Elevens tab. In memory only. They are kept
    /// whenever the screen or one of its two views changes, by a pill, a tab or a button on another screen.
    @ObservationIgnored private var lastTab: [Area: AreaTab] = [:]
    @ObservationIgnored private var lastEleven: ElevensView = .first

    /// The tab shown; nil on Settings and with no screen.
    public var tab: AreaTab? {
        AreaTab.shown(screen: screen, elevensView: elevensView, trainingView: trainingView)
    }

    /// The area of the tab shown; nil on Settings and with no screen.
    public var area: Area? { tab?.area }

    /// Shows the tab: its screen and, for Elevens, Depth and Training's three, the view. Elevens shows the eleven
    /// last looked at, never Depth.
    public func show(_ tab: AreaTab) {
        switch tab {
        case .elevens:
            if elevensView == .depth { elevensView = lastEleven }
        case .depth: elevensView = .depth
        case .retraining: trainingView = .retraining
        case .mentoring: trainingView = .mentoring
        case .individual: trainingView = .individual
        case .matchSelection, .fixtures, .league, .rest, .players, .tactics, .scouting, .removal, .loans, .contracts,
             .offers:
            break
        }
        screen = tab.screen
    }

    /// Shows the area on the tab it last showed, or on its first before any was.
    public func show(_ area: Area) {
        guard let tab = lastTab[area] ?? area.tabs.first else { return }
        show(tab)
    }

    private func remember() {
        if screen == .elevens, elevensView != .depth { lastEleven = elevensView }
        if let tab { lastTab[tab.area] = tab }
    }

    /// Opens the candidate's row, or closes it when open.
    public func toggleScoutingRow(_ id: PlayerID) {
        if scoutingOpen.contains(id) { scoutingOpen.remove(id) } else { scoutingOpen.insert(id) }
    }

    /// Opens the group's "more players" line, or closes it when open.
    public func toggleScoutingMore(_ id: String) {
        if scoutingMoreOpen.contains(id) { scoutingMoreOpen.remove(id) } else { scoutingMoreOpen.insert(id) }
    }

    /// Closes every group's "more players" line, as a new paste and "Clear" do: the groups are then other players'.
    /// The hidden players' list is left as it is.
    public func closeScoutingLines() {
        scoutingMoreOpen = []
    }

    public init(screen: Screen? = .squad, matchFixture: FixtureID? = nil, matchSelection: PickSelection? = nil,
                matchView: MatchView = .teamSheet, squadShown: Squad? = nil, squadSearch: String = "",
                tacticID: UUID? = nil) {
        self.screen = screen; self.matchFixture = matchFixture; self.matchSelection = matchSelection
        self.matchView = matchView; self.squadShown = squadShown; self.squadSearch = squadSearch; self.tacticID = tacticID
        remember()
    }

    /// Shows the fixture's reasons in place of any others shown, or hides them when they are the ones shown.
    public func toggleReasons(of fixture: FixtureID) {
        fixtureReasons = fixtureReasons == fixture ? nil : fixture
    }

    public func showsReasons(of fixture: FixtureID) -> Bool {
        fixtureReasons == fixture
    }
}
