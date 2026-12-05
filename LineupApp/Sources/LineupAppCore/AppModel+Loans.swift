import Foundation
import LineupEngine

/// The owner's loan entries (`loans`), and what the Loans advice is handed.
extension AppModel {
    /// What the Loans advice reads beyond the squads: the entries, the table of leagues and the club's league as Settings
    /// names it (FMRTE's league tab).
    var loanInputs: LoanOutInputs {
        LoanOutInputs(entries: loans.entries, leagues: loanLeagues, clubLeague: settings.fmrteLeagueTab)
    }

    /// Keeps a player's competitive full games a season at the club, typed as a number from 0 to 60 with at most one
    /// decimal; blank clears it back to the measured default. Anything else is refused and nothing is saved.
    public func setFullGames(text: String, for player: PlayerID) {
        let typed = text.trimmingCharacters(in: .whitespaces)
        var entry = loans.entries[player] ?? LoanOutEntry()
        if typed.isEmpty {
            entry.fullGames = nil
        } else {
            guard let value = Self.fullGames(typed) else { return }
            entry.fullGames = value
        }
        store(entry, for: player)
    }

    /// The league he is established at; nil: youth football only.
    public func setEstablishedLeague(_ name: String?, for player: PlayerID) {
        var entry = loans.entries[player] ?? LoanOutEntry()
        entry.establishedLeague = name
        store(entry, for: player)
    }

    /// The league of his loan club; nil: not set.
    public func setLoanLeague(_ name: String?, for player: PlayerID) {
        var entry = loans.entries[player] ?? LoanOutEntry()
        entry.loanLeague = name
        store(entry, for: player)
    }

    /// After an import of `target` on `day`, against `previous` (every player held before it) and whether the squad had
    /// been imported before: each loan's club and first day seen (none for a loan already running), and the level 11
    /// appearances establish (`LoanOut.updatedEntries`). Saved only when something changed.
    func recordLoans(of target: Squad, on day: Day, previous: [Player], squadWasHeld: Bool) {
        let updated = LoanOut.updatedEntries(loans.entries, players: squad.book.current[target] ?? [],
                                             previous: previous, squadWasHeld: squadWasHeld, ownClub: ownClub,
                                             clubLeague: settings.fmrteLeagueTab, leagues: loanLeagues, today: day,
                                             parameters: planParameters)
        guard updated != loans.entries else { return }
        loans.entries = updated
        save(.loans)
    }

    /// 0 to 60, at most one decimal.
    static func fullGames(_ text: String) -> Double? {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2, parts.allSatisfy({ $0.allSatisfy(\.isNumber) }), !(parts.first ?? "").isEmpty,
              parts.count == 1 || (parts[1].count == 1), let value = Double(text), (0...60).contains(value) else {
            return nil
        }
        return value
    }

    private func store(_ entry: LoanOutEntry, for player: PlayerID) {
        guard loans.entries[player] != entry else { return }
        loans.entries[player] = entry == LoanOutEntry() ? nil : entry
        save(.loans)
        // The entries change Player Removal's verdicts and the Loans tab; working the plan out again is how the advice
        // is made to be worked out again, as a mark does.
        replan()
    }
}
