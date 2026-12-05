import LineupEngine

/// What the Loans tab keeps: each player's entry, by id. Kept in a file of its own; an entry for a player in no squad is
/// kept and ignored.
public struct LoansState: Equatable, Codable, Sendable {
    public var entries: [PlayerID: LoanOutEntry] = [:]

    public init() {}
}
