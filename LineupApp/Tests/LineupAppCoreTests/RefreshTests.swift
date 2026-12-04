import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

@MainActor @Suite struct RefreshTests {
    private let club = SampleData.clubName
    private let opponent = "Opponent A"

    private func sampleTabs() throws -> [ScriptedFMRTE.Tab] {
        try ScriptedFMRTE.sampleTabs(repositoryRoot: Captures.repositoryRoot)
    }

    private func sampleConfig() throws -> Data {
        try ScriptedFMRTE.sampleConfig(repositoryRoot: Captures.repositoryRoot)
    }

    /// A model with a scripted FMRTE on `tabs` (the sample's when nil), the first team pasted and the club named so the
    /// club is known (unless `pasteFirstTeam` is false), FMRTE's one settings file for the sample, and two fixtures to come: the first
    /// against the sample's opponent, the next day.
    private func model(tabs: [ScriptedFMRTE.Tab]? = nil, readiness: FMRTEReadiness = .ready,
                       pasteFirstTeam: Bool = true) throws -> (t: TestModel, fmrte: ScriptedFMRTE, ids: [FixtureID]) {
        let fmrte = ScriptedFMRTE(tabs: try tabs ?? sampleTabs(), selected: 0, readiness: readiness)
        let t = try TestModel(fmrte: fmrte)
        if pasteFirstTeam {
            try t.importFirstTeam()
            // The captures come from a team grid with no club column, so the club is named.
            var settings = t.model.settings
            settings.clubName = club
            t.model.update(settings)
        }
        t.input.config = .data(try sampleConfig())
        let ids = [
            t.model.addFixture(date: TestModel.today.adding(days: 1), opponent: opponent, importance: .medium),
            t.model.addFixture(date: TestModel.today.adding(days: 4), opponent: "Opponent B", importance: .medium),
        ]
        return (t, fmrte, ids)
    }

    private func fixture(_ id: FixtureID, in t: TestModel) throws -> StoredFixture {
        try #require(t.model.fixtures.first { $0.id == id })
    }

    // MARK: A run that works

    @Test func refreshImportsEverything() async throws {
        let (t, fmrte, ids) = try model()
        let planned = t.model.timesPlanned
        await t.model.refreshFromFMRTE(editing: { nil })
        for squad in Squad.allCases { #expect(t.model.squad.importedOn[squad] == TestModel.today, "\(squad)") }
        #expect(t.model.league.table?.teams.count == 24)
        #expect(try fixture(ids[0], in: t).opponentReading != nil)
        #expect(try fixture(ids[1], in: t).opponentReading == nil)
        let report = try #require(t.model.lastRefresh)
        // The first team was pasted on this date before the refresh, so this is its second import of the date.
        #expect(report.heading == "Refreshed from FMRTE, dated Fri 13 Nov (refresh 2 of that date)")
        #expect(report.notFetched.isEmpty)
        #expect(report.fetched.count == 5)
        // As the U21 capture reads: the U18s' import moved two of them since.
        let u21Count = try Importer.importPlayers(clipboard: try Captures.u21, fmrteConfig: try sampleConfig(), squad: .u21)
            .players.count
        #expect(report.fetched.dropFirst().first == "U21s: \(u21Count) players, 1 out on loan")
        #expect(report.fetched.first?.hasPrefix("First team: ") == true)
        #expect(report.fetched.contains("U18s: 2 players"))
        #expect(report.fetched.contains("League table: 24 teams"))
        #expect(report.fetched.last == "Opponent A: their squad read for Sat 14 Nov")
        #expect(Set(report.warnings).count == report.warnings.count)
        #expect(!report.needsPermission)
        #expect(t.model.lastImport == nil)
        #expect(t.model.refreshProgress == nil)
        #expect(!t.model.isRefreshing)
        // The one replan after the squads and the table, then the opponent's save.
        #expect(t.model.timesPlanned == planned + 2)
        #expect(fmrte.clipboardRestored)
    }

    @Test func firstTeamLineCountsThoseOutOnLoan() async throws {
        let (t, _, _) = try model()
        await t.model.refreshFromFMRTE(editing: { nil })
        let firstTeam = t.model.players.filter { $0.squad == .firstTeam }
        let onLoan = firstTeam.filter {
            if case .loanedOut = t.model.squad.book.loanStatus(of: $0, override: nil) { true } else { false }
        }.count
        let expected = RefreshText.fetchedSquad(.firstTeam, players: firstTeam.count, onLoan: onLoan)
        #expect(t.model.lastRefresh?.fetched.first == expected)
    }

    @Test func fetchedLinesInWords() {
        #expect(RefreshText.fetchedSquad(.firstTeam, players: 38, onLoan: 12) == "First team: 38 players, 12 out on loan")
        #expect(RefreshText.fetchedSquad(.u21, players: 18, onLoan: 0) == "U21s: 18 players")
        #expect(RefreshText.fetchedSquad(.u18, players: 1, onLoan: 1) == "U18s: 1 player, 1 out on loan")
        #expect(RefreshText.fetchedLeague(teams: 24) == "League table: 24 teams")
        #expect(RefreshText.fetchedOpponent("Wycombe", on: Day(year: 2026, month: 11, day: 21)!)
                == "Wycombe: their squad read for Sat 21 Nov")
        #expect(RefreshText.refreshedHeading(Day(year: 2026, month: 11, day: 14)!) == "Refreshed from FMRTE, dated Sat 14 Nov")
    }

