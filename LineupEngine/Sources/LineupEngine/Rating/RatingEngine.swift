import Foundation

public struct RatingConfiguration: Sendable, Equatable {
    public var appliesCurrentAbilityFactor: Bool
    public var roundsLikeThePythonReference: Bool
    /// FM26's role thresholds: no FM27 engine test supports them, so only the reference applies them.
    public var appliesRoleThresholds: Bool
    /// An outfield player's position rating costs him the measured `familiarityCost` at an outfield position. Without
    /// it the carried-over `familiaritySteps` apply at every position, as the Python had them.
    public var usesFamiliarityCost: Bool

    public init(appliesCurrentAbilityFactor: Bool, roundsLikeThePythonReference: Bool, appliesRoleThresholds: Bool,
                usesFamiliarityCost: Bool) {
        self.appliesCurrentAbilityFactor = appliesCurrentAbilityFactor
        self.roundsLikeThePythonReference = roundsLikeThePythonReference
        self.appliesRoleThresholds = appliesRoleThresholds
        self.usesFamiliarityCost = usesFamiliarityCost
    }

    public static let fm27 = RatingConfiguration(appliesCurrentAbilityFactor: false, roundsLikeThePythonReference: false,
                                                 appliesRoleThresholds: false, usesFamiliarityCost: true)
    /// Reproduces `rating_calculator.py` exactly, for the test that proves the port.
    public static let fm26Reference = RatingConfiguration(appliesCurrentAbilityFactor: true, roundsLikeThePythonReference: true,
                                                          appliesRoleThresholds: true, usesFamiliarityCost: false)
}

public struct PhaseRating: Equatable, Sendable {
    public let positionScore: Double
    public let roleScore: Double
    public let consensusBonus: Double
    /// 1.0 unless the configuration applies role thresholds.
    public let thresholdFactor: Double
    /// 0...100 before familiarity.
    public let base: Double
    public let familiarity: Int
    public let familiarityFactor: Double
    public var value: Double { base * familiarityFactor }
}

public struct SlotRating: Equatable, Sendable {
    public let inPossession: PhaseRating
    public let outOfPossession: PhaseRating
    public let ipWeight: Double
    /// 0...200.
    public let value: Double
}

public enum RatingError: Error, Equatable {
    case missingAttribute(player: String, attribute: Attribute)
    case missingFamiliarity(player: String, position: Position)
}

public struct RatingEngine: Sendable {
    // The current-ability factor is an FM26 rule, not an FM27 one: it exists only so the
    // port can be compared with the Python, so these numbers stay out of `EngineParameters`.
    private static let referenceCurrentAbility = 100.0
    private static let currentAbilityStep = 0.005
    private static let currentAbilityFloor = 0.85
    private static let currentAbilityCeiling = 1.15

    private let profile: RatingProfile
    private let parameters: EngineParameters
    private let configuration: RatingConfiguration

    public init(profile: RatingProfile, parameters: EngineParameters, configuration: RatingConfiguration) {
        self.profile = profile
        self.parameters = parameters
        self.configuration = configuration
    }

    public func rating(for player: Player, in assignment: SlotAssignment) throws -> SlotRating {
        let ip = try phaseRating(player, position: assignment.ipPosition, role: assignment.ipRole)
        let oop = try phaseRating(player, position: assignment.oopPosition, role: assignment.oopRole)
        let w = Self.inPossessionWeight(for: assignment, parameters: parameters)
        let combined = 2 * (w * ip.value + (1 - w) * oop.value)
        return SlotRating(inPossession: ip, outOfPossession: oop, ipWeight: w,
                          value: configuration.roundsLikeThePythonReference ? roundedToOneDecimal(combined) : combined)
    }

    /// The share of a slot's rating that is its in-possession half: the slot's out-of-possession position decides which
    /// weight applies. `ResultsWorth` blends by the same weight.
    static func inPossessionWeight(for assignment: SlotAssignment, parameters: EngineParameters) -> Double {
        assignment.oopPosition.isDefensive ? parameters.defensivePhaseWeightIP.value : parameters.otherPhaseWeightIP.value
    }

