import Foundation
import LineupEngine

/// What one Refresh from FMRTE is to fetch.
public struct RefreshRequest: Sendable {
    /// The owner's club, as the app knows it; FMRTE's tab and squad rows are matched to it after `PlayerID.normalise`.
    public let club: String
    /// The setting "League's tab in FMRTE"; nil, or a tab that is not open, makes the run search for the league.
    public let leagueTab: String?
    public let opponent: OpponentTarget

    public init(club: String, leagueTab: String?, opponent: OpponentTarget) {
        self.club = club
        self.leagueTab = leagueTab
        self.opponent = opponent
    }
}

/// Whose squad the opponent part fetches, or why it fetches none.
public enum OpponentTarget: Sendable, Equatable {
    case fetch(fixture: FixtureID, club: String, date: Day)
    /// No fixture to come, or the fixture is open for editing: the reason is the part's sentence.
    case skip(reason: String)
}

/// How a run ended: stopped before anything was touched, or with a copy or a sentence for each part.
public enum RefreshFetch: Sendable, Equatable {
    case stopped(FMRTEReadiness)
    case fetched(RefreshCopies)
}

/// What a run copied. A part has a text or a failure, except the U21s and U18s when the club's tab is missing: the
/// first team's one sentence says none of the three squads was fetched.
public struct RefreshCopies: Sendable, Equatable {
    public var texts: [RefreshPart: String]
    /// The sentence for each part not copied.
    public var failures: [RefreshPart: String]
    /// The league's tab, set when the league was found by searching.
    public var foundLeagueTab: String?
    /// True when the owner copied something during the run, so the clipboard was left with their copy.
    public var clipboardLeftAlone: Bool

    public init(texts: [RefreshPart: String] = [:], failures: [RefreshPart: String] = [:], foundLeagueTab: String? = nil,
                clipboardLeftAlone: Bool = false) {
        self.texts = texts
        self.failures = failures
        self.foundLeagueTab = foundLeagueTab
        self.clipboardLeftAlone = clipboardLeftAlone
    }
}

/// Copies the three squads, the league table and the opponent's squad from FMRTE's window, each part failing on its
/// own, and puts FMRTE's tab and sections and the clipboard back. Synchronous and blocking: never call it on the main
/// actor. It imports nothing; the copies are applied after it (design, sections 6.1 to 6.5).
public enum RefreshFetcher {
    /// The section a club's squads are on, and the one a competition's standings are on.
    static let squadsSection = "Squads"
    static let informationSection = "Information"
    /// The section only a competition's tab has.
    static let competitionSection = "Stages / Fixtures"

    public static func fetch(_ request: RefreshRequest, from window: any FMRTEWindow,
                             progress: @Sendable (RefreshPart) -> Void) -> RefreshFetch {
        let readiness = window.readiness(askingForPermission: true)
        guard readiness == .ready else { return .stopped(readiness) }
        var run = Run(window: window, request: request)
        window.keepClipboard()
        run.startTab = window.selectedTab().flatMap { run.identity(ofTabAt: $0) }
        do {
            // Every way out of the parts puts FMRTE and the clipboard back.
            defer { run.copies.clipboardLeftAlone = run.putBack() }
            run.fetchParts(progress: progress)
        }
        return .fetched(run.copies)
    }
}

/// A part that could not be copied, with its sentence.
private struct PartFailed: Error {
    let sentence: String
}

/// One run's state: what was copied, and what to put back.
private struct Run {
    /// A tab by its normalised name and which of the tabs of that name it is, so it is found again after another tab
    /// closes and the indices move.
    struct TabIdentity: Equatable {
        let name: String
        let ordinal: Int
    }

    let window: any FMRTEWindow
    let request: RefreshRequest
    var copies = RefreshCopies()
    var startTab: TabIdentity?
    /// Each tab whose section the run changed, with the section it showed before, in the order changed.
    var changedSections: [(tab: TabIdentity, section: String)] = []
    /// Set when the first team found no club tab: the U21s and U18s are then not tried.
    var clubTabMissing = false
    /// Set once a failed step found the window unreadable: every part left fails with the window's sentence.
    var windowGone = false

    private var opponentName: String? {
        if case .fetch(_, let club, _) = request.opponent { club } else { nil }
    }

