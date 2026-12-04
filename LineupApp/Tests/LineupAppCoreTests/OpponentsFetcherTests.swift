import Foundation
import Synchronization
import Testing
import LineupEngine
@testable import LineupAppCore

/// The fetcher's second entry point: a list of opponents' squads, each from its tab open in FMRTE.
@Suite struct OpponentsFetcherTests {
    private let dayA = Day(year: 2026, month: 11, day: 14)!
    private let dayB = Day(year: 2026, month: 11, day: 17)!
    private let dayC = Day(year: 2026, month: 11, day: 21)!

    /// The club's tab, the league's, then a tab for each club named.
    private func tabs(opponents: [String]) throws -> [ScriptedFMRTE.Tab] {
        let sample = try ScriptedFMRTE.sampleTabs(repositoryRoot: Captures.repositoryRoot)
        return Array(sample.prefix(2))
            + (try opponents.map { try ScriptedFMRTE.opponentTab($0, repositoryRoot: Captures.repositoryRoot) })
    }

    /// The (index, club) pairs reported to `progress`, in order.
    private final class Reported: Sendable {
        private let pairs = Mutex<[String]>([])
        func add(_ index: Int, _ club: String) { pairs.withLock { $0.append("\(index) \(club)") } }
        var all: [String] { pairs.withLock { $0 } }
    }

    private func copies(_ fetch: OpponentsFetch, sourceLocation: SourceLocation = #_sourceLocation) throws
        -> OpponentCopies {
        guard case .fetched(let copies) = fetch else {
            Issue.record("expected copies, got \(fetch)", sourceLocation: sourceLocation)
            throw CancellationError()
        }
        return copies
    }

    private var abc: [OpponentToFetch] {
        [OpponentToFetch(club: "Opponent A", date: dayA), OpponentToFetch(club: "Opponent B", date: dayB),
         OpponentToFetch(club: "Opponent C", date: dayC)]
    }

    @Test func copiesEachOpenOpponent() throws {
        let tabs = try tabs(opponents: ["Opponent A", "Opponent B"])
        let fmrte = ScriptedFMRTE(tabs: tabs, selected: 1)
        let reported = Reported()
        let result = try copies(RefreshFetcher.fetchOpponents(Array(abc.prefix(2)), from: fmrte,
                                                              progress: { reported.add($0, $1) }))
        #expect(Set(result.texts.keys) == ["Opponent A", "Opponent B"])
        #expect(result.texts["Opponent A"] == tabs[2].squads[0].copy)
        #expect(result.texts["Opponent B"] == tabs[3].squads[0].copy)
        #expect(result.texts["Opponent A"] != result.texts["Opponent B"])
        #expect(result.failures.isEmpty)
        #expect(!result.clipboardLeftAlone)
        #expect(reported.all == ["1 Opponent A", "2 Opponent B"])
        #expect(fmrte.copiesWithoutRefresh == 0)
        #expect(fmrte.selected == 1)
        #expect(fmrte.clipboardKept)
        #expect(fmrte.clipboardRestored)
    }

    @Test func opponentTabsPutBackTheirSections() throws {
        // The opponents' tabs show Information until the run selects Squads.
        let fmrte = ScriptedFMRTE(tabs: try tabs(opponents: ["Opponent A"]), selected: 2)
        _ = try copies(RefreshFetcher.fetchOpponents([abc[0]], from: fmrte, progress: { _, _ in }))
        #expect(fmrte.selected == 2)
        #expect(fmrte.selectedSection() == "Information")
    }

    @Test func missingTabFailsAloneWithItsSentence() throws {
        let fmrte = ScriptedFMRTE(tabs: try tabs(opponents: ["Opponent A", "Opponent B"]), selected: 0)
        let reported = Reported()
        let result = try copies(RefreshFetcher.fetchOpponents([abc[0], abc[2], abc[1]], from: fmrte,
                                                              progress: { reported.add($0, $1) }))
        #expect(Set(result.texts.keys) == ["Opponent A", "Opponent B"])
        #expect(result.failures == ["Opponent C": RefreshText.noOpponentTab("Opponent C", on: dayC)])
        #expect(reported.all == ["1 Opponent A", "2 Opponent C", "3 Opponent B"])
        #expect(fmrte.clipboardRestored)
    }

    @Test func tabMatchedAfterNormalising() throws {
        let fmrte = ScriptedFMRTE(tabs: try tabs(opponents: ["Opponent A"]), selected: 0)
        let result = try copies(RefreshFetcher.fetchOpponents([OpponentToFetch(club: "opponent a", date: dayA)],
                                                              from: fmrte, progress: { _, _ in }))
        #expect(result.texts["opponent a"] != nil)
        #expect(result.failures.isEmpty)
    }

    @Test func sameCopyAsAnEarlierClubIsRefused() throws {
        var tabs = try tabs(opponents: ["Opponent A", "Opponent B"])
        tabs[3].squads[0].copy = tabs[2].squads[0].copy
        let fmrte = ScriptedFMRTE(tabs: tabs, selected: 0)
        let result = try copies(RefreshFetcher.fetchOpponents(Array(abc.prefix(2)), from: fmrte, progress: { _, _ in }))
        #expect(result.texts["Opponent A"] == tabs[2].squads[0].copy)
        #expect(result.texts["Opponent B"] == nil)
        #expect(result.failures["Opponent B"]
                == "FMRTE copied the same rows for Opponent B as for Opponent A, so Opponent B's squad was not fetched.")
        #expect(result.failures["Opponent B"] == RefreshText.sameRowsAsOpponent("Opponent B", sameAs: "Opponent A"))
    }

