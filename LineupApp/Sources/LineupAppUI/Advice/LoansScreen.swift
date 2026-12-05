import LineupAppCore
import LineupEngine
import SwiftUI

/// Whom to loan out, where and on what terms: the line when the club's league is not known, then the sections (to
/// loan out, out on loan, better staying, not considered), each a heading over its rows, then the foot. Each player's
/// lines are the engine's; under them his full games field and the league menus.
public struct LoansScreen: View {
    let model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        AdviceGate(state: model.adviceState, importLine: model.adviceImportLine) { report in
            LoansBody(sheet: model.loansSheet(report), model: model)
        }
    }
}

private struct LoansBody: View {
    let sheet: LoansSheet
    let model: AppModel

    var body: some View {
        ScrollView(.vertical) {
            // A plain stack, here and in each section: a lazy stack estimates its length (see `ScrollCheck`).
            VStack(alignment: .leading, spacing: Theme.Loans.partGap) {
                if let line = sheet.clubLeagueLine {
                    MutedLines(lines: [line])
                }
                ForEach(sheet.sections, id: \.title) { section in
                    VStack(alignment: .leading, spacing: 0) {
                        BoardHeading(section.title, size: Theme.TypeSize.boardTitle)
                            .padding(.bottom, Theme.Spacing.s)
                        ForEach(section.rows) { row in
                            FaintRule()
                            LoansRowView(row: row, model: model)
                        }
                    }
                }
                MutedLines(lines: [sheet.foot], size: Theme.TypeSize.small)
            }
            .frame(maxWidth: Theme.Loans.columnMaximumWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, Theme.Spacing.l)
        }
    }
}

/// A row: its title, then its lines indented, then whichever of the full games field and the two menus it has.
private struct LoansRowView: View {
    let row: LoansRow
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text(row.title)
                .font(Theme.Typeface.display(Theme.TypeSize.noteHeading, weight: .bold))
                .foregroundStyle(Theme.Colour.ink)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                InkLines(lines: row.lines)
                if row.hasControls, let player = row.player {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                        if let text = row.fullGames {
                            FieldLabel(text: LoansPresentation.fullGamesLabel, small: true)
                            FullGamesField(text: text, placeholder: row.fullGamesPlaceholder) {
                                model.setFullGames(text: $0, for: player)
                            }
                        }
                        if let menu = row.established {
                            FieldLabel(text: LoansPresentation.establishedLabel, small: true)
                            LeagueMenu(label: LoansPresentation.establishedLabel, menu: menu) {
                                model.chooseEstablished($0, for: player)
                            }
                        }
                        if let menu = row.loanLeague {
                            FieldLabel(text: LoansPresentation.loanLeagueLabel, small: true)
                            LeagueMenu(label: LoansPresentation.loanLeagueLabel, menu: menu) {
                                model.chooseLoanLeague($0, for: player)
                            }
                        }
                    }
                }
            }
            .padding(.leading, Theme.Loans.rowIndent)
        }
        .padding(.vertical, Theme.Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// His full games, typed and kept when Return is pressed or the field is left, so "7.5" can be typed whole. After each,
/// the field shows what was saved, so an entry the model refuses does not stay as if kept.
private struct FullGamesField: View {
    let text: String
    let placeholder: String
    let set: @MainActor (String) -> Void
    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        TextField(LoansPresentation.fullGamesLabel, text: $draft, prompt: Text(placeholder))
            .labelsHidden()
            .boardField()
            .multilineTextAlignment(.trailing)
            .frame(width: Theme.Loans.fieldWidth)
            .focused($focused)
            .onAppear { draft = text }
            .onChange(of: text) { _, saved in draft = saved }
            .onSubmit { keep() }
            .onChange(of: focused) { _, now in
                if !now { keep() }
            }
    }

    private func keep() {
        set(draft)
        // An accepted entry comes back through `text` at once; a refused one leaves `text` as it was.
        draft = text
    }
}

/// A menu of leagues.
private struct LeagueMenu: View {
    let label: String
    let menu: LoansMenu
    let choose: @MainActor (String) -> Void

    var body: some View {
        Picker(label, selection: Binding(get: { menu.selected }, set: { choose($0) })) {
            ForEach(menu.choices, id: \.self) { Text($0).tag($0) }
        }
        .labelsHidden()
        .font(Theme.Typeface.text())
        .frame(width: Theme.Loans.menuWidth, alignment: .leading)
    }
}
