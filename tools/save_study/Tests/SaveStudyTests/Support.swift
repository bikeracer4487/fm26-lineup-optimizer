import Foundation
import LineupEngine
@testable import SaveStudy

/// Made-up players and files: nothing here is from a real save.
enum Made {
    /// "Player A" for 1, "Player B" for 2, keyed `test:1`, `test:2`, with every attribute at 10 unless set.
    static func player(_ number: Int, squad: Squad = .firstTeam, condition: Double = 1, sharpness: Double = 1,
                       jadedness: Int = 0, age: Int = 25, naturalFitness: Int = 10, stamina: Int = 10,
                       injuryProneness: Int = 10, injured: Bool = false, name: String? = nil,
                       loanedTo: String? = nil) -> Player {
        var attributes = Dictionary(uniqueKeysWithValues: Attribute.allCases.map { ($0, 10) })
        attributes[.naturalFitness] = naturalFitness
        attributes[.stamina] = stamina
        attributes[.injuryProneness] = injuryProneness
        let letter = String(UnicodeScalar(UInt8(64 + number)))
        return Player(
            id: PlayerID(key: "test:\(number)"), name: name ?? "Player \(letter)", squad: squad, age: age, positionsText: "",
            currentAbility: 100, potentialAbility: 120, attributes: attributes,
            familiarity: Dictionary(uniqueKeysWithValues: Position.allCases.map { ($0, 1) }),
            condition: condition, sharpness: sharpness, jadedness: jadedness, isInjured: injured, isBanned: false,
            club: "Made Up FC", loanedTo: loanedTo, contractType: .fullTime, monthsLeft: 12, wagePerWeek: 500, askingPrice: nil,
            nationalities: [], extras: ["Morale": "15"])
    }

    static func day(_ day: Int, month: Int = 1) -> Day { Day(year: 2030, month: month, day: day)! }

    static let clock = Date(timeIntervalSince1970: 1_800_000_000)

    static func snapshot(_ squad: Squad = .firstTeam, day: Day, order: Int = 1, includes: [String] = [],
                         minutesLater: Double = 0, _ players: [Player]) -> SquadSnapshot {
        SquadSnapshot(squad: squad, day: day, order: order, takenAt: clock.addingTimeInterval(minutesLater * 60),
                      includes: includes.map { FixtureID($0) }, players: players)
    }

    /// A new temporary folder, removed by the caller.
    static func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("save-study-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func write(_ text: String, _ name: String, in folder: URL) throws {
        try Data(text.utf8).write(to: folder.appendingPathComponent(name))
    }

    /// The four files, each an empty list unless given.
    static func studyFiles(in folder: URL, schedules: String = "{}", matches: String = "[]", bands: String = "[]",
                           events: String = "[]") throws {
        try write(schedules, "schedules.json", in: folder)
        try write(matches, "matches.json", in: folder)
        try write(bands, "bands.json", in: folder)
        try write(events, "events.json", in: folder)
    }

    /// The app's `squad.json`, as far as `backfill` reads it.
    static func squadFile(current: [Squad: [Player]], previous: [Squad: [Player]], in folder: URL) throws -> URL {
        struct File: Encodable {
            struct Value: Encodable {
                struct Book: Encodable { var current: [Squad: [Player]]; var previous: [Squad: [Player]] }
                var book: Book
            }
            var version = 1
            var value: Value
        }
        let url = folder.appendingPathComponent("squad.json")
        try JSONEncoder().encode(File(value: .init(book: .init(current: current, previous: previous)))).write(to: url)
        return url
    }
}
