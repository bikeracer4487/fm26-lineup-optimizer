import Foundation

/// The arithmetic of the FM24 match-points code (`MatchPointsRules`), for the Loans advice.
public enum MatchPoints {
    /// The band a month's points fall in: −1 under the first floor.
    public static func band(of points: Int, rules: MatchPointsRules) -> Int {
        (rules.bandFloors.lastIndex { points >= $0 }) ?? -1
    }

    /// The band credited each month to a player on the youth path, whether or not he plays; nil above it.
    public static func youthFloorBand(age: Int, professionalism: Int, potential: Int, rules: LoanOutRules) -> Int? {
        guard age <= rules.matchPoints.value.youthPathToAge else { return nil }
        let floor = rules.youthFloor.value
        if professionalism >= floor.highProfessionalismFrom { return 4 }
        if professionalism >= floor.middleProfessionalismFrom { return 3 }
        if age < rules.matchPoints.value.youthPathToAge && potential >= floor.lowBandYoungMinimumPotential {
            return floor.lowBandYoung
        }
        return floor.lowBandOther
    }

    /// The level ratio for a competition of `level` and a player established at `established` (nil: youth football
    /// only). Nil when the competition is below his level. Above it he has no appearances there yet (the full new-level
    /// bonus); at it he is taken to have one season of its `leagueGames`.
    public static func ratio(level: Int, established: Int?, leagueGames: Int, rules: MatchPointsRules) -> Double? {
        guard let established else { return rules.ratioCap }
        guard level >= established else { return nil }
        let appearances = level > established ? 0 : leagueGames
        let bonus = rules.newLevelBonusMax
            - rules.newLevelBonusSlope * Double(appearances) / Double(rules.newLevelBonusAppearances)
        let ratio = Double(level) / Double(established) * bonus
        return min(rules.ratioCap, max(rules.ratioFloor, ratio))
    }

    /// The points of a full drawn match in a competition of `level`, in `tier`, for a player established at
    /// `established`: floor(F × r × steps), F from the tier's typical CA on the pitch and opponent's reputation and the
    /// level, at least its floor. Nil when the competition is below his level.
    /// With `belowLevelAtFloor`, a competition below his level is costed at the ratio's floor (as a running loan is),
    /// not refused.
    public static func perFullMatch(level: Int, tier: Int, established: Int?, leagueGames: Int,
                                    rules: LoanOutRules, belowLevelAtFloor: Bool = false) -> Int? {
        let points = rules.matchPoints.value
        guard let r = ratio(level: level, established: established, leagueGames: leagueGames, rules: points)
                ?? (belowLevelAtFloor ? points.ratioFloor : nil) else {
            return nil
        }
        let tiers = rules.tiers.value
        let index = tier - 1
        let terms = tiers.typicalAbilityOnPitch[index] / points.abilityStep + level
            + tiers.typicalOpponentReputation[index] / points.reputationStep
        let weight = max(points.weightFloor, Double(terms) / points.weightDivisor + points.weightBase)
        return Int((weight * r * Double(points.stepsFullMatch)).rounded(.down))
    }

    /// A month's points from staying: his full games a season at a youth match's points, over the season's months.
    public static func stayingMonthly(fullGames: Double, rules: LoanOutRules) -> Int {
        Int((fullGames * Double(rules.youthGamePoints.value) / Double(rules.seasonMonths.value)).rounded(.down))
    }

    /// The tier a competition of `level` is in: the first whose least level it reaches.
    public static func tier(ofLevel level: Int, rules: LoanTierRules) -> Int {
        (rules.tierMinimumLevel.firstIndex { level >= $0 } ?? rules.tierMinimumLevel.count - 1) + 1
    }

    /// The strongest tier where a player of this current ability is likely a regular starter.
    public static func comfortableTier(ability: Int, rules: LoanTierRules) -> Int {
        rules.comfortableTierFromAbility.first { ability >= $0.minimumAbility }?.tier
            ?? rules.tierMinimumLevel.count
    }

    /// The starts a month a regular starter gets in `league`.
    public static func expectedStarts(league: LoanLeague, rules: LoanOutRules) -> Double {
        rules.regularStarterShare.value * Double(league.gamesPerSeason) / Double(league.monthsPerSeason)
    }

    /// The points a month a loan must reach: the target, or the floor of the band above staying when that is higher;
    /// `Int.max` when staying is already in the top band.
    public static func pointsNeeded(stayingBand: Int, rules: MatchPointsRules) -> Int {
        let above = stayingBand + 1
        guard above < rules.bandFloors.count else { return Int.max }
        return max(rules.targetPoints, above >= 0 ? rules.bandFloors[above] : 0)
    }

    /// The full starts a month whose points reach `points`, as a fraction.
    public static func startsNeeded(perMatch: Int, points: Int) -> Double {
        perMatch > 0 ? Double(points) / Double(perMatch) : .infinity
    }
}
