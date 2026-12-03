import LineupAppCore
import LineupEngine
import SwiftUI

/// Every player's rating at each different slot of the primary tactic if he were natural there: the engine's passage,
/// then one block a squad, a row a player and a figure a column. Pressing a figure chooses that position for him to
/// learn; the figure of a position he is learning is filled in. The table scrolls sideways in a window too narrow for it.
struct RetrainingTableView: View {
    let table: RetrainingTable
    let choose: (PlayerID, Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                ForEach(Array(table.lines.enumerated()), id: \.offset) { line in
                    Text(line.element)
                        .font(Theme.Typeface.text(Theme.TypeSize.body))
                        .foregroundStyle(Theme.Colour.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            ScrollView(.horizontal) {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    ForEach(table.groups) { group in
                        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                            Text(group.heading)
                                .font(Theme.Typeface.display(Theme.TypeSize.heading, weight: .bold))
                                .foregroundStyle(Theme.Colour.ink)
                            ForEach(Array(group.rows.enumerated()), id: \.element.id) { index, row in
                                // The titles again every few rows, so the figures of a long squad stay labelled.
                                if index % RetrainingTable.rowsBetweenHeadings == 0 {
                                    headings
                                        .padding(.top, index == 0 ? 0 : Theme.Spacing.s)
                                    FaintRule()
                                }
                                RetrainingTableRowView(row: row, columns: table.columns) { choose(row.id, $0) }
                                FaintRule()
                            }
                        }
                    }
                }
                .padding(.bottom, Theme.Spacing.s)
            }
        }
    }

    /// The columns' titles over their figures.
    private var headings: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Training.tableCellGap) {
            Text(RetrainingTable.playerLabel)
                .frame(width: Theme.Training.tableNameWidth, alignment: .leading)
            ForEach(table.columns) { column in
                Text(column.title)
                    .frame(width: Theme.Training.tableCellWidth)
                    .help(column.rolesText)
            }
        }
        .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
        .foregroundStyle(Theme.Colour.mutedInk)
        .accessibilityHidden(true)   // each figure says its own column
    }
}

/// One player: his name and age, then a figure for each column, or a dash where the game would not let him train.
private struct RetrainingTableRowView: View {
    let row: RetrainingTableRow
    let columns: [RetrainingTableColumn]
    let choose: (Int) -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Training.tableCellGap) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                Text(row.name)
                    .font(Theme.Typeface.display(Theme.TypeSize.body, weight: .bold))
                    .foregroundStyle(Theme.Colour.ink)
                    .lineLimit(Theme.Training.nameLines)
                    .fixedSize(horizontal: false, vertical: true)
                Text(row.ageText)
                    .font(Theme.Typeface.text(Theme.TypeSize.small))
                    .foregroundStyle(Theme.Colour.mutedInk)
            }
            .frame(width: Theme.Training.tableNameWidth, alignment: .leading)
            ForEach(columns) { column in
                if let cell = row.cells[column.id] {
                    RetrainingFigure(cell: cell) { choose(column.id) }
                } else {
                    Text(RetrainingTable.noFigure)
                        .font(Theme.Typeface.text(Theme.TypeSize.body))
                        .foregroundStyle(Theme.Colour.pillOutline)
                        .frame(width: Theme.Training.tableCellWidth, height: Theme.Training.tableCellHeight)
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(.vertical, Theme.Spacing.xxs)
    }
}

/// One figure: his rating if natural over his position rating now. A position he can learn is a button with an
/// outline; the one he is learning is filled; one he is natural at is plain.
private struct RetrainingFigure: View {
    let cell: RetrainingTableCell
    let choose: () -> Void

    var body: some View {
        if cell.canBeChosen {
            Button(action: choose) { face }
                .buttonStyle(.plain)
                .help(cell.spokenText)
                .accessibilityLabel(cell.spokenText)
        } else {
            face
                .help(cell.spokenText)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(cell.spokenText)
        }
    }

    private var face: some View {
        VStack(spacing: 0) {
            Text(cell.ratingText)
                .font(Theme.Typeface.text(Theme.TypeSize.body, weight: cell.isBest ? .extraBold : .medium))
                .foregroundStyle(cell.isBeingLearnt ? Theme.Colour.onMarker : Theme.Colour.ink)
            Text(cell.nowText)
                .font(Theme.Typeface.text(Theme.TypeSize.small))
                .foregroundStyle(cell.isBeingLearnt ? Theme.Colour.onMarker : Theme.Colour.mutedInk)
        }
        .frame(width: Theme.Training.tableCellWidth, height: Theme.Training.tableCellHeight)
        .background {
            let shape = RoundedRectangle(cornerRadius: Theme.Training.tableCellCornerRadius)
            if cell.isBeingLearnt {
                shape.fill(Theme.Colour.markerBlue)
            } else if cell.canBeChosen {
                shape.strokeBorder(Theme.Colour.pillOutline, lineWidth: Theme.Training.tableCellOutline)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: Theme.Training.tableCellCornerRadius))
    }
}
