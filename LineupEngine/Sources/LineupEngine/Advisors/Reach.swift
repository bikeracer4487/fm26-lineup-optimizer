/// One step of the growth table: a player up to `upToAge` gains `points` of ability a season, at best.
public struct GrowthStep: Equatable, Sendable {
    public let upToAge: Int
    public let points: Double

    public init(upToAge: Int, points: Double) {
        self.upToAge = upToAge
        self.points = points
    }
}

/// Where a young player's ability could reach, season by season. It is this tool's estimate, not a fact.
public struct ReachEstimate: Equatable, Sendable {
    public let age: Int, current: Int, potential: Int
    public let professionalism: Int, ambition: Int, determination: Int
    /// The growth expected in the season he is in now, before the cap at his ceiling.
    public let seasonGrowth: Double
    /// His ability after each coming season: index 0 is today. Never above his ceiling (or below today's ability).
    public let bySeason: [Double]
    public var reach: Double { bySeason.last! }
    /// What `bySeason` never passes: an estimate of where his growth stops, at or below his potential and never below
    /// `current`. This tool's estimate, from the table of tiers read from FM27's save files.
    public let ceiling: Double
    /// True when the ceiling, not his rate of growth, is what limits him.
    public let reachesCeiling: Bool
    /// The personality-and-facilities score (1 to 20) the ceiling was read at; nil when he has stalled or is at or past
    /// his potential.
    public let score: Double?
    /// The two likeliest caps the row of his score counts that have a chance, likeliest first (`share` of his potential, and the ability
    /// that is); empty when he has stalled or is at or past his potential.
    public let likelyCaps: [(share: Double, ability: Double)]
    /// The context had no training facilities, so this level (`neutralFacilities`) was used for the score; nil when
    /// they were typed, or there is no score.
    public let assumedFacilities: Int?
    public var facilitiesAssumed: Bool { assumedFacilities != nil }
    /// His growth has stopped, as his kept readings show; his ceiling is then his ability.
    public let stall: GrowthStall?
    /// His Ambition is under `growthPersonalityFullFrom`, so it slows his growth.
    public let ambitionSlows: Bool
    /// His Determination is under `growthPersonalityFullFrom`, so it slows his growth.
    public let determinationSlows: Bool
    /// His Professionalism is under `professionalismHoldsBackBelow`.
    public let professionalismHoldsBack: Bool
    /// A later season's growth, before the cap at his ceiling, is lower than this season's (`seasonGrowth`).
    public let growthFallsLater: Bool

    public static func == (a: ReachEstimate, b: ReachEstimate) -> Bool {
        a.age == b.age && a.current == b.current && a.potential == b.potential
            && a.professionalism == b.professionalism && a.ambition == b.ambition
            && a.determination == b.determination && a.seasonGrowth == b.seasonGrowth && a.bySeason == b.bySeason
            && a.ceiling == b.ceiling && a.reachesCeiling == b.reachesCeiling && a.score == b.score
            && a.likelyCaps.count == b.likelyCaps.count
            && zip(a.likelyCaps, b.likelyCaps).allSatisfy { $0.share == $1.share && $0.ability == $1.ability }
            && a.assumedFacilities == b.assumedFacilities && a.stall == b.stall
            && a.ambitionSlows == b.ambitionSlows && a.determinationSlows == b.determinationSlows
            && a.professionalismHoldsBack == b.professionalismHoldsBack && a.growthFallsLater == b.growthFallsLater
    }
}

public enum Reach {
    /// Estimates his ability after each season up to the last age in `growthPerSeason`: the step for his age times a
    /// factor for Professionalism, one for Ambition and one for Determination, never above his ceiling: `growth`'s
    /// stall puts it at his ability, otherwise it is read from the score of his personality and the club's training
    /// facilities (see `ceiling(of:growth:parameters:)`). His growth falls later when the step for a later age is lower than his own age's.
    /// Throws `RatingError.missingAttribute` for a player without Professionalism, Ambition or Determination.
    /// The parameters must have passed `FitnessModel.problems(in:)`.
    public static func estimate(for player: Player, parameters: EngineParameters,
                                growth context: GrowthContext = .unknown) throws -> ReachEstimate {
        func value(_ attribute: Attribute) throws -> Int {
            guard let value = player.attributes[attribute] else {
                throw RatingError.missingAttribute(player: player.name, attribute: attribute)
            }
            return value
        }
        let professionalism = try value(.professionalism)
        let ambition = try value(.ambition)
        let determination = try value(.determination)
        let personality = professionalismFactor(professionalism, parameters)
            * personalityFactor(ambition, atOne: parameters.growthAmbitionAtOne.value, parameters)
            * personalityFactor(determination, atOne: parameters.growthDeterminationAtOne.value, parameters)

        let steps = parameters.growthPerSeason.value
        func growth(atAge age: Int) -> Double {
            guard let step = steps.first(where: { $0.upToAge >= age }) else { return 0 }
            return step.points * personality
        }
        let thisSeason = growth(atAge: player.age)
        // The later ages that still have a step; the cap at his ceiling is not a fall in his growth.
        let lastAge = steps.last?.upToAge ?? player.age
        let growthFallsLater = stride(from: player.age + 1, through: lastAge, by: 1)
            .contains { growth(atAge: $0) < thisSeason }
        let current = Double(player.currentAbility)
        let limit = ceiling(of: player, personality: (professionalism, ambition, determination), growth: context,
                            parameters: parameters)
        let ceiling = limit.ceiling
        var bySeason = [current]
        var age = player.age
        while let last = steps.last, age <= last.upToAge {
            bySeason.append(min(ceiling, bySeason[bySeason.count - 1] + growth(atAge: age)))
            age += 1
        }
        return ReachEstimate(
            age: player.age, current: player.currentAbility, potential: player.potentialAbility,
            professionalism: professionalism, ambition: ambition, determination: determination,
            seasonGrowth: thisSeason, bySeason: bySeason, ceiling: ceiling,
            reachesCeiling: ceiling > current && bySeason.last! == ceiling,
            score: limit.score, likelyCaps: limit.likelyCaps, assumedFacilities: limit.assumedFacilities,
            stall: limit.stall,
            ambitionSlows: ambition < parameters.growthPersonalityFullFrom.value,
            determinationSlows: determination < parameters.growthPersonalityFullFrom.value,
            professionalismHoldsBack: professionalism < parameters.professionalismHoldsBackBelow.value,
            growthFallsLater: growthFallsLater)
    }

