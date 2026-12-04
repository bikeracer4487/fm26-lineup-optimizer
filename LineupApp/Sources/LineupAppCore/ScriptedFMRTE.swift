import Foundation
import Synchronization

/// An FMRTE whose tabs, squads and faults are set by code, for the tests, the pictures and the sample run.
final class ScriptedFMRTE: FMRTEWindow, Sendable {
    struct Tab: Sendable {
        var name: String
        /// A club: ["Information", "Squads", ...]; a competition: [..., "Stages / Fixtures"].
        var sections: [String]
        /// The one showing.
        var section: String
        /// In the list's order; empty for a competition.
        var squads: [(title: String, copy: String)]
        /// What the Information section copies on a competition's tab.
        var standings: String?
    }

    private struct State {
        var tabs: [Tab]
        var selected: Int
        var readiness: FMRTEReadiness
        var selectedRow: String?
        var totalCopies = 0
        var copiesWithoutRefresh = 0
        var refreshedSinceTabSelected = false
        var tabSelections: [Int] = []
        var clipboardWasKept = false
        var refreshPresses = 0
        var clipboardKept = false
        var clipboardRestored = false
        var copyNeverArrives: Set<String> = []
        var copyRepeatsPrevious: Set<String> = []
        /// The text the last copy returned.
        var lastCopy: String?
        var ownerCopiesDuringRun = false
        var closeTab: (named: String, afterCopies: Int)?
        var windowGoesAfterCopies: Int?

        var windowGone: Bool { windowGoesAfterCopies.map { totalCopies >= $0 } ?? false }

        var firstRow: String? { tabs.indices.contains(selected) ? tabs[selected].squads.first?.title : nil }
    }

    private let state: Mutex<State>

    init(tabs: [Tab], selected: Int, readiness: FMRTEReadiness = .ready) {
        var state = State(tabs: tabs, selected: selected, readiness: readiness)
        state.selectedRow = state.firstRow
        self.state = Mutex(state)
    }

    // MARK: Scripted faults

    /// Squad titles, or "standings".
    var copyNeverArrives: Set<String> {
        get { state.withLock { $0.copyNeverArrives } }
        set { state.withLock { $0.copyNeverArrives = newValue } }
    }
    /// Squad titles, or "standings", whose copy returns the previous copy's text again, as FMRTE's grid would if it still
    /// showed the rows before.
    var copyRepeatsPrevious: Set<String> {
        get { state.withLock { $0.copyRepeatsPrevious } }
        set { state.withLock { $0.copyRepeatsPrevious = newValue } }
    }
    /// Makes `restoreClipboard` return false.
    var ownerCopiesDuringRun: Bool {
        get { state.withLock { $0.ownerCopiesDuringRun } }
        set { state.withLock { $0.ownerCopiesDuringRun = newValue } }
    }
    /// The first tab of that name closes once that many copies have been made.
    var closeTab: (named: String, afterCopies: Int)? {
        get { state.withLock { $0.closeTab } }
        set { state.withLock { $0.closeTab = newValue } }
    }
    /// Once that many copies have been made, readiness becomes `.windowNotReadable` and every call fails.
    var windowGoesAfterCopies: Int? {
        get { state.withLock { $0.windowGoesAfterCopies } }
        set { state.withLock { $0.windowGoesAfterCopies = newValue } }
    }

    // MARK: Recorded

    /// Reset to the first squad by every `pressRefresh`, as FMRTE may.
    var selectedRow: String? { state.withLock { $0.selectedRow } }
    /// Copies made with no refresh since their tab was selected, over the whole run; never reset.
    var copiesWithoutRefresh: Int { state.withLock { $0.copiesWithoutRefresh } }
    /// Every `selectTab` index, in order.
    var tabSelections: [Int] { state.withLock { $0.tabSelections } }
    var refreshPresses: Int { state.withLock { $0.refreshPresses } }
    var clipboardKept: Bool { state.withLock { $0.clipboardKept } }
    var clipboardRestored: Bool { state.withLock { $0.clipboardRestored } }
    /// The tab showing.
    var selected: Int { state.withLock { $0.selected } }

    // MARK: FMRTEWindow

    func readiness(askingForPermission: Bool) -> FMRTEReadiness {
        state.withLock { $0.windowGone ? .windowNotReadable : $0.readiness }
    }

    func tabs() -> [String] {
        state.withLock { $0.windowGone ? [] : $0.tabs.map(\.name) }
    }

    func selectedTab() -> Int? {
        state.withLock { $0.windowGone || !$0.tabs.indices.contains($0.selected) ? nil : $0.selected }
    }

