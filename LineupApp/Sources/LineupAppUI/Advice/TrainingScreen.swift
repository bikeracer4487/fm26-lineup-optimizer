import LineupAppCore
import LineupEngine
import SwiftUI

/// Where the Training screen starts: which tab, the squad the Mentoring tab is asked to show, and what that tab has
/// open for editing. The app starts with the defaults; the pictures choose.
public struct TrainingStart: Sendable {
    public var view: TrainingView
    public var squad: Squad
    public var editing: MentoringEditing?
    /// Whether the Individual tab lists the players hidden as set.
    public var hiddenListed: Bool

    public init(view: TrainingView = .retraining, squad: Squad = .firstTeam, editing: MentoringEditing? = nil,
                hiddenListed: Bool = false) {
        self.view = view; self.squad = squad; self.editing = editing; self.hiddenListed = hiddenListed
    }
}

/// The Training screen: its heading with the three tabs beside it and, on Mentoring, the squad menu at the end of the
/// row, then the chosen tab, scrolling down. The heading row is there whatever the advice's state, so Mentoring, which
/// needs no tactic, can always be reached.
public struct TrainingScreen: View {
    let model: AppModel
    @Bindable var navigation: Navigation

    public init(model: AppModel, navigation: Navigation) {
        self.model = model
        self.navigation = navigation
    }

    public var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                headingRow
                switch navigation.trainingView {
                case .retraining: RetrainingTab(model: model)
                case .mentoring: MentoringTab(model: model, navigation: navigation)
                case .individual: IndividualTrainingTab(model: model, navigation: navigation)
                }
            }
            .padding(.bottom, Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// "Training", the tabs, and on Mentoring the squad menu, pushed to the end of the row or under the rest when narrow.
    private var headingRow: some View {
        WrappingRow(alignment: .center, spacing: Theme.Spacing.m) {
            BoardHeading(Screen.training.title, size: Theme.TypeSize.title)
                .padding(.trailing, Theme.Spacing.m)
            BoardTabs(choices: TrainingView.allCases.map { ($0, $0.title) }, selection: $navigation.trainingView)
        } trailing: {
            switch navigation.trainingView {
            case .retraining, .individual: EmptyView()
            case .mentoring: squadMenu
            }
        }
        // The menu ends where the tab's parts end.
        .frame(maxWidth: Theme.Training.columnMaximumWidth, alignment: .leading)
    }

    private var squadMenu: some View {
        let imported = model.importedSquads
        return Picker(MentoringPresentation.squadMenuLabel, selection: Binding(
            get: { MentoringPresentation.squadShown(navigation.mentoringSquad, imported: imported) },
            set: { navigation.mentoringSquad = $0 })) {
            ForEach(MentoringPresentation.squadChoices(imported: imported), id: \.self) { squad in
                Text(MentoringPresentation.squadTitle(squad))
                    .tag(squad)
            }
        }
        .font(Theme.Typeface.text())
        .fixedSize()
    }
}

/// Who to retrain for the thin slots, and how the retrainings under way are going: four parts down the screen. While
/// the advice is not ready, the retrainings under way and those turned down still show under what is missing, as they
/// come from the owner's saved choices.
private struct RetrainingTab: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Training.partGap) {
            AdviceGate(screen: .training, state: model.adviceState, importLine: model.adviceImportLine,
                       showsHeading: false) { _ in
                Text(TrainingPresentation.explanation)
                    .font(Theme.Typeface.text(Theme.TypeSize.body))
                    .foregroundStyle(Theme.Colour.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                ForEach(Array(TrainingPresentation.tacticalTraining.enumerated()), id: \.offset) { line in
                    Text(line.element)
                        .font(Theme.Typeface.text(Theme.TypeSize.body))
                        .foregroundStyle(Theme.Colour.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: Theme.Training.columnMaximumWidth, alignment: .leading)
            ForEach(model.trainingParts) { part in
                TrainingPartView(part: part, model: model)
                    .frame(maxWidth: Theme.Training.columnMaximumWidth, alignment: .leading)
            }
        }
    }
}

/// One part: its heading, then its rows, or the muted line saying it has none.
private struct TrainingPartView: View {
    let part: TrainingPart
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            BoardHeading(part.heading, size: Theme.TypeSize.boardTitle)
            if let empty = part.emptyText {
                Text(empty)
                    .font(Theme.Typeface.text(Theme.TypeSize.body))
                    .foregroundStyle(Theme.Colour.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            switch part {
            case .recommended(let cards, _):
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    ForEach(cards) { card in
                        RetrainingCard(card: card, accept: { model.accept(card.choice) },
                                       notHim: { model.reject(card.choice) })
                    }
                }
            case .underWay(let rows):
                RuledRows(rows) { row in
                    UnderWayRow(row: row) { model.stopRetraining(row.choice) }
                }
            case .recruit(let needs, let alreadyRetraining, _):
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    ForEach(Array(needs.enumerated()), id: \.offset) { need in
                        ReasonLine(reason: MarkedReason(text: need.element, direction: .unchanged))
                            .foregroundStyle(Theme.Colour.ink)
                    }
                    if let alreadyRetraining {
                        Text(alreadyRetraining)
                            .font(Theme.Typeface.text(Theme.TypeSize.body))
                            .foregroundStyle(Theme.Colour.mutedInk)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, Theme.Spacing.xs)
                    }
                }
            case .everyPlayer(let table):
                RetrainingTableView(table: table) { player, column in model.chooseRetraining(player, column: column) }
            case .turnedDown(let rows):
                RuledRows(rows) { row in
                    TurnedDownRowView(row: row) { model.allowAgain(row.choice) }
                }
            }
        }
    }
}

