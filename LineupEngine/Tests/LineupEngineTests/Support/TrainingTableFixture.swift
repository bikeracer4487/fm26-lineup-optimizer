@testable import LineupEngine

extension TrainingTable {
    /// Every band at one choice.
    static func every(_ choice: TrainingChoice) -> TrainingTable {
        TrainingTable(Dictionary(uniqueKeysWithValues: ConditionBand.allCases.map { ($0, choice) }))
    }
}
