import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

@Suite struct FitnessStateTests {
    private let alice = PlayerID.fmrte(1)
    private let bob = PlayerID.fmrte(2)
    private let day = Day(year: 2026, month: 11, day: 13)!
    private let kept = 120

    private func player(_ id: PlayerID, jadedness: Int, squad: Squad = .firstTeam, injured: Bool = false) -> Player {
        Player(id: id, name: "P\(id.key)", squad: squad, age: 24, positionsText: "D C", currentAbility: 100,
               potentialAbility: 120, attributes: [:], familiarity: [:], condition: 0.9, sharpness: 0.8,
               jadedness: jadedness, isInjured: injured, isBanned: false, club: nil, loanedTo: nil,
               contractType: .fullTime, monthsLeft: 10, wagePerWeek: 1, askingPrice: nil, nationalities: [],
               extras: [:])
    }

    private let longKept = 400

    private func player(_ id: PlayerID, jadedness: Int, ability: Int?) -> Player {
        var p = player(id, jadedness: jadedness)
        if let ability { p.currentAbility = ability }
        return p
    }

    @Test func aReadingIsKeptForEachPlayerWithTheFixturesGiven() throws {
        var state = FitnessState()
        state.record([player(alice, jadedness: 120), player(bob, jadedness: -40, injured: true)], on: day,
                     including: [FixtureID("b"), FixtureID("a")], keptDays: kept, abilityKeptDays: kept)
        let a = try #require(state.readings[alice])
        let b = try #require(state.readings[bob])
        #expect(a == [FitnessReading(day: day, jadedness: 120, condition: 0.9, sharpness: 0.8, isInjured: false,
                                     includes: [FixtureID("a"), FixtureID("b")], currentAbility: 100,
                                     potentialAbility: 120)])
        #expect(b.count == 1)
        #expect(b.first?.jadedness == -40)
        #expect(b.first?.isInjured == true)
        #expect(b.first?.includes == [FixtureID("a"), FixtureID("b")])
        #expect(state.measureFrom == nil)
    }

    @Test func aSecondImportTheSameDayReplacesTheReadingAndKeepsBothSetsOfFixtures() throws {
        var state = FitnessState()
        state.record([player(alice, jadedness: 120)], on: day, including: [FixtureID("a")], keptDays: kept, abilityKeptDays: kept)
        state.record([player(alice, jadedness: 150)], on: day, including: [FixtureID("b")], keptDays: kept, abilityKeptDays: kept)
        let readings = try #require(state.readings[alice])
        #expect(readings.count == 1)
        #expect(readings.first?.jadedness == 150)
        #expect(readings.first?.includes == [FixtureID("a"), FixtureID("b")])
    }

    @Test func aReadingOnAnotherDayKeepsTheEarlierOne() throws {
        var state = FitnessState()
        state.record([player(alice, jadedness: 120)], on: day, including: [FixtureID("a")], keptDays: kept, abilityKeptDays: kept)
        state.record([player(alice, jadedness: 150)], on: day.adding(days: 1), including: [], keptDays: kept, abilityKeptDays: kept)
        let readings = try #require(state.readings[alice])
        #expect(readings.map(\.jadedness) == [120, 150])
        #expect(readings.map(\.includes) == [[FixtureID("a")], []])
    }

    @Test func readingsOlderThanTheDaysKeptAreDropped() throws {
        var state = FitnessState()
        state.record([player(alice, jadedness: 1)], on: day.adding(days: -121), including: [], keptDays: kept, abilityKeptDays: kept)
        state.record([player(alice, jadedness: 2)], on: day.adding(days: -120), including: [], keptDays: kept, abilityKeptDays: kept)
        // Bob's only reading is too old; he is not among the players recorded below.
        state.record([player(bob, jadedness: 3)], on: day.adding(days: -125), including: [], keptDays: kept, abilityKeptDays: kept)
        #expect(state.readings[bob] != nil)
        state.record([player(alice, jadedness: 4)], on: day, including: [], keptDays: kept, abilityKeptDays: kept)
        #expect(try #require(state.readings[alice]).map(\.jadedness) == [2, 4])
        #expect(state.readings[bob] == nil)
        #expect(state.readings.keys.sorted { $0.key < $1.key } == [alice])
    }

    @Test func aPlayerAmongThoseRecordedWhoseOtherReadingsAreTooOldKeepsOnlyTheNewOne() throws {
        var state = FitnessState()
        state.record([player(alice, jadedness: 1)], on: day.adding(days: -200), including: [], keptDays: kept, abilityKeptDays: kept)
        state.record([player(alice, jadedness: 4)], on: day, including: [], keptDays: kept, abilityKeptDays: kept)
        #expect(try #require(state.readings[alice]).map(\.jadedness) == [4])
    }

    @Test func aPlayerImportedInTwoSquadsOnOneDayHasOneReading() throws {
        var state = FitnessState()
        state.record([player(alice, jadedness: 100, squad: .firstTeam)], on: day, including: [FixtureID("a")],
                     keptDays: kept, abilityKeptDays: kept)
        state.record([player(alice, jadedness: 110, squad: .u21)], on: day, including: [FixtureID("b")],
                     keptDays: kept, abilityKeptDays: kept)
        let readings = try #require(state.readings[alice])
        #expect(readings.count == 1)
        #expect(readings.first?.jadedness == 110)
        #expect(readings.first?.includes == [FixtureID("a"), FixtureID("b")])

        // Twice in one paste is one reading too.
        var once = FitnessState()
        once.record([player(alice, jadedness: 100), player(alice, jadedness: 110)], on: day, including: [],
                    keptDays: kept, abilityKeptDays: kept)
        #expect(once.readings[alice]?.count == 1)
    }

    @Test func aRecordOnAnEarlierDayDropsTheLaterReading() {
        var state = FitnessState()
        let tenth = Day(year: 2026, month: 11, day: 10)!, third = Day(year: 2026, month: 11, day: 3)!
        state.record([player(alice, jadedness: 10)], on: tenth, including: [], keptDays: kept, abilityKeptDays: kept)
        state.record([player(alice, jadedness: 3)], on: third, including: [], keptDays: kept, abilityKeptDays: kept)
        #expect(state.readings[alice]?.map(\.day) == [third])
    }

    @Test func aRecordDropsThatPlayersReadingsFromAnAbandonedTimelineAndNoOneElses() throws {
        var state = FitnessState()
        let on = { (n: Int) in Day(year: 2026, month: 11, day: n)! }
        for n in [3, 10, 17] {
            state.record([player(alice, jadedness: n), player(bob, jadedness: 100 + n)], on: on(n), including: [],
                         keptDays: kept, abilityKeptDays: kept)
        }
        // The date moved back to the 5th and only Alice's squad imported: her readings after it are from a timeline
        // the game no longer has.
        state.record([player(alice, jadedness: 5)], on: on(5), including: [], keptDays: kept, abilityKeptDays: kept)
        #expect(try #require(state.readings[alice]).map(\.day) == [on(3), on(5)])
        #expect(try #require(state.readings[alice]).map(\.jadedness) == [3, 5])
        // Bob was not recorded: his later readings stay.
        #expect(try #require(state.readings[bob]).map(\.day) == [on(3), on(10), on(17)])
        // A reading on the day itself is still replaced, keeping both sets of fixtures.
        state.record([player(alice, jadedness: 50)], on: on(5), including: [FixtureID("a")], keptDays: kept, abilityKeptDays: kept)
        state.record([player(alice, jadedness: 55)], on: on(5), including: [FixtureID("b")], keptDays: kept, abilityKeptDays: kept)
        #expect(try #require(state.readings[alice]).map(\.jadedness) == [3, 55])
        #expect(state.readings[alice]?.last?.includes == [FixtureID("a"), FixtureID("b")])
    }

    @Test func theStateRoundTripsThroughJSON() throws {
        var state = FitnessState()
        state.record([player(alice, jadedness: 10), player(bob, jadedness: 20)], on: day,
                     including: [FixtureID("a")], keptDays: kept, abilityKeptDays: kept)
        state.measureFrom = day.adding(days: -3)
        let data = try JSONEncoder().encode(state)
        #expect(try JSONDecoder().decode(FitnessState.self, from: data) == state)

        var unset = FitnessState()
        unset.record([player(alice, jadedness: 10)], on: day, including: [], keptDays: kept, abilityKeptDays: kept)
        #expect(try JSONDecoder().decode(FitnessState.self, from: JSONEncoder().encode(unset)) == unset)
    }

    @Test func JSONWithNoMeasureFromDecodes() throws {
        let json = #"{"readings": {}}"#
        let state = try JSONDecoder().decode(FitnessState.self, from: Data(json.utf8))
        #expect(state == FitnessState())
        #expect(state.measureFrom == nil)
    }

    @Test func theSameReadingsRecordedInAnotherOrderWriteTheSameBytes() throws {
        func bytes(_ players: [Player]) throws -> Data {
            var state = FitnessState()
            state.record(players, on: day, including: [FixtureID("b"), FixtureID("a")], keptDays: kept, abilityKeptDays: kept)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
            return try encoder.encode(state)
        }
        let players = (1...12).map { player(.fmrte($0), jadedness: $0) }
        let forward = try bytes(players)
        #expect(forward == (try bytes(players.reversed())))
        let text = String(decoding: forward, as: UTF8.self)
        #expect(text.contains(#""fmrte:1""#))
    }
    // MARK: ability kept longer

    private func record(_ state: inout FitnessState, _ id: PlayerID, on day: Day, jadedness: Int = 1) {
        state.record([player(id, jadedness: jadedness)], on: day, including: [], keptDays: kept, abilityKeptDays: longKept)
    }

    @Test func readingsPastTheTrendWindowAreThinnedToOneAMonth() throws {
        var state = FitnessState()
        for d in [1, 10, 20] { record(&state, alice, on: Day(year: 2026, month: 8, day: d)!, jadedness: d) }
        record(&state, alice, on: Day(year: 2027, month: 1, day: 1)!)
        let days = try #require(state.readings[alice]).map(\.day)
        #expect(days == [Day(year: 2026, month: 8, day: 1)!, Day(year: 2027, month: 1, day: 1)!])
    }

    @Test func thinningIsTheSameWhenAnImportIsRepeatedOrMovedBack() throws {
        let dates = [Day(year: 2026, month: 8, day: 1)!, Day(year: 2026, month: 8, day: 10)!,
                     Day(year: 2026, month: 8, day: 20)!, Day(year: 2026, month: 9, day: 5)!,
                     Day(year: 2027, month: 1, day: 1)!]
        var state = FitnessState()
        for d in dates { record(&state, alice, on: d) }
        #expect(try #require(state.readings[alice]).map(\.day) == [dates[0], dates[3], dates[4]])
        // The same import again changes nothing.
        var again = state
        record(&again, alice, on: dates[4])
        #expect(again == state)
        // An import dated earlier than the last drops what came after it, then thins what is left.
        record(&state, alice, on: Day(year: 2026, month: 12, day: 20)!)
        #expect(try #require(state.readings[alice]).map(\.day)
                == [dates[0], dates[3], Day(year: 2026, month: 12, day: 20)!])
    }

    @Test func readingsPastFourHundredDaysAreDropped() throws {
        var state = FitnessState()
        record(&state, alice, on: day.adding(days: -401))
        record(&state, alice, on: day.adding(days: -400))
        record(&state, alice, on: day)
        #expect(try #require(state.readings[alice]).map(\.day) == [day.adding(days: -400), day])
    }

    @Test func aReadingWithNoAbilityIsNotKeptPastTheTrendWindow() throws {
        var state = FitnessState()
        let old = day.adding(days: -200)
        state.readings[alice] = [FitnessReading(day: old, jadedness: 1, condition: 1, sharpness: 1, isInjured: false,
                                                includes: [])]
        record(&state, alice, on: day)
        #expect(try #require(state.readings[alice]).map(\.day) == [day])
        // The same reading holding an ability is kept.
        state.readings[alice] = [FitnessReading(day: old, jadedness: 1, condition: 1, sharpness: 1, isInjured: false,
                                                includes: [], currentAbility: 100, potentialAbility: 120)]
        record(&state, alice, on: day)
        #expect(try #require(state.readings[alice]).map(\.day) == [old, day])
    }

    @Test func theTrendWindowIsUnchanged() throws {
        var state = FitnessState()
        let days = [-120, -119, -118, -100, -64, -63, -62, -1, 0].map { day.adding(days: $0) }
        for d in days { record(&state, alice, on: d) }
        #expect(try #require(state.readings[alice]).map(\.day) == days)
    }

    @Test func aReadingKeepsTheAbilityOfThePlayerWhenTaken() throws {
        var state = FitnessState()
        state.record([player(alice, jadedness: 1, ability: 87)], on: day, including: [], keptDays: kept,
                     abilityKeptDays: longKept)
        #expect(state.readings[alice]?.first?.currentAbility == 87)
        #expect(state.readings[alice]?.first?.potentialAbility == 120)
    }

    @Test func aFileSavedBeforeThisChangeLoadsWhole() throws {
        let json = """
        {"measureFrom": "2026-11-01", "readings": {
          "fmrte:1": [{"day": "2026-11-01", "jadedness": 100, "condition": 0.9, "sharpness": 0.8, "isInjured": false, "includes": []},
                      {"day": "2026-11-08", "jadedness": 140, "condition": 0.8, "sharpness": 0.9, "isInjured": true, "includes": ["a"]}],
          "fmrte:2": [{"day": "2026-11-08", "jadedness": -5, "condition": 1, "sharpness": 1, "isInjured": false, "includes": []}]}}
        """
        let state = try JSONDecoder().decode(FitnessState.self, from: Data(json.utf8))
        #expect(state.readings.count == 2)
        #expect(try #require(state.readings[alice]).map(\.jadedness) == [100, 140])
        #expect(try #require(state.readings[bob]).count == 1)
        #expect(state.readings.values.flatMap { $0 }.allSatisfy { $0.currentAbility == nil && $0.potentialAbility == nil })
    }
}