    func selectTab(at index: Int) -> Bool {
        state.withLock { state in
            guard !state.windowGone, state.tabs.indices.contains(index) else { return false }
            state.selected = index
            state.refreshedSinceTabSelected = false
            state.tabSelections.append(index)
            state.selectedRow = state.firstRow
            return true
        }
    }

    func sections() -> [String] {
        state.withLock { $0.windowGone || !$0.tabs.indices.contains($0.selected) ? [] : $0.tabs[$0.selected].sections }
    }

    func selectedSection() -> String? {
        state.withLock { $0.windowGone || !$0.tabs.indices.contains($0.selected) ? nil : $0.tabs[$0.selected].section }
    }

    func selectSection(_ title: String) -> Bool {
        state.withLock { state in
            guard !state.windowGone, state.tabs.indices.contains(state.selected),
                  state.tabs[state.selected].sections.contains(title) else { return false }
            state.tabs[state.selected].section = title
            return true
        }
    }

    func squadRows() -> [String] {
        state.withLock { state in
            guard !state.windowGone, state.tabs.indices.contains(state.selected),
                  state.tabs[state.selected].section == "Squads" else { return [] }
            return state.tabs[state.selected].squads.map(\.title)
        }
    }

    func selectSquadRow(_ title: String) -> Bool {
        state.withLock { state in
            guard !state.windowGone, state.tabs.indices.contains(state.selected),
                  state.tabs[state.selected].section == "Squads",
                  state.tabs[state.selected].squads.contains(where: { $0.title == title }) else { return false }
            state.selectedRow = title
            return true
        }
    }

    func pressRefresh() -> Bool {
        state.withLock { state in
            guard !state.windowGone else { return false }
            state.refreshPresses += 1
            state.refreshedSinceTabSelected = true
            state.selectedRow = state.firstRow
            return true
        }
    }

    func copyGrid() -> String? {
        state.withLock { state in
            guard !state.windowGone, state.tabs.indices.contains(state.selected) else { return nil }
            let tab = state.tabs[state.selected]
            var key: String?
            var text: String?
            if tab.section == "Squads", let row = state.selectedRow,
               let squad = tab.squads.first(where: { $0.title == row }) {
                key = squad.title; text = squad.copy
            } else if tab.section == "Information", let standings = tab.standings {
                key = "standings"; text = standings
            }
            state.totalCopies += 1
            if !state.refreshedSinceTabSelected { state.copiesWithoutRefresh += 1 }
            if let close = state.closeTab, state.totalCopies >= close.afterCopies,
               let index = state.tabs.firstIndex(where: { $0.name == close.named }) {
                state.tabs.remove(at: index)
                if index < state.selected { state.selected -= 1 }
                state.selected = max(0, min(state.selected, state.tabs.count - 1))
                state.closeTab = nil
            }
            guard let key, !state.copyNeverArrives.contains(key) else { return nil }
            let copied = state.copyRepeatsPrevious.contains(key) ? state.lastCopy ?? text : text
            state.lastCopy = copied
            return copied
        }
    }

    func keepClipboard() {
        state.withLock { $0.clipboardKept = true; $0.clipboardWasKept = true }
    }

    func restoreClipboard() -> Bool {
        state.withLock { state in
            guard state.clipboardWasKept, !state.ownerCopiesDuringRun else { return false }
            state.clipboardRestored = true
            return true
        }
    }
}

extension ScriptedFMRTE {
    /// FMRTE's one settings file for the sample: the capture holding the first team's and the league table's layouts.
    /// The squads' and the opponent's copies share the first team's columns.
    static func sampleConfig(repositoryRoot: URL) throws -> Data {
        let url = repositoryRoot.appendingPathComponent(
            "LineupEngine/Tests/LineupEngineTests/Fixtures/captures/first-team-and-league.grids.json")
        guard let data = FileManager.default.contents(atPath: url.path) else {
            throw SampleDataError(description: "The sample file \(url.path) could not be read.")
        }
        return data
    }

    /// The sample's FMRTE, built from the engine's captures: a club tab for the sample's club with its first team, U21
    /// and U18 squads, a "Sky Bet League One" competition tab with the league capture, and two tabs of the club the
    /// sample's first fixture is against, each with that club's squad: the first-team capture under its name, each
    /// man's name suffixed so he is not the owner's (the U18 is the U21 capture cut to its last two players, as there
    /// is no U18 capture).
    static func sample(repositoryRoot: URL) throws -> ScriptedFMRTE {
        ScriptedFMRTE(tabs: try sampleTabs(repositoryRoot: repositoryRoot), selected: 0)
    }

