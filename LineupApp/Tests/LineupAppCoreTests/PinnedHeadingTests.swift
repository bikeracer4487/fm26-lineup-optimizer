import Foundation
import Testing
@testable import LineupAppCore

@Suite struct PinnedHeadingTests {
    @Test func headingsStillInSightStayWhereTheLayoutPutsThem() {
        #expect(PinnedHeading.drop(top: 240, heading: 30, table: 900) == 0)
        #expect(PinnedHeading.drop(top: 0, heading: 30, table: 900) == 0)
    }

    @Test func headingsScrolledPastTheTopAreDrawnAtTheTop() {
        // Their place is 180 points above the top of the scrolling area, so they are drawn 180 lower: at its top.
        #expect(PinnedHeading.drop(top: -180, heading: 30, table: 900) == 180)
    }

    @Test func headingsLeaveWithTheTablesLastRow() {
        // The table ends 870 points below the headings' own place, so they go no lower and scroll away with it.
        #expect(PinnedHeading.drop(top: -869, heading: 30, table: 900) == 869)
        #expect(PinnedHeading.drop(top: -870, heading: 30, table: 900) == 870)
        #expect(PinnedHeading.drop(top: -2_000, heading: 30, table: 900) == 870)
    }

    @Test func aTableNotYetMeasuredMovesNothing() {
        // Before its first layout the table's height is read as 0.
        #expect(PinnedHeading.drop(top: -180, heading: 30, table: 0) == 0)
    }
}
