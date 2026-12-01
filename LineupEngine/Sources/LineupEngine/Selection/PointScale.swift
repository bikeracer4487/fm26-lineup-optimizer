import Foundation

/// For one squad and tactic: the share of rating left when every attribute is so many points lower.
public struct PointScale: Sendable, Equatable {
    /// `shares[k]` is the share left at k points lower. `shares[0]` is 1. Never empty.
    public let shares: [Double]

    public init(shares: [Double]) {
        precondition(!shares.isEmpty, "a point scale has at least its first point")
        self.shares = shares
    }

    /// The share left at `pointsLower`, on a straight line between whole points. 0 or less gives 1 exactly.
    /// Past the last measured point it keeps the last step's fall, and never reads below 0.
    public func factor(pointsLower: Double) -> Double {
        guard pointsLower > 0 else { return 1 }
        let last = shares.count - 1
        if pointsLower >= Double(last) {
            let fall = last > 0 ? shares[last - 1] - shares[last] : 0
            return max(0, shares[last] - fall * (pointsLower - Double(last)))
        }
        let below = Int(pointsLower.rounded(.down))
        let along = pointsLower - Double(below)
        return shares[below] + (shares[below + 1] - shares[below]) * along
    }

    /// Each starter rated again in his slot with every attribute k lower, held at 1, the two feet left alone,
    /// for k from 1 to `depth`; `shares[k]` is the sum of those ratings over the sum as they are, in the order given.
    /// With no starters, or ratings that sum to nothing, every share is 1 (nobody is valued, so nothing is lost).
    static func measure(over starters: [(player: Player, assignment: SlotAssignment)], engine: RatingEngine,
                        depth: Int) throws -> PointScale {
        guard !starters.isEmpty, depth >= 1 else { return PointScale(shares: [1]) }
        var asTheyAre = 0.0
        for starter in starters { asTheyAre += try engine.rating(for: starter.player, in: starter.assignment).value }
        var shares = [1.0]
        for points in 1...depth {
            var lowered = 0.0
            for starter in starters {
                var player = starter.player
                for (attribute, value) in player.attributes where attribute != .leftFoot && attribute != .rightFoot {
                    player.attributes[attribute] = max(1, value - points)
                }
                lowered += try engine.rating(for: player, in: starter.assignment).value
            }
            shares.append(asTheyAre > 0 ? lowered / asTheyAre : 1)
        }
        return PointScale(shares: shares)
    }
}
