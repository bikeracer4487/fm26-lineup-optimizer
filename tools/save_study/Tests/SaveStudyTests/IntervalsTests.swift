import Foundation
import Testing
import LineupEngine
@testable import SaveStudy

@Suite struct IntervalsTests {
    private let sat = Made.day(26), sun = Made.day(27), mon = Made.day(28), tue = Made.day(29), wed = Made.day(30)
    private let a = PlayerID(key: "test:1"), b = PlayerID(key: "test:2"), c = PlayerID(key: "test:3")

    private func rows(_ snapshots: [SquadSnapshot], lineups: [ConfirmedLineup] = [], files: StudyFiles = StudyFiles(),
                      schedules: Bool = false) throws -> [IntervalRow] {
        try intervals(snapshots: snapshots, lineups: lineups, files: files, training: .standard, parameters: .fm27, requireSchedules: schedules,
                      requireMatches: false)
    }

    /// The first team's A and B on the Saturday morning and at full time, the Sunday and the Monday; A played 90 minutes.
    private func weekend() -> ([SquadSnapshot], StudyFiles) {
        let snapshots = [
            Made.snapshot(day: sat, order: 1, [Made.player(1), Made.player(2)]),
            Made.snapshot(day: sat, order: 2, minutesLater: 120, [Made.player(1, condition: 0.72, jadedness: 70), Made.player(2)]),
            Made.snapshot(day: sun, order: 1, minutesLater: 130, [Made.player(1, condition: 0.85, jadedness: 60), Made.player(2)]),
            Made.snapshot(day: mon, order: 1, minutesLater: 140, [Made.player(1, condition: 0.93, jadedness: 45), Made.player(2)]),
        ]
        let files = StudyFiles(matches: [Match(squad: .firstTeam, day: sat, opponent: "Made Up Town",
                                               players: [Appearance(name: "Player A", minutes: 90, position: .striker)])])
        return (snapshots, files)
    }

    @Test func theKindsOfAMatchWeekend() throws {
        let (snapshots, files) = weekend()
        let rows = try rows(snapshots, files: files)
        let his = rows.filter { $0.player == a }
        #expect(his.map(\.kind) == [.match, .nightAfter, .day])
        #expect(his.map(\.days) == [0, 1, 1])
        #expect(his.map(\.minutes) == [90, 0, 0])
        #expect(his.map(\.position) == [.striker, nil, nil])
        #expect(his.map(\.endDaysSinceMatch) == [0, 1, 2])
        #expect(his.map(\.endLastMatchMinutes) == [90, 90, 90])
        #expect(his[0].startCondition == 1 && his[0].endCondition == 0.72 && his[0].endJadedness == 70)
        #expect((his[0].startDay, his[0].startOrder, his[0].endDay, his[0].endOrder) == (sat, 1, sat, 2))
        // B did not play: the match day is a day like any other for him.
        let other = rows.filter { $0.player == b }
        #expect(other.map(\.kind) == [.sameDay, .day, .day])
        #expect(other.map(\.endDaysSinceMatch) == [nil, nil, nil])
        // Players in key order, each one's readings in day order.
        #expect(rows.map(\.player) == [a, a, a, b, b, b])
    }

    @Test func aSquadWithAMissedRefreshIsPairedAcrossTheGap() throws {
        let rows = try rows([Made.snapshot(day: mon, [Made.player(1)]), Made.snapshot(day: wed, minutesLater: 10, [Made.player(1)])])
        #expect(rows.map(\.kind) == [.severalDays])
        #expect(rows.map(\.days) == [2])
    }

    @Test func aPlayerWhoMovesSquadIsOnePlayer() throws {
        let rows = try rows([
            Made.snapshot(.u21, day: sat, [Made.player(3, squad: .u21, condition: 0.9)]),
            // Held by two squads' snapshots at once: the first team's is his reading.
            Made.snapshot(.firstTeam, day: sun, minutesLater: 10, [Made.player(3, squad: .firstTeam, condition: 0.8)]),
            Made.snapshot(.u21, day: sun, minutesLater: 10, [Made.player(3, squad: .u21, condition: 0.5)]),
        ])
        #expect(rows.count == 1)
        #expect(rows[0].squad == .u21 && rows[0].startCondition == 0.9 && rows[0].endCondition == 0.8)
    }

