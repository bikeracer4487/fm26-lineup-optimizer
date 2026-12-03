import LineupAppCore
import LineupEngine
import SwiftUI

/// Which focus and roles to set for each player in the game's individual training: the engine's passage on what the
/// advice rests on, how many players are hidden as set with the button that shows them all again, then one part for
/// each squad, a row a player with a button to say he is set. While the advice is not ready the gate says what is
/// missing, as on the other tabs.
struct IndividualTrainingTab: View {
    let model: AppModel
    @Bindable var navigation: Navigation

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
                let list = IndividualTrainingPresentation.list(report, set: model.training.individualSet,
                                                               movedOn: model.training.individualFocusesMovedOn)
                if report.advice.isEmpty {
                    Text(IndividualTrainingPresentation.nobody)
                        .font(Theme.Typeface.text(Theme.TypeSize.body))
                        .foregroundStyle(Theme.Colour.mutedInk)
                }
                if let hidden = list.hiddenText {
                    // How many are hidden as set, the list of them, and the way back to everyone.
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        WrappingRow(alignment: .center, spacing: Theme.Spacing.l, pushesTrailing: false) {
                            Text(hidden)
                                .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .semibold))
                                .foregroundStyle(Theme.Colour.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        } trailing: {
                            HStack(spacing: Theme.Spacing.m) {
                                Button(IndividualTrainingPresentation.listHiddenTitle(open: navigation.individualHiddenListed)) {
                                    navigation.individualHiddenListed.toggle()
                                }
                                Button(IndividualTrainingPresentation.showAllTitle) { model.showAllIndividualTraining() }
                            }
                            .buttonStyle(.secondary)
                            .fixedSize()
                        }
                        if navigation.individualHiddenListed {
                            VStack(alignment: .leading, spacing: 0) {
                                FaintRule()
                                ForEach(list.hidden) { row in
                                    IndividualTrainingHiddenRowView(
                                        row: row, changeFocus: { model.changeIndividualFocus(row.id) },
                                        notSet: { model.unsetIndividualTraining(row.id) })
                                    FaintRule()
                                }
                            }
                        }
                    }
                    .frame(maxWidth: Theme.Training.individualMaximumWidth, alignment: .leading)
                }
                ForEach(list.groups) { group in
                    IndividualTrainingGroupView(group: group) { model.markIndividualTrainingSet($0) }
                        .frame(maxWidth: Theme.Training.individualMaximumWidth, alignment: .leading)
                }
                if !list.movedOn.isEmpty {
                    // As the Retraining tab lists what was turned down: who has moved on from which focuses, and the
                    // way to have them advised again.
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        BoardHeading(IndividualTrainingPresentation.movedOnHeading, size: Theme.TypeSize.boardTitle)
                        VStack(alignment: .leading, spacing: 0) {
                            FaintRule()
                            ForEach(list.movedOn) { row in
                                WrappingRow(alignment: .center, spacing: Theme.Spacing.xl) {
                                    HStack(alignment: .firstTextBaseline, spacing: Theme.Training.individualColumnGap) {
                                        IndividualTrainingName(name: row.name)
                                            .frame(width: Theme.Training.individualNameWidth, alignment: .leading)
                                        Text(row.text)
                                            .font(Theme.Typeface.text(Theme.TypeSize.body))
                                            .foregroundStyle(Theme.Colour.ink)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .accessibilityElement(children: .combine)
                                } trailing: {
                                    Button(IndividualTrainingPresentation.offerAgainTitle) { model.offerFocusesAgain(row.id) }
                                        .buttonStyle(.secondary)
                                        .fixedSize()
                                        .accessibilityLabel("\(IndividualTrainingPresentation.offerAgainTitle), \(row.name)")
                                }
                                .padding(.vertical, Theme.Spacing.s)
                                FaintRule()
                            }
                        }
                    }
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

/// A player's name as the tab's lists write it.
private struct IndividualTrainingName: View {
    let name: String

    var body: some View {
        Text(name)
            .font(Theme.Typeface.display(Theme.TypeSize.noteHeading, weight: .bold))
            .foregroundStyle(Theme.Colour.ink)
            .lineLimit(Theme.Training.nameLines)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// One hidden player: his name and slot, what is set and since when, and the two buttons, at the end of the row or
/// under the rest when narrow.
private struct IndividualTrainingHiddenRowView: View {
    let row: IndividualTrainingHiddenRow
    let changeFocus: () -> Void
    let notSet: () -> Void

    var body: some View {
        WrappingRow(alignment: .center, spacing: Theme.Spacing.l) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Training.individualColumnGap) {
                IndividualTrainingName(name: row.name)
                    .frame(width: Theme.Training.individualNameWidth, alignment: .leading)
                ScoutingSlotLabel(slotText: row.positionText, line: row.line)
                    .frame(width: Theme.Training.individualSlotWidth, alignment: .leading)
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text(row.settingsText)
                        .font(Theme.Typeface.text(Theme.TypeSize.body))
                        .foregroundStyle(Theme.Colour.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if let setOn = row.setOnText {
                        Text(setOn)
                            .font(Theme.Typeface.text(Theme.TypeSize.small))
                            .foregroundStyle(Theme.Colour.mutedInk)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(row.spokenText)
        } trailing: {
            HStack(spacing: Theme.Spacing.m) {
                if row.canChangeFocus {
                    Button(IndividualTrainingPresentation.changeFocusTitle, action: changeFocus)
                        .help(IndividualTrainingPresentation.changeFocusHelp)
                        .accessibilityLabel("\(IndividualTrainingPresentation.changeFocusTitle), \(row.name)")
                        .accessibilityHint(IndividualTrainingPresentation.changeFocusHelp)
                }
                Button(IndividualTrainingPresentation.notSetTitle, action: notSet)
                    .accessibilityLabel("\(IndividualTrainingPresentation.notSetTitle), \(row.name)")
            }
            .buttonStyle(.secondary)
            .fixedSize()
        }
        .padding(.vertical, Theme.Spacing.s)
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
            IndividualTrainingName(name: row.name)
            Text(row.ageText)
                .font(Theme.Typeface.text(Theme.TypeSize.small))
                .foregroundStyle(Theme.Colour.mutedInk)
        }
    }

    private var token: some View {
        ScoutingSlotLabel(slotText: row.positionText, line: row.line)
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
