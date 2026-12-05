import Foundation

/// The FM24 match-points code as FM-Arena decoded it (docs/Research/fm27-league-level-minutes-and-development.md, Q1):
/// a month's points are read in bands, a match gives floor(F × r × steps), F from the CA on the pitch, the
/// competition's level and the opponent's reputation, r the competition's level over the player's established level.
public struct MatchPointsRules: Equatable, Sendable {
    /// Band i starts at `bandFloors[i]`; fewer points than the first are band −1.
    public var bandFloors: [Int]
    /// The month's total at which growth steps up.
    public var targetPoints: Int
    /// The five-minute steps of a full drawn match.
    public var stepsFullMatch: Int
    public var abilityStep: Int
    public var reputationStep: Int
    public var weightDivisor: Double
    public var weightBase: Double
    /// F's least in a competitive match.
    public var weightFloor: Double
    public var ratioFloor: Double
    public var ratioCap: Double
    /// The new-level bonus is newLevelBonusMax − newLevelBonusSlope × appearances ÷ newLevelBonusAppearances.
    public var newLevelBonusMax: Double
    public var newLevelBonusSlope: Double
    public var newLevelBonusAppearances: Int
    /// League appearances in a season that establish a player at a level.
    public var establishedAppearances: Int
    /// The oldest age on the youth path, credited a floor band whether or not he plays.
    public var youthPathToAge: Int

    public init(bandFloors: [Int], targetPoints: Int, stepsFullMatch: Int, abilityStep: Int, reputationStep: Int,
                weightDivisor: Double, weightBase: Double, weightFloor: Double, ratioFloor: Double, ratioCap: Double,
                newLevelBonusMax: Double, newLevelBonusSlope: Double, newLevelBonusAppearances: Int,
                establishedAppearances: Int, youthPathToAge: Int) {
        self.bandFloors = bandFloors
        self.targetPoints = targetPoints
        self.stepsFullMatch = stepsFullMatch
        self.abilityStep = abilityStep
        self.reputationStep = reputationStep
        self.weightDivisor = weightDivisor
        self.weightBase = weightBase
        self.weightFloor = weightFloor
        self.ratioFloor = ratioFloor
        self.ratioCap = ratioCap
        self.newLevelBonusMax = newLevelBonusMax
        self.newLevelBonusSlope = newLevelBonusSlope
        self.newLevelBonusAppearances = newLevelBonusAppearances
        self.establishedAppearances = establishedAppearances
        self.youthPathToAge = youthPathToAge
    }
}

/// The band a player on the youth path is credited each month whether or not he plays.
public struct YouthFloorRules: Equatable, Sendable {
    /// From this Professionalism: band 4.
    public var highProfessionalismFrom: Int
    /// From this Professionalism: band 3.
    public var middleProfessionalismFrom: Int
    /// Under both, at the youth path's age less one or younger with at least `lowBandYoungMinimumPotential`: this band.
    public var lowBandYoung: Int
    public var lowBandYoungMinimumPotential: Int
    /// Otherwise this band.
    public var lowBandOther: Int

    public init(highProfessionalismFrom: Int, middleProfessionalismFrom: Int, lowBandYoung: Int,
                lowBandYoungMinimumPotential: Int, lowBandOther: Int) {
        self.highProfessionalismFrom = highProfessionalismFrom
        self.middleProfessionalismFrom = middleProfessionalismFrom
        self.lowBandYoung = lowBandYoung
        self.lowBandYoungMinimumPotential = lowBandYoungMinimumPotential
        self.lowBandOther = lowBandOther
    }
}

/// The least current ability at which a player is a comfortable starter in a tier.
public struct AbilityTier: Equatable, Sendable {
    public var minimumAbility: Int
    public var tier: Int

    public init(minimumAbility: Int, tier: Int) {
        self.minimumAbility = minimumAbility
        self.tier = tier
    }
}

