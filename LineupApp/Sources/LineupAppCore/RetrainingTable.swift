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
    public var canBeChosen: Bool { learns != nil }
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
    /// What a column holds no figure with.
    public static let noFigure = "–"

    public init(_ report: RetrainingOptionsReport) {
        lines = AdvisorText.retrainingTableLines
        let columns = report.columns.enumerated().map { index, column in
            RetrainingTableColumn(
                id: index, title: column.slots.count == 1 ? column.slots[0].displayName : column.ipPosition.displayName,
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