    // MARK: A date used again

    @Test func theHeadingSaysWhenTheDateWasUsedBefore() {
        let day = Day(year: 2026, month: 11, day: 14)!
        #expect(RefreshText.refreshedHeading(day, refreshOfDate: 1) == "Refreshed from FMRTE, dated Sat 14 Nov")
        #expect(RefreshText.refreshedHeading(day, refreshOfDate: 2) == "Refreshed from FMRTE, dated Sat 14 Nov (refresh 2 of that date)")
        #expect(RefreshText.refreshedHeading(day, refreshOfDate: 11) == "Refreshed from FMRTE, dated Sat 14 Nov (refresh 11 of that date)")
        #expect(RefreshText.repeatedDate == "An earlier refresh has this date. At full time of a match that is as it "
            + "should be; otherwise move the date on and refresh again.")
    }

    @Test func aSecondRefreshOfADateSaysSo() async throws {
        // The first team is not pasted first, so the first refresh is the date's first import of every squad.
        let (t, _, _) = try model(pasteFirstTeam: false)
        var settings = t.model.settings
        settings.clubName = club
        t.model.update(settings)
        await t.model.refreshFromFMRTE(editing: { nil })
        let first = try #require(t.model.lastRefresh)
        #expect(first.heading == "Refreshed from FMRTE, dated Fri 13 Nov")
        #expect(!first.notes.contains(RefreshText.repeatedDate))
        await t.model.refreshFromFMRTE(editing: { nil })
        let second = try #require(t.model.lastRefresh)
        #expect(second.heading == "Refreshed from FMRTE, dated Fri 13 Nov (refresh 2 of that date)")
        #expect(second.notes.contains(RefreshText.repeatedDate))
        // The date moved on: a first refresh again.
        settings = t.model.settings
        settings.currentDate = TestModel.today.adding(days: 1)
        t.model.update(settings)
        await t.model.refreshFromFMRTE(editing: { nil })
        let third = try #require(t.model.lastRefresh)
        #expect(third.heading == "Refreshed from FMRTE, dated Sat 14 Nov")
        #expect(!third.notes.contains(RefreshText.repeatedDate))
    }

    @Test func theHeadingTakesTheHighestOrder() async throws {
        // The first team was pasted before the refresh, so it is at its second import of the date and the others at
        // their first.
        let (t, _, _) = try model()
        await t.model.refreshFromFMRTE(editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(report.heading == "Refreshed from FMRTE, dated Fri 13 Nov (refresh 2 of that date)")
        #expect(report.notes.contains(RefreshText.repeatedDate))
    }

    // MARK: Asking before a date is used again

    /// A model whose three squads were refreshed today, so today already has a refresh.
    private func refreshedToday() async throws -> TestModel {
        let (t, _, _) = try model()
        await t.model.refreshFromFMRTE(editing: { nil })
        t.model.dismissRefresh()
        return t
    }

    @Test func aNewDateRefreshesWithoutAsking() async throws {
        let (t, _, _) = try model(pasteFirstTeam: false)
        var settings = t.model.settings
        settings.clubName = club
        t.model.update(settings)
        await t.model.pressRefresh(editing: { nil })
        #expect(t.model.refreshDateQuestion == nil)
        #expect(t.model.lastRefresh?.heading == "Refreshed from FMRTE, dated Fri 13 Nov")
    }

    @Test func aDateThatHasARefreshAsksFirstAndFetchesNothing() async throws {
        let t = try await refreshedToday()
        let planned = t.model.timesPlanned
        await t.model.pressRefresh(editing: { nil })
        #expect(t.model.refreshDateQuestion == RefreshDateQuestion(
            question: "Fri 13 Nov already has a refresh.",
            moveOnTitle: "Move to Sat 14 Nov and refresh",
            sameDayTitle: "Refresh as Fri 13 Nov (full time)"))
        #expect(t.model.lastRefresh == nil)
        #expect(!t.model.isRefreshing)
        #expect(t.model.timesPlanned == planned)
        #expect(t.model.settings.currentDate == TestModel.today)
    }

    @Test func movingOnRefreshesUnderTheNextDay() async throws {
        let t = try await refreshedToday()
        await t.model.pressRefresh(editing: { nil })
        await t.model.answerRefreshDate(.moveOn, editing: { nil })
        let next = TestModel.today.adding(days: 1)
        #expect(t.model.refreshDateQuestion == nil)
        #expect(t.model.settings.currentDate == next)
        for squad in Squad.allCases { #expect(t.model.squad.importedOn[squad] == next, "\(squad)") }
        #expect(t.model.lastRefresh?.heading == "Refreshed from FMRTE, dated Sat 14 Nov")
        #expect(t.model.lastRefresh?.notes.contains(RefreshText.repeatedDate) == false)
    }

    @Test func theSameDayRefreshesAsTheSecondOfItsDate() async throws {
        let t = try await refreshedToday()
        await t.model.pressRefresh(editing: { nil })
        await t.model.answerRefreshDate(.sameDay, editing: { nil })
        #expect(t.model.refreshDateQuestion == nil)
        #expect(t.model.settings.currentDate == TestModel.today)
        #expect(t.model.lastRefresh?.heading.hasSuffix("of that date)") == true)
        #expect(t.model.lastRefresh?.notes.contains(RefreshText.repeatedDate) == true)
    }

    @Test func cancellingFetchesNothing() async throws {
        let t = try await refreshedToday()
        await t.model.pressRefresh(editing: { nil })
        await t.model.answerRefreshDate(.cancel, editing: { nil })
        #expect(t.model.refreshDateQuestion == nil)
        #expect(t.model.lastRefresh == nil)
        #expect(t.model.settings.currentDate == TestModel.today)
    }

    @Test func anAnswerWithNoQuestionDoesNothing() async throws {
        let t = try await refreshedToday()
        await t.model.answerRefreshDate(.moveOn, editing: { nil })
        #expect(t.model.settings.currentDate == TestModel.today)
        #expect(t.model.lastRefresh == nil)
    }

    @Test func aSquadPastedTodayIsADateUsedToo() async throws {
        // Only the first team was pasted today: its date is used, so the refresh asks.
        let (t, _, _) = try model()
        await t.model.pressRefresh(editing: { nil })
        #expect(t.model.refreshDateQuestion != nil)
        #expect(t.model.lastRefresh == nil)
    }

    @Test func progressLineIsTheSentence() {
        let progress = RefreshProgress(part: .u21, index: 2, count: 5, opponent: nil)
        #expect(progress.line == RefreshText.progressLine(.u21, index: 2, of: 5))
        let theirs = RefreshProgress(part: .opponent, index: 5, count: 5, opponent: "Wycombe")
        #expect(theirs.line == RefreshText.progressLine(.opponent, index: 5, of: 5, opponent: "Wycombe"))
    }

    @Test func fetchesLineNamesTheNextOpponent() throws {
        let (t, _, ids) = try model()
        #expect(t.model.refreshFetchesLine == RefreshText.fetchesLine(opponent: opponent))
        for id in ids { t.model.deleteFixture(id) }
        #expect(t.model.refreshFetchesLine == RefreshText.fetchesLine(opponent: nil))
    }

    // MARK: A part that fails

    @Test func partFailureKeepsTheRest() async throws {
        var tabs = try sampleTabs()
        tabs[0].squads.removeLast()
        let (t, _, ids) = try model(tabs: tabs)
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(t.model.squad.importedOn[.u18] == nil)
        #expect(t.model.squad.importedOn[.u21] == TestModel.today)
        #expect(t.model.league.table != nil)
        #expect(try fixture(ids[0], in: t).opponentReading != nil)
        let report = try #require(t.model.lastRefresh)
        #expect(report.notFetched == [RefreshText.noSquadRow(.u18, club: club)])
        #expect(report.fetched.count == 4)
        #expect(report.heading.hasPrefix("Refreshed from FMRTE"))
    }

    @Test func refusedCopyNamesThePart() async throws {
        var tabs = try sampleTabs()
        tabs[0].squads[1].copy = "not a grid"
        let (t, _, _) = try model(tabs: tabs)
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(t.model.squad.importedOn[.u21] == nil)
        let report = try #require(t.model.lastRefresh)
        #expect(report.notFetched.count == 1)
        #expect(report.notFetched.first?.hasPrefix("U21s: ") == true)
    }

    @Test func aSquadCopiedAsTheRowsBeforeIsNotImported() async throws {
        let (t, fmrte, _) = try model()
        fmrte.copyRepeatsPrevious = ["\(club) U21"]
        let before = t.model.players.filter { $0.squad == .u21 }.map(\.id)
        await t.model.refreshFromFMRTE(editing: { nil })
        // The first team's rows are not read as the U21s: nobody moved squads.
        #expect(t.model.squad.importedOn[.u21] == nil)
        #expect(t.model.players.filter { $0.squad == .u21 }.map(\.id) == before)
        #expect(t.model.lastRefresh?.notFetched == [RefreshText.notTheGrid(.u21, sameAs: .firstTeam, opponent: nil)])
    }

    @Test func aSentenceForSeveralPartsIsShownOnce() async throws {
        let (t, fmrte, _) = try model()
        fmrte.windowGoesAfterCopies = 2
        await t.model.refreshFromFMRTE(editing: { nil })
        let report = try #require(t.model.lastRefresh)
        // The U18s, the league table and the opponent each failed with the window's sentence.
        #expect(report.notFetched == [RefreshText.windowNotReadable])
        #expect(report.fetched.count == 2)
    }

    @Test func noClubTabIsOneLine() async throws {
        var tabs = try sampleTabs()
        tabs.removeFirst()
        let (t, _, _) = try model(tabs: tabs)
        await t.model.refreshFromFMRTE(editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(report.notFetched == [RefreshText.noClubTab(club)])
        #expect(report.fetched == ["League table: 24 teams", "Opponent A: their squad read for Sat 14 Nov"])
    }

    @Test func nothingFetchedIsNotRefreshed() async throws {
        let (t, fmrte, ids) = try model()
        fmrte.windowGoesAfterCopies = 0
        for id in ids { t.model.deleteFixture(id) }
        await t.model.refreshFromFMRTE(editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(report.fetched.isEmpty)
        #expect(report.heading == RefreshText.notRefreshedHeading)
    }

    @Test func noFixtureToCome() async throws {
        let (t, _, ids) = try model()
        for id in ids { t.model.deleteFixture(id) }
        await t.model.refreshFromFMRTE(editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(report.notFetched == [RefreshText.noFixture])
        #expect(report.fetched.count == 4)
    }

    @Test func openFixtureSkipped() async throws {
        let (t, fmrte, ids) = try model()
        // The league's tab named, so the league search, which reads every tab, does not run.
        var settings = t.model.settings
        settings.fmrteLeagueTab = "Sky Bet League One"
        t.model.update(settings)
        let before = try fixture(ids[0], in: t)
        await t.model.refreshFromFMRTE(editing: { ids[0] })
        #expect(try fixture(ids[0], in: t) == before)
        #expect(t.model.lastRefresh?.notFetched == [RefreshText.opponentOpenForEditing(opponent)])
        // The opponent's tabs were never selected.
        #expect(!fmrte.tabSelections.contains(2) && !fmrte.tabSelections.contains(3))
    }

    // MARK: The app changing during the run (Review Focus 5)

    private func opponentCopies() throws -> RefreshCopies {
        RefreshCopies(texts: [.opponent: try sampleTabs()[2].squads[0].copy])
    }

    private func opponentRequest(_ id: FixtureID, on day: Day) -> RefreshRequest {
        RefreshRequest(club: club, leagueTab: nil, opponent: .fetch(fixture: id, club: opponent, date: day),
                       leagueTeams: { _ in nil })
    }

    @Test func fixtureConfirmedDuringRunIsLeftAlone() throws {
        let (t, _, ids) = try model()
        let before = try fixture(ids[0], in: t)
        t.model.history.append(ConfirmedRecord(
            lineup: ConfirmedLineup(fixture: ids[0], date: before.date, starters: [:]), names: [:], tacticName: "4-2-3-1"))
        let report = t.model.applyRefresh(try opponentCopies(), request: opponentRequest(ids[0], on: before.date),
                                          config: try sampleConfig(), editing: nil)
        #expect(try fixture(ids[0], in: t) == before)
        #expect(report.notFetched == [RefreshText.opponentConfirmed(opponent)])
        #expect(report.fetched.isEmpty)
    }

    @Test func fixtureDeletedDuringRunIsLeftOut() throws {
        let (t, _, ids) = try model()
        let before = try fixture(ids[0], in: t)
        t.model.deleteFixture(ids[0])
        let report = t.model.applyRefresh(try opponentCopies(), request: opponentRequest(ids[0], on: before.date),
                                          config: try sampleConfig(), editing: nil)
        #expect(!t.model.fixtures.contains { $0.id == ids[0] })
        #expect(report.notFetched == [RefreshText.opponentGone(opponent)])
    }

    /// The editor's fixture as the closure reports it: none at the press, the next fixture once asked again.
    @MainActor private final class EditorOpensDuringRun {
        let opensOn: FixtureID
        private(set) var asked = 0
        init(opensOn: FixtureID) { self.opensOn = opensOn }
        func editing() -> FixtureID? {
            asked += 1
            return asked == 1 ? nil : opensOn
        }
    }

    @Test func fixtureOpenedDuringRunIsLeftAlone() async throws {
        let (t, fmrte, ids) = try model()
        let before = try fixture(ids[0], in: t)
        let editor = EditorOpensDuringRun(opensOn: ids[0])
        await t.model.refreshFromFMRTE(editing: { editor.editing() })
        #expect(editor.asked == 2)
        // Its squad was copied, since the editor was closed at the press, but not read onto the fixture.
        #expect(fmrte.tabSelections.contains(2))
        #expect(try fixture(ids[0], in: t) == before)
        let report = try #require(t.model.lastRefresh)
        #expect(report.notFetched == [RefreshText.opponentOpenForEditing(opponent)])
        #expect(report.fetched.count == 4)
    }

    @Test func fixtureGivenAnotherOpponentDuringRunIsLeftAlone() throws {
        let (t, _, ids) = try model()
        var changed = try fixture(ids[0], in: t)
        changed.opponent = "Opponent Z"
        t.model.update(changed)
        let report = t.model.applyRefresh(try opponentCopies(), request: opponentRequest(ids[0], on: changed.date),
                                          config: try sampleConfig(), editing: nil)
        #expect(try fixture(ids[0], in: t) == changed)
        #expect(report.notFetched == [RefreshText.opponentChanged(opponent)])
    }

    @Test func applyWithTheOpponentReadsItOntoTheFixture() throws {
        let (t, _, ids) = try model()
        let before = try fixture(ids[0], in: t)
        let report = t.model.applyRefresh(try opponentCopies(), request: opponentRequest(ids[0], on: before.date),
                                          config: try sampleConfig(), editing: nil)
        #expect(try fixture(ids[0], in: t).opponentReading != nil)
        #expect(report.fetched == ["Opponent A: their squad read for Sat 14 Nov"])
    }

    // MARK: What stops the whole run

    @Test func clubUnknownStops() async throws {
        let (t, fmrte, _) = try model(pasteFirstTeam: false)
        await t.model.refreshFromFMRTE(editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(report.notFetched == [RefreshText.clubUnknown])
        #expect(report.heading == RefreshText.notRefreshedHeading)
        #expect(report.fetched.isEmpty)
        #expect(fmrte.tabSelections.isEmpty)
        #expect(!fmrte.clipboardKept)
        #expect(fmrte.refreshPresses == 0)
        #expect(t.model.refreshProgress == nil)
    }

    @Test func configUnreadableStops() async throws {
        let (t, fmrte, _) = try model()
        let error = CocoaError(.fileReadNoSuchFile, userInfo: [NSFilePathErrorKey: "/nowhere/config.json"])
        t.input.config = .failure(error)
        await t.model.refreshFromFMRTE(editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(report.notFetched == [t.model.describeConfigFailure(error)])
        #expect(report.notFetched.first?.contains("/nowhere/config.json") == true)
        #expect(fmrte.tabSelections.isEmpty)
        #expect(t.model.squad.importedOn[.u21] == nil)
    }

    @Test func permissionStops() async throws {
        let (t, fmrte, _) = try model(readiness: .noPermission)
        await t.model.refreshFromFMRTE(editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(report.needsPermission)
        #expect(report.notFetched == [RefreshText.noPermission])
        #expect(report.heading == RefreshText.notRefreshedHeading)
        #expect(t.model.squad.importedOn[.u21] == nil)
        #expect(t.model.league.table == nil)
        #expect(fmrte.tabSelections.isEmpty)
    }

    @Test func otherStopsDoNotAskForPermission() async throws {
        let (t, _, _) = try model(readiness: .notRunning)
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(t.model.lastRefresh?.needsPermission == false)
        #expect(t.model.lastRefresh?.notFetched == [RefreshText.notRunning])
    }

    // MARK: Notes

    @Test func leagueSettingSaved() async throws {
        let (t, _, _) = try model()
        #expect(t.model.settings.fmrteLeagueTab == nil)
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(t.model.settings.fmrteLeagueTab == "Sky Bet League One")
        // The helper pasted the first team on this date, so the note of a date used again follows.
        #expect(t.model.lastRefresh?.notes == [RefreshText.foundLeague("Sky Bet League One"), RefreshText.repeatedDate])
        // Kept: the next run uses the setting and says nothing of it.
        #expect(t.reopened().settings.fmrteLeagueTab == "Sky Bet League One")
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(t.model.lastRefresh?.notes == [RefreshText.repeatedDate])
    }

    @Test func leagueSearchSavesTheLeagueNotACupGroup() async throws {
        var tabs = try sampleTabs()
        var cup = tabs[1]
        cup.name = "Emirates FA Cup"
        let names = try Captures.leagueTable.split(whereSeparator: \.isNewline).map { $0.components(separatedBy: "\t")[1] }
        let chosen = Array(names.prefix(3)) + names.filter { $0 == "\"\(club)\"" }
        let results = [[3, 2, 1, 0, 5, 1, 7], [3, 1, 1, 1, 3, 3, 4], [3, 1, 0, 2, 2, 4, 3], [3, 0, 2, 1, 2, 4, 2]]
        cup.standings = chosen.indices.map { index in
            (["\"\(index + 1)\"", chosen[index]] + results[index].map { "\"\($0)\"" }).joined(separator: "\t")
        }.joined(separator: "\n") + "\n"
        tabs.insert(cup, at: 1)
        let (t, _, _) = try model(tabs: tabs)
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(t.model.settings.fmrteLeagueTab == "Sky Bet League One")
        #expect(t.model.league.table?.teams.count == 24)
        // The helper pasted the first team on this date, so the note of a date used again follows.
        #expect(t.model.lastRefresh?.notes == [RefreshText.foundLeague("Sky Bet League One"), RefreshText.repeatedDate])
    }

    @Test func aFoundTabWhoseTableIsRefusedIsNotKept() throws {
        let (t, _, _) = try model()
        let copies = RefreshCopies(texts: [.leagueTable: "not a table"], foundLeagueTab: "Sky Bet League One")
        let request = RefreshRequest(club: club, leagueTab: nil, opponent: .skip(reason: RefreshText.noFixture),
                                     leagueTeams: { _ in nil })
        let report = t.model.applyRefresh(copies, request: request, config: try sampleConfig(), editing: nil)
        #expect(t.model.settings.fmrteLeagueTab == nil)
        #expect(t.model.league.table == nil)
        #expect(report.notes.isEmpty)
        #expect(report.notFetched.first?.hasPrefix("League table: ") == true)
    }

    @Test func clipboardLeftAloneIsNoted() async throws {
        let (t, fmrte, _) = try model()
        fmrte.ownerCopiesDuringRun = true
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(t.model.lastRefresh?.notes.contains(RefreshText.clipboardLeftAlone) == true)
    }

    // MARK: The pastes and the run

    @Test func pastesWaitDuringARun() async throws {
        let (t, fmrte, ids) = try model()
        t.model.dismissImport()
        t.model.refreshProgress = RefreshProgress(part: .firstTeam, index: 1, count: 5, opponent: nil)
        #expect(t.model.isRefreshing)
        t.input.clipboard = try Captures.u21
        t.input.config = .data(try Captures.u21Grids)
        t.model.importSquad(.u21)
        #expect(t.model.squad.importedOn[.u21] == nil)
        #expect(t.model.lastImport == nil)
        t.input.clipboard = try Captures.leagueTable
        t.input.config = .data(try Captures.leagueTableGrids)
        t.model.pasteLeagueTable()
        #expect(t.model.league.table == nil)
        #expect(t.model.leaguePasteProblem == nil)
        var draft = t.model.fixtureDraft(for: try fixture(ids[0], in: t))
        let untouched = draft
        t.model.pasteOpponentSquad(into: &draft)
        #expect(draft == untouched)
        t.input.clipboard = try Captures.scoutingSearch
        t.input.config = .data(try Captures.scoutingSearchGrids)
        t.model.pasteCandidates()
        #expect(t.model.scoutingPaste == nil)
        #expect(t.model.scoutingPasteProblem == nil)
        // A second press does nothing either.
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(fmrte.tabSelections.isEmpty)
        #expect(t.model.lastRefresh == nil)
    }

    @Test func pasteClearsTheReport() async throws {
        let (t, _, _) = try model()
        await t.model.refreshFromFMRTE(editing: { nil })
        #expect(t.model.lastRefresh != nil)
        try t.importU21()
        #expect(t.model.lastRefresh == nil)
        #expect(t.model.lastImport != nil)
    }

    @Test func dismissClearsTheReport() async throws {
        let (t, _, _) = try model()
        await t.model.refreshFromFMRTE(editing: { nil })
        t.model.dismissRefresh()
        #expect(t.model.lastRefresh == nil)
    }

    // MARK: Progress (Ruling E)

    @Test func progressFromAnEndedRunIsIgnored() async throws {
        let (t, _, _) = try model()
        await t.model.refreshFromFMRTE(editing: { nil })
        let ended = t.model.refreshRun
        t.model.showProgress(.u21, opponent: nil, run: ended)
        #expect(t.model.refreshProgress == nil)
        // During a run, only that run's progress shows.
        t.model.refreshRun = ended + 1
        t.model.refreshProgress = RefreshProgress(part: .firstTeam, index: 1, count: 5, opponent: nil)
        t.model.showProgress(.u21, opponent: nil, run: ended)
        #expect(t.model.refreshProgress?.part == .firstTeam)
        t.model.showProgress(.leagueTable, opponent: nil, run: ended + 1)
        #expect(t.model.refreshProgress == RefreshProgress(part: .leagueTable, index: 4, count: 5, opponent: nil))
    }

    // MARK: On screen

    @Test func refreshLineIsTheProgressWhileARunGoes() throws {
        let (t, _, _) = try model()
        #expect(t.model.refreshLine == t.model.refreshFetchesLine)
        t.model.refreshProgress = RefreshProgress(part: .u21, opponent: nil)
        #expect(t.model.refreshLine == RefreshText.progressLine(.u21, index: 2, of: 5))
        t.model.refreshProgress = nil
        #expect(t.model.refreshLine == t.model.refreshFetchesLine)
    }

    @Test func theNoteIsTheLatestOfAPasteAndARefresh() async throws {
        let (t, _, _) = try model()
        guard case .imported(let outcome)? = t.model.squadNote else {
            Issue.record("The first team's paste is not the note: \(String(describing: t.model.squadNote))")
            return
        }
        #expect(outcome == t.model.lastImport)
        await t.model.refreshFromFMRTE(editing: { nil })
        let report = try #require(t.model.lastRefresh)
        #expect(t.model.squadNote == .refreshed(report))
        t.model.dismissRefresh()
        #expect(t.model.squadNote == nil)
        try t.importU21()
        guard case .imported? = t.model.squadNote else {
            Issue.record("The U21s' paste is not the note")
            return
        }
    }

    @Test func notFetchedIsHeadedOnlyUnderWhatCameIn() {
        func report(fetched: [String], notFetched: [String]) -> RefreshReport {
            RefreshReport(heading: "Refreshed", fetched: fetched, notFetched: notFetched, notes: [], warnings: [],
                          needsPermission: false)
        }
        #expect(report(fetched: ["U21s: 18 players"], notFetched: ["FMRTE shows no Oxford City U18 squad."])
            .notFetchedHeading == RefreshText.notFetchedHeading)
        #expect(report(fetched: ["U21s: 18 players"], notFetched: []).notFetchedHeading == nil)
        // A run stopped, or one that fetched nothing, is headed "Not refreshed" already.
        #expect(report(fetched: [], notFetched: ["FMRTE shows no Oxford City U18 squad."]).notFetchedHeading == nil)
        #expect(RefreshReport.stopped(RefreshText.notRunning).notFetchedHeading == nil)
    }

    /// The notes come before "Not fetched", so the league found is not read as a failure.
    @Test func theNoteKeepsTheNotesApartFromWhatWasNotFetched() {
        let report = RefreshReport(heading: "Refreshed", fetched: ["U21s: 18 players", "League table: 24 teams"],
                                   notFetched: ["No U18s.", "No opponent."], notes: ["Found the league."],
                                   warnings: ["Out of contract."], needsPermission: false)
        #expect(report.noteLines == [
            RefreshNoteLine(kind: .fetched, text: "U21s: 18 players"),
            RefreshNoteLine(kind: .fetched, text: "League table: 24 teams"),
            RefreshNoteLine(kind: .note, text: "Found the league."),
            RefreshNoteLine(kind: .notFetchedHeading, text: RefreshText.notFetchedHeading),
            RefreshNoteLine(kind: .notFetched, text: "No U18s."),
            RefreshNoteLine(kind: .notFetched, text: "No opponent."),
            RefreshNoteLine(kind: .warning, text: "Out of contract."),
        ])
        // A stopped run: its one sentence, with no "Not fetched" above it.
        #expect(RefreshReport.stopped(RefreshText.notRunning).noteLines
                == [RefreshNoteLine(kind: .notFetched, text: RefreshText.notRunning)])
    }

    /// Ruling N: the window on the sample data refreshes from the sample's scripted FMRTE, never the real one.
    @Test func theSampleWindowRefreshesFromTheScriptedFMRTE() async throws {
        let model = try SampleData.interactiveModel(repositoryRoot: Captures.repositoryRoot)
        await model.refreshFromFMRTE(editing: { nil })
        let report = try #require(model.lastRefresh)
        #expect(report.notFetched.isEmpty)
        #expect(report.fetched.count == 5)
        #expect(report.fetched.contains("U18s: 2 players"))
        #expect(report.fetched.last?.hasPrefix("Opponent A: their squad read for ") == true)
    }

    /// The three states the pictures draw (Ruling F: built with no await, on the sample's scripted FMRTE).
    @Test func sampleStatesBuild() throws {
        let root = Captures.repositoryRoot
        let during = try SampleData.modelDuringRefresh(repositoryRoot: root)
        #expect(during.isRefreshing)
        #expect(during.lastRefresh == nil)

        let failures = try SampleData.modelAfterRefreshWithFailures(repositoryRoot: root)
        let report = try #require(failures.lastRefresh)
        #expect(!failures.isRefreshing)
        #expect(report.notFetched.count == 2)
        #expect(report.notFetched.first == RefreshText.noSquadRow(.u18, club: club))
        #expect(report.fetched.count == 3)
        #expect(report.notFetchedHeading == RefreshText.notFetchedHeading)
        #expect(report.notes.contains(RefreshText.foundLeague("Sky Bet League One")))
        #expect(!report.needsPermission)

        let noPermission = try SampleData.modelWithoutAccessibility(repositoryRoot: root)
        let stopped = try #require(noPermission.lastRefresh)
        #expect(stopped.needsPermission)
        #expect(stopped.notFetched == [RefreshText.noPermission])
        #expect(stopped.heading == RefreshText.notRefreshedHeading)
    }
}
