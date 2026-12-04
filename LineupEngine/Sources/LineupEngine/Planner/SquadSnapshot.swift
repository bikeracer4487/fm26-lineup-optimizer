import Foundation

/// One squad as one import read it, whole: every player with his attributes, position ratings and FMRTE's extra
/// columns, on the game's day, in its order among that day's imports of the squad. The app writes one to a file of its
/// own at every import and never reads it; `tools/save_study` reads them to measure what the days between matches do.
public struct SquadSnapshot: Equatable, Codable, Sendable {
    public static let currentVersion = 1

    public var version: Int
    public var squad: Squad
    public var day: Day
    /// 1 for the day's first import of this squad, 2 for its second (at full time of a match, say).
    public var order: Int
    /// When it was taken by the Mac's clock, which tells two of one day apart and shows a date that was not moved on.
    public var takenAt: Date
    /// The fixtures of the confirmed lineups that awaited the squad's import when this was taken, as
    /// `FitnessReading.includes`.
    public var includes: [FixtureID]
    public var players: [Player]

    public init(squad: Squad, day: Day, order: Int, takenAt: Date, includes: [FixtureID], players: [Player]) {
        version = Self.currentVersion
        self.squad = squad; self.day = day; self.order = order; self.takenAt = takenAt
        self.includes = includes; self.players = players
    }

    /// The file a snapshot is kept in: "2030-01-26-firstTeam-2.json".
    public static func fileName(day: Day, squad: Squad, order: Int) -> String {
        "\(day.iso)-\(squad.rawValue)-\(order).json"
    }

    /// Sorted keys on one line, with the clock time as ISO 8601.
    public static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    public static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
