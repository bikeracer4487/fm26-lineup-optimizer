/// The numbers behind how far a young player is expected to grow and when his growth has stalled. See
/// `EngineParameters.growthRules`.
public struct GrowthRules: Equatable, Sendable {
    /// The share of the ceiling (166) a player stops at, by tier 1 to 5.
    public var caps: [Double]
    /// For each score 1 to 20 (row 0 is score 1), the percent chance of tiers 1 to 5.
    public var tierChances: [[Int]]
    /// The training facilities level that adds nothing to the score.
    public var neutralFacilities: Int
    /// Days between two readings that a stall is judged over.
    public var stallDays: Int
    /// A current ability that rose by no more than this many points over `stallDays` has stalled.
    public var stallWithinPoints: Int
    /// A stall is judged only up to this age.
    public var stallUpToAge: Int
    /// Readings that hold an ability are kept this many days, one a calendar month beyond the jadedness trend's window.
    public var abilityKeptDays: Int
    /// A player with this Leadership or more can gain from being made captain or vice-captain before a new contract
    /// rolls his growth tier.
    public var captaincyLeadership: Int

    public init(caps: [Double], tierChances: [[Int]], neutralFacilities: Int, stallDays: Int, stallWithinPoints: Int,
                stallUpToAge: Int, abilityKeptDays: Int, captaincyLeadership: Int) {
        self.caps = caps; self.tierChances = tierChances; self.neutralFacilities = neutralFacilities
        self.stallDays = stallDays; self.stallWithinPoints = stallWithinPoints; self.stallUpToAge = stallUpToAge
        self.abilityKeptDays = abilityKeptDays; self.captaincyLeadership = captaincyLeadership
    }

    /// Sentences for rules that cannot be used: caps that do not rise to 1, a row that is not five numbers of 0 or more
    /// summing to 100, or a number of days or points that is not positive.
    public static func problems(in rules: GrowthRules) -> [String] {
        var found: [String] = []
        let caps = rules.caps
        if caps.count != 5 || !zip(caps, caps.dropFirst()).allSatisfy({ $0 < $1 }) || caps.last != 1
            || !(caps.first.map { $0 > 0 } ?? false) {
            found.append("growthRules caps are \(caps), not five numbers rising to 1")
        }
        if rules.tierChances.count != 20 {
            found.append("growthRules tierChances has \(rules.tierChances.count) rows, not 20")
        }
        for (index, row) in rules.tierChances.enumerated() where row.count != 5 || row.contains(where: { $0 < 0 })
            || row.reduce(0, +) != 100 {
            found.append("growthRules tierChances for score \(index + 1) is \(row), not five numbers of 0 or more adding to 100")
        }
        for (name, value) in [("neutralFacilities", rules.neutralFacilities), ("stallDays", rules.stallDays),
                              ("stallWithinPoints", rules.stallWithinPoints), ("stallUpToAge", rules.stallUpToAge),
                              ("abilityKeptDays", rules.abilityKeptDays)] where value < 1 {
            found.append("growthRules \(name) is \(value), not 1 or more")
        }
        if !(1...20).contains(rules.captaincyLeadership) {
            found.append("growthRules captaincyLeadership is \(rules.captaincyLeadership), not from 1 to 20")
        }
        return found
    }

    /// The table of the research document (`fm27-progression-tier-ca-cap.md`, section 2), one row a score.
    static let tierTable: [[Int]] = [
                    [30, 60, 5, 5, 0],
                    [25, 55, 15, 5, 0],
                    [20, 50, 25, 5, 0],
                    [15, 45, 35, 5, 0],
                    [10, 40, 45, 5, 0],
                    [9, 35, 50, 5, 1],
                    [8, 30, 55, 5, 2],
                    [7, 25, 60, 5, 3],
                    [6, 20, 65, 5, 4],
                    [5, 10, 70, 10, 5],
                    [4, 5, 65, 20, 6],
                    [3, 5, 60, 25, 7],
                    [2, 5, 55, 30, 8],
                    [1, 5, 50, 35, 9],
                    [0, 5, 45, 40, 10],
                    [0, 5, 35, 45, 15],
                    [0, 5, 25, 50, 20],
                    [0, 5, 15, 55, 25],
                    [0, 5, 5, 60, 30],
                    [0, 0, 5, 60, 35]
    ]
}
