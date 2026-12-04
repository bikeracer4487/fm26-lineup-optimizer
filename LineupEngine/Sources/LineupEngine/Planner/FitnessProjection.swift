/// A player's condition, sharpness and jadedness as the planner expects them at some point in the plan.
public struct ProjectedFitness: Equatable, Sendable {
    /// 0...1
    public var condition: Double
    /// 0...1
    public var sharpness: Double
    public var jadedness: Double
    /// Nil when he has not played in the plan.
    public var daysSinceMatch: Int?

    public init(condition: Double, sharpness: Double, jadedness: Double, daysSinceMatch: Int?) {
        self.condition = condition
        self.sharpness = sharpness
        self.jadedness = jadedness
        self.daysSinceMatch = daysSinceMatch
    }

    /// The imported values, with no match played yet in the plan; or, `justPlayed`, as having just played: the import
    /// was taken at full time of his match that day, so his first night is the night after a match.
    public init(_ player: Player, justPlayed: Bool = false) {
        self.init(condition: player.condition, sharpness: player.sharpness,
                  jadedness: Double(player.jadedness), daysSinceMatch: justPlayed ? 0 : nil)
    }
}

/// Moves a player's fitness across a match and across days of rest.
public enum FitnessProjection {
    /// The effect of starting a match at `position`, assuming the full match.
    public static func afterMatch(
        _ fitness: ProjectedFitness, player: Player, position: Position,
        rates: JadednessRates? = nil, parameters: EngineParameters
    ) throws -> ProjectedFitness {
        let stamina = Double(try attribute(.stamina, of: player))
        let load = parameters.positionConditionLoad.value[position] ?? 1.0
        let cost = parameters.matchConditionCost.value * load * (1 - (stamina - 10) * parameters.staminaCostPerPoint.value)
        let taper = FitnessModel.evaluate(parameters.sharpnessGainTaper.value, at: fitness.sharpness)
        let gain = parameters.sharpnessGainPerMinute.value * parameters.assumedMinutes.value * taper
        return ProjectedFitness(
            condition: max(0, fitness.condition - cost),
            sharpness: min(1, fitness.sharpness + gain),
            jadedness: jadednessAfterMatch(fitness.jadedness, rates: rates, parameters: parameters),
            daysSinceMatch: 0)
    }

    /// The effect of `days` nights without a match, one day at a time. 0 days returns the input.
    /// Each day the player trains at his band's choice in `training`, his band read from the condition he starts that
    /// day with (`trainingRecovery`'s lines). Condition comes back by the curve whatever the training; jadedness falls by the
    /// day's choice, or by the night after a match's figure, unless his own drift is measured.
    /// A negative `days` is a programming error and stops the program.
    public static func afterDays(
        _ days: Int, _ fitness: ProjectedFitness, player: Player, training: TrainingTable,
        rates: JadednessRates? = nil, parameters: EngineParameters
    ) throws -> ProjectedFitness {
        precondition(days >= 0, "afterDays needs a day count of 0 or more, not \(days)")
        guard days > 0 else { return fitness }
        let naturalFitness = Double(try attribute(.naturalFitness, of: player))
        let conditionScale = 1 + (naturalFitness - 10) * parameters.naturalFitnessRecoveryPerPoint.value
        let naturalFitnessCut = naturalFitness > 10
            ? max(0, 1 - (naturalFitness - 10) * parameters.sharpnessDecayNaturalFitnessPerPoint.value) : 1
        let high = parameters.sharpnessDecayHigh.value
        let floor = parameters.sharpnessFloor.value
        let lines = parameters.trainingRecovery.value.lines

        var result = fitness
        for _ in 0..<days {
            let start = result
            let choice = training[lines.band(at: start.condition)]
            let slowed = FitnessModel.evaluate(parameters.conditionRecoveryByJadedness.value, at: start.jadedness)
            result.condition = min(1, start.condition
                + FitnessModel.evaluate(parameters.conditionRecoveryPerDay.value, at: start.condition) * conditionScale * slowed)
            if start.daysSinceMatch != 0 && start.sharpness > floor {
                let decay = (start.sharpness > high.from ? high.perDay : parameters.sharpnessDecayPerDay.value) * naturalFitnessCut
                result.sharpness = max(floor, start.sharpness - decay)
            }
            result.jadedness = jadednessAfterNight(start.jadedness, choice: choice, afterMatch: start.daysSinceMatch == 0,
                                                   rates: rates, parameters: parameters)
            result.daysSinceMatch = start.daysSinceMatch.map { $0 + 1 }
        }
        return result
    }

    /// Jadedness after a start: his gain with rates, `jadednessPerMatch` without; within the floor and the ceiling.
    public static func jadednessAfterMatch(_ jadedness: Double, rates: JadednessRates?, parameters: EngineParameters) -> Double {
        let gain = rates?.gain.value ?? parameters.jadednessPerMatch.value
        return clamp(jadedness + gain, parameters)
    }

    /// One night's jadedness: his drift with rates; without, `trainingRecovery`'s figure the night after a match and
    /// the day's choice's fall otherwise. Within the floor and the ceiling.
    public static func jadednessAfterNight(_ jadedness: Double, choice: TrainingChoice, afterMatch: Bool,
                                           rates: JadednessRates?, parameters: EngineParameters) -> Double {
        let perDay = rates?.drift.value
            ?? -(afterMatch ? parameters.trainingRecovery.value.jadednessAfterMatch
                            : parameters.trainingRecovery.value.jadednessByChoice[choice] ?? 0)
        return clamp(jadedness + perDay, parameters)
    }

    /// Jadedness after `days` nights for a player whose rates are measured: his drift each night, whatever he trains at.
    public static func jadednessAfterDays(_ days: Int, _ jadedness: Double, measured rates: JadednessRates,
                                          parameters: EngineParameters) -> Double {
        var result = jadedness
        for _ in 0..<max(0, days) { result = clamp(result + rates.drift.value, parameters) }
        return result
    }

    private static func clamp(_ jadedness: Double, _ parameters: EngineParameters) -> Double {
        min(parameters.jadednessCeiling.value, max(parameters.jadednessFloor.value, jadedness))
    }

    private static func attribute(_ attribute: Attribute, of player: Player) throws -> Int {
        guard let value = player.attributes[attribute] else {
            throw RatingError.missingAttribute(player: player.name, attribute: attribute)
        }
        return value
    }
}