    private func phaseRating(_ player: Player, position: Position, role: Role) throws -> PhaseRating {
        let scores = try scores(player, position: position, role: role)
        guard let familiarity = player.familiarity[position] else {
            throw RatingError.missingFamiliarity(player: player.name, position: position)
        }
        return PhaseRating(positionScore: scores.position, roleScore: scores.role, consensusBonus: scores.consensus,
                           thresholdFactor: scores.threshold, base: scores.base, familiarity: familiarity,
                           familiarityFactor: try familiarityFactor(familiarity, of: player, position: position, role: role,
                                                                    base: scores.base))
    }

    /// The phase's scores and its rating before familiarity.
    private func scores(_ player: Player, position: Position, role: Role) throws
        -> (position: Double, role: Double, consensus: Double, threshold: Double, base: Double) {
        let positionScore = try positionScore(player, position)
        let roleScore = try roleScore(player, role, at: position)
        let consensus = try consensusBonus(player, position, role)
        let thresholdFactor = try thresholdFactor(player, role)
        let inGoal = position == .goalkeeper
        let positionShare = inGoal ? profile.goalkeeperPositionShare.value : profile.positionShare.value
        let roleShare = inGoal ? profile.goalkeeperRoleShare.value : profile.roleShare.value
        var base = (positionShare * positionScore + roleShare * roleScore
                    + profile.consensusShare.value * consensus) * thresholdFactor
        if configuration.appliesCurrentAbilityFactor { base *= currentAbilityFactor(player.currentAbility) }
        if configuration.roundsLikeThePythonReference { base = roundedToOneDecimal(base) }
        return (positionScore, roleScore, consensus, thresholdFactor, base)
    }

    /// A goalkeeper, for the familiarity rule and for who is an option at a slot: a player rated `outOfPositionBelow`
    /// or more in goal. A player with no rating in goal on his record is not one.
    static func isGoalkeeper(_ player: Player, parameters: EngineParameters) -> Bool {
        (player.familiarity[.goalkeeper] ?? 0) >= parameters.outOfPositionBelow.value
    }

    /// Floating-point sums depend on order and dictionary order changes between launches, so every
    /// accumulation over a table goes through this fixed order.
    private static func inFixedOrder<V>(_ table: [Attribute: V]) -> [(key: Attribute, value: V)] {
        table.sorted { $0.key.rawValue < $1.key.rawValue }
    }

    private func value(_ player: Player, _ attribute: Attribute) throws -> Int {
        guard let value = player.attributes[attribute] else {
            throw RatingError.missingAttribute(player: player.name, attribute: attribute)
        }
        return value
    }

    /// The attribute on the profile's 0...1 scale as rated at `position` (no curves in goal; see `RatingProfile`).
    private func scaled(_ player: Player, _ attribute: Attribute, at position: Position) throws -> Double {
        profile.scaled(try value(player, attribute), for: attribute, at: position)
    }

    private func positionScore(_ player: Player, _ position: Position) throws -> Double {
        // Both profiles have a non-empty, positive-sum table for every position.
        let weights = profile.tables.positionWeights[position] ?? [:]
        let total = Self.inFixedOrder(weights).reduce(0) { $0 + $1.value }
        var sum = 0.0
        for (attribute, weight) in Self.inFixedOrder(weights) { sum += try scaled(player, attribute, at: position) * weight }
        var weightTotal = total
        if let footWeight = profile.weakerFootWeights[position], footWeight > 0 {
            let weaker = min(try value(player, .leftFoot), try value(player, .rightFoot))
            sum += footWeight * FitnessModel.evaluate(profile.weakerFootCurve, at: Double(weaker))
            weightTotal += footWeight
        }
        return 100 * sum / weightTotal
    }

