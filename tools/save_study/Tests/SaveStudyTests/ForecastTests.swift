import Foundation
import Testing
import LineupEngine
@testable import SaveStudy

@Suite struct ForecastTests {
    private let sat = Made.day(26), sun = Made.day(27), mon = Made.day(28)
    private let parameters = EngineParameters.fm27
    private let fixture = FixtureID("mansfield")

    private func rows(_ snapshots: [SquadSnapshot], lineups: [ConfirmedLineup] = [], matches: [Match] = []) throws -> [IntervalRow] {
        try intervals(snapshots: snapshots, lineups: lineups, files: StudyFiles(matches: matches), training: .standard,
                      parameters: parameters, requireSchedules: false, requireMatches: false)
    }

    private func start(_ player: Player, daysSinceMatch: Int? = nil) -> ProjectedFitness {
        var fitness = ProjectedFitness(player)
        fitness.daysSinceMatch = daysSinceMatch
        return fitness
    }

    private func match(_ fitness: ProjectedFitness, _ player: Player, _ position: Position) throws -> ProjectedFitness {
        try FitnessProjection.afterMatch(fitness, player: player, position: position, parameters: parameters)
    }

    private func days(_ count: Int, _ fitness: ProjectedFitness, _ player: Player) throws -> ProjectedFitness {
        try FitnessProjection.afterDays(count, fitness, player: player, training: .standard, parameters: parameters)
    }

    private func same(_ row: Forecast?, _ expected: ProjectedFitness, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(row == Forecast(condition: expected.condition, sharpness: expected.sharpness, jadedness: expected.jadedness),
                sourceLocation: sourceLocation)
    }

    /// A, a striker in the confirmed eleven; B, who came on for 25 minutes; both a little short of sharp.
    private var a: Player { Made.player(1, sharpness: 0.8, jadedness: 100, stamina: 14) }
    private var b: Player { Made.player(2, sharpness: 0.8, jadedness: 100) }
    private var lineup: ConfirmedLineup { ConfirmedLineup(fixture: fixture, date: sat, starters: [.ST_C: a.id]) }
    private var town: Match {
        Match(squad: .firstTeam, day: sat, opponent: "Made Up Town", players: [
            Appearance(name: "Player A", minutes: 90, position: .attackingMidCentral),   // the lineup's striker wins
            Appearance(name: "Player B", minutes: 25, position: .midfielderCentral)])
    }

    @Test func aStarterGetsTheEnginesMatchThenItsDays() throws {
        let rows = try rows([Made.snapshot(day: sat, [a, b]), Made.snapshot(day: sun, minutesLater: 10, [a, b])], lineups: [lineup], matches: [town])
        let his = try #require(rows.first { $0.player == a.id })
        let expected = try days(1, match(start(a), a, .striker), a)
        same(his.plan, expected)
        same(his.known, expected)
        #expect(his.position == .striker)
    }

    @Test func aSubstituteHasNoPlanMatchButAKnownOne() throws {
        let rows = try rows([Made.snapshot(day: sat, [a, b]), Made.snapshot(day: sun, minutesLater: 10, [a, b])], lineups: [lineup], matches: [town])
        let his = try #require(rows.first { $0.player == b.id })
        same(his.plan, try days(1, start(b), b))
        same(his.known, try days(1, match(start(b), b, .midfielderCentral), b))
        #expect(his.plan != his.known)
    }

    @Test func aYouthMatchIsDaysOnlyInThePlanForecast() throws {
        let c = Made.player(3, squad: .u21, sharpness: 0.7)
        let youth = Match(squad: .u21, day: sat, opponent: "Made Up Reserves", players: [Appearance(name: "Player C", minutes: 90, position: .defenderCentral)])
        let rows = try rows([Made.snapshot(.u21, day: sat, [c]), Made.snapshot(.u21, day: sun, minutesLater: 10, [c])], matches: [youth])
        same(rows[0].plan, try days(1, start(c), c))
        same(rows[0].known, try days(1, match(start(c), c, .defenderCentral), c))
    }

    @Test func anAppearanceWithNoPositionHasNoKnownForecast() throws {
        let c = Made.player(3, squad: .u21)
        let youth = Match(squad: .u21, day: sat, opponent: "Made Up Reserves", players: [Appearance(name: "Player C", minutes: 90)])
        let rows = try rows([Made.snapshot(.u21, day: sat, [c]), Made.snapshot(.u21, day: sun, minutesLater: 10, [c])], matches: [youth])
        #expect(rows[0].known == nil)
        same(rows[0].plan, try days(1, start(c), c))
    }

    @Test func aMatchBetweenTwoRefreshesOfADayIsTheMatchAlone() throws {
        let rows = try rows([Made.snapshot(day: sat, order: 1, [a, b]), Made.snapshot(day: sat, order: 2, minutesLater: 120, [a, b])],
                            lineups: [lineup], matches: [town])
        same(rows[0].plan, try match(start(a), a, .striker))
    }

    @Test func theDayAfterAMatchDoesNotDecaySharpness() throws {
        let all = try rows([Made.snapshot(day: sat, order: 1, [a, b]), Made.snapshot(day: sat, order: 2, minutesLater: 120, [a, b]),
                            Made.snapshot(day: sun, minutesLater: 130, [a]), Made.snapshot(day: mon, minutesLater: 140, [a])],
                           lineups: [lineup], matches: [town])
        let rows = all.filter { $0.player == a.id }
        #expect(rows.map(\.kind) == [.match, .nightAfter, .day])
        // The night after, with the match known: he started the day having played, and the engine takes no sharpness off.
        same(rows[1].known, try days(1, start(a, daysSinceMatch: 0), a))
        #expect(rows[1].known?.sharpness == 0.8)
        // As the app plans: the refresh at full time took the match in, so the plan starts with no match played and
        // sharpness falls that night.
        same(rows[1].plan, try days(1, start(a), a))
        #expect(rows[1].plan.sharpness < 0.8)
        // The day after that sharpness falls in both.
        same(rows[2].known, try days(1, start(a, daysSinceMatch: 1), a))
        same(rows[2].plan, try days(1, start(a), a))
        #expect(rows[2].plan.sharpness < 0.8)
    }

    @Test func twoDaysWithAMatchBetweenWalkInOrder() throws {
        let midweek = ConfirmedLineup(fixture: FixtureID("midweek"), date: sun, starters: [.D_CL: a.id])
        let rows = try rows([Made.snapshot(day: sat, [a]), Made.snapshot(day: mon, minutesLater: 10, [a])], lineups: [midweek])
        #expect(rows.map(\.kind) == [.severalDays])   // the files hold no match, so the study knows of none
        same(rows[0].plan, try days(1, match(days(1, start(a), a), a, .defenderCentral), a))
        same(rows[0].known, try days(2, start(a), a))
    }

    @Test func aStartBeforeTheFirstReadingSetsTheDaysSinceAMatch() throws {
        // He started on the Saturday; the readings begin on the Sunday.
        let rows = try rows([Made.snapshot(day: sun, [a, b]), Made.snapshot(day: mon, minutesLater: 10, [a, b])], lineups: [lineup], matches: [town])
        same(rows[0].known, try days(1, start(a, daysSinceMatch: 1), a))
        same(rows[0].plan, try days(1, start(a), a))
        #expect(rows[0].kind == .day && rows[0].endDaysSinceMatch == 2)
    }
}
