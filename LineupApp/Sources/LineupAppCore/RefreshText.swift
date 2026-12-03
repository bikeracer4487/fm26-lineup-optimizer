import Foundation
import LineupEngine

/// The parts of one Refresh from FMRTE, in the order they run.
public enum RefreshPart: Int, CaseIterable, Sendable {
    case firstTeam, u21, u18, leagueTable, opponent

    /// The part's name in a note: the opponent's own name, or "Opponent" when none is known.
    public func name(opponent: String?) -> String {
        switch self {
        case .firstTeam: "First team"
        case .u21: "U21s"
        case .u18: "U18s"
        case .leagueTable: "League table"
        case .opponent: opponent ?? "Opponent"
        }
    }

    /// The club squad this part fetches; nil for the league table and the opponent.
    public var squad: Squad? {
        switch self {
        case .firstTeam: .firstTeam
        case .u21: .u21
        case .u18: .u18
        case .leagueTable, .opponent: nil
        }
    }
}

/// The sentences of the refresh, about FMRTE's window, which the engine knows nothing of. They follow the paste's
/// sentences ("The clipboard is empty. Copy the rows in FMRTE first.") and are the design's, spec sections 6.2 and 6.6.
public enum RefreshText {
    public static let buttonTitle = "Refresh from FMRTE"
    public static let openSettingsTitle = "Open Accessibility settings"
    public static let accessibilitySettingsURL = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"

    /// What the button fetches, naming the opponent when there is one.
    public static func fetchesLine(opponent: String?) -> String {
        if let opponent {
            return "Fetches the three squads, the league table and \(opponent)'s squad from the tabs open in FMRTE."
        }
        return "Fetches the three squads and the league table from the tabs open in FMRTE."
    }

    /// The part being fetched, `index` of `count` from 1.
    public static func progressLine(_ part: RefreshPart, index: Int, of count: Int, opponent: String? = nil) -> String {
        "Fetching \(the(part, opponent: opponent)) from FMRTE (\(index) of \(count)). "
            + "Don't click in FMRTE or copy anything until it's done."
    }

    // MARK: What stops the whole run

    public static let notRunning = "FMRTE is not running. Open it and load your game, then refresh again."
    public static let noPermission = "The app needs the Accessibility permission to copy from FMRTE. "
        + "Turn it on for FM27 Lineup Optimizer in System Settings › Privacy & Security › Accessibility, then refresh again."
    public static let windowNotReadable = "FMRTE's window can't be read: it may be minimised, on another desktop, "
        + "or the screen may be asleep. Show FMRTE's window, then refresh again."
    public static let noTabs = "FMRTE has no game loaded. Load your game in FMRTE, then refresh again."
    public static let controlsMissing = "FMRTE's window isn't laid out as this app expects; FMRTE may have changed. "
        + "Use the paste buttons until the app is updated."
    public static let clubUnknown = "The club is not known yet. Import a squad by pasting it first, or set the club in Settings."

    /// The sentence that stops a run for a readiness other than `.ready`; nil for `.ready`.
    public static func stop(for readiness: FMRTEReadiness) -> String? {
        switch readiness {
        case .ready: nil
        case .notRunning: notRunning
        case .noPermission: noPermission
        case .windowNotReadable: windowNotReadable
        case .noTabs: noTabs
        case .controlsMissing: controlsMissing
        }
    }

    // MARK: What stops one part

    /// One line for the three squad parts, which share the club's tab.
    public static func noClubTab(_ club: String) -> String {
        "No FMRTE tab for \(club) is open, so none of the three squads was fetched. Open the club in FMRTE and refresh again."
    }

    /// The club's tab has no row for that squad; the row is named as FMRTE names it ("Oxford City U18").
    public static func noSquadRow(_ part: RefreshPart, club: String) -> String {
        let row: String
        switch part {
        case .u21: row = "\(club) U21"
        case .u18: row = "\(club) U18"
        case .firstTeam, .leagueTable, .opponent: row = club
        }
        let verb = part == .firstTeam ? "was" : "were"
        return "FMRTE shows no \(row) squad; \(the(part, opponent: nil)) \(verb) not fetched."
    }