    @Test func aYouthMatchIsAfterTheDaysLastSnapshotUnlessSaid() throws {
        let snapshots = [
            Made.snapshot(.u21, day: sat, order: 1, [Made.player(3, squad: .u21)]),
            Made.snapshot(.u21, day: sat, order: 2, minutesLater: 120, [Made.player(3, squad: .u21)]),
            Made.snapshot(.u21, day: sun, order: 1, minutesLater: 130, [Made.player(3, squad: .u21, condition: 0.8)]),
        ]
        var match = Match(squad: .u21, day: sat, opponent: "Made Up Reserves", players: [Appearance(name: "Player C", minutes: 60)])
        #expect(try rows(snapshots, files: StudyFiles(matches: [match])).map(\.kind) == [.sameDay, .matchAndNight])
        #expect(try rows(snapshots, files: StudyFiles(matches: [match])).map(\.minutes) == [0, 60])
        match.playedAfterOrder = 1
        #expect(try rows(snapshots, files: StudyFiles(matches: [match])).map(\.kind) == [.match, .nightAfter])
    }

    @Test func anAppearanceOfNoMinutesIsNotAMatch() throws {
        var (snapshots, files) = weekend()
        files.matches[0].players = [Appearance(name: "Player A", minutes: 0, position: .striker)]
        snapshots.removeLast(2)
        #expect(try rows(snapshots, files: files).map(\.kind) == [.sameDay, .sameDay])
    }

    @Test func sessionsAreCountedForTheStartDayAndNotTheEndDay() throws {
        let snapshots = [Made.snapshot(.u18, day: sun, [Made.player(4, squad: .u18)]),
                         Made.snapshot(.u18, day: tue, minutesLater: 10, [Made.player(4, squad: .u18)])]
        let hard = Session(name: "Endurance", group: "physical"), rest = Session(name: "Rest", group: "rest")
        let files = StudyFiles(schedules: [.u18: [sun: [hard, hard, rest], mon: [rest], tue: [Session(name: "Recovery", group: "recovery")]]])
        let row = try #require(try rows(snapshots, files: files, schedules: true).first)
        #expect(row.sessionCounts == ["physical": 2, "rest": 2, "recovery": 0])
        #expect(row.sessions == "Endurance+Endurance+Rest|Rest")
    }

    @Test func aDayWithNoScheduleStopsItUnlessToldNotTo() throws {
        let snapshots = [Made.snapshot(.u18, day: sun, [Made.player(4, squad: .u18)]),
                         Made.snapshot(.u18, day: mon, minutesLater: 10, [Made.player(4, squad: .u18)])]
        #expect(throws: StudyError("schedules.json has no sessions for the U18s on Sun 27 Jan.")) { try rows(snapshots, schedules: true) }
        let row = try #require(try rows(snapshots, schedules: false).first)
        #expect(row.sessionCounts == [:] && row.sessions == "")
    }

    @Test func aNameThatIsNoPlayersStopsIt() {
        let (snapshots, _) = weekend()
        let files = StudyFiles(events: [Event(name: "Nobody Known", kind: .rest, from: sat, to: sat)])
        #expect(throws: StudyError("events.json: no player in the snapshots is named \"Nobody Known\".")) { try rows(snapshots, files: files) }
    }

    @Test func anEventTouchingTheIntervalIsNamed() throws {
        var (snapshots, files) = weekend()
        files.events = [Event(name: "Player B", kind: .holiday, from: mon, to: tue)]
        snapshots.append(Made.snapshot(day: wed, order: 1, minutesLater: 200, [Made.player(1), Made.player(2)]))
        let his = try rows(snapshots, files: files).filter { $0.player == b }
        // Sat to Sat, Sat to Sun, Sun to Mon (it starts on the Monday he ends at), Mon to Wed.
        #expect(his.map(\.event) == [nil, nil, .holiday, .holiday])
        #expect(try rows(snapshots, files: files).filter { $0.player == a }.allSatisfy { $0.event == nil })
    }

    @Test func aPlayerWithOneReadingHasNoRow() throws {
        let rows = try rows([Made.snapshot(day: sat, [Made.player(1), Made.player(2)]), Made.snapshot(day: sun, minutesLater: 10, [Made.player(1)])])
        #expect(rows.map(\.player) == [a])
    }

    @Test func theBandAndTheIntensityComeFromTheSheets() throws {
        var (snapshots, files) = weekend()
        // On the Sunday A, at 85%, showed good and B, at 100%, excellent.
        files.bands = [BandSheet(squad: .firstTeam, day: sun, order: 1, bands: ["Player A": .good, "Player B": .excellent])]
        snapshots.removeFirst(2)
        let rows = try rows(snapshots, files: files)
        #expect(rows.first { $0.player == b }?.band == .excellent)
        #expect(rows.first { $0.player == b }?.intensityGiven == .double)
        // Nothing was seen below good, so A's 85% cannot be told from a lower band.
        #expect(rows.first { $0.player == a }?.band == nil)
        #expect(rows.first { $0.player == a }?.intensityGiven == .unknown)
        // With fair seen too, the good line is known: A, at 85%, is good, and a man below it trains at nothing.
        snapshots[0].players.append(Made.player(5, condition: 0.70))
        snapshots[1].players.append(Made.player(5, condition: 0.60))
        files.bands[0].bands["Player E"] = .fair
        let more = try self.rows(snapshots, files: files)
        #expect(more.first { $0.player == a }?.intensityGiven == .normal)
        #expect(more.first { $0.player.key == "test:5" }?.band == nil)
        #expect(more.first { $0.player.key == "test:5" }?.intensityGiven == IntensityGiven.none)
    }

