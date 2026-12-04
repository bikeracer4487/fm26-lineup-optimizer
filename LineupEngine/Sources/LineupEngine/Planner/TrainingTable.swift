import Foundation

/// The five condition bands FM27 sets training intensity by, lowest first, each shown in the game as a heart.
public enum ConditionBand: String, Codable, CaseIterable, Sendable, CodingKeyRepresentable {
    case veryPoor, poor, fair, good, excellent
}

/// What a band trains at, in the game's four choices: No pitch or gym work, Half, Normal or Double Intensity.
public enum TrainingChoice: String, Codable, CaseIterable, Sendable {
    case none, half, normal, double
}

/// The game's Team Intensity table: the choice for each condition band. A player trains each day at his band's
/// choice, read from the condition he starts the day with (`ConditionBandLines`). Every band has a choice; a stored
/// table missing one is an error.
public struct TrainingTable: Equatable, Sendable {
    public private(set) var choices: [ConditionBand: TrainingChoice]

    /// Every band must be given. A table built in code without one is a mistake in the caller and stops the program.
    public init(_ choices: [ConditionBand: TrainingChoice]) {
        precondition(ConditionBand.allCases.allSatisfy { choices[$0] != nil }, "a training table needs every band")
        self.choices = choices
    }

    public subscript(band: ConditionBand) -> TrainingChoice {
        get { choices[band]! }
        set { choices[band] = newValue }
    }

    /// The owner's own table (3 December 2026): no pitch or gym work at very poor, poor and fair condition, Normal
    /// Intensity at good and Double Intensity at excellent. It is the standard because this app is for his save.
    public static let standard = TrainingTable([.veryPoor: .none, .poor: .none, .fair: .none, .good: .normal, .excellent: .double])

    /// No pitch or gym work at every band: a player rested from training, as Rest tells the owner to rest one.
    public static let noTraining = TrainingTable([.veryPoor: .none, .poor: .none, .fair: .none, .good: .none, .excellent: .none])
}

extension TrainingTable: Codable {
    public init(from decoder: any Decoder) throws {
        let read = try decoder.singleValueContainer().decode([ConditionBand: TrainingChoice].self)
        if let missing = ConditionBand.allCases.first(where: { read[$0] == nil }) {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "The training table has no choice for \(missing.rawValue)"))
        }
        choices = read
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(choices)
    }
}

/// Where each condition band starts: a condition at a line is in the band above it. Very poor runs from 0 to `poor`.
public struct ConditionBandLines: Equatable, Sendable {
    public var poor: Double, fair: Double, good: Double, excellent: Double

    public init(poor: Double, fair: Double, good: Double, excellent: Double) {
        self.poor = poor; self.fair = fair; self.good = good; self.excellent = excellent
    }

    public func band(at condition: Double) -> ConditionBand {
        if condition >= excellent { return .excellent }
        if condition >= good { return .good }
        if condition >= fair { return .fair }
        if condition >= poor { return .poor }
        return .veryPoor
    }
}

/// The figures training by band rests on: where each band starts, and a night's jadedness by the day's choice and the
/// night after a match. One parameter, `EngineParameters.trainingRecovery`.
public struct TrainingRecovery: Equatable, Sendable {
    public var lines: ConditionBandLines
    public var jadednessByChoice: [TrainingChoice: Double]
    public var jadednessAfterMatch: Double

    public init(lines: ConditionBandLines, jadednessByChoice: [TrainingChoice: Double], jadednessAfterMatch: Double) {
        self.lines = lines; self.jadednessByChoice = jadednessByChoice; self.jadednessAfterMatch = jadednessAfterMatch
    }
}
