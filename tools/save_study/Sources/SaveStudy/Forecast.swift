import Foundation
import LineupEngine

/// What the engine expects a player's fitness to be at the later of two readings, from the earlier.
public struct Forecast: Equatable, Sendable {
    public var condition: Double
    public var sharpness: Double
    public var jadedness: Double

    public init(condition: Double, sharpness: Double, jadedness: Double) {
        self.condition = condition; self.sharpness = sharpness; self.jadedness = jadedness
    }
}

/// One reading of one player: where and when a snapshot held him.
struct Reading {
    var day: Day
    var order: Int
    var squad: Squad
    var player: Player
}

/// A match of one player's, as the forecast or the row counts it.
struct PlayedMatch {
    var day: Day
    /// The order of the day's last snapshot taken before it was played.
    var afterOrder: Int
    var minutes: Int
    var position: Position?

    /// Whether it had been played when a reading of `day` and `order` was taken.
    func isBefore(_ day: Day, _ order: Int) -> Bool {
        self.day < day || (self.day == day && afterOrder < order)
    }

    func isBetween(_ start: Reading, _ end: Reading) -> Bool {
        !isBefore(start.day, start.order) && isBefore(end.day, end.order)
    }
}

/// The engine's forecast of `end` from `start`, counting `matches` (each with a position): the player as he was at the
/// start; on each day from the start's to the end's, any counted match that lies between the two readings, then, on
/// every day but the end's, one night. With `knowingEarlierMatches`, the days since his last counted match before the
/// start decide whether the first night takes sharpness off (the engine takes none on the night after a match).
/// Without it he starts as the app's plan has him after an import: a match the import already holds is not counted
/// again, so the plan starts with no match played.
func forecast(from start: Reading, to end: Reading, matches: [PlayedMatch], knowingEarlierMatches: Bool,
              intensity: TrainingIntensity, parameters: EngineParameters) throws -> Forecast {
    var state = ProjectedFitness(start.player)
    if knowingEarlierMatches {
        state.daysSinceMatch = matches.filter { $0.isBefore(start.day, start.order) }.map(\.day).max().map { $0.days(to: start.day) }
    }
    let between = matches.filter { $0.isBetween(start, end) }.sorted { ($0.day, $0.afterOrder) < ($1.day, $1.afterOrder) }
    var day = start.day
    while day <= end.day {
        for match in between where match.day == day {
            guard let position = match.position else { continue }
            state = try FitnessProjection.afterMatch(state, player: start.player, position: position, parameters: parameters)
        }
        if day < end.day {
            state = try FitnessProjection.afterDays(1, state, player: start.player, intensity: intensity, parameters: parameters)
        }
        day = day.adding(days: 1)
    }
    return Forecast(condition: state.condition, sharpness: state.sharpness, jadedness: state.jadedness)
}