/// Rows, each with a faint rule under it; nothing at all for no rows.
private struct RuledRows<Row: Identifiable, Content: View>: View {
    let rows: [Row]
    @ViewBuilder let content: (Row) -> Content

    init(_ rows: [Row], @ViewBuilder content: @escaping (Row) -> Content) {
        self.rows = rows
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(rows) { row in
                content(row)
                FaintRule()
            }
        }
    }
}

/// A player's name in the column the rows under way and turned down share.
private struct RowName: View {
    let name: String

    var body: some View {
        Text(name)
            .font(Theme.Typeface.display(Theme.TypeSize.heading, weight: .bold))
            .foregroundStyle(Theme.Colour.ink)
            .lineLimit(Theme.Training.nameLines)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// One retraining under way: his name, what he is learning and since when; the track and the engine's progress
/// sentence, or that he is no longer in the squad; and Stop, at the end of the row or under the rest when narrow.
private struct UnderWayRow: View {
    let row: RetrainingRow
    let stop: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: Theme.Spacing.xl) {
                identity
                    .frame(width: Theme.Training.nameWidth, alignment: .leading)
                progress
                Spacer(minLength: 0)
                stopButton
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                identity
                progress
                stopButton
            }
        }
        .padding(.vertical, Theme.Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
            RowName(name: row.name)
            Text(row.positionText)
                .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                .foregroundStyle(Theme.Colour.markerBlue)
            Text(row.acceptedText)
                .font(Theme.Typeface.text(Theme.TypeSize.small))
                .foregroundStyle(Theme.Colour.mutedInk)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spokenText)
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            if let stamp = row.departedStamp {
                // The row's spoken text already says it.
                StampView(stamp: stamp)
                    .padding(.top, Theme.Spacing.xs)
                    .accessibilityHidden(true)
            }
            if let track = row.track {
                RetrainingTrackView(track: track)
            }
            if let progress = row.progressText {
                // The row's spoken text already says it.
                if row.progressIsCaution {
                    CautionLine(progress)
                        .accessibilityHidden(true)
                } else {
                    Text(progress)
                        .font(Theme.Typeface.text(Theme.TypeSize.body))
                        .foregroundStyle(Theme.Colour.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityHidden(true)
                }
            }
            if let notNeeded = row.notNeededText {
                // The row's spoken text already says it.
                CautionLine(notNeeded)
                    .accessibilityHidden(true)
            }
            if let leaving = row.leavingText {
                // The row's spoken text already says it.
                CautionLine(leaving)
                    .accessibilityHidden(true)
            }
        }
    }

    private var stopButton: some View {
        Button(TrainingPresentation.stopTitle, action: stop)
            .buttonStyle(.secondary)
            .fixedSize()
    }
}

/// One pair turned down: his name, what he was offered, that he has left when he has, and Offer again.
private struct TurnedDownRowView: View {
    let row: TurnedDownRow
    let offerAgain: () -> Void

    var body: some View {
        WrappingRow(alignment: .center, spacing: Theme.Spacing.xl) {
            HStack(alignment: .center, spacing: Theme.Spacing.xl) {
                RowName(name: row.name)
                    .frame(width: Theme.Training.nameWidth, alignment: .leading)
                Text(row.positionText)
                    .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                    .foregroundStyle(Theme.Colour.ink)
                    .fixedSize()
                if let stamp = row.departedStamp {
                    StampView(stamp: stamp)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(row.spokenText)
        } trailing: {
            Button(TrainingPresentation.offerAgainTitle, action: offerAgain)
                .buttonStyle(.secondary)
                .fixedSize()
        }
        .padding(.vertical, Theme.Spacing.s)
    }
}
