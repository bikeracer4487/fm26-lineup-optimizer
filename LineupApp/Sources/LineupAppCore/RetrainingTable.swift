import Foundation
import LineupEngine

/// One column of the retraining table: its title and, for the pointer's tip, the roles of the slot.
public struct RetrainingTableColumn: Identifiable, Equatable, Sendable {
    public let id: Int
    /// The slot's short name ("D L"), or the position's when two slots that are the same to play share the column
    /// ("D C").
    public let title: String
    /// "Ball-Playing Centre-Back, then Centre-Back out of possession".
    public let rolesText: String
}

/// One player at one column as the table shows him.
public struct RetrainingTableCell: Equatable, Sendable {
    /// His rating there if he were natural, to the whole point: "104".
    public let ratingText: String
    /// The lower of his ratings at the slot's two positions now: "12".
    public let nowText: String
    /// The position pressing the figure has him learn; nil when he is natural at the slot.
    public let learns: Position?
    /// A figure he can learn, or the figure of a retraining under way, which pressing stops.
    public var canBeChosen: Bool { learns != nil || isBeingLearnt }
    public let isBeingLearnt: Bool
    /// His highest figure in the row, the first of equals.
    public let isBest: Bool
    public let spokenText: String
}

public struct RetrainingTableRow: Identifiable, Equatable, Sendable {
    public let id: PlayerID
    public let name: String
    public let ageText: String
    /// One for each column; nil where the game would not let him train.
    public let cells: [RetrainingTableCell?]
}

public struct RetrainingTableGroup: Identifiable, Equatable, Sendable {
    public var id: Squad { squad }
    public let squad: Squad
    public let heading: String
    public let rows: [RetrainingTableRow]
}

/// Every player's rating at each different slot of the primary tactic if he were natural there, by squad.
public struct RetrainingTable: Equatable, Sendable {
    /// The engine's passage on what a figure is and what pressing it does.
    public let lines: [String]
    public let columns: [RetrainingTableColumn]
    public let groups: [RetrainingTableGroup]
    public static let playerLabel = "Player"
    /// The columns' titles are written again after this many rows, so a long squad's figures stay labelled.
    public static let rowsBetweenHeadings = 8
    /// What a column holds no figure with.
    public static let noFigure = "–"

    /// A title for each column: the position's short name ("D C") when the column holds every slot the tactic has at
    /// that position, since training knows one centre-back; otherwise the slots' own names, so that two columns at one
    /// position are told apart ("D CL/CR" beside "D C").
    public static func titles(_ columns: [RetrainingColumn]) -> [String] {
        columns.map { column in
            let alone = columns.filter { $0.ipPosition == column.ipPosition }.count == 1
            if alone { return column.ipPosition.displayName }
            guard column.slots.count > 1 else { return column.slots[0].displayName }
            // "D CL/CR": the first slot's name whole, then what each later one adds after the position.
            let first = column.slots[0].displayName
            let rest = column.slots.dropFirst().map { $0.displayName.split(separator: " ").last.map(String.init) ?? $0.displayName }
            return ([first] + rest).joined(separator: "/")
        }
    }

    public init(_ report: RetrainingOptionsReport) {
        lines = AdvisorText.retrainingTableLines
        let titles = Self.titles(report.columns)
        let columns = report.columns.enumerated().map { index, column in
            RetrainingTableColumn(id: index, title: titles[index],
                                  rolesText: "\(column.ipRole), then \(column.oopRole) out of possession")
        }
        self.columns = columns
        var groups: [RetrainingTableGroup] = []
        for squad in Squad.allCases {
            let rows = report.rows.filter { $0.squad == squad }.map { row -> RetrainingTableRow in
                let best = row.cells.compactMap { $0?.ratingIfNatural }.max()
                let bestIndex = row.cells.firstIndex { $0?.ratingIfNatural == best && best != nil }
                let cells = row.cells.enumerated().map { index, cell -> RetrainingTableCell? in
                    guard let cell else { return nil }
                    let rating = String(format: "%.0f", cell.ratingIfNatural)
                    let state = cell.isBeingLearnt ? ", learning it now" : (cell.learns == nil ? ", natural" : "")
                    return RetrainingTableCell(
                        ratingText: rating, nowText: String(cell.familiarity), learns: cell.learns,
                        isBeingLearnt: cell.isBeingLearnt, isBest: index == bestIndex,
                        spokenText: "\(row.name), \(columns[index].title): \(rating) if natural, rated \(cell.familiarity) there now\(state)")
                }
                return RetrainingTableRow(id: row.player, name: row.name, ageText: "Age \(row.age)", cells: cells)
            }
            if !rows.isEmpty { groups.append(RetrainingTableGroup(squad: squad, heading: squad.displayName, rows: rows)) }
        }
        self.groups = groups
    }
}
