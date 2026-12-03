import Foundation
import Synchronization
import Testing
import LineupEngine
@testable import LineupAppCore

@Suite struct RefreshFetcherTests {
    private let club = SampleData.clubName
    private let opponent = "Opponent A"
    private let matchDay = Day(year: 2026, month: 11, day: 21)!

    private func tabs() throws -> [ScriptedFMRTE.Tab] {
        try ScriptedFMRTE.sampleTabs(repositoryRoot: Captures.repositoryRoot)
    }

    private func sample() throws -> ScriptedFMRTE {
        try ScriptedFMRTE.sample(repositoryRoot: Captures.repositoryRoot)
    }

    private func request(leagueTab: String? = "Sky Bet League One", opponent target: OpponentTarget? = nil) -> RefreshRequest {
        RefreshRequest(club: club, leagueTab: leagueTab,
                       opponent: target ?? .fetch(fixture: FixtureID("f1"), club: opponent, date: matchDay))
    }

    /// The parts reported to `progress`, in order.
    private final class Reported: Sendable {
        private let parts = Mutex<[RefreshPart]>([])
        func add(_ part: RefreshPart) { parts.withLock { $0.append(part) } }
        var all: [RefreshPart] { parts.withLock { $0 } }
    }

    private func copies(_ fetch: RefreshFetch, sourceLocation: SourceLocation = #_sourceLocation) throws -> RefreshCopies {
        guard case .fetched(let copies) = fetch else {
            Issue.record("expected copies, got \(fetch)", sourceLocation: sourceLocation)
            throw CancellationError()
        }
        return copies
    }

    // MARK: The run as it should go

