/// The four areas of the top row, in its order. Each groups the screens of one thing the owner does: the next match,
/// the squad he has, training, and who comes and goes. Settings is in none: it has a pill of its own.
public enum Area: String, CaseIterable, Identifiable, Sendable {
    case matchDay, squad, training, transfers

    public var id: String { rawValue }

    /// The area's name on its pill.
    public var title: String {
        switch self {
        case .matchDay: "Match day"
        case .squad: "Squad"
        case .training: "Training"
        case .transfers: "Transfers"
        }
    }

    /// The area's tabs, in the order they are drawn. Transfers' are in the order of use: what the squad needs, who
    /// should go, who to loan out and where, who to renew, then offers for those marked.
    public var tabs: [AreaTab] {
        switch self {
        case .matchDay: [.matchSelection, .fixtures, .league, .rest]
        case .squad: [.players, .tactics, .elevens, .depth]
        case .training: [.retraining, .mentoring, .individual]
        case .transfers: [.scouting, .removal, .loans, .contracts, .offers]
        }
    }
}

/// A tab under an area: a screen, or one view of the Elevens or Training screen. The cases are in the order of the
/// areas and of each area's tabs.
public enum AreaTab: String, CaseIterable, Identifiable, Sendable {
    case matchSelection, fixtures, league, rest
    case players, tactics, elevens, depth
    case retraining, mentoring, individual
    case scouting, removal, loans, contracts, offers

    public var id: String { rawValue }

    /// The tab's name: its screen's, so that a sentence naming a screen names its tab, except the Squad screen's, which
    /// reads "Players" under the Squad area; Depth and Training's three take their view's name.
    public var title: String {
        switch self {
        case .players: "Players"
        case .depth: ElevensView.depth.title
        case .retraining: TrainingView.retraining.title
        case .mentoring: TrainingView.mentoring.title
        case .individual: TrainingView.individual.title
        case .matchSelection, .fixtures, .league, .rest, .tactics, .elevens, .scouting, .removal, .loans, .contracts,
             .offers:
            screen.title
        }
    }

    public var area: Area {
        switch self {
        case .matchSelection, .fixtures, .league, .rest: .matchDay
        case .players, .tactics, .elevens, .depth: .squad
        case .retraining, .mentoring, .individual: .training
        case .scouting, .removal, .loans, .contracts, .offers: .transfers
        }
    }

    /// The screen the tab shows.
    public var screen: Screen {
        switch self {
        case .matchSelection: .matchSelection
        case .fixtures: .fixtures
        case .league: .league
        case .rest: .rest
        case .players: .squad
        case .tactics: .tactics
        case .elevens, .depth: .elevens
        case .retraining, .mentoring, .individual: .training
        case .scouting: .scouting
        case .removal: .removal
        case .loans: .loans
        case .contracts: .contracts
        case .offers: .offers
        }
    }

    /// The tab that shows this screen with these views: nil for Settings and for no screen. The Elevens screen is the
    /// Depth tab on its Depth view and the Elevens tab on either eleven.
    public static func shown(screen: Screen?, elevensView: ElevensView, trainingView: TrainingView) -> AreaTab? {
        switch screen {
        case nil, .settings: nil
        case .matchSelection: .matchSelection
        case .fixtures: .fixtures
        case .league: .league
        case .rest: .rest
        case .squad: .players
        case .tactics: .tactics
        case .elevens:
            switch elevensView {
            case .first, .second: .elevens
            case .depth: .depth
            }
        case .training:
            switch trainingView {
            case .retraining: .retraining
            case .mentoring: .mentoring
            case .individual: .individual
            }
        case .scouting: .scouting
        case .removal: .removal
        case .loans: .loans
        case .contracts: .contracts
        case .offers: .offers
        }
    }
}

extension Screen {
    /// The name a button that leads to the screen uses: its tab's, so "Players" for the Squad screen; any other, its
    /// title.
    public var destinationTitle: String {
        switch self {
        case .squad: AreaTab.players.title
        case .tactics, .fixtures, .league, .matchSelection, .elevens, .rest, .training, .removal, .contracts, .scouting,
             .offers, .loans, .settings: title
        }
    }
}

extension AppModel {
    /// The tab's name: "Contracts 3" with players listed; any other tab, or no count, its own name.
    public static func title(_ tab: AreaTab, count: Int?) -> String {
        switch tab {
        case .contracts: count.map { "\(tab.title) \($0)" } ?? tab.title
        case .matchSelection, .fixtures, .league, .rest, .players, .tactics, .elevens, .depth, .retraining, .mentoring,
             .individual, .scouting, .removal, .loans, .offers: tab.title
        }
    }

    /// What the tab says to assistive technology: "Contracts, 3 players"; any other tab, or no count, its own name.
    public static func accessibilityLabel(_ tab: AreaTab, count: Int?) -> String {
        switch tab {
        case .contracts: count.map { "\(tab.title), \(players($0))" } ?? tab.title
        case .matchSelection, .fixtures, .league, .rest, .players, .tactics, .elevens, .depth, .retraining, .mentoring,
             .individual, .scouting, .removal, .loans, .offers: tab.title
        }
    }

    /// The area's name on its pill: "Transfers 3" with players listed on Contracts, so the count is in sight from every
    /// area; any other area, or no count, its own name.
    public static func title(_ area: Area, count: Int?) -> String {
        switch area {
        case .transfers: count.map { "\(area.title) \($0)" } ?? area.title
        case .matchDay, .squad, .training: area.title
        }
    }

    /// What the area's pill says to assistive technology: "Transfers, 3 players on Contracts"; any other area, or no
    /// count, its own name.
    public static func accessibilityLabel(_ area: Area, count: Int?) -> String {
        switch area {
        case .transfers: count.map { "\(area.title), \(players($0)) on \(AreaTab.contracts.title)" } ?? area.title
        case .matchDay, .squad, .training: area.title
        }
    }

    private static func players(_ count: Int) -> String {
        "\(count) \(count == 1 ? "player" : "players")"
    }
}
