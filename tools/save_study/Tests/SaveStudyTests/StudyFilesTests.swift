import Foundation
import Testing
import LineupEngine
@testable import SaveStudy

@Suite struct StudyFilesTests {
    private func loaded(schedules: String = "{}", matches: String = "[]", bands: String = "[]", events: String = "[]") throws -> StudyFiles {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        try Made.studyFiles(in: folder, schedules: schedules, matches: matches, bands: bands, events: events)
        return try StudyFiles.load(from: folder)
    }

    private func sentence(_ body: () throws -> StudyFiles) -> String? {
        do { _ = try body(); return nil } catch { return (error as? StudyError)?.description ?? "not a StudyError: \(error)" }
    }

    @Test func emptyListsAreAllowed() throws {
        let files = try loaded()
        #expect(files.schedules.isEmpty && files.matches.isEmpty && files.bands.isEmpty && files.events.isEmpty)
    }

    @Test func schedulesAreBySquadThenDay() throws {
        let files = try loaded(schedules: """
            {"u18": {"2030-01-27": [
                {"name": "Endurance", "group": "physical", "condition": "falls", "fatigue": "rises", "sharpness": "rises"},
                {"name": "Rest", "group": "rest"}]}}
            """)
        #expect(files.schedules == [.u18: [Made.day(27): [
            Session(name: "Endurance", group: "physical", condition: "falls", fatigue: "rises", sharpness: "rises"),
            Session(name: "Rest", group: "rest", condition: nil, fatigue: nil, sharpness: nil)]]])
    }

    @Test func matchesHoldMinutesAndAPositionWhereKnown() throws {
        let files = try loaded(matches: """
            [{"squad": "u21", "day": "2030-01-28", "opponent": "Made Up Reserves", "playedAfterOrder": 2,
              "players": [{"name": "Player C", "minutes": 90, "position": "D (C)"}, {"name": "Player D", "minutes": 25}]},
             {"squad": "firstTeam", "day": "2030-01-30", "opponent": "Made Up Town", "players": []}]
            """)
        #expect(files.matches == [
            Match(squad: .u21, day: Made.day(28), opponent: "Made Up Reserves", playedAfterOrder: 2, players: [
                Appearance(name: "Player C", minutes: 90, position: .defenderCentral),
                Appearance(name: "Player D", minutes: 25, position: nil)]),
            Match(squad: .firstTeam, day: Made.day(30), opponent: "Made Up Town", playedAfterOrder: nil, players: [])])
    }

    @Test func bandsAndEventsDecode() throws {
        let files = try loaded(
            bands: #"[{"squad": "firstTeam", "day": "2030-01-27", "order": 1, "bands": {"Player A": "excellent", "Player B": "veryPoor"}}]"#,
            events: """
                [{"name": "Player A", "kind": "injury", "from": "2030-01-28", "to": "2030-02-03", "cause": "training"},
                 {"name": "Player B", "kind": "holiday", "from": "2030-01-29", "to": "2030-02-01"}]
                """)
        #expect(files.bands == [BandSheet(squad: .firstTeam, day: Made.day(27), order: 1, bands: ["Player A": .excellent, "Player B": .veryPoor])])
        #expect(files.events == [
            Event(name: "Player A", kind: .injury, from: Made.day(28), to: Made.day(3, month: 2), cause: .training),
            Event(name: "Player B", kind: .holiday, from: Made.day(29), to: Made.day(1, month: 2), cause: nil)])
    }

    @Test func aMissingFileIsNamed() throws {
        for name in ["schedules.json", "matches.json", "bands.json", "events.json"] {
            let folder = try Made.folder()
            defer { try? FileManager.default.removeItem(at: folder) }
            try Made.studyFiles(in: folder)
            try FileManager.default.removeItem(at: folder.appendingPathComponent(name))
            #expect(sentence { try StudyFiles.load(from: folder) }?.contains(name) == true, "\(name)")
        }
    }

    @Test func aBandNotOneOfTheFiveIsAnError() {
        let said = sentence { try loaded(bands: #"[{"squad": "firstTeam", "day": "2030-01-27", "order": 1, "bands": {"Player A": "superb"}}]"#) }
        #expect(said?.contains("bands.json") == true)
    }

    @Test func aPositionNotTheGamesIsAnError() {
        let said = sentence { try loaded(matches: #"[{"squad": "u21", "day": "2030-01-28", "opponent": "X", "players": [{"name": "Player C", "minutes": 90, "position": "CB"}]}]"#) }
        #expect(said?.contains("matches.json") == true)
    }

    @Test func aDayThatIsNoDateIsAnError() {
        let said = sentence { try loaded(schedules: #"{"u18": {"2030-02-30": []}}"#) }
        #expect(said == "schedules.json: \"2030-02-30\" is not a day.")
        let squad = sentence { try loaded(schedules: #"{"reserves": {"2030-02-03": []}}"#) }
        #expect(squad == "schedules.json: \"reserves\" is not one of firstTeam, u21 and u18.")
    }

    @Test func anEventThatEndsBeforeItStartsIsAnError() {
        let said = sentence { try loaded(events: #"[{"name": "Player A", "kind": "rest", "from": "2030-02-03", "to": "2030-02-01"}]"#) }
        #expect(said == "events.json: Player A's rest ends before it starts.")
    }
}