    /// Sums run in the role's own attribute order, which is fixed by the catalogue.
    private func roleScore(_ player: Player, _ role: Role, at position: Position) throws -> Double {
        let preferable = role.preferable.filter { !role.key.contains($0) }
        switch profile.roleScoreRule.value {
        case .weightedUnion(let keyWeight, let preferableWeight):
            let weighted = role.key.map { ($0, keyWeight) } + preferable.map { ($0, preferableWeight) }
            guard !weighted.isEmpty else { return parameters.emptyRoleScore.value }
            var sum = 0.0
            for (attribute, weight) in weighted { sum += try scaled(player, attribute, at: position) * weight }
            return 100 * sum / weighted.reduce(0) { $0 + $1.1 }
        case .keyWithPreferableTieBreak(let preferableShare):
            func mean(_ attributes: [Attribute]) throws -> Double {
                var sum = 0.0
                for attribute in attributes { sum += try scaled(player, attribute, at: position) }
                return sum / Double(attributes.count)
            }
            switch (role.key.isEmpty, preferable.isEmpty) {
            case (true, true): return parameters.emptyRoleScore.value
            case (false, true): return 100 * (try mean(role.key))
            case (true, false): return 100 * (try mean(preferable))
            case (false, false): return 100 * ((1 - preferableShare) * (try mean(role.key)) + preferableShare * (try mean(preferable)))
            }
        }
    }

    private func consensusBonus(_ player: Player, _ position: Position, _ role: Role) throws -> Double {
        let flagged = Set(role.key).union(role.preferable)
        var bonus = 0.0
        for (attribute, weight) in Self.inFixedOrder(profile.tables.consensusBonuses["\(position.tableKey)|\(role.name)"] ?? [:])
        where !flagged.contains(attribute) {
            bonus += try scaled(player, attribute, at: position) * weight
        }
        if !flagged.contains(.balance), position != .goalkeeper {
            bonus += try scaled(player, .balance, at: position) * parameters.balanceBonus.value
        }
        return min(bonus * 100, parameters.consensusCap.value)
    }

    private func thresholdFactor(_ player: Player, _ role: Role) throws -> Double {
        guard configuration.appliesRoleThresholds else { return 1.0 }
        var factor = 1.0
        for (attribute, minimum) in Self.inFixedOrder(profile.tables.thresholds[role.name] ?? [:]) {
            let have = try value(player, attribute)
            if have < minimum { factor *= 1 - parameters.thresholdPenaltyPerPoint.value * Double(minimum - have) }
        }
        return max(factor, parameters.thresholdPenaltyFloor.value)
    }

    /// What his position rating leaves of the phase's rating. An outfield player at an outfield position loses the
    /// measured cost of the rating (`familiarityCost`, in attribute points), read on his own rating here: the share he
    /// would lose with every attribute one point lower, times the cost. A rating of nothing loses nothing, and the
    /// factor is never below 0. At the goalkeeper's position, for a goalkeeper at an outfield position, and where the
    /// configuration does not use the cost, the carried-over steps apply. A cost `FitnessModel.problems(in:)` reports
    /// costs nothing.
    private func familiarityFactor(_ familiarity: Int, of player: Player, position: Position, role: Role,
                                   base: Double) throws -> Double {
        guard configuration.usesFamiliarityCost, position != .goalkeeper,
              !Self.isGoalkeeper(player, parameters: parameters) else {
            let steps = parameters.familiaritySteps.value
            return (steps.first { familiarity >= $0.minimum } ?? steps[steps.count - 1]).factor
        }
        let rule = parameters.familiarityCost.value
        let cost = rule.isUsable ? rule.points(at: familiarity) : 0
        guard cost > 0, base > 0 else { return 1 }
        let lowered = try scores(player.withEveryAttributeLowered(by: 1), position: position, role: role).base
        return max(0, 1 - cost * (1 - lowered / base))
    }

    private func currentAbilityFactor(_ currentAbility: Int) -> Double {
        let adjustment = 1 + (Double(currentAbility) - Self.referenceCurrentAbility) * Self.currentAbilityStep
        return max(Self.currentAbilityFloor, min(Self.currentAbilityCeiling, adjustment))
    }

    /// Python's `round(x, 1)`: ties to even.
    private func roundedToOneDecimal(_ x: Double) -> Double { (x * 10).rounded(.toNearestOrEven) / 10 }
}

extension Player {
    /// The same player with every attribute `points` lower, held at 1, the two feet left alone: how the point scale and
    /// the familiarity cost read "so many points lower on every attribute".
    func withEveryAttributeLowered(by points: Int) -> Player {
        var player = self
        for (attribute, value) in attributes where attribute != .leftFoot && attribute != .rightFoot {
            player.attributes[attribute] = max(1, value - points)
        }
        return player
    }
}
