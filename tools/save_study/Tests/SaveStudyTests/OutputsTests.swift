import Foundation
import Testing
import LineupEngine
@testable import SaveStudy

@Suite struct OutputsTests {
    @Test func theBandLinesInWords() {
        let lines = BandLines(lowestOf: [.veryPoor: 0, .good: 0.795, .excellent: 0.9])
        #expect(bandsText(lines) == """
            Very poor starts at 0.0% condition.
            Poor: no line; it or the band below it was not seen.
            Fair: no line; it or the band below it was not seen.
            Good starts at 79.5% condition.
            Excellent starts at 90.0% condition.

            """)
        #expect(bandsText(BandLines(lowestOf: [:])) == "No bands were read, so no player's band or training intensity is known.\n")
    }

    @Test func theInjuriesListedAndCounted() {
        let events = [
            Event(name: "Player B", kind: .injury, from: Made.day(30), to: Made.day(3, month: 2), cause: .match),
            Event(name: "Player A", kind: .injury, from: Made.day(28), to: Made.day(28), cause: .training),
            Event(name: "Player C", kind: .injury, from: Made.day(29), to: Made.day(31)),
            Event(name: "Player D", kind: .holiday, from: Made.day(29), to: Made.day(31)),
        ]
        #expect(injuriesText(events) == """
            Player A: Mon 28 Jan, in training.
            Player C: Tue 29 Jan to Thu 31 Jan, cause not given.
            Player B: Wed 30 Jan to Sun 3 Feb, in a match.
            3 injuries: 1 in training, 1 in a match, 1 with no cause given. Too few for a rate.

            """)
        #expect(injuriesText([]) == "No injuries are in events.json.\n")
    }

    @Test func theIntensityIsReadFromTheAppsSettings() throws {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        try Made.write(#"{"version":1,"value":{"clubName":"Made Up FC","plan":{"trainingIntensity":"high","horizon":5}}}"#, "settings.json", in: folder)
        // A settings file from before the training table reads as the owner's table, as the app reads it.
        #expect(try loadTraining(from: folder) == .standard)
        #expect(try loadClub(from: folder) == "Made Up FC")
        try Made.write(#"{"version":1,"value":{"plan":{"training":{"veryPoor":"none","poor":"half","fair":"half","good":"normal","excellent":"normal"}}}}"#,
                       "settings.json", in: folder)
        #expect(try loadTraining(from: folder)[.excellent] == .normal)
        try Made.write(#"{"version":1,"value":{"plan":{"training":{"veryPoor":"none"}}}}"#, "settings.json", in: folder)
        #expect(throws: StudyError.self) { try loadTraining(from: folder) }
        try Made.write(#"{"version":1,"value":{"plan":{}}}"#, "settings.json", in: folder)
        #expect(throws: StudyError.self) { try loadTraining(from: folder) }
        #expect(try loadClub(from: folder) == nil)
    }
}