/// The tiers of league for a loan: bands of level, where a player of a given ability starts, and the typical match.
public struct LoanTierRules: Equatable, Sendable {
    /// Tier 1 to 7: the least level in each.
    public var tierMinimumLevel: [Int]
    /// Highest ability first, ending at 0.
    public var comfortableTierFromAbility: [AbilityTier]
    /// Tier 1 to 7: the typical CA on the pitch, the middle of a starter's range.
    public var typicalAbilityOnPitch: [Int]
    /// Tier 1 to 7: the typical opponent's reputation.
    public var typicalOpponentReputation: [Int]
    /// Tier 7, where no league is placed: its level, games and months, so that it can be costed at F's floor.
    public var belowNationalLeague: LoanLeague

    public init(tierMinimumLevel: [Int], comfortableTierFromAbility: [AbilityTier], typicalAbilityOnPitch: [Int],
                typicalOpponentReputation: [Int], belowNationalLeague: LoanLeague) {
        self.tierMinimumLevel = tierMinimumLevel
        self.comfortableTierFromAbility = comfortableTierFromAbility
        self.typicalAbilityOnPitch = typicalAbilityOnPitch
        self.typicalOpponentReputation = typicalOpponentReputation
        self.belowNationalLeague = belowNationalLeague
    }
}

/// When a player is home-grown at his club: so many seasons there before an age.
public struct HomeGrownRule: Equatable, Sendable {
    public var seasons: Int
    public var beforeAge: Int

    public init(seasons: Int, beforeAge: Int) {
        self.seasons = seasons
        self.beforeAge = beforeAge
    }
}

/// Every number behind the Loans advice, each with its own evidence and source.
public struct LoanOutRules: Sendable {
    public var matchPoints: Parameter<MatchPointsRules>
    public var youthFloor: Parameter<YouthFloorRules>
    /// The points of a full youth match or friendly.
    public var youthGamePoints: Parameter<Int>
    /// Competitive full games a season at the club for a player who is not getting his matches, when the owner has
    /// entered none for him.
    public var stayingFullGames: Parameter<Double>
    public var tiers: Parameter<LoanTierRules>
    /// The share of a league's matches a regular starter starts.
    public var regularStarterShare: Parameter<Double>
    /// The months of the club's own season.
    public var seasonMonths: Parameter<Int>
    public var homeGrown: Parameter<HomeGrownRule>
    /// The oldest age the advice considers.
    public var considerToAge: Parameter<Int>

    public init(matchPoints: Parameter<MatchPointsRules>, youthFloor: Parameter<YouthFloorRules>,
                youthGamePoints: Parameter<Int>, stayingFullGames: Parameter<Double>, tiers: Parameter<LoanTierRules>,
                regularStarterShare: Parameter<Double>, seasonMonths: Parameter<Int>, homeGrown: Parameter<HomeGrownRule>,
                considerToAge: Parameter<Int>) {
        self.matchPoints = matchPoints
        self.youthFloor = youthFloor
        self.youthGamePoints = youthGamePoints
        self.stayingFullGames = stayingFullGames
        self.tiers = tiers
        self.regularStarterShare = regularStarterShare
        self.seasonMonths = seasonMonths
        self.homeGrown = homeGrown
        self.considerToAge = considerToAge
    }

    /// Each rule's name, evidence and source, in a fixed order.
    public var all: [(name: String, evidence: Evidence, source: String)] {
        [("matchPoints", matchPoints.evidence, matchPoints.source),
         ("youthFloor", youthFloor.evidence, youthFloor.source),
         ("youthGamePoints", youthGamePoints.evidence, youthGamePoints.source),
         ("stayingFullGames", stayingFullGames.evidence, stayingFullGames.source),
         ("tiers", tiers.evidence, tiers.source),
         ("regularStarterShare", regularStarterShare.evidence, regularStarterShare.source),
         ("seasonMonths", seasonMonths.evidence, seasonMonths.source),
         ("homeGrown", homeGrown.evidence, homeGrown.source),
         ("considerToAge", considerToAge.evidence, considerToAge.source)]
    }

    private static let research = "docs/Research/fm27-league-level-minutes-and-development.md"
    private static let design = "docs/superpowers/specs/2026-12-04-fm27-loans-tab-design.md"

