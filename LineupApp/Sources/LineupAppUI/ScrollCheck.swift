import AppKit
import SwiftUI

/// Scrolls a screen from top to bottom and back without showing a window, to find a list whose length is not exact.
/// A lazy stack estimates its length from the rows it has measured, and with rows of very different heights, or one
/// lazy stack inside another, the estimate changes as it scrolls; where it changes at every pass, SwiftUI lays the
/// window out for ever and the running app freezes (the owner's report of 29 November 2026: on Contracts the scrolled
/// content was 2,142 points long at one pass and 3,632 at the next, without end). A picture does not scroll, so the
/// pictures cannot show it. A plain stack's length is exact, so the check is that no scrolled content changes its
/// length while only its position changes.
public enum ScrollCheck {

    /// What scrolling one screen found.
    public struct Report: Sendable, Equatable {
        /// The scroll views that had something to scroll.
        public var scrollViews = 0
        /// The positions tried.
        public var steps = 0
        /// How long the screen took to settle when first shown, in seconds; the pictures' three pauses are 0.15 of it.
        public var first: TimeInterval = 0
        /// The longest any one position took to settle, in seconds.
        public var slowest: TimeInterval = 0
        /// The shortest and the longest that any one scrolled content was said to be, of the content they differ most
        /// for; both 0 with nothing to scroll.
        public var shortest: CGFloat = 0
        public var longest: CGFloat = 0

        /// Whether every scrolled content kept one length throughout.
        public var lengthsAreExact: Bool { shortest == longest }
    }

    /// Hosts `view` as the pictures do and scrolls each of its vertical scroll views down and back up, `step` points
    /// at a time. A position that has not settled after `limit` seconds ends the process with status 3, after a line
    /// on standard error naming `name` and the position: the main thread is then inside SwiftUI and cannot be given
    /// back.
    @MainActor public static func run(_ view: some View, size: CGSize, name: String, step: CGFloat = 24,
                                      limit: TimeInterval = 20) -> Report {
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.appearance = NSAppearance(named: .aqua)
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(origin: .zero, size: size)
        window.contentView = host
        window.setContentSize(size)
        defer { window.close() }

        let watchdog = Watchdog(limit: limit)
        var report = Report()
        let began = Date()
        watchdog.watch("\(name), before any scrolling") { ScreenPictures.settle(window) }
        report.first = Date().timeIntervalSince(began)

        for scroll in ScreenPictures.scrollViews(in: host) {
            guard let document = scroll.documentView else { continue }
            func furthest() -> CGFloat { max(0, document.frame.height - scroll.contentView.bounds.height) }
            guard furthest() > 0 else { continue }
            report.scrollViews += 1
            var shortest = document.frame.height
            var longest = document.frame.height

            func go(to y: CGFloat) {
                let started = Date()
                watchdog.watch("\(name), scrolled to \(Int(y)) of \(Int(furthest()))") {
                    ScreenPictures.scroll(scroll, to: y)
                    settleOnce(window)
                }
                report.steps += 1
                report.slowest = max(report.slowest, Date().timeIntervalSince(started))
                shortest = min(shortest, document.frame.height)
                longest = max(longest, document.frame.height)
            }

            // Down, then back up by other positions: what a lazy stack estimates depends on what it has measured so far.
            var y: CGFloat = 0
            var tried = 0
            while tried < Self.mostSteps {
                go(to: min(y, furthest()))
                if y >= furthest() { break }
                y += step
                tried += 1
            }
            y = furthest()
            tried = 0
            while tried < Self.mostSteps {
                go(to: max(y, 0))
                if y <= 0 { break }
                y -= step * Self.upwardStride
                tried += 1
            }
            if longest - shortest > report.longest - report.shortest || report.scrollViews == 1 {
                report.shortest = shortest
                report.longest = longest
            }
        }
        return report
    }

    /// A stop for a content whose length keeps growing as it is scrolled.
    private static let mostSteps = 4000
    /// The way up takes other positions than the way down.
    private static let upwardStride: CGFloat = 1.37

    @MainActor private static func settleOnce(_ window: NSWindow) {
        window.contentView?.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.002))
    }
}

/// Ends the process when a piece of work on the main thread has not come back in time.
private final class Watchdog: @unchecked Sendable {
    private let lock = NSLock()
    private var label = ""
    private var deadline = Date.distantFuture
    private let limit: TimeInterval

    init(limit: TimeInterval) {
        self.limit = limit
        Thread.detachNewThread { [self] in
            while true {
                Thread.sleep(forTimeInterval: 0.2)
                lock.lock()
                let (label, deadline) = (self.label, self.deadline)
                lock.unlock()
                if Date() > deadline {
                    FileHandle.standardError.write(Data("Layout did not settle in \(Int(limit)) seconds: \(label)\n".utf8))
                    exit(3)
                }
            }
        }
    }

    func watch(_ label: String, _ work: () -> Void) {
        lock.lock()
        self.label = label
        deadline = Date().addingTimeInterval(limit)
        lock.unlock()
        work()
        lock.lock()
        deadline = .distantFuture
        lock.unlock()
    }
}
