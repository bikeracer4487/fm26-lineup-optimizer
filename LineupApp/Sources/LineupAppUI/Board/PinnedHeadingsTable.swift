import LineupAppCore
import SwiftUI

/// A table in a scrolling list whose headings stay at the top of the list while its rows pass beneath them, and leave
/// with its last row, as a pinned section header does. It is a plain stack, so its length is exact: a lazy stack pins
/// a header itself but estimates its own length, and an estimate that changes at each pass froze the app. The headings
/// are only drawn lower; nothing here changes the layout, so nothing can feed back into it.
struct PinnedHeadingsTable<Headings: View, Rows: View>: View {
    @ViewBuilder let headings: () -> Headings
    @ViewBuilder let rows: () -> Rows
    /// The whole table's height, which is as far as the headings go.
    @State private var height: CGFloat = 0

    var body: some View {
        // A copy for the effect, which is worked out off the main actor.
        let table = height
        VStack(alignment: .leading, spacing: 0) {
            headings()
                .visualEffect { content, geometry in
                    content.offset(y: PinnedHeading.drop(top: geometry.frame(in: .scrollView(axis: .vertical)).minY,
                                                         heading: geometry.size.height, table: table))
                }
                // Over the rows, which come after them in the stack.
                .zIndex(1)
            rows()
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
    }
}
