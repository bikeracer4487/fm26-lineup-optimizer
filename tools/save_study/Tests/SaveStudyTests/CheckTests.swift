import Foundation
import Testing
import LineupEngine
@testable import SaveStudy

@Suite struct CheckTests {
    private let sat = Made.day(26), sun = Made.day(27)
    private let fixture = "mansfield"

    /// Two days of a sound routine: a refresh of each squad each morning, a confirmed first-team match on the Saturday
    /// with a full-time refresh that includes it, a schedule for every day, and the match in `matches.json`.
    private func sound() -> (snapshots: [SquadSnapshot], lineups: [ConfirmedLineup], files: StudyFiles) {
        let first = [Made.player(1), Made.player(2)], u21 = [Made.player(3, squad: .u21)], u18 = [Made.player(4, squad: .u18)]
        let tired = [Made.player(1, condition: 0.72), Made.player(2)]
        let snapshots = [
            Made.snapshot(.firstTeam, day: sat, order: 1, minutesLater: 0, first),
            Made.snapshot(.u21, day: sat, order: 1, minutesLater: 0, u21),
            Made.snapshot(.u18, day: sat, order: 1, minutesLater: 0, u18),
            Made.snapshot(.firstTeam, day: sat, order: 2, includes: [fixture], minutesLater: 120, tired),
            Made.snapshot(.u21, day: sat, order: 2, includes: [fixture], minutesLater: 120, u21),
            Made.snapshot(.u18, day: sat, order: 2, includes: [fixture], minutesLater: 120, u18),
            Made.snapshot(.firstTeam, day: sun, order: 1, minutesLater: 130, first),
            Made.snapshot(.u21, day: sun, order: 1, minutesLater: 130, u21),
            Made.snapshot(.u18, day: sun, order: 1, minutesLater: 130, u18),
        ]
        let lineups = [ConfirmedLineup(fixture: FixtureID(fixture), date: sat, starters: [.ST_C: PlayerID(key: "test:1")])]
        let rest = [Session(name: "Rest", group: "rest")]
        let days = [sat: rest, sun: rest]
        let files = StudyFiles(
            schedules: [.firstTeam: days, .u21: days, .u18: days],
            matches: [Match(squad: .firstTeam, day: sat, opponent: "Made Up Town", players: [Appearance(name: "Player A", minutes: 90, position: .striker)])])
        return (snapshots, lineups, files)
    }

    private func problems(_ s: (snapshots: [SquadSnapshot], lineups: [ConfirmedLineup], files: StudyFiles), to: Day? = nil) -> [String] {
        check(snapshots: s.snapshots, lineups: s.lineups, files: s.files, from: sat, to: to ?? sun).problems
    }

    @Test func aSoundRoutineHasNoProblems() {
        let report = check(snapshots: sound().snapshots, lineups: sound().lineups, files: sound().files, from: sat, to: sun)
        #expect(report.problems == [])
        #expect(report.days == ["Sat 26 Jan: first team 2, U21s 2, U18s 2", "Sun 27 Jan: first team 1, U21s 1, U18s 1"])
    }

    @Test func aDayWithNoRefreshOfASquadIsNamed() {
        var s = sound()
        s.snapshots.removeAll { $0.day == sun && $0.squad != .firstTeam }
        #expect(problems(s) == ["Sun 27 Jan has no refresh of the U21s and the U18s."])
        s.snapshots.removeAll { $0.day == sun }
        #expect(problems(s) == ["Sun 27 Jan has no refresh."])
    }