    /// The club's tab was there for the first team and gone for a later squad: that squad alone was not fetched.
    public static func clubTabClosed(_ part: RefreshPart, club: String) -> String {
        "The FMRTE tab for \(club) was closed during the refresh, so \(notFetched(part, opponent: nil))."
    }

    /// The opponent's tab lists no squad to copy.
    public static func noOpponentSquad(_ opponent: String) -> String {
        "FMRTE shows no \(opponent) squad; their squad was not fetched."
    }

    /// The part's tab has no such section in its side rail ("Squads" on a club's tab, "Information" on a league's).
    public static func noSection(_ section: String, tab: String, part: RefreshPart, opponent: String?) -> String {
        "FMRTE's \(tab) tab shows no \(section) section; \(notFetched(part, opponent: opponent))."
    }

    /// FMRTE's refresh button did not take the press.
    public static func refreshNotPressed(_ part: RefreshPart, opponent: String?) -> String {
        "FMRTE's refresh button could not be pressed; \(notFetched(part, opponent: opponent))."
    }

    public static func noOpponentTab(_ opponent: String, on day: Day) -> String {
        "No FMRTE tab for \(opponent) is open, so their squad was not fetched for the match on \(DayText.short(day))."
    }

    public static let noFixture = "There is no fixture to come, so no opponent was fetched."

    public static func opponentOpenForEditing(_ opponent: String) -> String {
        "The match against \(opponent) is open for editing, so their squad was not fetched. Close it and refresh again."
    }

    /// No open competition tab shows a table with the club in it; the setting is where the owner can name the tab.
    public static func noLeagueTab(club: String) -> String {
        "No open FMRTE tab shows a league table with \(club) in it, so the league table was not fetched. "
            + "Open the league in FMRTE, or name its tab in Settings."
    }

    /// The clipboard did not change after the keystrokes.
    public static func copyNeverArrived(_ part: RefreshPart, opponent: String?) -> String {
        "FMRTE did not copy \(rowsOf(part, opponent: opponent)) rows; they were not fetched."
    }

    /// The clipboard changed, but not to the grid's shape.
    public static func notTheGrid(_ part: RefreshPart, opponent: String?) -> String {
        let kind = part == .leagueTable ? "standings" : "squad"
        return "What was copied for \(the(part, opponent: opponent)) was not FMRTE's \(kind) rows; they were not fetched."
    }

    /// A copy the importer refuses: the part's name, then the importer's own sentence.
    public static func notReadable(_ part: RefreshPart, reason: String, opponent: String? = nil) -> String {
        "\(part.name(opponent: opponent)): \(reason)"
    }

    public static func foundLeague(_ tab: String) -> String {
        "Found the league as \(tab) in FMRTE; it is kept in Settings."
    }

    public static let clipboardLeftAlone = "You copied something during the refresh, so the clipboard has your copy, "
        + "not what it held before."

    // MARK: Helpers

    /// The part as a phrase in a sentence: "the U21s", "Wycombe".
    private static func the(_ part: RefreshPart, opponent: String?) -> String {
        switch part {
        case .firstTeam: "the first team"
        case .u21: "the U21s"
        case .u18: "the U18s"
        case .leagueTable: "the league table"
        case .opponent: opponent ?? "the opponent"
        }
    }

    /// "the U21s were not fetched", "Wycombe's squad was not fetched".
    private static func notFetched(_ part: RefreshPart, opponent: String?) -> String {
        switch part {
        case .firstTeam: "the first team was not fetched"
        case .u21: "the U21s were not fetched"
        case .u18: "the U18s were not fetched"
        case .leagueTable: "the league table was not fetched"
        case .opponent: "\(opponent.map { "\($0)'s" } ?? "the opponent's") squad was not fetched"
        }
    }

    /// "the U21s'" before "rows".
    private static func rowsOf(_ part: RefreshPart, opponent: String?) -> String {
        let phrase = the(part, opponent: opponent)
        return phrase.hasSuffix("s") ? "\(phrase)'" : "\(phrase)'s"
    }
}
