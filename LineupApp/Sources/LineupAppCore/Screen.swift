/// The app's screens, in the order they were built. The top row groups them into areas (`Area`), each screen a tab
/// (`AreaTab`), with Settings a pill of its own.
public enum Screen: String, CaseIterable, Identifiable, Sendable {
    case squad, tactics, fixtures, league, matchSelection, elevens, rest, training, removal, contracts, scouting, offers,
         loans, settings

    public var id: String { rawValue }

    /// The screen's name as its heading shows it.
    public var title: String {
        switch self {
        case .squad: "Squad"
        case .tactics: "Tactics"
        case .fixtures: "Fixtures"
        case .league: "League"
        case .matchSelection: "Match Selection"
        case .elevens: "Elevens"
        case .rest: "Rest"
        case .training: "Training"
        case .removal: "Player Removal"
        case .contracts: "Contracts"
        case .scouting: "Scouting"
        case .offers: "Offers"
        case .loans: "Loans"
        case .settings: "Settings"
        }
    }
}