    public static let fm27 = LoanOutRules(
        matchPoints: Parameter(
            MatchPointsRules(bandFloors: [20, 40, 60, 80, 100, 125, 150], targetPoints: 125, stepsFullMatch: 18,
                             abilityStep: 10, reputationStep: 500, weightDivisor: 40, weightBase: 0.5, weightFloor: 1.0,
                             ratioFloor: 1.0, ratioCap: 2.0, newLevelBonusMax: 1.5, newLevelBonusSlope: 0.5,
                             newLevelBonusAppearances: 60, establishedAppearances: 11, youthPathToAge: 18),
            .carriedOverFM26,
            source: "the FM24 match-points code as FM-Arena decoded it (LightningFlik, posts of 16 and 24 to 25 November "
                + "2026), \(research) Q1 (E2, E5): carried over from FM24, not yet measured in FM27"),
        youthFloor: Parameter(
            YouthFloorRules(highProfessionalismFrom: 15, middleProfessionalismFrom: 6, lowBandYoung: 3,
                            lowBandYoungMinimumPotential: 80, lowBandOther: 2),
            .carriedOverFM26,
            source: "the youth credit in the FM24 code, \(research) Q1, 'The monthly cap and the youth credit' (E2, E5)"),
        youthGamePoints: Parameter(
            25, .carriedOverFM26,
            source: "\(research) Q1: a U21 friendly gave 29 points and a youth match about 23 to 29 (E1, FM24)"),
        stayingFullGames: Parameter(
            6.3, .fm27Measured,
            source: "the owner's save, 2029/30: the median competitive full games of eleven U21-based players aged 17 "
                + "to 22, \(research), 'What the owner's save measured'"),
        tiers: Parameter(
            LoanTierRules(
                tierMinimumLevel: [17, 15, 13, 11, 9, 7, 0],
                comfortableTierFromAbility: [AbilityTier(minimumAbility: 150, tier: 2),
                                             AbilityTier(minimumAbility: 140, tier: 3),
                                             AbilityTier(minimumAbility: 130, tier: 4),
                                             AbilityTier(minimumAbility: 110, tier: 5),
                                             AbilityTier(minimumAbility: 90, tier: 6),
                                             AbilityTier(minimumAbility: 0, tier: 7)],
                typicalAbilityOnPitch: [167, 145, 130, 117, 110, 95, 75],
                typicalOpponentReputation: [7323, 6600, 5902, 5500, 5098, 3000, 3000],
                belowNationalLeague: LoanLeague(
                    name: "below the National League", nation: "England", reputation: 60, gamesPerSeason: 46,
                    monthsPerSeason: 10, evidence: .derived,
                    source: "the Loans design 6.3: no league is placed in Tier 7; costed at F's floor of 1.0")),
            .derived,
            source: "\(research) Part 2 and its CA to tier table; CA 120 to 129 at Tier 5 and 150 or more at Tier 2 are "
                + "this project's reading of the table's split cells; typical opponents' reputation from sortitoutsi's "
                + "FM27 averages for the English divisions, the tiers between them taken midway"),
        regularStarterShare: Parameter(
            0.8, .derived,
            source: "\(design) 6.5: Sports Interactive's 'the majority of matches in the starting eleven', set at 0.8 "
                + "by the owner's loanees on full-season loans in 2029/30, who started 22 to 46 games; no measurement "
                + "exists (docs/Research/fm27-loan-playing-time.md)"),
        seasonMonths: Parameter(10, .derived, source: "\(design) 6.2: the club's season, August to May"),
        homeGrown: Parameter(
            HomeGrownRule(seasons: 3, beforeAge: 21), .carriedOverFM26,
            source: "FM26 squad-registration rules (FMTweak, 'FM27 Squad Registration Explained'), \(research) Q9 "
                + "(E14), to check in FM27"),
        considerToAge: Parameter(
            23, .carriedOverFM26,
            source: "\(research) Part 3: from 24 a loan adds little growth, at most about +1 CA a month at the top "
                + "band (E1, FM24)"))
}