    // MARK: The parts

    mutating func fetchParts(progress: @Sendable (RefreshPart) -> Void) {
        for part in RefreshPart.allCases {
            if windowGone {
                copies.failures[part] = RefreshText.windowNotReadable
                continue
            }
            switch part {
            case .firstTeam, .u21, .u18:
                if clubTabMissing { continue }
                progress(part)
                do { copies.texts[part] = try copySquad(part) } catch { fail(part, error.sentence) }
            case .leagueTable:
                progress(part)
                do { copies.texts[part] = try copyLeague() } catch { fail(part, error.sentence) }
            case .opponent:
                switch request.opponent {
                case .skip(let reason):
                    copies.failures[part] = reason
                case .fetch(_, let club, let date):
                    progress(part)
                    do { copies.texts[part] = try copyOpponent(club, date: date) } catch { fail(part, error.sentence) }
                }
            }
        }
    }

    /// The part's sentence, or the window's when the failure was the window going.
    private mutating func fail(_ part: RefreshPart, _ sentence: String) {
        if window.readiness(askingForPermission: false) != .ready {
            windowGone = true
            copies.failures[part] = RefreshText.windowNotReadable
        } else {
            copies.failures[part] = sentence
        }
    }

    private mutating func copySquad(_ part: RefreshPart) throws(PartFailed) -> String {
        let club = request.club
        // Only the first team says none of the three was fetched; a later squad whose tab has gone since says so of
        // itself.
        let noTab = part == .firstTeam ? RefreshText.noClubTab(club) : RefreshText.clubTabClosed(part, club: club)
        guard let (index, tabName) = firstTab(named: club) else {
            if part == .firstTeam { clubTabMissing = true }
            throw PartFailed(sentence: noTab)
        }
        try show(tabAt: index, section: RefreshFetcher.squadsSection,
                 noTab: noTab, noSection: RefreshText.noSection(RefreshFetcher.squadsSection, tab: tabName, part: part, opponent: nil))
        try refresh(part)
        let rowName: String
        switch part {
        case .u21: rowName = "\(club) U21"
        case .u18: rowName = "\(club) U18"
        case .firstTeam, .leagueTable, .opponent: rowName = club
        }
        let key = PlayerID.normalise(rowName)
        guard let row = window.squadRows().first(where: { PlayerID.normalise($0) == key }),
              window.selectSquadRow(row) else {
            throw PartFailed(sentence: RefreshText.noSquadRow(part, club: club))
        }
        return try copy(part)
    }

    private mutating func copyOpponent(_ club: String, date: Day) throws(PartFailed) -> String {
        let noTab = RefreshText.noOpponentTab(club, on: date)
        guard let (index, tabName) = firstTab(named: club) else { throw PartFailed(sentence: noTab) }
        try show(tabAt: index, section: RefreshFetcher.squadsSection,
                 noTab: noTab, noSection: RefreshText.noSection(RefreshFetcher.squadsSection, tab: tabName, part: .opponent, opponent: club))
        try refresh(.opponent)
        // The first row is the club's main squad.
        guard let row = window.squadRows().first, window.selectSquadRow(row) else {
            throw PartFailed(sentence: RefreshText.noOpponentSquad(club))
        }
        return try copy(.opponent)
    }

    private mutating func copyLeague() throws(PartFailed) -> String {
        let club = request.club
        if let name = request.leagueTab, let (index, tabName) = firstTab(named: name) {
            try show(tabAt: index, section: RefreshFetcher.informationSection, noTab: RefreshText.noLeagueTab(club: club),
                     noSection: RefreshText.noSection(RefreshFetcher.informationSection, tab: tabName, part: .leagueTable,
                                                      opponent: nil))
            try refresh(.leagueTable)
            return try copy(.leagueTable)
        }
        return try searchLeague()
    }