    private struct Limit {
        var ceiling: Double
        var score: Double?
        var likelyCaps: [(share: Double, ability: Double)]
        var assumedFacilities: Int?
        var stall: GrowthStall?
    }

    /// Where his growth stops. Stalled (`growth.trends`), or a potential at or below his ability: his ability. Else
    /// the score is the mean of Professionalism, Ambition and Determination, less 4, plus a quarter of the training
    /// facilities level (`neutralFacilities` when none is typed), kept within 1 to 20. A whole score's row of the
    /// tier table is read over the caps that leave him room to grow (`cap x potential` above his ability): their
    /// chance-weighted mean, or 1.00 when they have no chance. Between whole scores it is the straight line between
    /// the two rows. Never below his ability.
    private static func ceiling(of player: Player, personality: (Int, Int, Int), growth context: GrowthContext,
                                parameters: EngineParameters) -> Limit {
        let current = Double(player.currentAbility), potential = Double(player.potentialAbility)
        if case .stalled(let stall)? = context.trends[player.id] {
            return Limit(ceiling: current, score: nil, likelyCaps: [], assumedFacilities: nil, stall: stall)
        }
        let rules = parameters.growthRules.value
        guard potential > current else {
            return Limit(ceiling: current, score: nil, likelyCaps: [], assumedFacilities: nil, stall: nil)
        }
        let assumed = context.trainingFacilities == nil ? rules.neutralFacilities : nil
        let facilities = Double(context.trainingFacilities ?? rules.neutralFacilities)
        let mean = Double(personality.0 + personality.1 + personality.2) / 3
        let score = min(20, max(1, mean - 4 + facilities / 4))

        /// The row of a whole score: the counted caps (index, cap) and their chances.
        func counted(_ whole: Int) -> [(cap: Double, chance: Double)] {
            rules.caps.indices.compactMap { index in
                rules.caps[index] * potential > current ? (rules.caps[index], Double(rules.tierChances[whole - 1][index])) : nil
            }
        }
        func expectedCap(_ whole: Int) -> Double {
            let row = counted(whole)
            let total = row.reduce(0) { $0 + $1.chance }
            guard total > 0 else { return 1 }
            return row.reduce(0) { $0 + $1.cap * $1.chance } / total
        }
        let low = Int(score.rounded(.down)), high = Int(score.rounded(.up))
        let fraction = score - Double(low)
        let expected = expectedCap(low) + (expectedCap(high) - expectedCap(low)) * fraction

        // Rounded half up, so a score of 13.5 reads the row of 14.
        let nearest = Int(score.rounded(.toNearestOrAwayFromZero))
        // Stable sort: on a tie in chance the lower cap, which comes first, stays first.
        // A cap with no chance in the row is never likely.
        let likeliest = counted(nearest).enumerated().filter { $0.element.chance > 0 }
            .sorted { $0.element.chance != $1.element.chance ? $0.element.chance > $1.element.chance : $0.offset < $1.offset }
            .prefix(2)
            .map { (share: $0.element.cap, ability: $0.element.cap * potential) }
        return Limit(ceiling: max(current, expected * potential), score: score, likelyCaps: Array(likeliest),
                     assumedFacilities: assumed, stall: nil)
    }

    /// His rate of growth over the rate at Professionalism 20, read off straight lines between the anchors.
    private static func professionalismFactor(_ level: Int, _ parameters: EngineParameters) -> Double {
        let rates = parameters.growthProfessionalismRates.value
        let low = rates[1]!, middle = rates[10]!, high = rates[20]!
        let x = Double(level)
        // Import already keeps Professionalism within 1 to 20; the clamp only guards a player built by hand.
        let rate: Double
        if level <= 1 {
            rate = low
        } else if level <= 10 {
            rate = low + (middle - low) * (x - 1) / 9
        } else if level < 20 {
            rate = middle + (high - middle) * (x - 10) / 10
        } else {
            rate = high
        }
        return rate / high
    }

    /// `atOne` at 1, rising in a straight line to 1 at `growthPersonalityFullFrom`, and 1 from there up.
    private static func personalityFactor(_ level: Int, atOne: Double, _ parameters: EngineParameters) -> Double {
        let full = parameters.growthPersonalityFullFrom.value
        guard level < full else { return 1 }
        // Import already keeps these within 1 to 20; the clamp to 1 only guards a player built by hand.
        return atOne + (1 - atOne) * Double(max(level, 1) - 1) / Double(full - 1)
    }
}
