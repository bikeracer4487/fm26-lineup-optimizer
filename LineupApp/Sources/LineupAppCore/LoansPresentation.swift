import Foundation
import LineupEngine

/// A menu of leagues on a row: what is chosen, and the choices in order.
public struct LoansMenu: Equatable, Sendable {
    public let selected: String
    public let choices: [String]
}

/// One row of the Loans tab: a player, or one reason for not considering players.
public struct LoansRow: Equatable, Identifiable, Sendable {
    public let id: String
    /// The player, when the row is one; nil for a reason's row.
    public let player: PlayerID?
    public let title: String
    /// The engine's sentences, in order.
    public let lines: [String]
    /// His full games a season as entered, "" for none; nil where the field is not shown (on the youth path).
    public let fullGames: String?
    /// The measured default, shown in an empty field.
    public let fullGamesPlaceholder: String
    public let established: LoansMenu?
    public let loanLeague: LoansMenu?

    /// Whether the row has a field or a menu to show under its lines.
    public var hasControls: Bool { player != nil && (fullGames != nil || established != nil || loanLeague != nil) }
}

public struct LoansSection: Equatable, Sendable {
    /// "Loan him out (3)".
    public let title: String
    public let rows: [LoansRow]
}

/// The Loans tab: its sections (to loan out, out on loan, better staying, not considered; empty ones left out), the
/// line when the club's league is not known, and the foot.
public struct LoansSheet: Equatable, Sendable {
    public let sections: [LoansSection]
    public let clubLeagueLine: String?
    public let foot: String
}

public enum LoansPresentation {
    public static let youthOnly = "Youth only"
    public static let notSet = "Not set"
    public static let fullGamesLabel = "Full games this season"
    public static let establishedLabel = "Established at"
    public static let loanLeagueLabel = "Loan club's league"

    /// The leagues in a menu: England's first in the table's order, then the rest by tier, then the table's order.
    static func leagueNames(_ leagues: LoanLeagueCatalog, parameters: EngineParameters) -> [String] {
        let tiers = parameters.loanOutRules.value.tiers.value
        let indexed = Array(leagues.leagues.enumerated())
        let england = indexed.filter { $0.element.nation == "England" }
        let rest = indexed.filter { $0.element.nation != "England" }.sorted {
            let (a, b) = (MatchPoints.tier(ofLevel: $0.element.level, rules: tiers),
                          MatchPoints.tier(ofLevel: $1.element.level, rules: tiers))
            return a != b ? a < b : $0.offset < $1.offset
        }
        return (england + rest).map(\.element.name)
    }

    /// "6" for a whole number, else one decimal: "6.3".
    static func decimal(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }

    public static func sheet(_ report: LoanOutReport, players: [PlayerID: Player], entries: [PlayerID: LoanOutEntry],
                             leagues: LoanLeagueCatalog, parameters: EngineParameters) -> LoansSheet {
        let names = leagueNames(leagues, parameters: parameters)
        let rules = parameters.loanOutRules.value
        let months = parameters.loanForMatchesMonthsAbove.value
        let placeholder = decimal(rules.stayingFullGames.value)
        func established(_ id: PlayerID) -> LoansMenu {
            let name = entries[id]?.establishedLeague
            return LoansMenu(selected: name.flatMap { names.contains($0) ? $0 : nil } ?? youthOnly,
                             choices: [youthOnly] + names)
        }
        func fullGames(_ advice: LoanOutAdvice) -> String? {
            guard advice.staying.floorBand == nil else { return nil }
            return entries[advice.player]?.fullGames.map(decimal) ?? ""
        }
        func title(_ advice: LoanOutAdvice) -> String {
            ([advice.name, "\(advice.age)", advice.positionsText].filter { !$0.isEmpty }
                + ["CA \(advice.ability)"]).joined(separator: " · ")
        }
        func row(_ advice: LoanOutAdvice) -> LoansRow {
            LoansRow(id: advice.player.key, player: advice.player, title: title(advice),
                     lines: AdvisorText.loanLines(advice, rules: rules, monthsOrFewer: months),
                     fullGames: fullGames(advice), fullGamesPlaceholder: placeholder,
                     established: established(advice.player), loanLeague: nil)
        }
        func checkRow(_ check: LoanCheck) -> LoansRow {
            var lines = [AdvisorText.loanCheckLine(check)]
            if check.beganAssumed { lines.append(AdvisorText.loanBeganAssumed) }
            if let unlisted = check.leagueUnlisted { lines.append(AdvisorText.loanLeagueUnlisted(unlisted)) }
            let chosen = entries[check.player]?.loanLeague.flatMap { names.contains($0) ? $0 : nil } ?? notSet
            return LoansRow(id: check.player.key, player: check.player,
                            title: "\(check.name) · \(check.age) · at \(check.club)", lines: lines, fullGames: nil,
                            fullGamesPlaceholder: placeholder, established: nil,
                            loanLeague: LoansMenu(selected: chosen, choices: [notSet] + names))
        }

        var sections: [LoansSection] = []
        func add(_ heading: String, _ rows: [LoansRow]) {
            if !rows.isEmpty { sections.append(LoansSection(title: "\(heading) (\(rows.count))", rows: rows)) }
        }
        add("Loan him out", report.loanOut.map(row))
        add("Out on loan", report.outOnLoan.map(checkRow))
        add("Better staying", report.betterStaying.map(row))
        let groups = NotConsideredGroup.allCases.compactMap { group -> LoansRow? in
            let members = report.notConsidered.filter { NotConsideredGroup($0.reason) == group }
            guard !members.isEmpty else { return nil }
            return LoansRow(id: group.rawValue, player: nil, title: "\(group.label) (\(members.count))",
                            lines: [members.map(\.name).joined(separator: ", ")], fullGames: nil,
                            fullGamesPlaceholder: placeholder, established: nil, loanLeague: nil)
        }
        if !groups.isEmpty {
            sections.append(LoansSection(title: "Not considered (\(report.notConsidered.count))", rows: groups))
        }
        return LoansSheet(sections: sections,
                          clubLeagueLine: report.clubLeague == nil
                              ? AdvisorText.loanClubLeagueNotFound(report.clubLeagueName) : nil,
                          foot: AdvisorText.loansFoot)
    }
}

/// The reasons for not considering a player, without their slots, in the engine's order.
enum NotConsideredGroup: String, CaseIterable {
    case tooOld, youthContract, firstChoice, neededAsCover, gettingMatches, advisedToLeave

    init(_ reason: NotConsideredReason) {
        switch reason {
        case .tooOld: self = .tooOld
        case .youthContract: self = .youthContract
        case .firstChoice: self = .firstChoice
        case .neededAsCover: self = .neededAsCover
        case .gettingMatches: self = .gettingMatches
        case .advisedToLeave: self = .advisedToLeave
        }
    }

    var label: String {
        switch self {
        case .tooOld: "24 or over"
        case .youthContract: "On a youth contract"
        case .firstChoice: "First choice at a slot"
        case .neededAsCover: "Needed as cover"
        case .gettingMatches: "Getting his matches here"
        case .advisedToLeave: "Player Removal advises moving him on"
        }
    }
}

extension AppModel {
    /// The Loans tab's sheet for `report`.
    public func loansSheet(_ report: AdvisorsReport) -> LoansSheet {
        let players = Dictionary(squad.book.allPlayers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return LoansPresentation.sheet(report.removal.loanOut, players: players, entries: loans.entries,
                                       leagues: loanLeagues, parameters: planParameters)
    }

    /// A choice from a row's "Established at" menu: "Youth only" clears it.
    public func chooseEstablished(_ choice: String, for player: PlayerID) {
        setEstablishedLeague(choice == LoansPresentation.youthOnly ? nil : choice, for: player)
    }

    /// A choice from a running loan's league menu: "Not set" clears it.
    public func chooseLoanLeague(_ choice: String, for player: PlayerID) {
        setLoanLeague(choice == LoansPresentation.notSet ? nil : choice, for: player)
    }
}
