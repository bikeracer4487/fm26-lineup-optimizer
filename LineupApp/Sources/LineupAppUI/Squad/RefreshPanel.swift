import AppKit
import LineupAppCore
import SwiftUI

/// "Refresh from FMRTE" above the import cards, with what it fetches beside it; while a run goes the button is disabled
/// and the line says which part is being fetched (design, section 6.6). Under it, "Fetch next 5 opponents" and "Fetch
/// next 10 opponents", with their own line, which names the club being fetched while a fetch goes.
struct RefreshPanel: View {
    let model: AppModel
    let navigation: Navigation

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            refreshRow
            opponentsRow
        }
    }

    private var refreshRow: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.l) {
            Button(RefreshText.buttonTitle) {
                // The editor's fixture is read when asked, at the press and again when the copies are applied, never
                // kept from the press: the owner may open a fixture during the run.
                Task { await model.pressRefresh(editing: { navigation.fixtureEditing?.draft.id }) }
            }
            .buttonStyle(.primary)
            .fixedSize()
            .disabled(model.isRefreshing)
            // On a date that already has a refresh the model asks first; each answer goes back to it.
            .alert(model.refreshDateQuestion?.question ?? "", isPresented: Binding(
                get: { model.refreshDateQuestion != nil },
                set: { asking in if !asking { answer(.cancel) } })) {
                Button(model.refreshDateQuestion?.moveOnTitle ?? "") { answer(.moveOn) }
                Button(model.refreshDateQuestion?.sameDayTitle ?? "") { answer(.sameDay) }
                Button(RefreshText.cancelRefresh, role: .cancel) { answer(.cancel) }
            }
            Text(model.refreshLine)
                .font(Theme.Typeface.text(Theme.TypeSize.caption))
                .foregroundStyle(Theme.Colour.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
        }
    }

    private var opponentsRow: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.l) {
            HStack(spacing: Theme.Spacing.s) {
                ForEach(Self.opponentCounts, id: \.self) { count in
                    Button(RefreshText.fetchNextOpponentsTitle(count)) {
                        // As for Refresh, the editor's fixture is read when asked, never kept from the press.
                        Task { await model.fetchNextOpponents(count, editing: { navigation.fixtureEditing?.draft.id }) }
                    }
                    .buttonStyle(.secondary)
                    .fixedSize()
                    .disabled(model.isRefreshing)
                }
            }
            Text(model.opponentsLine)
                .font(Theme.Typeface.text(Theme.TypeSize.caption))
                .foregroundStyle(Theme.Colour.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: Theme.Layout.readingWidth, alignment: .leading)
        }
    }

    /// The fetch buttons' counts: the owner's request of 4 December 2026.
    private static let opponentCounts = [5, 10]
}

extension RefreshPanel {
    private func answer(_ answer: RefreshDateAnswer) {
        Task { await model.answerRefreshDate(answer, editing: { navigation.fixtureEditing?.draft.id }) }
    }
}

/// What the last refresh brought in and what it did not, on the pink note where a paste's outcome goes: the heading,
/// the parts that came in, "Not fetched" and those that did not, the notes, the squads' warnings, "Dismiss", and the
/// way to the Accessibility settings when the run stopped for want of the permission.
struct RefreshNote: View {
    let model: AppModel
    let report: RefreshReport

    var body: some View {
        WarningNote(tilt: Theme.Sticky.warningTilt) {
            Text(report.heading)
                .font(Theme.Typeface.display(Theme.TypeSize.noteHeading))
                .fixedSize(horizontal: false, vertical: true)
            ForEach(Array(report.noteLines.enumerated()), id: \.offset) { _, line in
                noteLine(line)
            }
            HStack(spacing: Theme.Spacing.s) {
                if report.needsPermission {
                    Button(RefreshText.openSettingsTitle) { openAccessibilitySettings() }
                        .buttonStyle(.onNote)
                        .fixedSize()
                }
                Button("Dismiss") { model.dismissRefresh() }
                    .buttonStyle(.onNote)
                    .fixedSize()
            }
        }
    }

    /// A line drawn as what it is: "Not fetched" and the warnings in bold, the heading set a little apart.
    @ViewBuilder private func noteLine(_ line: RefreshNoteLine) -> some View {
        switch line.kind {
        case .fetched, .note, .notFetched:
            Text(line.text)
                .fixedSize(horizontal: false, vertical: true)
        case .notFetchedHeading:
            Text(line.text)
                .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                .padding(.top, Theme.Spacing.xs)
        case .warning:
            Text(line.text)
                .font(Theme.Typeface.text(Theme.TypeSize.body, weight: .bold))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func openAccessibilitySettings() {
        guard let url = URL(string: RefreshText.accessibilitySettingsURL) else { return }
        NSWorkspace.shared.open(url)
    }
}
