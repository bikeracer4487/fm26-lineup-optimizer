import Foundation
import LineupEngine

/// What Refresh asks before it runs on a date that already has a refresh, in the words of its three buttons' first two.
public struct RefreshDateQuestion: Equatable, Sendable {
    public let question: String
    public let moveOnTitle: String
    public let sameDayTitle: String

    public init(question: String, moveOnTitle: String, sameDayTitle: String) {
        self.question = question; self.moveOnTitle = moveOnTitle; self.sameDayTitle = sameDayTitle
    }
}

/// The owner's answer to it.
public enum RefreshDateAnswer: Sendable {
    case moveOn, sameDay, cancel
}

/// The part a run is fetching, `index` of `count` from 1: the part's place among the five. A run may skip parts (a
/// skipped opponent, the U21s and U18s with no club tab), so the index can jump.
public struct RefreshProgress: Equatable, Sendable {
    public let part: RefreshPart
    public let index: Int
    public let count: Int
    /// The next fixture's opponent, named in the line while their squad is fetched.
    let opponent: String?

    init(part: RefreshPart, index: Int, count: Int, opponent: String?) {
        self.part = part; self.index = index; self.count = count; self.opponent = opponent
    }

    /// The part as the run reports it: its place among the five.
    init(part: RefreshPart, opponent: String?) {
        self.init(part: part, index: part.rawValue + 1, count: RefreshPart.allCases.count, opponent: opponent)
    }

    public var line: String { RefreshText.progressLine(part, index: index, of: count, opponent: opponent) }
}

/// What the last run brought in and what it did not, shown in place of the last import's note until a paste or
/// "Dismiss" (design, section 6.6).
public struct RefreshReport: Equatable, Sendable {
    /// "Refreshed from FMRTE, dated Fri 14 Nov"; "Not refreshed" when the run was stopped or fetched nothing.
    public let heading: String
    /// A line for each part that came in, in part order.
    public let fetched: [String]
    /// A sentence for each part that did not, in part order; one for the whole run when it was stopped.
    public let notFetched: [String]
    /// The league found by searching, the clipboard left with the owner's copy.
    public let notes: [String]
    /// Each squad's import warnings, in part order, each once.
    public let warnings: [String]
    /// The run stopped for want of the Accessibility permission: the note offers to open its settings.
    public let needsPermission: Bool

    init(heading: String, fetched: [String], notFetched: [String], notes: [String], warnings: [String],
         needsPermission: Bool) {
        self.heading = heading; self.fetched = fetched; self.notFetched = notFetched; self.notes = notes
        self.warnings = warnings; self.needsPermission = needsPermission
    }

    /// "Not fetched" above the parts that did not come in, when some did; nil when every part came in, or when none
    /// did, the heading then being "Not refreshed".
    public var notFetchedHeading: String? {
        fetched.isEmpty || notFetched.isEmpty ? nil : RefreshText.notFetchedHeading
    }

    /// The note's lines under its heading, in the order shown: the parts that came in, the notes (the league found,
    /// the clipboard), then "Not fetched" and the parts that did not, so a note is never read as a failure, then the
    /// squads' warnings.
    public var noteLines: [RefreshNoteLine] {
        fetched.map { RefreshNoteLine(kind: .fetched, text: $0) }
            + notes.map { RefreshNoteLine(kind: .note, text: $0) }
            + (notFetchedHeading.map { [RefreshNoteLine(kind: .notFetchedHeading, text: $0)] } ?? [])
            + notFetched.map { RefreshNoteLine(kind: .notFetched, text: $0) }
            + warnings.map { RefreshNoteLine(kind: .warning, text: $0) }
    }

    /// A run stopped before any part, with the one sentence that says why.
    static func stopped(_ sentence: String, needsPermission: Bool = false) -> RefreshReport {
        RefreshReport(heading: RefreshText.notRefreshedHeading, fetched: [], notFetched: [sentence], notes: [],
                      warnings: [], needsPermission: needsPermission)
    }
}

/// One line of a refresh's note, with what it is, which says how it is drawn.
public struct RefreshNoteLine: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case fetched, note, notFetchedHeading, notFetched, warning
    }

    public let kind: Kind
    public let text: String
}

/// The note beside the Squad screen's cards: what the latest paste or refresh did. A paste clears the refresh's report
/// and a refresh the paste's outcome, so at most one is there.
public enum SquadNote: Equatable, Sendable {
    case imported(ImportOutcome)
    case refreshed(RefreshReport)
}

extension AppModel {
    /// The latest paste's outcome or refresh's report, whichever is there; nil after "Dismiss".
    public var squadNote: SquadNote? {
        if let lastRefresh { return .refreshed(lastRefresh) }
        return lastImport.map(SquadNote.imported)
    }

    /// The line beside the Refresh button: the part being fetched while a run goes, otherwise what a run fetches.
    public var refreshLine: String {
        refreshProgress?.line ?? refreshFetchesLine
    }

    /// What the Refresh button fetches, naming the next fixture's opponent when there is one.
    public var refreshFetchesLine: String {
        RefreshText.fetchesLine(opponent: nextFixtureToCome?.opponent)
    }

    /// The fixture whose opponent a refresh fetches: the earliest saved on or after today in the game with no confirmed
    /// lineup, the one Match Selection opens on. Worked out from the saved fixtures, so it does not wait on the plan.
    var nextFixtureToCome: StoredFixture? {
        fixturesToCome(1).first
    }

    /// The first `count` saved fixtures on or after today in the game with no confirmed lineup, in date order: those
    /// whose opponents "Fetch next 5 opponents" and "Fetch next 10 opponents" fetch.
    func fixturesToCome(_ count: Int) -> [StoredFixture] {
        let confirmed = Set(history.map(\.lineup.fixture))
        let today = settings.currentDate
        // `fixtures` is in date order, then by id.
        return Array(fixtures.filter { $0.date >= today && !confirmed.contains($0.id) }.prefix(count))
    }

    /// The line beside the fetch buttons: the club being fetched while a fetch goes, otherwise what the buttons fetch.
    public var opponentsLine: String {
        opponentsProgress?.line ?? RefreshText.opponentsFetchesLine
    }
}