    /// Tries each competition's tab in the strip's order and keeps the first whose standings hold the club.
    private mutating func searchLeague() throws(PartFailed) -> String {
        let club = PlayerID.normalise(request.club)
        var index = 0
        while index < window.tabs().count {
            defer { index += 1 }
            let names = window.tabs()
            guard names.indices.contains(index) else { break }
            guard let identity = identity(ofTabAt: index), window.selectTab(at: index) else {
                try stopIfWindowGone()
                continue
            }
            guard window.sections().contains(RefreshFetcher.competitionSection) else { continue }
            guard switchSection(of: identity, to: RefreshFetcher.informationSection), window.pressRefresh(),
                  let text = window.copyGrid() else {
                try stopIfWindowGone()
                continue
            }
            if Self.standings(text, include: club) {
                copies.foundLeagueTab = names[index]
                return text
            }
        }
        try stopIfWindowGone()
        throw PartFailed(sentence: RefreshText.noLeagueTab(club: request.club))
    }

    /// True when a line of the copy has a field that is the club's normalised name.
    private static func standings(_ text: String, include club: String) -> Bool {
        text.split(whereSeparator: \.isNewline).contains { line in
            line.split(separator: "\t", omittingEmptySubsequences: false).contains { field in
                let trimmed = field.trimmingCharacters(in: .whitespaces)
                    .trimmingCharacters(in: CharacterSet(charactersIn: "\""))
                return PlayerID.normalise(trimmed) == club
            }
        }
    }

    // MARK: Steps

    /// During the league search a failed step moves on to the next tab, unless the window has gone.
    private func stopIfWindowGone() throws(PartFailed) {
        if window.readiness(askingForPermission: false) != .ready {
            throw PartFailed(sentence: RefreshText.windowNotReadable)
        }
    }

    /// Selects the tab, then the section if another is showing, noting the section it showed to put back.
    private mutating func show(tabAt index: Int, section: String, noTab: String, noSection: String) throws(PartFailed) {
        guard let identity = identity(ofTabAt: index), window.selectTab(at: index) else {
            throw PartFailed(sentence: noTab)
        }
        guard window.sections().contains(section), switchSection(of: identity, to: section) else {
            throw PartFailed(sentence: noSection)
        }
    }

    /// On the tab showing, selects the section if another is showing, noting the first section seen on that tab.
    private mutating func switchSection(of tab: TabIdentity, to section: String) -> Bool {
        let showing = window.selectedSection()
        if showing == section { return true }
        if let showing, !changedSections.contains(where: { $0.tab == tab }) {
            changedSections.append((tab, showing))
        }
        return window.selectSection(section)
    }

    private func refresh(_ part: RefreshPart) throws(PartFailed) {
        guard window.pressRefresh() else {
            throw PartFailed(sentence: RefreshText.refreshNotPressed(part, opponent: opponentName))
        }
    }

    private func copy(_ part: RefreshPart) throws(PartFailed) -> String {
        guard let text = window.copyGrid() else {
            throw PartFailed(sentence: RefreshText.copyNeverArrived(part, opponent: opponentName))
        }
        return text
    }

    // MARK: Tabs

    /// The first open tab of that name, compared after `PlayerID.normalise`, with its name as FMRTE shows it.
    private func firstTab(named name: String) -> (index: Int, name: String)? {
        let key = PlayerID.normalise(name)
        let names = window.tabs()
        guard let index = names.firstIndex(where: { PlayerID.normalise($0) == key }) else { return nil }
        return (index, names[index])
    }

    func identity(ofTabAt index: Int) -> TabIdentity? {
        let names = window.tabs()
        guard names.indices.contains(index) else { return nil }
        let key = PlayerID.normalise(names[index])
        let ordinal = names[..<index].filter { PlayerID.normalise($0) == key }.count
        return TabIdentity(name: key, ordinal: ordinal)
    }

    private func index(of identity: TabIdentity) -> Int? {
        var seen = 0
        for (index, name) in window.tabs().enumerated() where PlayerID.normalise(name) == identity.name {
            if seen == identity.ordinal { return index }
            seen += 1
        }
        return nil
    }

    // MARK: Putting back

    /// Each changed tab to the section it showed, then the tab showing at the start, then the clipboard. Returns true
    /// when the clipboard was left alone because the owner copied something during the run. Every step is tried, even
    /// with the window gone.
    func putBack() -> Bool {
        for change in changedSections {
            if let index = index(of: change.tab), window.selectTab(at: index) {
                _ = window.selectSection(change.section)
            }
        }
        if let start = startTab, let index = index(of: start) {
            _ = window.selectTab(at: index)
        }
        return !window.restoreClipboard()
    }
}
