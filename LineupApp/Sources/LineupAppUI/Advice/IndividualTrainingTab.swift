import LineupAppCore
import LineupEngine
import SwiftUI

/// Which focus and roles to set for each player in the game's individual training: the engine's passage on what the
/// advice rests on, how many players are hidden as set with the button that shows them all again, then one part for
/// each squad, a row a player with a button to say he is set. While the advice is not ready the gate says what is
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
                .frame(maxWidth: Theme.Training.individualMaximumWidth, alignment: .leading)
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
                let list = IndividualTrainingPresentation.list(report, set: model.training.individualSet)
                if report.advice.isEmpty {
                    Text(IndividualTrainingPresentation.nobody)
                        .font(Theme.Typeface.text(Theme.TypeSize.body))
                        .foregroundStyle(Theme.Colour.mutedInk)
                }
                if let hidden = list.hiddenText {
                    // How many are hidden as set, and the way back to everyone.
                    WrappingRow(alignment: .center, spacing: Theme.Spacing.l, pushesTrailing: false) {
                        Text(hidden)
                            .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .semibold))
                            .foregroundStyle(Theme.Colour.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    } trailing: {
                        Button(IndividualTrainingPresentation.showAllTitle) { model.showAllIndividualTraining() }
                            .buttonStyle(.secondary)
                            .fixedSize()
                    }
                    .frame(maxWidth: Theme.Training.individualMaximumWidth, alignment: .leading)
                }
                ForEach(list.groups) { group in
                    IndividualTrainingGroupView(group: group) { model.markIndividualTrainingSet($0) }
                        .frame(maxWidth: Theme.Training.individualMaximumWidth, alignment: .leading)
                }
                if let line = IndividualTrainingPresentation.withoutSlot(report.withoutSlot) {
                    CautionLine(line)
                        .frame(maxWidth: Theme.Training.individualMaximumWidth, alignment: .leading)
                }
            }
        }
    }
}

/// One squad: its name, the columns' labels when the rows are wide enough to have columns, then its rows with a faint
/// rule under each.
private struct IndividualTrainingGroupView: View {
    let group: IndividualTrainingGroup
    let set: (PlayerID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            BoardHeading(group.heading, size: Theme.TypeSize.boardTitle)
            VStack(alignment: .leading, spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    labels
                        .padding(.bottom, Theme.Spacing.xs)
                        .accessibilityHidden(true)   // each row says its own labels
                    // Nothing, when the labels do not fit: an `EmptyView` is no choice at all, and the labels would
                    // then be kept and push the whole screen wider than a narrow window.
                    Color.clear.frame(height: 0)
                }
                FaintRule()
                ForEach(group.rows) { row in
                    IndividualTrainingRowView(row: row) { set(row.id) }
                    FaintRule()
                }
            }
        }
    }

    /// The columns' labels, each the width a wide row gives its column and as wide together as a wide row with its
    /// button, so the labels and the rows change layout at one window width.
    private var labels: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Training.individualColumnGap) {
            label(IndividualTrainingPresentation.playerLabel).frame(width: Theme.Training.individualNameWidth, alignment: .leading)
            label(IndividualTrainingPresentation.slotLabel).frame(width: Theme.Training.individualSlotWidth, alignment: .leading)
            label(IndividualTrainingPresentation.focusLabel).frame(width: Theme.Training.individualFocusWidth, alignment: .leading)
            label(IndividualTrainingPresentation.ipLabel).frame(width: Theme.Training.individualRoleWidth, alignment: .leading)
            label(IndividualTrainingPresentation.oopLabel).frame(width: Theme.Training.individualRoleWidth, alignment: .leading)
            Color.clear.frame(width: Theme.Training.individualSetWidth, height: 0)
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Theme.Typeface.text(Theme.TypeSize.small, weight: .bold))
            .foregroundStyle(Theme.Colour.mutedInk)
            .fixedSize()
    }
}

/// One player: across the columns when they fit, with the engine's lines under his settings and the Set button at the
/// end; in a narrow window his name and slot, then each setting under its label, the lines and the button.
private struct IndividualTrainingRowView: View {
    let row: IndividualTrainingRow
    let set: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Training.individualColumnGap) {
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
                        // As wide as the settings over them, said outright: left to the row to share out, the notes
                        // were measured at a narrower width than they are given and wrapped early.
                        VStack(alignment: .leading, spacing: Theme.Spacing.xs) { notes }
                            .frame(width: Theme.Training.individualSettingsWidth, alignment: .leading)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(row.spokenText)
                setButton.frame(width: Theme.Training.individualSetWidth, alignment: .trailing)
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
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
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(row.spokenText)
                setButton
            }
        }
        .padding(.vertical, Theme.Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var setButton: some View {
        Button(IndividualTrainingPresentation.setTitle, action: set)
            .buttonStyle(.secondary)
            .fixedSize()
            .help(IndividualTrainingPresentation.setHelp)
            .accessibilityLabel("\(IndividualTrainingPresentation.setTitle), \(row.name)")
            .accessibilityHint(IndividualTrainingPresentation.setHelp)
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
        if let changed = row.changed {
            CautionLine(changed)
        }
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
