import Foundation

/// A table's headings that stay at the top of a scrolling list while the table's rows pass beneath them, and leave
/// with its last row, as a pinned section header does. A lazy stack pins a header itself, but it estimates its own
/// length, and the app's lists are plain stacks so that their lengths are exact (see `ScrollCheck`).
public enum PinnedHeading {
    /// How far down the headings are drawn from where the table's layout puts them.
    /// - Parameters:
    ///   - top: where the layout puts the headings' top edge, measured down from the top of the scrolling area; below
    ///     zero once they would have scrolled out of sight.
    ///   - heading: the headings' height.
    ///   - table: the height of the whole table, headings and rows.
    public static func drop(top: CGFloat, heading: CGFloat, table: CGFloat) -> CGFloat {
        // Never above their own place, and never past the table's last row.
        min(max(0, -top), max(0, table - heading))
    }
}
