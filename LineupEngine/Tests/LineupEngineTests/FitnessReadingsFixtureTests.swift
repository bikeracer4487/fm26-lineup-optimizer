import Foundation
import Testing
@testable import LineupEngine

/// The command line's saved readings and longer history (`plans/sample-fitness-readings.json`,
/// `plans/sample-history-with-readings.json`) must keep measuring what the commands in CLAUDE.md show.
@Suite struct FitnessReadingsFixtureTests {
    private let asOf = Day(iso: "2026-11-13")!

    private func book() throws -> SquadBook {
        var book = SquadBook()
        book.apply(try Importer.importPlayers(clipboard: Fixtures.text("captures/first-team.tsv"),
                                              fmrteConfig: Fixtures.data("captures/first-team.grids.json"),
                                              squad: .firstTeam), to: .firstTeam)
        return book
    }

    private func history() throws -> [ConfirmedLineup] {
        try JSONDecoder().decode([ConfirmedLineup].self, from: Fixtures.data("plans/sample-history-with-readings.json"))
    }

    private func measured(_ book: SquadBook) throws -> FitnessTrends {
        let readings = try JSONDecoder().decode([String: [FitnessReading]].self,
                                                from: Fixtures.data("plans/sample-fitness-readings.json"))
        return FitnessTrend.rates(
            readings: Dictionary(readings.map { (PlayerID(key: $0.key), $0.value) }, uniquingKeysWith: { first, _ in first }),
            confirmed: try history(),
            squads: Dictionary(book.allPlayers.map { ($0.id, $0.squad) }, uniquingKeysWith: { first, _ in first }),
            asOf: asOf, measureFrom: nil, parameters: .fm27)
    }

    @Test func theReadingsMeasureADriftAGainAndAnOwnGain() throws {
        let trends = try measured(book())
        #expect(try #require(trends.squadDrift[.firstTeam]).value < 0)
        #expect(trends.clubGain != nil)
        #expect(trends.players.values.contains { player in
            if case .own? = player.gain?.source { true } else { false }
        })
        #expect(trends.measuredFrom != nil)
    }

    @Test func theLastReadingIsThePaste() throws {
        let book = try book()
        let readings = try JSONDecoder().decode([String: [FitnessReading]].self,
                                                from: Fixtures.data("plans/sample-fitness-readings.json"))
        for player in book.allPlayers {
            let last = try #require(readings[player.id.key]?.last)
            #expect(last.day == asOf)
            #expect(last.jadedness == player.jadedness)
            #expect(abs(last.condition - player.condition) < 1e-9)
            #expect(abs(last.sharpness - player.sharpness) < 1e-9)
            #expect(last.isInjured == player.isInjured)
        }
    }

    @Test func aRegularStarterIsWatchedAsOnCourseFromHisPastedJadedness() throws {
        let book = try book()
        let advice = try Rest.advice(players: book.allPlayers, ownClub: book.ownClub(override: "Oxford City"),
                                     history: StartHistory(history()), asOf: asOf, training: .standard,
                                     trends: measured(book), parameters: .fm27)
        let tetek = try #require(advice.first { $0.name == "Dejan Tetek" })
        #expect(tetek.level == .watch)
        let passes = try #require(tetek.trend.passesOn)
        #expect(asOf.days(to: passes) <= 42)
    }
    // MARK: ability in a reading

    private func todaysShape() -> Data {
        Data(#"{"day": "2026-11-13", "jadedness": 120, "condition": 0.9, "sharpness": 0.8, "isInjured": false, "includes": ["a"]}"#.utf8)
    }

    @Test func aReadingWithoutAbilityDecodesAsNotKnown() throws {
        let reading = try JSONDecoder().decode(FitnessReading.self, from: todaysShape())
        #expect(reading.currentAbility == nil)
        #expect(reading.potentialAbility == nil)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let text = String(decoding: try encoder.encode(reading), as: UTF8.self)
        #expect(!text.contains("currentAbility"))
        #expect(!text.contains("potentialAbility"))
        #expect(try JSONDecoder().decode(FitnessReading.self, from: encoder.encode(reading)) == reading)
    }

    @Test func aReadingKeepsAbilityThroughCoding() throws {
        let day = Day(iso: "2026-11-13")!
        let reading = FitnessReading(day: day, jadedness: 5, condition: 0.9, sharpness: 0.8, isInjured: false,
                                     includes: [], currentAbility: 101, potentialAbility: 140)
        let back = try JSONDecoder().decode(FitnessReading.self, from: JSONEncoder().encode(reading))
        #expect(back == reading)
        #expect(back.currentAbility == 101)
        #expect(back.potentialAbility == 140)
        // The later reading of a day keeps its own ability, not the earlier one's.
        let earlier = FitnessReading(day: day, jadedness: 1, condition: 1, sharpness: 1, isInjured: false,
                                     includes: [FixtureID("x")], currentAbility: 90, potentialAbility: 120)
        #expect(reading.replacing(earlier).currentAbility == 101)
        #expect(reading.replacing(earlier).includes == [FixtureID("x")])
    }

    @Test func aMissingRequiredKeyIsStillAnError() {
        let json = #"{"day": "2026-11-13", "jadedness": 120, "condition": 0.9, "sharpness": 0.8, "isInjured": false}"#
        #expect(throws: (any Error).self) { try JSONDecoder().decode(FitnessReading.self, from: Data(json.utf8)) }
    }

    @Test func growthRulesRowsEachSumToOneHundred() {
        let rules = EngineParameters.fm27.growthRules.value
        #expect(rules.tierChances.count == 20)
        for row in rules.tierChances { #expect(row.count == 5 && row.reduce(0, +) == 100) }
        #expect(rules.tierChances[12] == [2, 5, 55, 30, 8])
        #expect(rules.caps == [0.70, 0.75, 0.85, 0.95, 1.00])
        #expect(FitnessModel.problems(in: .fm27).isEmpty)
    }

    @Test func aCaptaincyLeadershipOutsideOneToTwentyIsReported() {
        for bad in [0, 21] {
            var parameters = EngineParameters.fm27
            var rules = parameters.growthRules.value
            rules.captaincyLeadership = bad
            parameters.growthRules = Parameter(rules, .derived, source: "a test")
            #expect(FitnessModel.problems(in: parameters).filter { $0.contains("captaincyLeadership") }.count == 1)
        }
        #expect(FitnessModel.problems(in: .fm27).isEmpty)
    }

    @Test func growthRulesThatCannotBeUsedAreReported() {
        var parameters = EngineParameters.fm27
        var rules = parameters.growthRules.value
        rules.tierChances[0] = [30, 60, 5, 5, 1]
        rules.caps = [0.9, 0.8, 0.85, 0.95, 1.0]
        rules.abilityKeptDays = 0
        parameters.growthRules = Parameter(rules, .derived, source: "a test")
        let problems = FitnessModel.problems(in: parameters).filter { $0.contains("growthRules") }
        #expect(problems.count == 3)
    }
}