    /// The sample's tabs with a tab for each sample fixture's opponent after the first, but the fourth's, so the window
    /// on the sample data can fetch the next opponents and show one not fetched.
    static func sampleTabsWithOpponents(repositoryRoot: URL) throws -> [Tab] {
        struct SampleFixture: Decodable { let opponent: String }
        let url = repositoryRoot
            .appendingPathComponent("LineupEngine/Tests/LineupEngineTests/Fixtures/plans/sample-fixtures-with-competitions.json")
        guard let data = FileManager.default.contents(atPath: url.path),
              let opponents = (try? JSONDecoder().decode([SampleFixture].self, from: data))?.map(\.opponent) else {
            throw SampleDataError(description: "The sample fixtures could not be read from \(url.path).")
        }
        // The first opponent's tabs are among the sample's already.
        let others = opponents.enumerated().filter { $0.offset != 0 && $0.offset != 3 }.map(\.element)
        return try sampleTabs(repositoryRoot: repositoryRoot)
            + others.map { try opponentTab($0, repositoryRoot: repositoryRoot) }
    }

    /// A club tab for `club` showing Information, with one squad: the first-team capture with the club's name in place
    /// of the sample's and each man's name suffixed with the club's, so each club copies a text of its own and no man is
    /// the owner's.
    static func opponentTab(_ club: String, repositoryRoot: URL) throws -> Tab {
        let url = repositoryRoot.appendingPathComponent(
            "LineupEngine/Tests/LineupEngineTests/Fixtures/captures/first-team.tsv")
        guard let data = FileManager.default.contents(atPath: url.path) else {
            throw SampleDataError(description: "The sample file \(url.path) could not be read.")
        }
        let theirs = String(decoding: data, as: UTF8.self).replacingOccurrences(of: SampleData.clubName, with: club)
            .components(separatedBy: "\r\n").map { line in
                // The name is the third field.
                var fields = line.components(separatedBy: "\t")
                if fields.count > 2, fields[2].hasSuffix("\"") { fields[2] = String(fields[2].dropLast()) + " \(club)\"" }
                return fields.joined(separator: "\t")
            }.joined(separator: "\r\n")
        return Tab(name: club, sections: ["Information", "Squads", "Transfers", "Matches"], section: "Information",
                   squads: [(club, theirs)], standings: nil)
    }

    /// The sample's tabs in the strip's order (the club, the league, the opponent twice), for a test that changes them.
    static func sampleTabs(repositoryRoot: URL) throws -> [Tab] {
        func capture(_ name: String) throws -> String {
            let url = repositoryRoot.appendingPathComponent("LineupEngine/Tests/LineupEngineTests/Fixtures/captures")
                .appendingPathComponent(name)
            guard let data = FileManager.default.contents(atPath: url.path) else {
                throw SampleDataError(description: "The sample file \(url.path) could not be read.")
            }
            return String(decoding: data, as: UTF8.self)
        }
        struct FirstFixture: Decodable { let opponent: String }
        let fixturesURL = repositoryRoot
            .appendingPathComponent("LineupEngine/Tests/LineupEngineTests/Fixtures/plans/sample-fixtures-with-competitions.json")
        guard let fixturesData = FileManager.default.contents(atPath: fixturesURL.path),
              let opponent = (try? JSONDecoder().decode([FirstFixture].self, from: fixturesData))?.first?.opponent else {
            throw SampleDataError(description: "The sample fixtures could not be read from \(fixturesURL.path).")
        }
        let club = SampleData.clubName
        let firstTeam = try capture("first-team.tsv")
        let u21 = try capture("u21.tsv")
        // The U21 capture has no header line; its last two rows keep their line ends.
        let rows = u21.components(separatedBy: "\r\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let u18 = rows.suffix(2).joined(separator: "\r\n") + "\r\n"
        let clubSections = ["Information", "Squads", "Transfers", "Matches"]
        let clubTab = Tab(name: club, sections: clubSections, section: "Information",
                          squads: [(club, firstTeam), ("\(club) U21", u21), ("\(club) U18", u18)], standings: nil)
        let league = Tab(name: "Sky Bet League One", sections: ["Information", "Stages / Fixtures"], section: "Information",
                         squads: [], standings: try capture("league-table.tsv"))
        let theirs = firstTeam.replacingOccurrences(of: club, with: opponent).components(separatedBy: "\r\n").map { line in
            // The name is the third field; a suffix makes each man another player than the owner's.
            var fields = line.components(separatedBy: "\t")
            if fields.count > 2, fields[2].hasSuffix("\"") { fields[2] = String(fields[2].dropLast()) + " Jr\"" }
            return fields.joined(separator: "\t")
        }.joined(separator: "\r\n")
        let opponentTab = Tab(name: opponent, sections: clubSections, section: "Information",
                              squads: [(opponent, theirs)], standings: nil)
        return [clubTab, league, opponentTab, opponentTab]
    }
}
