import Testing
import Foundation
@testable import LineupEngine

@Suite struct PlanInputsTests {
    @Test func aMarkIsStoredByItsWord() throws {
        let stored = String(decoding: try JSONEncoder().encode([SaleMark.toSell, .toLoanOut]), as: UTF8.self)
        #expect(stored == #"["toSell","toLoanOut"]"#)
    }

    @Test func anOldSettingsFileReadsWithTheOwnersTable() throws {
        let old = Data(#"{"trainingIntensity":"low","stability":0.3,"savingPlayers":2,"horizon":8,"development":1}"#.utf8)
        let read = try JSONDecoder().decode(PlanSettings.self, from: old)
        #expect(read.training == .standard)
        let written = String(decoding: try JSONEncoder().encode(read), as: UTF8.self)
        #expect(!written.contains("trainingIntensity"))
        #expect(written.contains("\"training\""))
    }

    @Test func aSettingsFileWithATableKeepsIt() throws {
        let table = TrainingTable([.veryPoor: .none, .poor: .half, .fair: .normal, .good: .normal, .excellent: .normal])
        let data = try JSONEncoder().encode(PlanSettings(training: table))
        #expect(try JSONDecoder().decode(PlanSettings.self, from: data).training == table)
    }

    @Test func standardSettingsHaveNoProblems() {
        let s = PlanSettings.standard
        #expect(s.problems().isEmpty)
        #expect(s.training == .standard)
        #expect(s.stability == 0.5)
        #expect(s.savingPlayers == 1)
        #expect(s.horizon == 5)
        #expect(s.development == 1)
        #expect(s == PlanSettings())
    }

    @Test func settingsOutOfRangeAreReported() {
        let s = PlanSettings(stability: 1.2, savingPlayers: -1, horizon: 0)
        let problems = s.problems()
        #expect(problems.count == 3)
        #expect(problems.contains("Stability must be between 0 and 1, but is 1.2"))
        #expect(problems.contains { $0.hasPrefix("Saving players") })
        #expect(problems.contains { $0.hasPrefix("Horizon") })
        #expect(PlanSettings(stability: 0).problems().isEmpty)
        #expect(PlanSettings(stability: 1).problems().isEmpty)
        #expect(PlanSettings(savingPlayers: 0).problems().isEmpty)
    }

    @Test func settingsThatAreNotFiniteAreReported() {
        for value in [Double.nan, .infinity, -.infinity] {
            #expect(PlanSettings(stability: value).problems() == ["Stability must be between 0 and 1, but is \(value)"])
        }
        #expect(PlanSettings(savingPlayers: .nan).problems() == ["Saving players must be between 0 and 10, but is nan"])
        #expect(PlanSettings(savingPlayers: .infinity).problems() == ["Saving players must be between 0 and 10, but is inf"])
    }

    @Test func developmentOutOfRangeIsReported() {
        #expect(PlanSettings(development: 1.5).problems() == ["Development must be between 0 and 1, but is 1.5"])
        #expect(PlanSettings(development: -0.1).problems() == ["Development must be between 0 and 1, but is -0.1"])
        #expect(PlanSettings(development: .nan).problems() == ["Development must be between 0 and 1, but is nan"])
        #expect(PlanSettings(development: 0).problems().isEmpty)
        #expect(PlanSettings(development: 1).problems().isEmpty)
        #expect(PlanSettings(development: 0.5).problems().isEmpty)
    }

    @Test func settingsSavedBeforeDevelopmentReadAsOne() throws {
        let old = Data(#"{"training":{"veryPoor":"none","poor":"none","fair":"none","good":"normal","excellent":"double"},"stability":0.3,"savingPlayers":2,"horizon":8}"#.utf8)
        let read = try JSONDecoder().decode(PlanSettings.self, from: old)
        #expect(read == PlanSettings(training: .standard, stability: 0.3, savingPlayers: 2, horizon: 8, development: 1))
        // Encoding writes the key, and it reads back as written.
        let written = try JSONEncoder().encode(PlanSettings(development: 0.4))
        let object = try #require(try JSONSerialization.jsonObject(with: written) as? [String: Any])
        #expect(object["development"] as? Double == 0.4)
        #expect(try JSONDecoder().decode(PlanSettings.self, from: written).development == 0.4)
        // Only development may be missing: any of the four older keys missing is still an error.
        for key in ["training", "stability", "savingPlayers", "horizon"] {
            var fields = try #require(try JSONSerialization.jsonObject(with: old) as? [String: Any])
            fields[key] = nil
            let data = try JSONSerialization.data(withJSONObject: fields)
            #expect(throws: DecodingError.self, "without \(key)") { try JSONDecoder().decode(PlanSettings.self, from: data) }
        }
    }

    @Test func savingPlayersIsAtMostTen() {
        #expect(PlanSettings(savingPlayers: 10).problems().isEmpty)
        #expect(PlanSettings(savingPlayers: 10.5).problems() == ["Saving players must be between 0 and 10, but is 10.5"])
        #expect(PlanSettings(savingPlayers: -1).problems() == ["Saving players must be between 0 and 10, but is -1.0"])
    }

    @Test func horizonIsAtMostTwenty() {
        #expect(PlanSettings(horizon: 20).problems().isEmpty)
        #expect(PlanSettings(horizon: 21).problems() == ["Horizon must be at most 20 fixtures, but is 21"])
        #expect(PlanSettings(horizon: 1).problems().isEmpty)
    }

    @Test func confirmedLineupAndRetrainingRoundTripThroughJSON() throws {
        let day = try #require(Day(iso: "2026-11-14"))
        let lineup = ConfirmedLineup(
            fixture: FixtureID("f1"), date: day,
            starters: [SlotID.allCases[0]: .fmrte(7), SlotID.allCases[1]: PlayerID(key: "some name")])
        let data = try JSONEncoder().encode(lineup)
        #expect(try JSONDecoder().decode(ConfirmedLineup.self, from: data) == lineup)
        let text = String(decoding: data, as: UTF8.self)
        #expect(text.contains(#""fmrte:7""#))
        #expect(!text.contains(#""key""#))
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let starters = try #require(object["starters"] as? [String: String])
        #expect(starters == [SlotID.allCases[0].rawValue: "fmrte:7", SlotID.allCases[1].rawValue: "some name"])

        let retraining = Retraining(player: .fmrte(9), position: Position.allCases[0], acceptedOn: day)
        let data2 = try JSONEncoder().encode(retraining)
        #expect(try JSONDecoder().decode(Retraining.self, from: data2) == retraining)

        let settings = PlanSettings(training: TrainingTable([.veryPoor: .none, .poor: .half, .fair: .half, .good: .normal, .excellent: .double]),
                                    stability: 0.3, savingPlayers: 2, horizon: 8, development: 0.6)
        let data3 = try JSONEncoder().encode(settings)
        #expect(try JSONDecoder().decode(PlanSettings.self, from: data3) == settings)
    }
}

@Suite struct FixtureCompetitionTests {
    @Test func aFixtureBuiltWithoutCompetitionOrOpponentStrengthHasNeither() throws {
        let f = Fixture(id: FixtureID("f"), date: Day(iso: "2026-11-14")!, opponent: "Rovers", importance: .medium,
                        tactic: try PlannerFixture.tactic())
        #expect(f.competition == nil)
        #expect(f.opponentStrength == nil)
    }
}

@Suite struct FixtureVenueTests {
    @Test func aFixtureBuiltWithoutAVenueHasNone() throws {
        let f = Fixture(id: FixtureID("f"), date: Day(iso: "2026-11-14")!, opponent: "Rovers", importance: .medium,
                        tactic: try PlannerFixture.tactic())
        #expect(f.venue == nil)
        let away = Fixture(id: FixtureID("f"), date: Day(iso: "2026-11-14")!, opponent: "Rovers", importance: .medium,
                           tactic: try PlannerFixture.tactic(), venue: .away)
        #expect(away.venue == .away)
    }

    @Test func aVenueIsHomeOrAwayByItsWrittenName() throws {
        #expect(Venue.allCases == [.home, .away])
        #expect(try JSONDecoder().decode([Venue].self, from: Data(#"["home","away"]"#.utf8)) == [.home, .away])
        #expect(throws: DecodingError.self) { try JSONDecoder().decode([Venue].self, from: Data(#"["neutral"]"#.utf8)) }
    }
}