    @Test func windowGoingFailsEveryClubLeft() throws {
        let fmrte = ScriptedFMRTE(tabs: try tabs(opponents: ["Opponent A", "Opponent B", "Opponent C"]), selected: 0)
        fmrte.windowGoesAfterCopies = 1
        let result = try copies(RefreshFetcher.fetchOpponents(abc, from: fmrte, progress: { _, _ in }))
        #expect(Set(result.texts.keys) == ["Opponent A"])
        #expect(result.failures == ["Opponent B": RefreshText.windowNotReadable,
                                    "Opponent C": RefreshText.windowNotReadable])
    }

    @Test func stopsBeforeTouchingWhenNotReady() throws {
        let fmrte = ScriptedFMRTE(tabs: try tabs(opponents: ["Opponent A"]), selected: 1, readiness: .noPermission)
        let fetch = RefreshFetcher.fetchOpponents([abc[0]], from: fmrte, progress: { _, _ in })
        #expect(fetch == .stopped(.noPermission))
        #expect(fmrte.tabSelections.isEmpty)
        #expect(!fmrte.clipboardKept)
    }

    @Test func emptyListTouchesNothing() throws {
        let fmrte = ScriptedFMRTE(tabs: try tabs(opponents: ["Opponent A"]), selected: 1)
        let fetch = RefreshFetcher.fetchOpponents([], from: fmrte, progress: { _, _ in })
        #expect(fetch == .fetched(OpponentCopies()))
        #expect(fmrte.tabSelections.isEmpty)
        #expect(fmrte.refreshPresses == 0)
    }

    @Test func opponentTabsCopyDifferentTexts() throws {
        let a = try ScriptedFMRTE.opponentTab("Opponent A", repositoryRoot: Captures.repositoryRoot)
        let b = try ScriptedFMRTE.opponentTab("Opponent B", repositoryRoot: Captures.repositoryRoot)
        #expect(a.name == "Opponent A")
        #expect(a.squads.map(\.title) == ["Opponent A"])
        #expect(a.section == "Information")
        #expect(a.squads[0].copy != b.squads[0].copy)
        #expect(!a.squads[0].copy.contains(SampleData.clubName))
    }
}