    @Test func aDateUsedTwiceWithNoMatchIsNamed() {
        var s = sound()
        s.snapshots.append(Made.snapshot(.firstTeam, day: sun, order: 2, minutesLater: 200, [Made.player(1), Made.player(2)]))
        s.snapshots.append(Made.snapshot(.u21, day: sun, order: 2, minutesLater: 200, [Made.player(3, squad: .u21)]))
        s.snapshots.append(Made.snapshot(.u18, day: sun, order: 2, minutesLater: 200, [Made.player(4, squad: .u18)]))
        #expect(problems(s) == ["Sun 27 Jan has 2 refreshes of the first team, the U21s and the U18s and no first-team match: "
            + "the date may not have been moved on."])
    }

    @Test func aMatchDayWithNoRefreshAfterTheMatchIsNamed() {
        var s = sound()
        s.snapshots.removeAll { $0.day == sat && $0.order == 2 }
        #expect(problems(s) == ["Sat 26 Jan: no refresh of the first team includes the confirmed lineup, so none was made at full time "
            + "or the lineup was confirmed after it."])
    }

    @Test func aMatchDayWithNoRefreshBeforeTheMatchIsNamed() {
        var s = sound()
        // The morning's refresh was missed: the day's first already includes the lineup.
        s.snapshots.removeAll { $0.day == sat && $0.order == 1 }
        for index in s.snapshots.indices where s.snapshots[index].day == sat { s.snapshots[index].order = 1 }
        #expect(problems(s) == ["Sat 26 Jan: the first team's refresh 1 already includes the confirmed lineup, so none was made "
            + "before the match; matches.json takes the match as played after refresh 1."])
    }

    @Test func squadsRefreshedADifferentNumberOfTimesAreNamed() {
        var s = sound()
        s.snapshots.removeAll { $0.day == sat && $0.order == 2 && $0.squad == .u18 }
        #expect(problems(s) == ["Sat 26 Jan: the squads were not refreshed the same number of times (first team 2, U21s 2, U18s 1), "
            + "so the order of the day's refreshes does not line up between them."])
    }

    @Test func aThirdRefreshOnAMatchDayIsNamed() {
        var s = sound()
        for squad in Squad.allCases {
            s.snapshots.append(Made.snapshot(squad, day: sat, order: 3, minutesLater: 125, [Made.player(squadIndex(squad) + 20, squad: squad)]))
        }
        s.snapshots.removeAll { $0.day == sun }
        #expect(problems(s, to: sat) == ["Sat 26 Jan has 3 refreshes of the first team, the U21s and the U18s on a match day: the third "
            + "may be the next morning's, with the date not moved on."])
    }

    @Test func aFirstTeamMatchWithNoConfirmedLineupIsNamed() {
        var s = sound()
        s.lineups = []
        #expect(problems(s) == ["matches.json has a first-team match on Sat 26 Jan, and the app has no confirmed lineup dated that day."])
    }

    @Test func aMatchWithNoMinutesIsNamed() {
        var s = sound()
        s.files.matches[0].players = [Appearance(name: "Player A", minutes: 0, position: .striker)]
        #expect(problems(s) == ["matches.json: the first team's match on Sat 26 Jan has no player with minutes."])
        s.files.matches[0].players = []
        #expect(problems(s) == ["matches.json: the first team's match on Sat 26 Jan has no player with minutes."])
    }

    @Test func aRefreshTakenBeforeTheOneBeforeItIsNamed() {
        var s = sound()
        let index = s.snapshots.firstIndex { $0.day == sun && $0.squad == .firstTeam }!
        s.snapshots[index].takenAt = Made.clock.addingTimeInterval(60 * 60)   // before Saturday's full time, at 120 minutes
        #expect(problems(s) == ["The first team's refresh 1 of Sun 27 Jan was taken before its refresh 2 of Sat 26 Jan by the Mac's "
            + "clock: the date may have been moved back."])
    }

    @Test func daysWithNoScheduleAreCountedForEachSquad() {
        var s = sound()
        s.files.schedules[.u18] = [:]
        s.files.schedules[.u21]?[sun] = nil
        #expect(problems(s) == [
            "schedules.json has no sessions for the U21s on 1 day: Sun 27 Jan.",
            "schedules.json has no sessions for the U18s on 2 days, from Sat 26 Jan to Sun 27 Jan.",
        ])
    }

    @Test func aConfirmedLineupWithNoMatchEntryIsNamed() {
        var s = sound()
        s.files.matches = []
        #expect(problems(s) == ["matches.json has no first-team match on Sat 26 Jan, where the app has a confirmed lineup."])
    }

    @Test func aSquadThatLooksToHavePlayedWithNoMatchEntryIsNamed() {
        var s = sound()
        let five = (11...15).map { Made.player($0, squad: .u21) }
        let fiveTired = (11...15).map { Made.player($0, squad: .u21, condition: 0.75) }
        s.snapshots.removeAll { $0.squad == .u21 }
        s.snapshots += [Made.snapshot(.u21, day: sat, order: 1, five), Made.snapshot(.u21, day: sat, order: 2, includes: [fixture], minutesLater: 120, fiveTired),
                        Made.snapshot(.u21, day: sun, order: 1, minutesLater: 130, five)]
        #expect(problems(s) == ["The U21s look to have played between refresh 1 and refresh 2 of Sat 26 Jan (5 players lost 10 points of "
            + "condition or more) and matches.json has no match of theirs then."])
        // With the match entered, or with only four tired, there is nothing to say.
        s.files.matches.append(Match(squad: .u21, day: sat, opponent: "Made Up Reserves", playedAfterOrder: 1,
                                     players: (11...15).map { Appearance(name: Made.player($0).name, minutes: 90) }))
        #expect(problems(s) == [])
    }

    @Test func playersOutOnLoanAreNotTheSquadPlaying() {
        var s = sound()
        // Five U21s away on loan played for their loan clubs between the two refreshes: no match of the U21s'.
        let away = (11...15).map { Made.player($0, squad: .u21, loanedTo: "Elsewhere Town") }
        let tired = (11...15).map { Made.player($0, squad: .u21, condition: 0.75, loanedTo: "Elsewhere Town") }
        s.snapshots.removeAll { $0.squad == .u21 }
        s.snapshots += [Made.snapshot(.u21, day: sat, order: 1, away), Made.snapshot(.u21, day: sat, order: 2, includes: [fixture], minutesLater: 120, tired),
                        Made.snapshot(.u21, day: sun, order: 1, minutesLater: 130, away)]
        #expect(check(snapshots: s.snapshots, lineups: s.lineups, files: s.files, from: sat, to: sun, ownClub: "Made Up FC").problems == [])
    }

    @Test func fourTiredPlayersAreNotAMatch() {
        var s = sound()
        s.files.matches = []
        s.lineups = []
        s.snapshots = [
            Made.snapshot(.firstTeam, day: sat, (1...6).map { Made.player($0) }),
            Made.snapshot(.firstTeam, day: sun, minutesLater: 10, (1...6).map { Made.player($0, condition: $0 <= 4 ? 0.7 : 1) }),
            Made.snapshot(.u21, day: sat, [Made.player(7, squad: .u21)]), Made.snapshot(.u21, day: sun, minutesLater: 10, [Made.player(7, squad: .u21)]),
            Made.snapshot(.u18, day: sat, [Made.player(8, squad: .u18)]), Made.snapshot(.u18, day: sun, minutesLater: 10, [Made.player(8, squad: .u18)]),
        ]
        #expect(problems(s) == [])
    }

    @Test func anUnknownOrSharedNameIsNamed() {
        var s = sound()
        // A second U21 whose name reads the same as Player C's once case and spacing are set aside.
        let index = s.snapshots.firstIndex { $0.day == sun && $0.squad == .u21 }!
        s.snapshots[index].players.append(Made.player(9, squad: .u21, name: "player  c"))
        s.files.matches[0].players.append(Appearance(name: "Nobody Known", minutes: 10))
        s.files.bands = [BandSheet(squad: .u21, day: sun, order: 1, bands: ["Player C": .good])]
        s.files.events = [Event(name: "Player Z", kind: .holiday, from: sat, to: sun), Event(name: "Player Z", kind: .rest, from: sat, to: sat)]
        #expect(problems(s) == [
            "matches.json: no player in the snapshots is named \"Nobody Known\".",
            "bands.json: 2 players in the snapshots are named \"Player C\"; write his key, such as test:3, in place of the name.",
            "events.json: no player in the snapshots is named \"Player Z\".",
        ])
    }

    @Test func aNameMayBeWrittenAsItIsWithoutAccentsOrAsAKey() throws {
        let roster = Roster([Made.snapshot(day: sat, [Made.player(1, name: "José  Núñez"), Made.player(2)])])
        #expect(try roster.id(named: "jose nunez") == PlayerID(key: "test:1"))
        #expect(try roster.id(named: "test:2") == PlayerID(key: "test:2"))
        #expect(roster.name(of: PlayerID(key: "test:1")) == "José  Núñez")
    }

    @Test func eachMatchOnADayOfTwoRefreshesShowsWhereTheConditionFell() {
        let report = check(snapshots: sound().snapshots, lineups: sound().lineups, files: sound().files, from: sat, to: sun)
        #expect(report.notes == ["First team against Made Up Town on Sat 26 Jan: its players' median condition changed by -28 points "
            + "from refresh 1 to refresh 2 and by +28 from refresh 2 to the next day's first."])
    }

    @Test func lineupsAreReadFromTheAppsHistoryFile() throws {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        try Made.write(#"{"version":1,"value":[{"awaitingImport":[],"lineup":{"date":"2030-01-26","fixture":"mansfield","starters":{"ST_C":"test:1"}},"names":{"test:1":"Player A"},"tacticName":"4-2-3-1"}]}"#,
                       "history.json", in: folder)
        #expect(try loadLineups(from: folder) == sound().lineups)
        try FileManager.default.removeItem(at: folder.appendingPathComponent("history.json"))
        #expect(throws: StudyError.self) { try loadLineups(from: folder) }
    }
}
