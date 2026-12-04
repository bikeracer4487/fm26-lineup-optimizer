import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// "Fetch next 5 opponents" and "Fetch next 10 opponents": each coming opponent's squad copied from its tab open in
/// FMRTE and read onto its fixtures, hand-set importances kept.
@MainActor @Suite struct FetchOpponentsTests {
    private let club = SampleData.clubName

    private func sampleConfig() throws -> Data {
        try ScriptedFMRTE.sampleConfig(repositoryRoot: Captures.repositoryRoot)
    }

    /// The club's tab, the league's, then a tab for each club named.
    private func tabs(opponents: [String]) throws -> [ScriptedFMRTE.Tab] {
        let sample = try ScriptedFMRTE.sampleTabs(repositoryRoot: Captures.repositoryRoot)
        return Array(sample.prefix(2))
            + (try opponents.map { try ScriptedFMRTE.opponentTab($0, repositoryRoot: Captures.repositoryRoot) })
    }

    /// A model with a scripted FMRTE on `tabs` (tabs for Opponents A, B and C when nil), the first team pasted and the
    /// club named (unless `pasteFirstTeam` is false), the starter tactic when `tactic` (so the advice, and with it each
    /// fixture's suggestion, can be worked out), and three fixtures to come: A tomorrow, B in four days, C in eight.
    private func model(tabs given: [ScriptedFMRTE.Tab]? = nil, readiness: FMRTEReadiness = .ready,
                       pasteFirstTeam: Bool = true, tactic: Bool = false) throws -> (t: TestModel, fmrte: ScriptedFMRTE, ids: [FixtureID]) {
        let fmrte = ScriptedFMRTE(tabs: try given ?? tabs(opponents: ["Opponent A", "Opponent B", "Opponent C"]),
                                  selected: 0, readiness: readiness)
        let t = try TestModel(fmrte: fmrte)
        if pasteFirstTeam {
            try t.importFirstTeam()
            var settings = t.model.settings
            settings.clubName = club
            t.model.update(settings)
        }
        if tactic { t.model.addTactic(named: "4-2-3-1") }
        t.input.config = .data(try sampleConfig())
        let ids = [
            t.model.addFixture(date: TestModel.today.adding(days: 1), opponent: "Opponent A", importance: .medium),
            t.model.addFixture(date: TestModel.today.adding(days: 4), opponent: "Opponent B", importance: .medium),
            t.model.addFixture(date: TestModel.today.adding(days: 8), opponent: "Opponent C", importance: .medium),
        ]
        return (t, fmrte, ids)
    }

    private func fixture(_ id: FixtureID, in t: TestModel) throws -> StoredFixture {
        try #require(t.model.fixtures.first { $0.id == id })
    }

    private func snapshots(_ t: TestModel) throws -> Set<String> {
        Set(try ScoutingSetup.storeFiles(t).keys.filter { $0.hasPrefix("snapshots") })
    }

    // MARK: A fetch that works

