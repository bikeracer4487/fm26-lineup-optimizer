import LineupAppCore
import LineupEngine
import SwiftUI

/// Which focus and roles to set for each player in the game's individual training: the engine's passage on what the
/// advice rests on, then one part for each squad, a row a player. While the advice is not ready the gate says what is
/// missing, as on the other tabs.
struct IndividualTrainingTab: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Training.partGap) {
            AdviceGate(screen: .training, state: model.adviceState, importLine: model.adviceImportLine,
                       showsHeading: false) { _ in
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    ForEach(Array(IndividualTrainingPresentation.explanation.enumerated()), id: \.offset) { line in
                        Text(line.element)
                            .font(Theme.Typeface.text(Theme.TypeSize.body))
                            .foregroundStyle(Theme.Colour.mutedInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: Theme.Training.columnMaximumWidth, alignment: .leading)
            }
            switch model.individualTraining {
            case .notReady:
                EmptyView()   // the gate says what is missing
            case .failed(let problems):
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    Text(IndividualTrainingPresentation.failedLead)
                        .font(Theme.Typeface.text(Theme.TypeSize.noteHeading))
                        .foregroundStyle(Theme.Colour.mutedInk)
                    ForEach(problems, id: \.self) { CautionLine($0) }
                }
                .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
            case .ready(let report):
                let groups = IndividualTrainingPresentation.groups(report)
                if groups.isEmpty {
                    Text(IndividualTrainingPresentation.nobody)
                        .font(Theme.Typeface.text(Theme.TypeSize.body))
                        .foregroundStyle(Theme.Colour.mutedInk)
                }
                ForEach(groups) { group in
                    IndividualTrainingGroupView(group: group)
                        .frame(maxWidth: Theme.Training.columnMaximumWidth, alignment: .leading)
                }
                if let line = IndividualTrainingPresentation.withoutSlot(report.withoutSlot) {
                    CautionLine(line)
                        .frame(maxWidth: Theme.Training.columnMaximumWidth, alignment: .leading)
                }
            }
        }
    }
}

/// One squad: its name, the columns' labels when the rows are wide enough to have columns, then its rows with a faint
/// rule under each.
private struct IndividualTrainingGroupView: View {
    let group: IndividualTrainingGroup

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            BoardHeading(group.heading, size: Theme.TypeSize.boardTitle)
            VStack(alignment: .leading, spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    IndividualTrainingColumns(
                        player: { label(IndividualTrainingPresentation.playerLabel) },
                        slot: { label(IndividualTrainingPresentation.slotLabel) },
                        focus: { label(IndividualTrainingPresentation.focusLabel) },
                        ipRole: { label(IndividualTrainingPresentation.ipLabel) },
                        oopRole: { label(IndividualTrainingPresentation.oopLabel) })
                        .padding(.bottom, Theme.Spacing.xs)
                        .accessibilityHidden(true)   // each row says its own labels
                    // Nothing, when the labels do not fit: an `EmptyView` is no choice at all, and the labels would
                    // then be kept and push the whole screen wider than a narrow window.
                    Color.clear.frame(height: 0)
                }
                FaintRule()
                ForEach(group.rows) { row in
                    IndividualTrainingRowView(row: row)
                    FaintRule()
                }
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
            .foregroundStyle(Theme.Colour.mutedInk)
            .fixedSize()
    }
}

/// The five columns' labels, each the width a wide row gives its column, so every row lines up under them.
private struct IndividualTrainingColumns<Player: View, Slot: View, Focus: View, IPRole: View, OOPRole: View>: View {
    @ViewBuilder let player: () -> Player
    @ViewBuilder let slot: () -> Slot
    @ViewBuilder let focus: () -> Focus
    @ViewBuilder let ipRole: () -> IPRole
    @ViewBuilder let oopRole: () -> OOPRole

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Training.individualColumnGap) {
            player().frame(width: Theme.Training.individualNameWidth, alignment: .leading)
            slot().frame(width: Theme.Training.individualSlotWidth, alignment: .leading)
            focus().frame(width: Theme.Training.individualFocusWidth, alignment: .leading)
            ipRole().frame(width: Theme.Training.individualRoleWidth, alignment: .leading)
            oopRole().frame(width: Theme.Training.individualRoleWidth, alignment: .leading)
        }
    }
}

/// One player: across the columns when they fit, with the engine's line on what is worth most to him under his
/// settings; in a narrow window his name and slot, then each setting under its label.
private struct IndividualTrainingRowView: View {
    let row: IndividualTrainingRow

    var body: some View {
        ViewThatFits(in: .horizontal) {
            // His settings sit in the columns the labels head, and the notes under them, beside his age.
            HStack(alignment: .firstTextBaseline, spacing: Theme.Training.individualColumnGap) {
                identity.frame(width: Theme.Training.individualNameWidth, alignment: .leading)
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Training.individualColumnGap) {
                        token.frame(width: Theme.Training.individualSlotWidth, alignment: .leading)
                        setting(row.focus).frame(width: Theme.Training.individualFocusWidth, alignment: .leading)
                        setting(row.ipRole).frame(width: Theme.Training.individualRoleWidth, alignment: .leading)
                        setting(row.oopRole).frame(width: Theme.Training.individualRoleWidth, alignment: .leading)
                    }
                    notes
                }
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                    identity
                    token
                }
                labelled(IndividualTrainingPresentation.focusLabel, row.focus)
                labelled(IndividualTrainingPresentation.ipLabel, row.ipRole)
                labelled(IndividualTrainingPresentation.oopLabel, row.oopRole)
                notes
            }
        }
        .padding(.vertical, Theme.Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spokenText)
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
            Text(row.name)
                .font(Theme.Typeface.display(Theme.TypeSize.noteHeading, weight: .bold))
                .foregroundStyle(Theme.Colour.ink)
                .lineLimit(Theme.Training.nameLines)
                .fixedSize(horizontal: false, vertical: true)
            Text(row.ageText)
                .font(Theme.Typeface.text(Theme.TypeSize.small))
                .foregroundStyle(Theme.Colour.mutedInk)
        }
    }

    private var token: some View {
        ScoutingSlotLabel(slotText: row.slotText, line: row.line)
    }

    private func setting(_ text: String) -> some View {
        Text(text)
            .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .semibold))
            .foregroundStyle(Theme.Colour.ink)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func labelled(_ label: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.s) {
            Text(label)
                .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
                .foregroundStyle(Theme.Colour.mutedInk)
                .frame(width: Theme.Training.individualLabelWidth, alignment: .leading)
            setting(text)
        }
    }

    @ViewBuilder private var notes: some View {
        if let worthMost = row.worthMost {
            Text(worthMost)
                .font(Theme.Typeface.text(Theme.TypeSize.small))
                .foregroundStyle(Theme.Colour.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let judgedAt = row.judgedAt {
            Text(judgedAt)
                .font(Theme.Typeface.text(Theme.TypeSize.small))
                .foregroundStyle(Theme.Colour.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