    @Test func allFiveCopy() throws {
        let sampleTabs = try tabs()
        let fmrte = ScriptedFMRTE(tabs: sampleTabs, selected: 2)
        let reported = Reported()
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { reported.add($0) }))
        #expect(result.texts[.firstTeam] == (try Captures.firstTeam))
        #expect(result.texts[.u21] == (try Captures.u21))
        #expect(result.texts[.u18] == sampleTabs[0].squads[2].copy)
        #expect(result.texts[.leagueTable] == (try Captures.leagueTable))
        #expect(result.texts[.opponent] == sampleTabs[2].squads[0].copy)
        #expect(result.failures.isEmpty)
        #expect(result.foundLeagueTab == nil)
        #expect(!result.clipboardLeftAlone)
        #expect(fmrte.refreshPresses == 5)
        #expect(fmrte.copiesWithoutRefresh == 0)
        #expect(fmrte.selected == 2)
        #expect(fmrte.clipboardKept)
        #expect(fmrte.clipboardRestored)
        #expect(reported.all == RefreshPart.allCases)
    }

    @Test func refreshBeforeTheRow() throws {
        let fmrte = try sample()
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        // The scripted FMRTE selects the first squad again at every refresh: the row must be chosen after it.
        #expect(result.texts[.u21] == (try Captures.u21))
        #expect(result.texts[.u21] != result.texts[.firstTeam])
        #expect(result.texts[.u18] != result.texts[.firstTeam])
        #expect(fmrte.copiesWithoutRefresh == 0)
    }

    @Test func sectionsPutBack() throws {
        var sampleTabs = try tabs()
        sampleTabs[0].sections.append("Finances")
        sampleTabs[0].section = "Finances"
        sampleTabs[1].sections = ["Information", "Prize Money", "Rules", "Stages / Fixtures"]
        sampleTabs[1].section = "Prize Money"
        let fmrte = ScriptedFMRTE(tabs: sampleTabs, selected: 3)
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.failures.isEmpty)
        #expect(fmrte.selected == 3)
        #expect(fmrte.selectTab(at: 0))
        #expect(fmrte.selectedSection() == "Finances")
        #expect(fmrte.selectTab(at: 1))
        #expect(fmrte.selectedSection() == "Prize Money")
        // The opponent's tab showed Information and was switched to Squads: it shows Information again.
        #expect(fmrte.selectTab(at: 2))
        #expect(fmrte.selectedSection() == "Information")
    }

    // MARK: A part that fails on its own

    @Test func noClubTab() throws {
        let fmrte = ScriptedFMRTE(tabs: Array(try tabs().dropFirst()), selected: 0)
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.failures[.firstTeam] == RefreshText.noClubTab(club))
        #expect(result.failures[.firstTeam]
                == "No FMRTE tab for Oxford City is open, so none of the three squads was fetched. Open the club in FMRTE and refresh again.")
        #expect(result.failures[.u21] == nil)
        #expect(result.failures[.u18] == nil)
        #expect(result.texts[.firstTeam] == nil && result.texts[.u21] == nil && result.texts[.u18] == nil)
        #expect(result.texts[.leagueTable] == (try Captures.leagueTable))
        #expect(result.texts[.opponent] != nil)
        #expect(result.failures.count == 1)
    }

    @Test func noU18Row() throws {
        var sampleTabs = try tabs()
        sampleTabs[0].squads.removeLast()
        let fmrte = ScriptedFMRTE(tabs: sampleTabs, selected: 0)
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.failures[.u18] == "FMRTE shows no Oxford City U18 squad; the U18s were not fetched.")
        #expect(result.failures.count == 1)
        #expect(result.texts.count == 4)
    }

    @Test func copyNeverArrives() throws {
        let fmrte = try sample()
        fmrte.copyNeverArrives = ["Oxford City U21"]
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.failures[.u21] == "FMRTE did not copy the U21s' rows; they were not fetched.")
        #expect(result.failures.count == 1)
        #expect(Set(result.texts.keys) == [.firstTeam, .u18, .leagueTable, .opponent])
        #expect(fmrte.clipboardRestored)
    }

    @Test func leagueFoundBySearching() throws {
        let fmrte = try sample()
        let result = try copies(RefreshFetcher.fetch(request(leagueTab: nil), from: fmrte, progress: { _ in }))
        #expect(result.foundLeagueTab == "Sky Bet League One")
        #expect(result.texts[.leagueTable] == (try Captures.leagueTable))
        #expect(result.failures.isEmpty)
        #expect(fmrte.copiesWithoutRefresh == 0)
    }

    @Test func leagueFoundBySearchingPassesATableWithoutTheClub() throws {
        var sampleTabs = try tabs()
        var other = sampleTabs[1]
        other.name = "Vanarama National League"
        other.standings = try Captures.leagueTable.replacingOccurrences(of: club, with: "Banbury United")
        sampleTabs.insert(other, at: 1)
        let fmrte = ScriptedFMRTE(tabs: sampleTabs, selected: 0)
        let result = try copies(RefreshFetcher.fetch(request(leagueTab: nil), from: fmrte, progress: { _ in }))
        #expect(result.foundLeagueTab == "Sky Bet League One")
        #expect(result.texts[.leagueTable] == (try Captures.leagueTable))
        #expect(result.failures.isEmpty)
    }

    @Test func leagueNotFoundBySearching() throws {
        var sampleTabs = try tabs()
        sampleTabs[1].standings = try Captures.leagueTable.replacingOccurrences(of: club, with: "Banbury United")
        let fmrte = ScriptedFMRTE(tabs: sampleTabs, selected: 0)
        let result = try copies(RefreshFetcher.fetch(request(leagueTab: nil), from: fmrte, progress: { _ in }))
        #expect(result.foundLeagueTab == nil)
        #expect(result.failures[.leagueTable] == RefreshText.noLeagueTab(club: club))
        #expect(result.texts[.opponent] != nil)
    }

    @Test func leagueSettingForAClosedTab() throws {
        let fmrte = try sample()
        let result = try copies(RefreshFetcher.fetch(request(leagueTab: "Old League"), from: fmrte, progress: { _ in }))
        #expect(result.foundLeagueTab == "Sky Bet League One")
        #expect(result.texts[.leagueTable] == (try Captures.leagueTable))
    }

    @Test func leagueSettingForAnOpenTabIsUsedWithoutSearching() throws {
        let fmrte = try sample()
        let result = try copies(RefreshFetcher.fetch(request(leagueTab: "sky bet league one"), from: fmrte, progress: { _ in }))
        #expect(result.foundLeagueTab == nil)
        #expect(result.texts[.leagueTable] == (try Captures.leagueTable))
        // Club, league and opponent only: no other tab was tried.
        #expect(Set(fmrte.tabSelections) == [0, 1, 2])
    }

    @Test func opponentTabMissing() throws {
        let fmrte = try sample()
        let target = OpponentTarget.fetch(fixture: FixtureID("f1"), club: "Wycombe", date: matchDay)
        let result = try copies(RefreshFetcher.fetch(request(opponent: target), from: fmrte, progress: { _ in }))
        #expect(result.failures[.opponent]
                == "No FMRTE tab for Wycombe is open, so their squad was not fetched for the match on Sat 21 Nov.")
        #expect(result.failures.count == 1)
        #expect(fmrte.refreshPresses == 4)
    }

    @Test func opponentSkipped() throws {
        let fmrte = try sample()
        let reported = Reported()
        let result = try copies(RefreshFetcher.fetch(request(opponent: .skip(reason: RefreshText.noFixture)), from: fmrte,
                                                     progress: { reported.add($0) }))
        #expect(result.failures[.opponent] == RefreshText.noFixture)
        #expect(result.texts[.opponent] == nil)
        #expect(fmrte.refreshPresses == 4)
        #expect(!fmrte.tabSelections.contains(2) && !fmrte.tabSelections.contains(3))
        #expect(!reported.all.contains(.opponent))
    }

    @Test func duplicateOpponentTabs() throws {
        var sampleTabs = try tabs()
        sampleTabs[3].squads = [(opponent, "the second tab's copy")]
        let fmrte = ScriptedFMRTE(tabs: sampleTabs, selected: 0)
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.texts[.opponent] == sampleTabs[2].squads[0].copy)
        #expect(fmrte.tabSelections.contains(2))
        #expect(!fmrte.tabSelections.contains(3))
    }

    @Test func nameMatchIgnoresCase() throws {
        var sampleTabs = try tabs()
        sampleTabs[0].name = "oxford city"
        sampleTabs[0].squads = sampleTabs[0].squads.map { ($0.title.uppercased(), $0.copy) }
        #expect(sampleTabs[0].squads.map(\.title) == ["OXFORD CITY", "OXFORD CITY U21", "OXFORD CITY U18"])
        let fmrte = ScriptedFMRTE(tabs: sampleTabs, selected: 0)
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.failures.isEmpty)
        #expect(result.texts[.firstTeam] == (try Captures.firstTeam))
        #expect(result.texts[.u21] == (try Captures.u21))
        #expect(result.texts[.u18] == sampleTabs[0].squads[2].copy)
    }

    @Test func aClubTabWithNoSquadsSection() throws {
        var sampleTabs = try tabs()
        sampleTabs[0].sections = ["Information", "Finances"]
        let fmrte = ScriptedFMRTE(tabs: sampleTabs, selected: 0)
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.failures[.firstTeam] == "FMRTE's Oxford City tab shows no Squads section; the first team was not fetched.")
        #expect(result.failures[.u18] == "FMRTE's Oxford City tab shows no Squads section; the U18s were not fetched.")
        #expect(Set(result.texts.keys) == [.leagueTable, .opponent])
    }

    @Test func anOpponentTabWithNoSquad() throws {
        var sampleTabs = try tabs()
        sampleTabs[2].squads = []
        let fmrte = ScriptedFMRTE(tabs: sampleTabs, selected: 0)
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.failures[.opponent] == "FMRTE shows no Opponent A squad; their squad was not fetched.")
        #expect(result.failures.count == 1)
    }

    @Test func theSentencesAddedForTheFetcher() {
        #expect(RefreshText.refreshNotPressed(.u21, opponent: nil)
                == "FMRTE's refresh button could not be pressed; the U21s were not fetched.")
        #expect(RefreshText.refreshNotPressed(.opponent, opponent: "Wycombe")
                == "FMRTE's refresh button could not be pressed; Wycombe's squad was not fetched.")
        #expect(RefreshText.noSection("Information", tab: "Sky Bet League One", part: .leagueTable, opponent: nil)
                == "FMRTE's Sky Bet League One tab shows no Information section; the league table was not fetched.")
        #expect(RefreshText.noOpponentSquad("Wycombe") == "FMRTE shows no Wycombe squad; their squad was not fetched.")
    }

    // MARK: The owner or the screen during the run

    @Test func tabClosedMidRun() throws {
        let sampleTabs = try tabs()
        let fmrte = ScriptedFMRTE(tabs: sampleTabs, selected: 0)
        fmrte.closeTab = ("Sky Bet League One", afterCopies: 3)
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.failures[.leagueTable] == RefreshText.noLeagueTab(club: club))
        #expect(result.failures.count == 1)
        #expect(result.texts[.u18] == sampleTabs[0].squads[2].copy)
        #expect(result.texts[.opponent] == sampleTabs[2].squads[0].copy)
        #expect(fmrte.clipboardRestored)
        #expect(fmrte.selected == 0)
    }

    @Test func clubTabClosedAfterTheFirstTeam() throws {
        let fmrte = try sample()
        fmrte.closeTab = (club, afterCopies: 1)
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.texts[.firstTeam] == (try Captures.firstTeam))
        #expect(result.failures[.firstTeam] == nil)
        #expect(result.failures[.u21]
                == "The FMRTE tab for Oxford City was closed during the refresh, so the U21s were not fetched.")
        #expect(result.failures[.u18]
                == "The FMRTE tab for Oxford City was closed during the refresh, so the U18s were not fetched.")
        #expect(result.texts[.u21] == nil && result.texts[.u18] == nil)
        #expect(result.texts[.leagueTable] == (try Captures.leagueTable))
        #expect(result.texts[.opponent] != nil)
        #expect(result.failures.count == 2)
    }

    @Test func windowGoesMidRun() throws {
        let fmrte = try sample()
        fmrte.windowGoesAfterCopies = 2
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.texts[.firstTeam] == (try Captures.firstTeam))
        #expect(result.texts[.u21] == (try Captures.u21))
        #expect(result.failures[.u18] == RefreshText.windowNotReadable)
        #expect(result.failures[.leagueTable] == RefreshText.windowNotReadable)
        #expect(result.failures[.opponent] == RefreshText.windowNotReadable)
        #expect(result.failures.count == 3)
        #expect(fmrte.clipboardRestored)
        #expect(!result.clipboardLeftAlone)
    }

    @Test func windowGoesDuringTheLeagueSearch() throws {
        let fmrte = try sample()
        fmrte.windowGoesAfterCopies = 3
        let result = try copies(RefreshFetcher.fetch(request(leagueTab: nil), from: fmrte, progress: { _ in }))
        #expect(result.texts.count == 3)
        #expect(result.failures[.leagueTable] == RefreshText.windowNotReadable)
        #expect(result.failures[.opponent] == RefreshText.windowNotReadable)
        #expect(result.foundLeagueTab == nil)
        #expect(fmrte.clipboardRestored)
    }

    @Test func stopsBeforeTouching() throws {
        for readiness in [FMRTEReadiness.notRunning, .noPermission, .windowNotReadable, .noTabs, .controlsMissing] {
            let fmrte = ScriptedFMRTE(tabs: try tabs(), selected: 0, readiness: readiness)
            let reported = Reported()
            let result = RefreshFetcher.fetch(request(), from: fmrte, progress: { reported.add($0) })
            #expect(result == .stopped(readiness))
            #expect(!fmrte.clipboardKept)
            #expect(!fmrte.clipboardRestored)
            #expect(fmrte.tabSelections.isEmpty)
            #expect(fmrte.refreshPresses == 0)
            #expect(reported.all.isEmpty)
        }
    }

    @Test func ownerCopied() throws {
        let fmrte = try sample()
        fmrte.ownerCopiesDuringRun = true
        let result = try copies(RefreshFetcher.fetch(request(), from: fmrte, progress: { _ in }))
        #expect(result.clipboardLeftAlone)
        #expect(!fmrte.clipboardRestored)
        #expect(result.texts.count == 5)
    }
}
