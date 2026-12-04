import LineupAppCore
import LineupEngine
import SwiftUI

/// The squad as last imported from FMRTE: the three imports as cards on the board with what the last one did on a
/// note beside them, then the squad table with its filter and search. The whole screen scrolls, the table's headings
/// staying in view; when the board is narrower than the table, the table scrolls sideways and its headings go with it.
public struct SquadScreen: View {
    let model: AppModel
    @Bindable var navigation: Navigation
    @State private var fitsTable = true
    @Environment(\.showScreen) private var showScreen

    public init(model: AppModel, navigation: Navigation) {
        self.model = model
        self.navigation = navigation
    }

    public var body: some View {
        if model.players.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                ImportPanel(model: model, navigation: navigation)
                EmptyState("No squad yet. Copy your first team in FMRTE, then import it here.")
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            ScrollView(.vertical) {
                if fitsTable {
                    // A plain stack, so its length is exact: see `PinnedHeadingsTable`.
                    VStack(alignment: .leading, spacing: 0) {
                        top
                        PinnedHeadingsTable {
                            PlayerTable.Headings(sort: $navigation.squadSort)
                        } rows: {
                            PlayerTable.Rows(rows: rows, sort: navigation.squadSort)
                        }
                    }
                    // As wide as the list is given, never as wide as the table needs: the list's width is what says
                    // whether the table fits, and a table too wide for it would otherwise hold the list at its own
                    // width, so the narrow form below would never be chosen.
                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        top
                        ScrollView(.horizontal) {
                            VStack(alignment: .leading, spacing: 0) {
                                PlayerTable.Headings(sort: $navigation.squadSort)
                                PlayerTable.Rows(rows: rows, sort: navigation.squadSort)
                            }
                            .frame(width: PlayerTable.leastWidth)
                        }
                    }
                }
            }
            .onGeometryChange(for: Bool.self) { $0.size.width >= PlayerTable.leastWidth } action: { fitsTable = $0 }
        }
    }

    private var rows: [SquadRow] {
        model.squadRows(in: navigation.squadShown, matching: navigation.squadSearch)
    }

    /// Everything above the table.
    private var top: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            ImportPanel(model: model, navigation: navigation)
            warnings
            holiday
            titleRow
        }
        .padding(.bottom, Theme.Spacing.m)
    }

    /// The club when it is not known, with the way to set it, and the squad's warnings, on a pink note.
    @ViewBuilder private var warnings: some View {
        let listed = model.listedSquadWarnings
        if model.clubLine.needsSettings || !listed.isEmpty {
            WarningNote(tilt: NoteTilt.degrees(at: 1)) {
                if model.clubLine.needsSettings {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                        Text(model.clubLine.text)
                            .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                            .fixedSize(horizontal: false, vertical: true)
                        Button("Set your club's name") { showScreen(.settings) }
                            .buttonStyle(.onNote)
                    }
                }
                ForEach(listed, id: \.self) { warning in
                    Text(warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: Theme.Sticky.noticeMaximumWidth, alignment: .leading)
        }
    }

    /// The players Rest says to send on a week's holiday, on a pink note of their own, in the engine's words.
    @ViewBuilder private var holiday: some View {
        if let note = model.holidayNote {
            WarningNote(tilt: NoteTilt.degrees(at: 2)) {
                Text(note.heading)
                    .font(Theme.Typeface.display(Theme.TypeSize.noteHeading))
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(note.lines, id: \.self) { line in
                    Text(line)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: Theme.Sticky.noticeMaximumWidth, alignment: .leading)
        }
    }

    /// The squads to show, and the search.
    private var titleRow: some View {
        WrappingRow(alignment: .center, spacing: Theme.Spacing.m) {
            BoardTabs(choices: [(Squad?.none, "All squads")] + Squad.allCases.map { (Squad?.some($0), $0.displayName) },
                      selection: $navigation.squadShown)
        } trailing: {
            HStack(spacing: Theme.Spacing.s) {
                Text("Find")
                    .foregroundStyle(Theme.Colour.mutedInk)
                TextField("Find", text: $navigation.squadSearch, prompt: Text("A player's name"))
                    .labelsHidden()
                    .boardField()
                    .frame(width: Theme.Layout.searchFieldWidth)
            }
        }
    }
}
