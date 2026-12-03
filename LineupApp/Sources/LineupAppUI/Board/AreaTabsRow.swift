import LineupAppCore
import SwiftUI

/// Under the top row: the tabs of the area shown, the chosen one in ink over a marker-blue line and the others muted.
/// It names the place, so no screen writes a title of its own; on Settings, which is in no area, it is the heading
/// "Settings". The tabs are larger than a screen's own (`BoardTabs`) and in the display face, so the two cannot be
/// taken for each other, and go onto a second line when the window is too narrow for one.
struct AreaTabsRow: View {
    let model: AppModel
    let navigation: Navigation

    var body: some View {
        if let area = navigation.area {
            // Worked out on every read, so read once for the row: only the Contracts tab carries it.
            let count = model.contractsCount
            FlowLayout(spacing: Theme.AreaTabs.gap, lineSpacing: Theme.AreaTabs.lineGap) {
                ForEach(area.tabs) { tab in
                    AreaTabButton(title: AppModel.title(tab, count: count),
                                  accessibilityLabel: AppModel.accessibilityLabel(tab, count: count),
                                  isChosen: navigation.tab == tab) { navigation.show(tab) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(area.title)
        } else if navigation.screen == .settings {
            BoardHeading(Screen.settings.title, size: Theme.TypeSize.title)
        }
    }
}

/// One tab of an area.
private struct AreaTabButton: View {
    let title: String
    let accessibilityLabel: String
    let isChosen: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.Typeface.display(Theme.TypeSize.title))
                .foregroundStyle(isChosen ? Theme.Colour.ink : Theme.Colour.mutedInk)
                .padding(.bottom, Theme.AreaTabs.underlineGap + Theme.AreaTabs.underline)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(isChosen ? Theme.Colour.markerBlue : Color.clear)
                        .frame(height: Theme.AreaTabs.underline)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isChosen ? [.isSelected, .isHeader] : [])
    }
}