    @Test func aMatchTheFilesDoNotHoldStopsItUnlessToldNotTo() throws {
        let (snapshots, _) = weekend()
        let lineup = ConfirmedLineup(fixture: FixtureID("mansfield"), date: sat, starters: [.ST_C: a])
        #expect(throws: StudyError("matches.json has no first-team match on Sat 26 Jan, where the app has a confirmed lineup.")) {
            try intervals(snapshots: snapshots, lineups: [lineup], files: StudyFiles(), training: .standard, parameters: .fm27,
                          requireSchedules: false)
        }
        // A squad that looks to have played stops it too.
        let five = (11...15).map { Made.player($0, squad: .u21) }, tired = (11...15).map { Made.player($0, squad: .u21, condition: 0.75) }
        let youth = [Made.snapshot(.u21, day: sat, five), Made.snapshot(.u21, day: sun, minutesLater: 10, tired)]
        #expect(throws: StudyError.self) {
            try intervals(snapshots: youth, lineups: [], files: StudyFiles(), training: .standard, parameters: .fm27, requireSchedules: false)
        }
        #expect(try intervals(snapshots: youth, lineups: [], files: StudyFiles(), training: .standard, parameters: .fm27,
                              requireSchedules: false, requireMatches: false).count == 5)
    }

    @Test func aLineupFromBeforeOrAfterTheSnapshotsDoesNotStopIt() throws {
        // The app's history holds every confirmed lineup of the save; only those of the days read can be missing a match.
        let (snapshots, files) = weekend()
        let lineups = [ConfirmedLineup(fixture: FixtureID("mansfield"), date: sat, starters: [.ST_C: a]),
                       ConfirmedLineup(fixture: FixtureID("long ago"), date: Made.day(19), starters: [.ST_C: a]),
                       ConfirmedLineup(fixture: FixtureID("to come"), date: Made.day(2, month: 2), starters: [.ST_C: a])]
        let rows = try intervals(snapshots: snapshots, lineups: lineups, files: files, training: .standard, parameters: .fm27, requireSchedules: false)
        #expect(rows.count == 6)
    }

    @Test func aPlayerOutOnLoanIsMarked() throws {
        // A is away at another club, B is here on loan from one, C is the club's own.
        func squad(_ condition: Double) -> [Player] {
            [Made.player(1, condition: condition, loanedTo: "Elsewhere Town"), Made.player(2, condition: condition, loanedTo: "made up  fc"),
             Made.player(3, condition: condition)]
        }
        let snapshots = [Made.snapshot(day: sat, squad(0.9)), Made.snapshot(day: sun, minutesLater: 10, squad(0.95))]
        let rows = try intervals(snapshots: snapshots, lineups: [], files: StudyFiles(), training: .standard, parameters: .fm27,
                                 requireSchedules: false, requireMatches: false, ownClub: "Made Up FC")
        #expect(rows.map(\.loanedOut) == [true, false, false])
        // With the club not known, any loan is taken as a loan out, as the engine takes it.
        #expect(try self.rows(snapshots).map(\.loanedOut) == [true, true, false])
    }

    @Test func theRowsAsCSV() throws {
        let (snapshots, files) = weekend()
        var withName = snapshots
        withName[0].players[1] = Made.player(2, name: "Smith, \"Bob\"")
        let text = csv(try rows(Array(withName.prefix(2)), files: files))
        let lines = text.split(separator: "\n").map(String.init)
        #expect(lines.count == 3)
        #expect(lines[0] == "player,name,squad,age,naturalFitness,stamina,injuryProneness,startDay,startOrder,endDay,endOrder,days,kind,"
            + "minutes,position,endDaysSinceMatch,endLastMatchMinutes,startCondition,startSharpness,startJadedness,endCondition,endSharpness,"
            + "endJadedness,startInjured,endInjured,loanedOut,event,band,intensityGiven,sessions,planCondition,planSharpness,planJadedness,"
            + "knownCondition,knownSharpness,knownJadedness")
        #expect(lines[1].hasPrefix("test:1,Player A,firstTeam,25,10,10,10,2030-01-26,1,2030-01-26,2,0,match,90,ST (C),0,90,1.0000,1.0000,0,0.7200,1.0000,70,false,false,false,,,unknown,,"))
        #expect(lines[2].hasPrefix("test:2,\"Smith, \"\"Bob\"\"\",firstTeam,"))
    }
}
