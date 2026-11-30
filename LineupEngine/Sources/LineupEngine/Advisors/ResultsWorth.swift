import Foundation

/// League points a season that one level of an attribute is worth in one player at a position. See
/// `EngineParameters.resultsWorthRules`.
public struct ResultsWorthRules: Equatable, Sendable {
    /// League points a season for one level of an attribute in one player at a position.
    public var pointsPerLevel: [Position: [Attribute: Double]]

    public init(pointsPerLevel: [Position: [Attribute: Double]]) {
        self.pointsPerLevel = pointsPerLevel
    }
}

/// What one player adds over another at a slot, in league points a season, or that no test measured it.
public enum ResultsFigure: Equatable, Sendable {
    case points(Double)
    case notMeasured
}

public enum ResultsWorth {
    /// What `player` adds over `other` at the slot, both taken as familiar and fit: the in-possession and
    /// out-of-possession positions' figures blended by the weight the rating uses. A position no test measured gives
    /// `.notMeasured`. Throws `RatingError.missingAttribute` naming the player whose attribute is missing.
    public static func figure(of player: Player, over other: Player, in assignment: SlotAssignment,
                              parameters: EngineParameters) throws -> ResultsFigure {
        let table = parameters.resultsWorthRules.value.pointsPerLevel
        guard let ipTable = table[assignment.ipPosition], let oopTable = table[assignment.oopPosition] else { return .notMeasured }
        let w = RatingEngine.inPossessionWeight(for: assignment, parameters: parameters)
        let ip = try difference(player, other, ipTable)
        let oop = try difference(player, other, oopTable)
        return .points(w * ip + (1 - w) * oop)
    }

    private static func difference(_ player: Player, _ other: Player, _ points: [Attribute: Double]) throws -> Double {
        var sum = 0.0
        for (attribute, perLevel) in points.sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            guard let mine = player.attributes[attribute] else {
                throw RatingError.missingAttribute(player: player.name, attribute: attribute)
            }
            guard let theirs = other.attributes[attribute] else {
                throw RatingError.missingAttribute(player: other.name, attribute: attribute)
            }
            sum += Double(mine - theirs) * perLevel
        }
        return sum
    }

    /// Sentences for rules that cannot be used: a value below 0 or not a number, or a position with no attribute.
    public static func problems(in rules: ResultsWorthRules) -> [String] {
        var found: [String] = []
        for (position, table) in rules.pointsPerLevel.sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            if table.isEmpty { found.append("resultsWorthRules has no attribute for \(position.rawValue)") }
            for (attribute, points) in table.sorted(by: { $0.key.rawValue < $1.key.rawValue }) where !(points >= 0) {
                found.append("resultsWorthRules \(position.rawValue) \(attribute.rawValue) is \(points), not a number of 0 or more")
            }
        }
        return found
    }
}
