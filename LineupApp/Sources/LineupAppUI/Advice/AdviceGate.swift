import LineupAppCore
import LineupEngine
import SwiftUI

/// An advisor screen's advice, or, while there is none, what is missing or why the advisors stopped, in the engine's
/// sentences, with the button for the screen that puts it right, as Match Selection shows it. While the advice is
/// ready, the screen's own controls come first, and one muted line under them says which day's import the advice rests
/// on. The screen's name is the tab's, above (`AreaTabsRow`); nothing here writes it.
struct AdviceGate<Header: View, Content: View>: View {
    let screen: Screen
    let state: AdviceState
    /// The model's line naming the import day; nil while the advice is not ready.
    let importLine: String?
    @ViewBuilder let header: () -> Header
    @ViewBuilder let content: (AdvisorsReport) -> Content

    init(screen: Screen, state: AdviceState, importLine: String?,
         @ViewBuilder header: @escaping () -> Header, @ViewBuilder content: @escaping (AdvisorsReport) -> Content) {
        self.screen = screen
        self.state = state
        self.importLine = importLine
        self.header = header
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            if AdvicePresentation.report(state) != nil {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    header()
                    if let importLine {
                        AdviceImportLine(text: importLine)
                    }
                }
            }
            if let notReady = AdvicePresentation.notReady(state) {
                NotReadyView(notReady: notReady)
            } else if let report = AdvicePresentation.report(state) {
                content(report)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

extension AdviceGate where Header == EmptyView {
    init(screen: Screen, state: AdviceState, importLine: String?,
         @ViewBuilder content: @escaping (AdvisorsReport) -> Content) {
        self.init(screen: screen, state: state, importLine: importLine,
                  header: { EmptyView() }, content: content)
    }
}

/// The muted line under an advisor screen's heading saying which day's import its figures come from.
struct AdviceImportLine: View {
    let text: String

    var body: some View {
        Text(text)
            .font(Theme.Typeface.text(Theme.TypeSize.caption))
            .foregroundStyle(Theme.Colour.mutedInk)
            .fixedSize(horizontal: false, vertical: true)
    }
}