    @Test func readsEachOpponentOntoItsFixture() async throws {
        let (t, fmrte, ids) = try model()
        let importedOn = t.model.squad.importedOn
        let snapshotsBefore = try snapshots(t)
        let planned = t.model.timesPlanned
        await t.model.fetchNextOpponents(5, editing: { nil })
        for id in ids { #expect(try fixture(id, in: t).opponentReading != nil) }
        let report = try #require(t.model.lastRefresh)
        #expect(report.heading == "Opponents fetched from FMRTE, dated Fri 13 Nov")
        #expect(report.fetched == ["Opponent A: their squad read for Sat 14 Nov",
                                   "Opponent B: their squad read for Tue 17 Nov",
                                   "Opponent C: their squad read for Sat 21 Nov"])
        #expect(report.notFetched.isEmpty)
        #expect(!report.needsPermission)
        #expect(t.model.squad.importedOn == importedOn)
        #expect(try snapshots(t) == snapshotsBefore)
        #expect(t.model.timesPlanned == planned + 1)
        #expect(t.model.opponentsProgress == nil)
        #expect(!t.model.isRefreshing)
        #expect(t.model.lastImport == nil)
        #expect(fmrte.clipboardRestored)
    }

    @Test func takesOnlyTheCountGiven() async throws {
        let (t, _, ids) = try model()
        await t.model.fetchNextOpponents(2, editing: { nil })
        #expect(try fixture(ids[0], in: t).opponentReading != nil)
        #expect(try fixture(ids[1], in: t).opponentReading != nil)
        #expect(try fixture(ids[2], in: t).opponentReading == nil)
        #expect(t.model.lastRefresh?.fetched.count == 2)
    }

    @Test func fixturesToComeSkipsPlayedAndPastFixtures() throws {
        let (t, _, ids) = try model()
        let past = t.model.addFixture(date: TestModel.today.adding(days: -1), opponent: "Opponent Y", importance: .medium)
        t.model.history.append(ConfirmedRecord(
            lineup: ConfirmedLineup(fixture: ids[0], date: try fixture(ids[0], in: t).date, starters: [:]),
            names: [:], tacticName: "4-2-3-1"))
        #expect(t.model.fixturesToCome(5).map(\.id) == [ids[1], ids[2]])
        #expect(t.model.fixturesToCome(1).map(\.id) == [ids[1]])
        #expect(!t.model.fixturesToCome(10).contains { $0.id == past })
        #expect(t.model.nextFixtureToCome?.id == ids[1])
    }

    @Test func clubMetTwiceIsCopiedOnce() async throws {
        let (t, fmrte, ids) = try model()
        let again = t.model.addFixture(date: TestModel.today.adding(days: 10), opponent: "opponent a", importance: .medium)
        await t.model.fetchNextOpponents(5, editing: { nil })
        // One refresh pressed for each club: three, not four.
        #expect(fmrte.refreshPresses == 3)
        let first = try #require(try fixture(ids[0], in: t).opponentReading)
        let second = try #require(try fixture(again, in: t).opponentReading)
        #expect(second.theirTotal == first.theirTotal)
        #expect(t.model.lastRefresh?.fetched.count == 4)
        // Named as its first fixture spells it.
        #expect(t.model.lastRefresh?.fetched.last == "Opponent A: their squad read for Mon 23 Nov")
    }

    @Test func missingTabListedUnderNotFetched() async throws {
        let (t, _, ids) = try model(tabs: try tabs(opponents: ["Opponent A", "Opponent C"]))
        await t.model.fetchNextOpponents(5, editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(report.fetched.count == 2)
        let dateB = try fixture(ids[1], in: t).date
        #expect(report.notFetched == [RefreshText.noOpponentTab("Opponent B", on: dateB)])
        #expect(report.notFetchedHeading == "Not fetched")
        #expect(try fixture(ids[1], in: t).opponentReading == nil)
    }

    @Test func nothingFetchedHeadsNotFetched() async throws {
        let (t, _, _) = try model(tabs: try tabs(opponents: []))
        let planned = t.model.timesPlanned
        await t.model.fetchNextOpponents(5, editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(report.heading == "Not fetched")
        #expect(report.notFetchedHeading == nil)
        #expect(report.fetched.isEmpty)
        #expect(report.notFetched.count == 3)
        #expect(t.model.timesPlanned == planned)
    }

    @Test func noFixtureToCome() async throws {
        let (t, fmrte, ids) = try model()
        for id in ids { t.model.deleteFixture(id) }
        await t.model.fetchNextOpponents(5, editing: { nil })
        #expect(t.model.lastRefresh?.notFetched == [RefreshText.noFixture])
        #expect(t.model.lastRefresh?.heading == "Not fetched")
        #expect(!fmrte.clipboardKept)
        #expect(fmrte.tabSelections.isEmpty)
        #expect(!t.model.isRefreshing)
    }

    // MARK: Importance

    /// Sets the fixture's strength by hand and its importance to the suggestion with that strength, or to `importance`.
    private func prepare(_ id: FixtureID, in t: TestModel, strength: OpponentStrength,
                         importance: Importance? = nil) throws -> Importance {
        var draft = t.model.fixtureDraft(for: try fixture(id, in: t))
        draft.opponentStrength = strength
        let suggested = try #require(t.model.suggestion(for: draft)?.importance)
        draft.importance = importance ?? suggested
        try #require(t.model.save(draft) != nil)
        return suggested
    }

    @Test func suggestedImportanceMoves() async throws {
        let (t, _, ids) = try model(tactic: true)
        // A first fetch gives the strength the reading measures; then a strength set by hand whose suggestion is another,
        // with the importance its suggestion, as if the owner had taken it.
        await t.model.fetchNextOpponents(5, editing: { nil })
        let read = try #require(try fixture(ids[1], in: t).opponentStrength)
        let fromReading = try #require(t.model.suggestions[ids[1]]?.importance)
        var probe = t.model.fixtureDraft(for: try fixture(ids[1], in: t))
        let other = try #require(OpponentStrength.allCases.first { strength in
            probe.opponentStrength = strength
            return t.model.suggestion(for: probe).map { $0.importance != fromReading } ?? false
        })
        let before = try prepare(ids[1], in: t, strength: other)
        #expect(try fixture(ids[1], in: t).importance == before)
        await t.model.fetchNextOpponents(5, editing: { nil })
        let after = try fixture(ids[1], in: t)
        #expect(after.opponentStrength == read)
        #expect(after.importance == fromReading)
        #expect(after.importance != before)
    }

    /// A fixture's suggestion depends on the next fixture's strength too (a bigger match following cuts it): every
    /// suggestion is worked out once all the new strengths are in place, not in date order as each is read (the final
    /// review's finding of 4 December 2026).
    @Test func suggestionsAreWorkedOutWithEveryNewStrength() async throws {
        let (t, _, ids) = try model(tactic: true)
        // League matches two days apart, so a strong enough side in the second makes it the bigger match (from 80)
        // and cuts the first's 80 to 48, Low.
        for id in ids.prefix(2) {
            var league = try fixture(id, in: t)
            league.competition = .league
            if id == ids[0] { league.date = TestModel.today.adding(days: 2) }
            t.model.update(league)
        }
        await t.model.fetchNextOpponents(5, editing: { nil })
        let readA = try #require(try fixture(ids[0], in: t).opponentStrength)
        let fromReading = try #require(t.model.suggestions[ids[0]]?.importance)
        // A strength for B, set by hand, that moves A's suggestion.
        var other: OpponentStrength?
        for strength in OpponentStrength.allCases {
            _ = try prepare(ids[1], in: t, strength: strength)
            if t.model.suggestions[ids[0]]?.importance != fromReading { other = strength; break }
        }
        let strengthB = try #require(other, "A read \(readA), from reading \(fromReading); \(String(describing: t.model.suggestions[ids[0]]))")
        _ = try prepare(ids[1], in: t, strength: strengthB)
        let before = try prepare(ids[0], in: t, strength: readA)
        #expect(before != fromReading)
        await t.model.fetchNextOpponents(5, editing: { nil })
        let after = try fixture(ids[0], in: t)
        #expect(after.importance == fromReading)
        #expect(after.importance == t.model.suggestions[ids[0]]?.importance)
        #expect(try fixture(ids[1], in: t).importance == t.model.suggestions[ids[1]]?.importance)
    }

    @Test func handSetImportanceKept() async throws {
        let (t, _, ids) = try model(tactic: true)
        let suggested = try prepare(ids[1], in: t, strength: .muchStronger)
        let byHand = try #require(Importance.allCases.first { $0 != suggested })
        _ = try prepare(ids[1], in: t, strength: .muchStronger, importance: byHand)
        await t.model.fetchNextOpponents(5, editing: { nil })
        let after = try fixture(ids[1], in: t)
        #expect(after.importance == byHand)
        #expect(after.importance != t.model.suggestions[ids[1]]?.importance)
        #expect(after.opponentReading != nil)
        #expect(after.opponentStrength == after.opponentReading?.strength)
    }

    @Test func refreshStillResetsAHandSetImportance() async throws {
        let (t, _, ids) = try model(tactic: true)
        let suggested = try prepare(ids[0], in: t, strength: .muchStronger)
        let byHand = try #require(Importance.allCases.first { $0 != suggested })
        _ = try prepare(ids[0], in: t, strength: .muchStronger, importance: byHand)
        await t.model.refreshFromFMRTE(editing: { nil })
        let after = try fixture(ids[0], in: t)
        #expect(after.opponentReading != nil)
        #expect(after.importance == t.model.suggestions[ids[0]]?.importance)
    }

    @Test func adviceNotReadyKeepsEveryImportance() async throws {
        let (t, _, ids) = try model(tactic: true)
        var draft = t.model.fixtureDraft(for: try fixture(ids[1], in: t))
        draft.importance = .high
        try #require(t.model.save(draft) != nil)
        // A first-team player with no Controversy: Player Removal cannot read him, so the advice stops.
        t.model.changePlayers(of: .firstTeam) { $0[0].attributes[.controversy] = nil }
        guard case .failed = t.model.adviceState else {
            Issue.record("expected the advice to stop, got \(t.model.adviceState)")
            return
        }
        await t.model.fetchNextOpponents(5, editing: { nil })
        #expect(try fixture(ids[0], in: t).importance == .medium)
        #expect(try fixture(ids[1], in: t).importance == .high)
        for id in ids { #expect(try fixture(id, in: t).opponentReading != nil) }
    }

    // MARK: The editor and the app changing during the run (Review Focus 3)

    @Test func fixtureOpenInEditorSkipped() async throws {
        let (t, fmrte, ids) = try model()
        let before = try fixture(ids[1], in: t)
        await t.model.fetchNextOpponents(5, editing: { ids[1] })
        #expect(try fixture(ids[1], in: t) == before)
        let report = try #require(t.model.lastRefresh)
        #expect(report.notFetched == [RefreshText.opponentOpenForEditing("Opponent B")])
        #expect(report.fetched.count == 2)
        // Opponent B's tab, the fourth, was never selected.
        #expect(!fmrte.tabSelections.contains(3))
    }

    @Test func fixtureChangedDuringRunLeftAlone() throws {
        let (t, _, ids) = try model()
        let request = t.model.opponentsRequest(5, editing: nil)
        #expect(request.clubs.map(\.club) == ["Opponent A", "Opponent B", "Opponent C"])
        let tabs = try tabs(opponents: ["Opponent A", "Opponent B", "Opponent C"])
        let copies = OpponentCopies(texts: ["Opponent A": tabs[2].squads[0].copy, "Opponent B": tabs[3].squads[0].copy,
                                            "Opponent C": tabs[4].squads[0].copy])
        t.model.deleteFixture(ids[0])
        let beforeC = try fixture(ids[2], in: t)
        let report = t.model.applyOpponents(copies, request: request, config: try sampleConfig(), editing: ids[2])
        #expect(report.notFetched == [RefreshText.opponentGone("Opponent A"),
                                      RefreshText.opponentOpenForEditing("Opponent C")])
        #expect(report.fetched == ["Opponent B: their squad read for Tue 17 Nov"])
        #expect(try fixture(ids[2], in: t) == beforeC)
    }

    @Test func confirmedOrRenamedDuringRunLeftAlone() throws {
        let (t, _, ids) = try model()
        let request = t.model.opponentsRequest(5, editing: nil)
        let tabs = try tabs(opponents: ["Opponent A", "Opponent B"])
        let copies = OpponentCopies(texts: ["Opponent A": tabs[2].squads[0].copy, "Opponent B": tabs[3].squads[0].copy],
                                    failures: ["Opponent C": "C's sentence."])
        t.model.history.append(ConfirmedRecord(
            lineup: ConfirmedLineup(fixture: ids[0], date: try fixture(ids[0], in: t).date, starters: [:]),
            names: [:], tacticName: "4-2-3-1"))
        var renamed = try fixture(ids[1], in: t)
        renamed.opponent = "Opponent Z"
        t.model.update(renamed)
        let report = t.model.applyOpponents(copies, request: request, config: try sampleConfig(), editing: nil)
        #expect(report.notFetched == [RefreshText.opponentConfirmed("Opponent A"),
                                      RefreshText.opponentChanged("Opponent B"), "C's sentence."])
        #expect(report.fetched.isEmpty)
        #expect(report.heading == "Not fetched")
    }

    @Test func aClubFailureIsSaidOnceForItsFixtures() throws {
        let (t, _, _) = try model()
        _ = t.model.addFixture(date: TestModel.today.adding(days: 10), opponent: "Opponent A", importance: .medium)
        let request = t.model.opponentsRequest(5, editing: nil)
        #expect(request.clubs.count == 3)
        let copies = OpponentCopies(failures: ["Opponent A": "A's sentence.", "Opponent B": "B's sentence.",
                                               "Opponent C": "C's sentence."])
        let report = t.model.applyOpponents(copies, request: request, config: try sampleConfig(), editing: nil)
        #expect(report.notFetched == ["A's sentence.", "B's sentence.", "C's sentence."])
    }

    // MARK: Presses while a fetch goes (Review Focus 5)

    @Test func otherPressesIgnoredWhileFetching() async throws {
        let (t, fmrte, _) = try model()
        t.model.dismissImport()
        t.model.opponentsProgress = RefreshProgress(part: .opponent, index: 1, count: 3, opponent: "Opponent A")
        #expect(t.model.isRefreshing)
        await t.model.refreshFromFMRTE(editing: { nil })
        await t.model.pressRefresh(editing: { nil })
        await t.model.fetchNextOpponents(10, editing: { nil })
        t.input.clipboard = try Captures.u21
        t.input.config = .data(try Captures.u21Grids)
        t.model.importSquad(.u21)
        #expect(t.model.squad.importedOn[.u21] == nil)
        #expect(fmrte.tabSelections.isEmpty)
        #expect(t.model.lastRefresh == nil)
        #expect(t.model.refreshDateQuestion == nil)
    }

    // MARK: Stops

    @Test func permissionStops() async throws {
        let (t, _, _) = try model(readiness: .noPermission)
        await t.model.fetchNextOpponents(5, editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(report.notFetched == [RefreshText.noPermission])
        #expect(report.heading == "Not fetched")
        #expect(report.needsPermission)
        #expect(!t.model.isRefreshing)
    }

    @Test func clubUnknownStops() async throws {
        let (t, fmrte, _) = try model(pasteFirstTeam: false)
        await t.model.fetchNextOpponents(5, editing: { nil })
        #expect(t.model.lastRefresh?.notFetched == [RefreshText.clubUnknown])
        #expect(!fmrte.clipboardKept)
        #expect(!t.model.isRefreshing)
    }

    // MARK: The lines

    @Test func progressNamesTheClub() throws {
        let (t, _, _) = try model()
        #expect(t.model.opponentsLine == RefreshText.opponentsFetchesLine)
        t.model.opponentsProgress = RefreshProgress(part: .opponent, index: 2, count: 3, opponent: "Opponent B")
        #expect(t.model.opponentsLine == "Fetching Opponent B's squad from FMRTE (2 of 3). "
                + "Don't click in FMRTE, copy anything or switch to Football Manager until it's done.")
        // Refresh's own line is not the fetch's progress.
        #expect(t.model.refreshLine == t.model.refreshFetchesLine)
    }

    @Test func progressFromAnEndedRunIsIgnored() throws {
        let (t, _, _) = try model()
        t.model.showOpponentsProgress(index: 1, count: 3, club: "Opponent A", run: t.model.refreshRun)
        #expect(t.model.opponentsProgress == nil)
    }

    // MARK: The sample

    /// The window on the sample data fetches from the sample's scripted FMRTE, which has a tab for each sample opponent
    /// but the fourth's.
    @Test func theSampleWindowFetchesOpponentsFromTheScriptedFMRTE() async throws {
        let model = try SampleData.interactiveModel(repositoryRoot: Captures.repositoryRoot)
        await model.fetchNextOpponents(5, editing: { nil })
        let report = try #require(model.lastRefresh)
        #expect(report.fetched.count == 4)
        #expect(report.notFetched.count == 1)
        #expect(report.notFetched.first?.hasPrefix("No FMRTE tab for Opponent D is open") == true)
    }

    @Test func sampleAfterOpponentsFetchReadsFourAndMissesOne() throws {
        let model = try SampleData.modelAfterOpponentsFetch(repositoryRoot: Captures.repositoryRoot)
        let report = try #require(model.lastRefresh)
        #expect(!model.isRefreshing)
        #expect(report.heading == "Opponents fetched from FMRTE, dated Fri 13 Nov")
        #expect(report.fetched == ["Opponent A: their squad read for Sat 14 Nov",
                                   "Opponent B: their squad read for Tue 17 Nov",
                                   "Opponent C: their squad read for Sat 21 Nov",
                                   "Opponent E: their squad read for Sat 28 Nov"])
        #expect(report.notFetched == [RefreshText.noOpponentTab("Opponent D", on: Day(iso: "2026-11-24")!)])
        #expect(report.notFetchedHeading == "Not fetched")
    }

    @Test func sampleDuringOpponentsFetchShowsProgress() throws {
        let model = try SampleData.modelDuringOpponentsFetch(repositoryRoot: Captures.repositoryRoot)
        #expect(model.isRefreshing)
        #expect(model.opponentsLine.hasPrefix("Fetching Opponent B's squad from FMRTE (2 of 5). "))
        #expect(model.refreshLine == model.refreshFetchesLine)
        #expect(model.lastRefresh == nil)
    }

    @Test func theWords() {
        #expect(RefreshText.fetchNextOpponentsTitle(5) == "Fetch next 5 opponents")
        #expect(RefreshText.fetchNextOpponentsTitle(10) == "Fetch next 10 opponents")
        #expect(RefreshText.opponentsFetchesLine == "Fetches the squads of the coming opponents from their tabs open "
                + "in FMRTE. Open each club's tab in FMRTE first.")
        #expect(RefreshText.opponentsFetchedHeading(TestModel.today) == "Opponents fetched from FMRTE, dated Fri 13 Nov")
        #expect(RefreshText.opponentsNotFetchedHeading == "Not fetched")
    }
}
