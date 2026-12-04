import Foundation
import LineupEngine

/// Why the tool stopped, as one plain sentence naming the file and the player or day.
public struct StudyError: Error, Equatable, CustomStringConvertible, Sendable {
    public let description: String
    public init(_ description: String) { self.description = description }
}

/// The five condition bands the game shows as hearts, lowest first, which the owner's intensity rule is set by.
public enum Band: String, Codable, CaseIterable, Sendable {
    case veryPoor, poor, fair, good, excellent
}

/// One training session of a squad's day: its name and group as the game gives them, and what the game says it does
/// to condition, fatigue and sharpness where the calendar shows it.
public struct Session: Codable, Equatable, Sendable {
    public var name: String
    public var group: String
    public var condition: String?
    public var fatigue: String?
    public var sharpness: String?

    public init(name: String, group: String, condition: String? = nil, fatigue: String? = nil, sharpness: String? = nil) {
        self.name = name; self.group = group; self.condition = condition; self.fatigue = fatigue; self.sharpness = sharpness
    }
}

/// `schedules.json`: each squad's sessions for each day.
public typealias Schedules = [Squad: [Day: [Session]]]

/// One player's part in a match: his minutes, and his position where the screenshot showed it.
public struct Appearance: Codable, Equatable, Sendable {
    public var name: String
    public var minutes: Int
    public var position: Position?

    public init(name: String, minutes: Int, position: Position? = nil) {
        self.name = name; self.minutes = minutes; self.position = position
    }
}

/// One match of one squad. `matches.json` is a list of them.
public struct Match: Codable, Equatable, Sendable {
    public var squad: Squad
    public var day: Day
    public var opponent: String
    /// The order of the day's last snapshot taken before the match was played. Nil means 1 for the first team (played
    /// between the morning's refresh and full time's) and the day's last order for the others (played after every
    /// refresh of the day), until `check`'s figures show otherwise.
    public var playedAfterOrder: Int?
    public var players: [Appearance]

    public init(squad: Squad, day: Day, opponent: String, playedAfterOrder: Int? = nil, players: [Appearance]) {
        self.squad = squad; self.day = day; self.opponent = opponent; self.playedAfterOrder = playedAfterOrder
        self.players = players
    }
}

/// The band the game showed for each player named, at one snapshot. `bands.json` is a list of them.
public struct BandSheet: Codable, Equatable, Sendable {
    public var squad: Squad
    public var day: Day
    public var order: Int
    public var bands: [String: Band]

    public init(squad: Squad, day: Day, order: Int, bands: [String: Band]) {
        self.squad = squad; self.day = day; self.order = order; self.bands = bands
    }
}

/// A holiday, a rest given by hand or an injury, over the days it lasted. `events.json` is a list of them.
public struct Event: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case holiday, rest, injury }
    public enum Cause: String, Codable, Sendable { case training, match }

    public var name: String
    public var kind: Kind
    public var from: Day
    public var to: Day
    public var cause: Cause?

    public init(name: String, kind: Kind, from: Day, to: Day, cause: Cause? = nil) {
        self.name = name; self.kind = kind; self.from = from; self.to = to; self.cause = cause
    }
}

/// The study's four hand-written files, read from one folder. Each must be there; an empty list is allowed.
public struct StudyFiles: Equatable, Sendable {
    public var schedules: Schedules
    public var matches: [Match]
    public var bands: [BandSheet]
    public var events: [Event]

    public init(schedules: Schedules = [:], matches: [Match] = [], bands: [BandSheet] = [], events: [Event] = []) {
        self.schedules = schedules; self.matches = matches; self.bands = bands; self.events = events
    }

    public static func load(from directory: URL) throws -> StudyFiles {
        let schedules = try schedules(try read("schedules.json", in: directory))
        let matches: [Match] = try read("matches.json", in: directory)
        for match in matches {
            for appearance in match.players where appearance.minutes < 0 {
                throw StudyError("matches.json: \(appearance.name)'s minutes, \(appearance.minutes), are below 0.")
            }
        }
        let bands: [BandSheet] = try read("bands.json", in: directory)
        let events: [Event] = try read("events.json", in: directory)
        for event in events where event.to < event.from {
            throw StudyError("events.json: \(event.name)'s \(event.kind.rawValue) ends before it starts.")
        }
        return StudyFiles(schedules: schedules, matches: matches, bands: bands, events: events)
    }

    /// The days are JSON keys, which the engine's `Day` is not, so they are read as text and turned into days here.
    private static func schedules(_ raw: [String: [String: [Session]]]) throws -> Schedules {
        var schedules: Schedules = [:]
        for (squadName, days) in raw {
            guard let squad = Squad(rawValue: squadName) else {
                throw StudyError("schedules.json: \"\(squadName)\" is not one of firstTeam, u21 and u18.")
            }
            var byDay: [Day: [Session]] = [:]
            for (dayText, sessions) in days {
                guard let day = Day(iso: dayText) else { throw StudyError("schedules.json: \"\(dayText)\" is not a day.") }
                byDay[day] = sessions
            }
            schedules[squad] = byDay
        }
        return schedules
    }

    private static func read<Value: Decodable>(_ name: String, in directory: URL) throws -> Value {
        let url = directory.appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else {
            throw StudyError("\(name) is missing from \(directory.path).")
        }
        do {
            return try JSONDecoder().decode(Value.self, from: data)
        } catch {
            throw StudyError("\(name) could not be read: \(plain(error))")
        }
    }
}

/// A decoding failure in plain words: where in the file, and what was wrong there.
func plain(_ error: any Error) -> String {
    func place(_ context: DecodingError.Context) -> String {
        let path = context.codingPath.map { $0.intValue.map { "item \($0 + 1)" } ?? "\"\($0.stringValue)\"" }.joined(separator: ", ")
        return path.isEmpty ? context.debugDescription : "at \(path): \(context.debugDescription)"
    }
    guard let decoding = error as? DecodingError else { return error.localizedDescription }
    switch decoding {
    case .keyNotFound(let key, let context): return "\"\(key.stringValue)\" is missing (\(place(context)))"
    case .typeMismatch(_, let context), .valueNotFound(_, let context), .dataCorrupted(let context): return place(context)
    @unknown default: return "\(decoding)"
    }
}
