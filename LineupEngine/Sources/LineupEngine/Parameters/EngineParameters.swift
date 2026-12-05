/// One step of the familiarity table: a player with at least `minimum` familiarity plays at `factor`.
public struct FamiliarityStep: Sendable, Equatable {
    public let minimum: Int
    public let factor: Double

    public init(minimum: Int, factor: Double) {
        self.minimum = minimum
        self.factor = factor
    }
}

/// What a position rating below 20 costs a player at that position, in attribute points: `perPoint` for each rating
/// point below 20, with a rating under `heldAt` read as `heldAt`.
public struct FamiliarityCost: Sendable, Equatable {
    public let perPoint: Double
    public let heldAt: Int

    public init(perPoint: Double, heldAt: Int) {
        self.perPoint = perPoint
        self.heldAt = heldAt
    }

    /// The cost at `rating`, never below 0.
    public func points(at rating: Int) -> Double {
        max(0, perPoint * Double(20 - max(rating, heldAt)))
    }

    /// A cost a point that is a number of 0 or more, held at a rating from 1 to 20.
    public var isUsable: Bool { perPoint.isFinite && perPoint >= 0 && (1...20).contains(heldAt) }
}

/// The condition floor of a player prone to injury: from this Injury Proneness he is left out below `floor`, when that
/// is higher than the standard `conditionFloor`. It holds the floor itself and not a step above the standard one, so
/// no two fractions are added.
public struct InjuryProneFloorRule: Sendable, Equatable {
    public let fromInjuryProneness: Int
    public let floor: Double

    public init(fromInjuryProneness: Int, floor: Double) {
        self.fromInjuryProneness = fromInjuryProneness
        self.floor = floor
    }
}

/// How the game lowers a jaded player's match sharpness when a match starts. Above `line`, one percentage point of
/// sharpness comes off for every `jadednessPerPoint` of jadedness over it, down to `floor` (a fraction of 1) and no
/// further; a player above the line whose sharpness is already under the floor kicks off at the floor.
public struct KickOffSharpnessRule: Sendable, Equatable {
    public let line: Double
    public let jadednessPerPoint: Double
    public let floor: Double

    public init(line: Double, jadednessPerPoint: Double, floor: Double) {
        self.line = line
        self.jadednessPerPoint = jadednessPerPoint
        self.floor = floor
    }
}

/// One step of a consecutive-starts table: a player who has started at least `starts` matches in quick succession plays at `factor`.
public struct ConsecutiveStartStep: Sendable, Equatable {
    public let starts: Int
    public let factor: Double

    public init(starts: Int, factor: Double) {
        self.starts = starts
        self.factor = factor
    }
}

/// How a player's own jadedness limit is worked out: a base by age (the standard jadedness threshold when no age
/// band applies), changed by Natural Fitness, Stamina and Injury Proneness, then kept within `lowest` to `highest`.
public struct RestLimitRules: Sendable, Equatable {
    /// At this age and over the base is `oldestBase`.
    public var oldestFromAge: Int
    public var oldestBase: Int
    /// From this age up to `oldestFromAge` the base is `olderBase`.
    public var olderFromAge: Int
    public var olderBase: Int
    /// Under this age the base is `youngBase`.
    public var youngUnderAge: Int
    public var youngBase: Int
    /// Natural Fitness below `naturalFitnessBelow` changes the limit by `naturalFitnessLowChange`;
    /// at `naturalFitnessFrom` or over, by `naturalFitnessHighChange`.
    public var naturalFitnessBelow: Int
    public var naturalFitnessLowChange: Int
    public var naturalFitnessFrom: Int
    public var naturalFitnessHighChange: Int
    /// Stamina below `staminaBelow` changes the limit by `staminaLowChange`; at `staminaFrom` or over, by `staminaHighChange`.
    public var staminaBelow: Int
    public var staminaLowChange: Int
    public var staminaFrom: Int
    public var staminaHighChange: Int
    /// Injury Proneness at `injuryPronenessFrom` or over changes the limit by `injuryPronenessHighChange`;
    /// at `injuryPronenessUpTo` or under, by `injuryPronenessLowChange`.
    public var injuryPronenessFrom: Int
    public var injuryPronenessHighChange: Int
    public var injuryPronenessUpTo: Int
    public var injuryPronenessLowChange: Int
    public var lowest: Int
    public var highest: Int

    public init(oldestFromAge: Int, oldestBase: Int, olderFromAge: Int, olderBase: Int, youngUnderAge: Int, youngBase: Int,
                naturalFitnessBelow: Int, naturalFitnessLowChange: Int, naturalFitnessFrom: Int, naturalFitnessHighChange: Int,
                staminaBelow: Int, staminaLowChange: Int, staminaFrom: Int, staminaHighChange: Int,
                injuryPronenessFrom: Int, injuryPronenessHighChange: Int, injuryPronenessUpTo: Int, injuryPronenessLowChange: Int,
                lowest: Int, highest: Int) {
        self.oldestFromAge = oldestFromAge; self.oldestBase = oldestBase
        self.olderFromAge = olderFromAge; self.olderBase = olderBase
        self.youngUnderAge = youngUnderAge; self.youngBase = youngBase
        self.naturalFitnessBelow = naturalFitnessBelow; self.naturalFitnessLowChange = naturalFitnessLowChange
        self.naturalFitnessFrom = naturalFitnessFrom; self.naturalFitnessHighChange = naturalFitnessHighChange
        self.staminaBelow = staminaBelow; self.staminaLowChange = staminaLowChange
        self.staminaFrom = staminaFrom; self.staminaHighChange = staminaHighChange
        self.injuryPronenessFrom = injuryPronenessFrom; self.injuryPronenessHighChange = injuryPronenessHighChange
        self.injuryPronenessUpTo = injuryPronenessUpTo; self.injuryPronenessLowChange = injuryPronenessLowChange
        self.lowest = lowest; self.highest = highest
    }
}

/// One step of an age table: a player aged `upTo` or under, and above the step before, takes `factor`.
public struct AgeFactorStep: Sendable, Equatable {
    public let upTo: Int
    public let factor: Double

    public init(upTo: Int, factor: Double) {
        self.upTo = upTo
        self.factor = factor
    }
}

/// One step of the development floor's table: a player aged `upToAge` or under, and above the step before, takes
/// `factor`.
public struct AgeFactor: Equatable, Sendable {
    public let upToAge: Int
    public let factor: Double

    public init(upToAge: Int, factor: Double) {
        self.upToAge = upToAge
        self.factor = factor
    }
}

/// How quickly a player is likely to learn a new position, from 0 to 1: a weighted sum of his Versatility, an age
/// factor, his Professionalism and his room to grow. The weights add up to 1.
public struct LearnabilityRules: Sendable, Equatable {
    public var versatilityWeight: Double
    public var ageWeight: Double
    public var professionalismWeight: Double
    public var roomToGrowWeight: Double
    /// Versatility and Professionalism count as their value over this.
    public var attributeMaximum: Double
    /// Versatility below this counts at `lowVersatilityFactor` times its share.
    public var lowVersatilityBelow: Int
    public var lowVersatilityFactor: Double
    /// Youngest first; the first step whose `upTo` is at least his age gives the age factor.
    public var ageSteps: [AgeFactorStep]
    /// The age factor above every step.
    public var ageAbove: Double
    /// Room to grow is potential ability minus current ability over this, kept within 0 to 1.
    public var roomToGrowSpan: Double

    public init(versatilityWeight: Double, ageWeight: Double, professionalismWeight: Double, roomToGrowWeight: Double,
                attributeMaximum: Double, lowVersatilityBelow: Int, lowVersatilityFactor: Double,
                ageSteps: [AgeFactorStep], ageAbove: Double, roomToGrowSpan: Double) {
        self.versatilityWeight = versatilityWeight; self.ageWeight = ageWeight
        self.professionalismWeight = professionalismWeight; self.roomToGrowWeight = roomToGrowWeight
        self.attributeMaximum = attributeMaximum
        self.lowVersatilityBelow = lowVersatilityBelow; self.lowVersatilityFactor = lowVersatilityFactor
        self.ageSteps = ageSteps; self.ageAbove = ageAbove
        self.roomToGrowSpan = roomToGrowSpan
    }
}

/// A move from one position to another, as the retraining table keys it.
public struct PositionTransition: Hashable, Sendable {
    public let from: Position
    public let to: Position

    public init(from: Position, to: Position) {
        self.from = from
        self.to = to
    }
}

/// How hard it is to retrain from one position to another, and which of a player's positions he retrains from.
public struct RetrainingTransitions: Sendable, Equatable {
    /// The classes the table names; a move it does not name takes the default below.
    public var pairs: [PositionTransition: RetrainingDifficulty]
    /// A move between two positions of the same group takes `sameGroupDifficulty`; any other unnamed move `otherDifficulty`.
    public var defensiveGroup: Set<Position>
    public var attackingGroup: Set<Position>
    public var sameGroupDifficulty: RetrainingDifficulty
    public var otherDifficulty: RetrainingDifficulty
    /// A player retrains from one of his positions at this familiarity or over; with none, from his best.
    public var fromFamiliarity: Int

    public init(pairs: [PositionTransition: RetrainingDifficulty], defensiveGroup: Set<Position>, attackingGroup: Set<Position>,
                sameGroupDifficulty: RetrainingDifficulty, otherDifficulty: RetrainingDifficulty, fromFamiliarity: Int) {
        self.pairs = pairs
        self.defensiveGroup = defensiveGroup; self.attackingGroup = attackingGroup
        self.sameGroupDifficulty = sameGroupDifficulty; self.otherDifficulty = otherDifficulty
        self.fromFamiliarity = fromFamiliarity
    }

    /// The table's class for the move, or the default for its groups.
    public func difficulty(from: Position, to: Position) -> RetrainingDifficulty {
        if let named = pairs[PositionTransition(from: from, to: to)] { return named }
        let sameGroup = (defensiveGroup.contains(from) && defensiveGroup.contains(to))
            || (attackingGroup.contains(from) && attackingGroup.contains(to))
        return sameGroup ? sameGroupDifficulty : otherDifficulty
    }
}

/// A span of weeks, `fewest` to `most`.
public struct WeekRange: Sendable, Equatable {
    public let fewest: Int
    public let most: Int

    public init(fewest: Int, most: Int) {
        self.fewest = fewest
        self.most = most
    }

    /// Halfway between the ends.
    public var middle: Double { Double(fewest + most) / 2 }
}

/// How long each class of retraining takes. An inversion has no range: it is never recommended.
public struct RetrainingWeeks: Sendable, Equatable {
    public var fluid: WeekRange
    public var structural: WeekRange
    public var spatial: WeekRange

    public init(fluid: WeekRange, structural: WeekRange, spatial: WeekRange) {
        self.fluid = fluid; self.structural = structural; self.spatial = spatial
    }
}

/// What makes one player's retraining quicker or slower than the middle of its class's range: his age, his
/// Versatility and a head start from the familiarity he already has. The weeks are never fewer than `minimumWeeks`.
public struct RetrainingPace: Sendable, Equatable {
    /// Youngest first; the first step whose `upTo` is at least his age gives the factor.
    public var ageSteps: [AgeFactorStep]
    /// The age factor above every step.
    public var ageAbove: Double
    /// Versatility at `highVersatilityFrom` or over takes `highVersatilityFactor`; at `lowVersatilityUpTo` or under,
    /// `lowVersatilityFactor`; between them, no change.
    public var highVersatilityFrom: Int
    public var highVersatilityFactor: Double
    public var lowVersatilityUpTo: Int
    public var lowVersatilityFactor: Double
    /// Highest minimum first; the first step his familiarity at the new position reaches applies. Below every step, no change.
    public var headStartSteps: [FamiliarityStep]
    public var minimumWeeks: Int

    public init(ageSteps: [AgeFactorStep], ageAbove: Double, highVersatilityFrom: Int, highVersatilityFactor: Double,
                lowVersatilityUpTo: Int, lowVersatilityFactor: Double, headStartSteps: [FamiliarityStep], minimumWeeks: Int) {
        self.ageSteps = ageSteps; self.ageAbove = ageAbove
        self.highVersatilityFrom = highVersatilityFrom; self.highVersatilityFactor = highVersatilityFactor
        self.lowVersatilityUpTo = lowVersatilityUpTo; self.lowVersatilityFactor = lowVersatilityFactor
        self.headStartSteps = headStartSteps
        self.minimumWeeks = minimumWeeks
    }
}

/// The points the loan review gives a player on loan at the club. Its thresholds are the removal rules'.
public struct LoanReviewRules: Sendable, Equatable {
    public var weakestPoints: Int
    public var firstElevenPoints: Int
    public var secondElevenPoints: Int
    public var neitherElevenPoints: Int
    public var farBelowAveragePoints: Int
    public var belowAveragePoints: Int
    public var injuryPronenessPoints: Int
    /// At this score or over the loan should end early.
    public var endEarlyFrom: Int
    /// At this score or over, and below `endEarlyFrom`, the loan should not be extended.
    public var doNotExtendFrom: Int

    public init(weakestPoints: Int, firstElevenPoints: Int, secondElevenPoints: Int, neitherElevenPoints: Int,
                farBelowAveragePoints: Int, belowAveragePoints: Int,
                injuryPronenessPoints: Int, endEarlyFrom: Int, doNotExtendFrom: Int) {
        self.weakestPoints = weakestPoints
        self.firstElevenPoints = firstElevenPoints; self.secondElevenPoints = secondElevenPoints
        self.neitherElevenPoints = neitherElevenPoints
        self.farBelowAveragePoints = farBelowAveragePoints; self.belowAveragePoints = belowAveragePoints
        self.injuryPronenessPoints = injuryPronenessPoints
        self.endEarlyFrom = endEarlyFrom; self.doNotExtendFrom = doNotExtendFrom
    }
}

/// The points Player Removal gives a player of the club's own for each rule that applies, apart from the wage rules,
/// and the loan review's. Of a pair of lines ("under 8 / exactly 8") only the stronger applies. "Room to grow" is
/// potential ability minus current ability over current ability. A player with an outlook (`Development.outlooks`) is
/// scored on one line from his reach in place of the elevens, weakest and ability lines, from the points for the
/// elevens, the weakest and far below the average; the Professionalism and Ambition lines do not apply to him.
public struct RemovalRules: Sendable, Equatable {
    /// A player out of contract, or on a full-time or youth contract with 0 months left: reading 0 months as no contract is the
    /// owner's decision of 13 November 2026, to be double checked against the game. Unknown months left take no points
    /// here. A contract type this tool does not read takes no points.
    public var notFullTimePoints: Int
    public var firstElevenPoints: Int
    public var secondElevenPoints: Int
    public var neitherElevenPoints: Int
    /// This share of the players assessed, rounded down, are the weakest: ranked by their best share of a slot's
    /// first-choice rating (their rating there over the first choice's), not by raw rating.
    public var weakestShare: Double
    public var weakestPoints: Int
    /// Current ability under this share of the squad average takes `farBelowAveragePoints`; under the average,
    /// `belowAveragePoints`.
    public var farBelowAverageShare: Double
    public var farBelowAveragePoints: Int
    public var belowAveragePoints: Int
    /// From 1 month left up to `contractEndingSoonUpTo` takes `contractEndingSoonPoints`; from there up to
    /// `contractEndingUpTo`, `contractEndingPoints`.
    public var contractEndingSoonUpTo: Int
    public var contractEndingSoonPoints: Int
    public var contractEndingUpTo: Int
    public var contractEndingPoints: Int
    /// Consistency under `consistencyLowBelow` and Important Matches under `importantMatchesBelow` are cautions at no
    /// points (Player Removal, the loan review and Scouting): the lines are carried over from FM26, and that neither
    /// earns points is FM27 measured.
    public var consistencyLowBelow: Int
    public var importantMatchesBelow: Int
    public var injuryPronenessAbove: Int
    public var injuryPronenessPoints: Int
    /// Professionalism below `professionalismLowBelow` takes `professionalismLowPoints`; from there up to
    /// `professionalismFairUpTo`, `professionalismFairPoints`.
    public var professionalismLowBelow: Int
    public var professionalismLowPoints: Int
    public var professionalismFairUpTo: Int
    public var professionalismFairPoints: Int
    public var ambitionBelow: Int
    public var ambitionPoints: Int
    public var controversyAbove: Int
    public var controversyPoints: Int
    public var temperamentBelow: Int
    public var temperamentPoints: Int
    /// A false prospect: aged `falseProspectUpToAge` or under, needing more than `falseProspectRateAbove` ability points
    /// a year to reach his potential by `falseProspectTargetAge`, with Professionalism below `falseProspectProfessionalismBelow`.
    /// It is marked on the advice and carries no points.
    public var falseProspectUpToAge: Int
    public var falseProspectTargetAge: Int
    public var falseProspectRateAbove: Double
    public var falseProspectProfessionalismBelow: Int
    /// Aged `stallingFromAge` to `stallingUpToAge`, current ability under the squad average, room to grow under
    /// `stallingRoomBelow`.
    public var stallingFromAge: Int
    public var stallingUpToAge: Int
    public var stallingRoomBelow: Double
    public var stallingPoints: Int
    /// A mentor: aged `mentorFromAge` or over with Professionalism `mentorProfessionalismFrom` or over; `mentorPoints`
    /// with Determination `mentorDeterminationFrom` or over, `lesserMentorPoints` with less.
    public var mentorFromAge: Int
    public var mentorProfessionalismFrom: Int
    public var mentorDeterminationFrom: Int
    public var mentorPoints: Int
    public var lesserMentorPoints: Int
    /// Not a mentor, aged `noGrowthFromAge` or over with room to grow under `noGrowthRoomBelow`.
    public var noGrowthFromAge: Int
    public var noGrowthRoomBelow: Double
    public var noGrowthPoints: Int
    /// Not a mentor, aged `oldFromAge` or over.
    public var oldFromAge: Int
    public var oldPoints: Int
    /// A critical player with this many months left or fewer may be released by mutual termination.
    public var terminateWithinMonths: Int
    public var loanReview: LoanReviewRules

    public init(notFullTimePoints: Int, firstElevenPoints: Int, secondElevenPoints: Int, neitherElevenPoints: Int,
                weakestShare: Double, weakestPoints: Int,
                farBelowAverageShare: Double, farBelowAveragePoints: Int, belowAveragePoints: Int,
                contractEndingSoonUpTo: Int, contractEndingSoonPoints: Int, contractEndingUpTo: Int, contractEndingPoints: Int,
                consistencyLowBelow: Int, importantMatchesBelow: Int, injuryPronenessAbove: Int, injuryPronenessPoints: Int,
                professionalismLowBelow: Int, professionalismLowPoints: Int,
                professionalismFairUpTo: Int, professionalismFairPoints: Int,
                ambitionBelow: Int, ambitionPoints: Int, controversyAbove: Int, controversyPoints: Int,
                temperamentBelow: Int, temperamentPoints: Int,
                falseProspectUpToAge: Int, falseProspectTargetAge: Int, falseProspectRateAbove: Double,
                falseProspectProfessionalismBelow: Int,
                stallingFromAge: Int, stallingUpToAge: Int, stallingRoomBelow: Double, stallingPoints: Int,
                mentorFromAge: Int, mentorProfessionalismFrom: Int, mentorDeterminationFrom: Int,
                mentorPoints: Int, lesserMentorPoints: Int,
                noGrowthFromAge: Int, noGrowthRoomBelow: Double, noGrowthPoints: Int, oldFromAge: Int, oldPoints: Int,
                terminateWithinMonths: Int, loanReview: LoanReviewRules) {
        self.notFullTimePoints = notFullTimePoints
        self.firstElevenPoints = firstElevenPoints; self.secondElevenPoints = secondElevenPoints
        self.neitherElevenPoints = neitherElevenPoints
        self.weakestShare = weakestShare; self.weakestPoints = weakestPoints
        self.farBelowAverageShare = farBelowAverageShare; self.farBelowAveragePoints = farBelowAveragePoints
        self.belowAveragePoints = belowAveragePoints
        self.contractEndingSoonUpTo = contractEndingSoonUpTo; self.contractEndingSoonPoints = contractEndingSoonPoints
        self.contractEndingUpTo = contractEndingUpTo; self.contractEndingPoints = contractEndingPoints
        self.consistencyLowBelow = consistencyLowBelow; self.importantMatchesBelow = importantMatchesBelow
        self.injuryPronenessAbove = injuryPronenessAbove; self.injuryPronenessPoints = injuryPronenessPoints
        self.professionalismLowBelow = professionalismLowBelow; self.professionalismLowPoints = professionalismLowPoints
        self.professionalismFairUpTo = professionalismFairUpTo; self.professionalismFairPoints = professionalismFairPoints
        self.ambitionBelow = ambitionBelow; self.ambitionPoints = ambitionPoints
        self.controversyAbove = controversyAbove; self.controversyPoints = controversyPoints
        self.temperamentBelow = temperamentBelow; self.temperamentPoints = temperamentPoints
        self.falseProspectUpToAge = falseProspectUpToAge; self.falseProspectTargetAge = falseProspectTargetAge
        self.falseProspectRateAbove = falseProspectRateAbove
        self.falseProspectProfessionalismBelow = falseProspectProfessionalismBelow
        self.stallingFromAge = stallingFromAge; self.stallingUpToAge = stallingUpToAge
        self.stallingRoomBelow = stallingRoomBelow; self.stallingPoints = stallingPoints
        self.mentorFromAge = mentorFromAge; self.mentorProfessionalismFrom = mentorProfessionalismFrom
        self.mentorDeterminationFrom = mentorDeterminationFrom
        self.mentorPoints = mentorPoints; self.lesserMentorPoints = lesserMentorPoints
        self.noGrowthFromAge = noGrowthFromAge; self.noGrowthRoomBelow = noGrowthRoomBelow; self.noGrowthPoints = noGrowthPoints
        self.oldFromAge = oldFromAge; self.oldPoints = oldPoints
        self.terminateWithinMonths = terminateWithinMonths
        self.loanReview = loanReview
    }
}

/// Wage rules for a player of the club's own who is in neither eleven: a wage above `highMultiple` times the squad's
/// median takes `highPoints`; above the median, `abovePoints`. A median of 0 applies neither.
public struct RemovalWageRules: Sendable, Equatable {
    public var highMultiple: Double
    public var highPoints: Int
    public var abovePoints: Int

    public init(highMultiple: Double, highPoints: Int, abovePoints: Int) {
        self.highMultiple = highMultiple; self.highPoints = highPoints; self.abovePoints = abovePoints
    }
}

/// The scores at and above which a removal advice is critical, high or medium; below `medium` it is keep.
public struct RemovalLevels: Sendable, Equatable {
    public var critical: Int
    public var high: Int
    public var medium: Int

    public init(critical: Int, high: Int, medium: Int) {
        self.critical = critical; self.high = high; self.medium = medium
    }
}

/// A bigger match within `withinDays` days after this one multiplies the suggested importance's score by `factor`.
public struct BiggerMatchStep: Sendable, Equatable {
    public var withinDays: Int
    public var factor: Double

    public init(withinDays: Int, factor: Double) {
        self.withinDays = withinDays; self.factor = factor
    }
}

/// The numbers behind the suggested importance of a fixture: a base for the competition, a factor for the opponent,
/// schedule factors, the lines between the levels and the rule for suggesting Sharpness.
public struct ImportanceSuggestionRules: Sendable, Equatable {
    /// A league match's base when the club is in contention (the usual case); the other situations have their own below.
    public var leagueBase: Double
    public var leagueTitleRaceBase: Double
    public var leagueMidTableBase: Double
    public var leagueNothingToPlayForBase: Double
    public var cupBase: Double
    public var minorCupBase: Double
    public var friendlyBase: Double
    public var unsetBase: Double
    public var muchStrongerFactor: Double
    public var strongerFactor: Double
    public var similarFactor: Double
    public var weakerFactor: Double
    public var muchWeakerFactor: Double
    public var unsetOpponentFactor: Double
    /// The next match is "bigger" when its base times its opponent factor is at least this and greater than this one's.
    public var biggerMatchFrom: Double
    /// Tightest first; only the first step that applies is used.
    public var biggerMatchSteps: [BiggerMatchStep]
    /// This many matches or more before the fixture, within a window of `crowdedWindowDays` days that ends on the match
    /// day (so from `crowdedWindowDays − 1` days before up to the day before), take `crowdedFactor`.
    public var crowdedWindowDays: Int
    public var crowdedMatches: Int
    public var crowdedFactor: Double
    /// This many days or more since the last match, with no reduction applying, take `restedFactor`.
    public var restedAfterDays: Int
    public var restedFactor: Double
    public var highFrom: Double
    public var mediumFrom: Double
    /// Sharpness is suggested for a score below `sharpnessBelowScore`, with the next match at least
    /// `sharpnessMinDaysToNext` days later and at least `sharpnessMinPlayers` of the first eleven below `sharpnessBelow`.
    public var sharpnessBelowScore: Double
    public var sharpnessMinDaysToNext: Int
    public var sharpnessMinPlayers: Int
    public var sharpnessBelow: Double

    public init(leagueBase: Double, leagueTitleRaceBase: Double, leagueMidTableBase: Double,
                leagueNothingToPlayForBase: Double, cupBase: Double, minorCupBase: Double, friendlyBase: Double, unsetBase: Double,
                muchStrongerFactor: Double, strongerFactor: Double, similarFactor: Double, weakerFactor: Double,
                muchWeakerFactor: Double, unsetOpponentFactor: Double, biggerMatchFrom: Double,
                biggerMatchSteps: [BiggerMatchStep], crowdedWindowDays: Int, crowdedMatches: Int, crowdedFactor: Double,
                restedAfterDays: Int, restedFactor: Double, highFrom: Double, mediumFrom: Double,
                sharpnessBelowScore: Double, sharpnessMinDaysToNext: Int, sharpnessMinPlayers: Int, sharpnessBelow: Double) {
        self.leagueBase = leagueBase; self.leagueTitleRaceBase = leagueTitleRaceBase
        self.leagueMidTableBase = leagueMidTableBase; self.leagueNothingToPlayForBase = leagueNothingToPlayForBase
        self.cupBase = cupBase; self.minorCupBase = minorCupBase
        self.friendlyBase = friendlyBase; self.unsetBase = unsetBase
        self.muchStrongerFactor = muchStrongerFactor; self.strongerFactor = strongerFactor
        self.similarFactor = similarFactor; self.weakerFactor = weakerFactor
        self.muchWeakerFactor = muchWeakerFactor; self.unsetOpponentFactor = unsetOpponentFactor
        self.biggerMatchFrom = biggerMatchFrom; self.biggerMatchSteps = biggerMatchSteps
        self.crowdedWindowDays = crowdedWindowDays; self.crowdedMatches = crowdedMatches; self.crowdedFactor = crowdedFactor
        self.restedAfterDays = restedAfterDays; self.restedFactor = restedFactor
        self.highFrom = highFrom; self.mediumFrom = mediumFrom
        self.sharpnessBelowScore = sharpnessBelowScore; self.sharpnessMinDaysToNext = sharpnessMinDaysToNext
        self.sharpnessMinPlayers = sharpnessMinPlayers; self.sharpnessBelow = sharpnessBelow
    }
}

/// Lets `EngineParameters.all` list every stored `Parameter` whatever its value type.
protocol ParameterProtocol {
    var evidence: Evidence { get }
    var source: String { get }
}

extension Parameter: ParameterProtocol {}

/// Every number a rating or selection rule uses, each with its evidence level and source, apart from the
/// weights, curves and shares that belong to a `RatingProfile`.
public struct EngineParameters: Sendable {
    public var consensusCap: Parameter<Double>
    public var balanceBonus: Parameter<Double>
    public var thresholdPenaltyPerPoint: Parameter<Double>
    public var thresholdPenaltyFloor: Parameter<Double>
    /// The role score of a role that lists no key or preferable attributes.
    public var emptyRoleScore: Parameter<Double>
    /// Highest minimum first. A familiarity below every minimum takes the last step's factor. Since 2 December 2026
    /// these apply at the goalkeeper's position, to a goalkeeper at an outfield position, and at every position under
    /// the FM26 reference configuration; everywhere else `familiarityCost` does.
    public var familiaritySteps: Parameter<[FamiliarityStep]>
    /// What an outfield player's position rating costs him at an outfield position. `RatingEngine` reads the cost on
    /// his own rating there: the share he would lose with every attribute that many points lower.
    public var familiarityCost: Parameter<FamiliarityCost>
    public var defensivePhaseWeightIP: Parameter<Double>
    public var otherPhaseWeightIP: Parameter<Double>
    public var outOfPositionBelow: Parameter<Int>
    /// What a starter's condition costs, in attribute points (fraction of 1, straight lines between points). Read with `conditionCostUntested`.
    public var conditionCost: Parameter<[CostPoint]>
    /// The end of the condition curve the lab did not test.
    public var conditionCostUntested: Parameter<[CostPoint]>
    /// What a starter's match sharpness costs, in attribute points. Read with `sharpnessCostUntested`.
    public var sharpnessCost: Parameter<[CostPoint]>
    /// The end of the sharpness curve the lab did not test.
    public var sharpnessCostUntested: Parameter<[CostPoint]>
    /// The sharpness a jaded player kicks off with, from his stored sharpness and his jadedness. It is all jadedness
    /// costs in a match: the sharpness cost is read at this sharpness.
    public var kickOffSharpness: Parameter<KickOffSharpnessRule>
    /// A player below this condition is kept out at every match importance. Read a player's own floor through
    /// `RiskRules.conditionFloor(for:parameters:)`, which also knows `injuryProneFloor`.
    public var conditionFloor: Parameter<Double>
    /// The higher floor of a player prone to injury.
    public var injuryProneFloor: Parameter<InjuryProneFloorRule>
    /// A player above this jadedness is kept out of everything except high-importance matches.
    public var jadedThreshold: Parameter<Int>

    /// Condition lost over a full match at average Stamina and a load of 1.
    public var matchConditionCost: Parameter<Double>
    /// How much each Stamina point above 10 cuts the match condition cost (and each point below raises it).
    public var staminaCostPerPoint: Parameter<Double>
    /// Multiplies the match condition cost by position; every position is listed.
    public var positionConditionLoad: Parameter<[Position: Double]>
    /// Condition regained on a day without a match at average Natural Fitness, by current condition; the same whatever
    /// the day's training.
    public var conditionRecoveryPerDay: Parameter<[CurvePoint]>
    /// Each Natural Fitness point above 10 raises daily condition recovery by this fraction (below 10 it lowers it).
    public var naturalFitnessRecoveryPerPoint: Parameter<Double>
    /// Match sharpness gained per minute played before the taper.
    public var sharpnessGainPerMinute: Parameter<Double>
    /// Multiplies the sharpness gain by current sharpness.
    public var sharpnessGainTaper: Parameter<[CurvePoint]>
    /// Sharpness lost per day without a match at Natural Fitness 10, from the second day after a match.
    public var sharpnessDecayPerDay: Parameter<Double>
    /// Each Natural Fitness point above 10 cuts sharpness decay by this fraction.
    public var sharpnessDecayNaturalFitnessPerPoint: Parameter<Double>
    /// Above `from`, a day's sharpness loss is `perDay` in place of `sharpnessDecayPerDay`; Natural Fitness cuts both.
    public var sharpnessDecayHigh: Parameter<SharpnessDecayStep>
    /// Sharpness does not decay below this.
    public var sharpnessFloor: Parameter<Double>
    /// Jadedness gained per match.
    public var jadednessPerMatch: Parameter<Double>
    /// Training by condition band: where each band starts, and the jadedness a night takes off by the day's training
    /// and the night after a match, for a player whose own rate is not measured.
    public var trainingRecovery: Parameter<TrainingRecovery>
    /// Jadedness does not fall below this.
    public var jadednessFloor: Parameter<Double>
    /// Minutes a starter is assumed to play.
    public var assumedMinutes: Parameter<Double>
    /// A start extends a run of consecutive starts only when it came within this many days of the next match.
    public var consecutiveStartWindowDays: Parameter<Int>

    /// Factor on a loaned-in player's match-day value, by match importance.
    public var loanedInFactor: Parameter<[Importance: Double]>
    /// By in-possession position, the steps of a run of consecutive starts; the highest step reached applies.
    public var consecutiveStartSteps: Parameter<[Position: [ConsecutiveStartStep]]>
    /// Sharpness (fraction of 1) at and above which a player needs no minutes for sharpness.
    public var sharpnessNeedFull: Parameter<Double>
    /// Sharpness (fraction of 1) at and below which a player's need for minutes is greatest.
    public var sharpnessNeedMost: Parameter<Double>
    /// The most a lesser fixture favours an unsharp player, as a fraction of his value, at greatest need.
    public var sharpnessNeedStrengthLow: Parameter<Double>
    /// The most a sharpness fixture favours an unsharp first or second eleven player, as a fraction of his value.
    public var sharpnessNeedStrengthBuild: Parameter<Double>
    /// Factor on a first or second eleven player who is already fully sharp in a sharpness fixture.
    public var fullySharpFactor: Parameter<Double>
    /// A prospect's potential ability is at least this multiple of his current ability.
    public var prospectHeadroom: Parameter<Double>
    /// The development floor: the factor on a developing prospect's value in a low or sharpness fixture, by age. The
    /// first step whose `upToAge` is at or above his age applies; past the last there is none.
    public var developmentFactors: Parameter<[AgeFactor]>
    /// The floor for a player aged `developmentLowProfessionalismUpToAge` or under with Professionalism at most
    /// `developmentLowProfessionalismUpTo`, in place of his age's.
    public var developmentFactorLowProfessionalism: Parameter<Double>
    public var developmentLowProfessionalismUpTo: Parameter<Int>
    public var developmentLowProfessionalismUpToAge: Parameter<Int>
    /// A player who has started this many matches in the last `developmentMonthDays` days before a fixture has had his
    /// matches for the month: no development favour.
    public var developmentStartsPerMonth: Parameter<Int>
    public var developmentMonthDays: Parameter<Int>
    /// The successor's favour, in place of the floor at a slot where a young player is expected to pass the first
    /// choice: the factor in a low or sharpness fixture, and in a medium one.
    public var successorFactorLow: Parameter<Double>
    public var successorFactorMedium: Parameter<Double>
    /// In a medium fixture only this many successors are favoured, those closest to their first choices.
    public var successorsFavouredAtMedium: Parameter<Int>
    /// A player of this age or under is a successor only where he is close, not merely on course.
    public var successorCloseOnlyUpToAge: Parameter<Int>
    /// Factor on the value, in a low or sharpness fixture, of a player the owner has marked to sell or to loan out;
    /// 1 switches the rule off.
    public var shopWindowFactor: Parameter<Double>
    /// Lowest familiarity at which a retrainee is favoured in a low or sharpness fixture.
    public var retrainingFromFamiliarity: Parameter<Int>
    /// Lowest familiarity at which a retrainee is favoured in a medium fixture.
    public var retrainingFromFamiliarityMedium: Parameter<Int>
    /// Familiarity at and above which a retrainee is no longer favoured.
    public var retrainingUntilFamiliarity: Parameter<Int>
    /// Factor on a retrainee's value in a low or sharpness fixture.
    public var retrainingFactorLow: Parameter<Double>
    /// Factor on a retrainee's value in a medium fixture.
    public var retrainingFactorMedium: Parameter<Double>
    /// How many recent starts in one slot count as holding it.
    public var stabilityAnchorRun: Parameter<Int>
    /// Bonus, at stability 1, for having held the slot for the whole anchor run.
    public var stabilityAnchorBonus: Parameter<Double>
    /// Bonus, at stability 1, for having played the slot in the most recent match.
    public var stabilityRecentBonus: Parameter<Double>
    /// How much each match importance counts when a start today is weighed against a more important fixture later.
    public var importanceWeights: Parameter<[Importance: Double]>
    /// The most saving a player for later fixtures can cost him in one fixture, in rating points.
    public var savingCostCeiling: Parameter<Double>
    /// An adjustment that costs a left-out player less than this many rating points is not named as the reason,
    /// unless no adjustment that held him back reaches it.
    public var omissionReasonMinimumLoss: Parameter<Double>
    /// The least familiarity, in both phases, at which an outfield player counts as an option for an outfield slot
    /// (`Depth.isOption`); between goal and outfield the line is `outOfPositionBelow`.
    public var depthCoverFamiliarity: Parameter<Int>
    /// The least familiarity, in both phases, at which an option counts as solid cover.
    public var depthSolidFamiliarity: Parameter<Int>
    /// A slot with fewer solid options who are not injured (and not first choice elsewhere) than this is thin.
    public var depthThinBelow: Parameter<Int>
    /// An option counts as cover only if he rates at least this share of the slot's first choice's rating there.
    public var depthCoverShare: Parameter<Double>
    /// How a player's own jadedness limit, for rest advice, differs from the standard `jadedThreshold`.
    public var restLimitRules: Parameter<RestLimitRules>
    /// A player above this share of his jadedness limit is worth watching.
    public var restWatchShare: Parameter<Double>
    /// A player more than this far above his jadedness limit needs a holiday.
    public var holidayMargin: Parameter<Int>
    /// Jadedness lost per day on holiday.
    public var holidayJadednessRecoveryPerDay: Parameter<Double>
    /// The most rest days the rest advice looks ahead for condition to reach the floor; beyond it the days are not known.
    public var restConditionEstimateDays: Parameter<Int>
    /// How quickly a player is likely to learn a new position.
    public var learnabilityRules: Parameter<LearnabilityRules>
    /// A player below this learnability is not recommended for retraining.
    public var retrainingMinimumLearnability: Parameter<Double>
    /// A player is recommended only if, once natural, he would rate at least this share of the slot's first choice.
    public var retrainingMinimumShare: Parameter<Double>
    /// The most retraining recommendations for one position.
    public var retrainingPerPosition: Parameter<Int>
    /// The class of each move between positions, and the positions a player retrains from.
    public var retrainingTransitions: Parameter<RetrainingTransitions>
    /// The weeks each class of retraining takes.
    public var retrainingWeeks: Parameter<RetrainingWeeks>
    /// How age, Versatility and a head start change the weeks.
    public var retrainingPace: Parameter<RetrainingPace>
    /// A retraining that has gained nothing over at least this many weeks has stalled.
    public var retrainingStalledAfterWeeks: Parameter<Int>
    /// A retraining gaining less than this share of the pace its estimate needs, over at least
    /// `retrainingStalledAfterWeeks` weeks, is behind.
    public var retrainingBehindShare: Parameter<Double>
    /// The points Player Removal and the loan review give for each rule, apart from the wage rules.
    public var removalRules: Parameter<RemovalRules>
    /// The points Player Removal gives for a high wage outside both elevens.
    public var removalWageRules: Parameter<RemovalWageRules>
    /// A mutual termination's cost as a share of the wages left on the contract.
    public var mutualTerminationShare: Parameter<Double>
    /// Months added to the months left FMRTE shows when working out the wages left on a contract: its months left is
    /// whole months rounded down.
    public var contractMonthsAllowance: Parameter<Double>
    /// The scores that make a removal advice critical, high or medium.
    public var removalLevels: Parameter<RemovalLevels>
    // The numbers behind the estimate of where a young player's ability could reach (`Reach.estimate`).
    /// The oldest age still counted as developing, a band that needs matches to grow.
    public var developingUpToAge: Parameter<Int>
    /// The points of ability a player gains in a season at each age, at Professionalism 20 and Ambition and
    /// Determination 10 or more. The first step whose `upToAge` is at or above his age applies; past the last there is none.
    public var growthPerSeason: Parameter<[GrowthStep]>
    /// The rate of growth at Professionalism 1, 10 and 20; between the anchors it is read off straight lines.
    public var growthProfessionalismRates: Parameter<[Int: Double]>
    /// The share of growth kept at Ambition 1; it rises in a straight line to 1 at `growthPersonalityFullFrom`.
    public var growthAmbitionAtOne: Parameter<Double>
    /// The share of growth kept at Determination 1; it rises in a straight line to 1 at `growthPersonalityFullFrom`.
    public var growthDeterminationAtOne: Parameter<Double>
    /// The Ambition and Determination from which there is no loss of growth.
    public var growthPersonalityFullFrom: Parameter<Int>
    // The numbers behind a young player's outlook at each slot he can play (`Development.outlooks`).
    /// A player first ahead of the first choice before this age is on course to pass him.
    public var onCourseBeforeAge: Parameter<Int>
    /// Below this share of the first choice's rating, at every slot he can play, a young player's reach is markedly lower.
    public var markedlyLowerShare: Parameter<Double>
    /// The same share for a player aged `youngestUpToAge` or under.
    public var markedlyLowerShareYoungest: Parameter<Double>
    /// The oldest age that has the youngest's share.
    public var youngestUpToAge: Parameter<Int>
    /// A rating is taken to grow with ability as (this + ability), not in proportion to ability: a rating at one ability
    /// is scaled to another by (this + other) ÷ (this + current).
    public var ratingAbilityOffset: Parameter<Double>
    // The numbers behind whether a young player is getting matches here (`Development.matchesHere`).
    /// The share of the matches in the window a player who is not a first choice must start.
    public var matchesHereShare: Parameter<Double>
    /// The days, ending on the day the plan is made, whose confirmed lineups are counted.
    public var matchesHereWindowDays: Parameter<Int>
    /// The fewest confirmed matches in the window to judge by; with fewer, his place in the elevens decides.
    public var matchesHereMinimumConfirmed: Parameter<Int>
    // The numbers behind Player Removal's advice for a young player.
    /// Every number behind the Loans advice, which also gives Player Removal its "Loan for matches"; each rule carries
    /// its own evidence (`LoanOutRules.all`).
    public var loanOutRules: Parameter<LoanOutRules>
    /// A loan for matches needs more than this many months left on his contract; with this many or fewer, or unknown, he
    /// is kept and the contract renewed first.
    public var loanForMatchesMonthsAbove: Parameter<Int>
    // The lines the words about a young player's outlook are drawn at.
    /// A Professionalism under this is said to hold his growth back (`ReachEstimate.professionalismHoldsBack`).
    public var professionalismHoldsBackBelow: Parameter<Int>
    /// A first choice this age or over is named with his age where a young player is compared with him
    /// (`Rival.isAgeNamed`).
    public var firstChoiceAgeNamedFrom: Parameter<Int>
    /// Scouting calls a first choice weak when he rates at or under this share of the average of the outfield first choices
    /// (a gap of 5% or more).
    public var scoutingWeakShare: Parameter<Double>
    /// The numbers behind a fixture's suggested importance.
    public var importanceRules: Parameter<ImportanceSuggestionRules>
    /// What each attribute is worth, per point, when weighing what an arrow gives its target.
    /// Only the order in which groups are suggested depends on these.
    public var mentoringWeights: Parameter<[Attribute: Int]>
    /// The value past which an attribute adds nothing to what it is worth.
    public var mentoringCeilings: Parameter<[Attribute: Int]>
    /// The guess gives an arrow above None only into a player this age or younger.
    public var mentoringMenteeMaxAge: Parameter<Int>
    /// A recorded group in which no member with an arrow above None into him has changed in this many weeks is
    /// reviewed as stopped.
    public var mentoringStoppedAfterWeeks: Parameter<Int>
    /// The standings and social groups the owner entered are called stale after this many days.
    public var mentoringDynamicsStaleAfterDays: Parameter<Int>
    /// The arrow guessed from a source at each level into a player young enough to be a mentee, when none is read.
    public var mentoringGuess: Parameter<[Standing: ArrowStrength]>
    /// What each strength of arrow counts for. Only the order in which groups are suggested depends on these.
    public var mentoringStrengthWeights: Parameter<[ArrowStrength: Int]>
    /// A player is taken to take nothing once this many different seniors (Influential or above) show him None.
    public var mentoringTakesNothingAfter: Parameter<Int>
    /// A regrouping is shown only when the groups it would make count for at least this many times what the recorded
    /// groups it breaks up count for, by the count that orders the suggestions.
    public var mentoringRegroupFactor: Parameter<Double>
    /// How much stronger or weaker than the owner's squad a pasted opponent squad must be, as whole percentages of the
    /// owner's best-eleven total, to read as stronger or weaker and as much stronger or much weaker.
    public var opponentStrengthLines: Parameter<OpponentStrengthLines>
    /// Which game plans to use and to avoid when a match is simulated, by the opponent's strength, and the points of
    /// the one test of the plans.
    public var gamePlanRules: Parameter<GamePlanRules>
    /// How many steps stronger an away opponent is read in the game-plan advice, 0 or more (0 turns it off).
    public var gamePlanAwaySteps: Parameter<Int>
    /// The margin, reach and points rules behind where the club stands in the league table.
    public var leagueStandingRules: Parameter<LeagueStandingRules>
    /// The numbers behind measuring each player's jadedness trend from the imports.
    public var jadednessTrendRules: Parameter<JadednessTrendRules>
    /// The numbers behind how far a young player is expected to grow, when his growth has stalled and how long the
    /// readings that show it are kept.
    public var growthRules: Parameter<GrowthRules>
    /// The numbers behind the terms suggested for a sale or a loan out.
    public var offerRules: Parameter<OfferRules>
    /// The numbers behind the wage range shown for a player's contract.
    public var wageRangeRules: Parameter<WageRangeRules>
    /// How many points of ability a player is expected to lose in a season, by the age he begins it.
    public var declineRules: Parameter<DeclineRules>
    /// League points a season that one level of an attribute is worth in one player at a position, from Purity's tests.
    public var resultsWorthRules: Parameter<ResultsWorthRules>
    /// Multiplies each day's condition recovery, by the player's jadedness (x is a jadedness).
    public var conditionRecoveryByJadedness: Parameter<[CurvePoint]>
    /// Jadedness does not rise above this.
    public var jadednessCeiling: Parameter<Double>

    private static let pythonSource = "rating_calculator.py (branch customizable-tactics)"
    private static let fitnessSource = "docs/Research/fm27-condition-fatigue-sharpness.md"

    public static let fm27: EngineParameters = {
        func carried(_ value: Double) -> Parameter<Double> { Parameter(value, .carriedOverFM26, source: pythonSource) }
        let matchSelectorSource = "ui/api/api_match_selector.py (branch customizable-tactics)"
        let readySelectorSource = "fm_match_ready_selector.py (branch customizable-tactics)"
        let retrainingSource = "\(readySelectorSource); docs/Research/position-retraining.md"
        let retrainingLinesSource = "docs/superpowers/specs/2026-12-02-fm27-retraining-by-choice-design.md section 5: the owner "
            + "chooses who learns a position and asked that Match Selection follow it; the lines carried over from FM26 (10, "
            + "15 and 18) dated from when a rating under 10 was unplayable, and FM27 Match Lab's Studies 35 and 38 found any "
            + "rating playable at a cost of at most 0.75 attribute points. This design's call of 2 December 2026, the owner's to change"
        let sharpnessNeedSource = "docs/Research/match-sharpness.md"
        func steps(_ pairs: [(Int, Double)]) -> [ConsecutiveStartStep] { pairs.map { ConsecutiveStartStep(starts: $0.0, factor: $0.1) } }
        return EngineParameters(
            consensusCap: carried(10),
            balanceBonus: carried(0.01),
            thresholdPenaltyPerPoint: carried(0.02),
            thresholdPenaltyFloor: carried(0.80),
            emptyRoleScore: Parameter(50, .carriedOverFM26, source: "rating_calculator.py calculate_role_score (branch customizable-tactics)"),
            familiaritySteps: Parameter(
                [FamiliarityStep(minimum: 18, factor: 1.00), FamiliarityStep(minimum: 15, factor: 0.95),
                 FamiliarityStep(minimum: 13, factor: 0.90), FamiliarityStep(minimum: 10, factor: 0.80),
                 FamiliarityStep(minimum: 8, factor: 0.60), FamiliarityStep(minimum: 5, factor: 0.35),
                 FamiliarityStep(minimum: 0, factor: 0.10)],
                .carriedOverFM26,
                source: "\(pythonSource); FM27 Match Lab Study 5 (cap 15 costs 0.26 points per game, cap 10 costs 0.85) is consistent with 0.95 and 0.80"),
            familiarityCost: Parameter(
                FamiliarityCost(perPoint: 0.05, heldAt: 5), .fm27Measured,
                source: "FM27 Match Lab, Studies 35 and 38: a position rating costs the same from 5 down, and Study 35's rule holds on real "
                    + "squads at 0.62 of its size with its terms for the ratings around the slot; the app's own fit of Study 38's 39,927 "
                    + "replays with the slot's rating alone (tools/lab_scoring) gives 0.047 to 0.051 attribute points a rating point "
                    + "below 20 (SE 0.005); docs/notes/proposed-changes-from-research.md. Study 44, in play: any size from 0.0375 "
                    + "to 0.075 plays the same, and smaller sizes lose (0.025 by 0.012 expected points a game, none by 0.062)"),
            defensivePhaseWeightIP: carried(0.5),
            otherPhaseWeightIP: carried(0.7),
            outOfPositionBelow: Parameter(10, .derived, source: "the Competent step of the familiarity table: below it a player is out of position"),
            conditionCost: Parameter(
                [CostPoint(x: 1.00, points: 0), CostPoint(x: 0.90, points: 1.1), CostPoint(x: 0.85, points: 1.7),
                 CostPoint(x: 0.80, points: 2.1), CostPoint(x: 0.70, points: 3.2), CostPoint(x: 0.60, points: 4.3)],
                .fm27Measured,
                source: "FM27 Match Lab, Study 31: one starter at each condition in about 45,000 replays over seven runs (three squad strengths, "
                    + "three tactics, the owner's squad); standard errors of the mean 0.05 to 0.17 attribute points; "
                    + "docs/Research/fm27-condition-and-sharpness-per-player.md"),
            conditionCostUntested: Parameter(
                [CostPoint(x: 0.00, points: 6.7)],
                .derived,
                source: "The first design's guess of ×0.30 at 0% condition, restated as the cost that gives ×0.30 on the captured squad's scale, "
                    + "to one decimal; FM27 Match Lab, Study 31 tested nothing below 60%"),
            sharpnessCost: Parameter(
                [CostPoint(x: 1.00, points: 0), CostPoint(x: 0.90, points: 0.2), CostPoint(x: 0.75, points: 1.0),
                 CostPoint(x: 0.60, points: 1.7), CostPoint(x: 0.50, points: 2.1), CostPoint(x: 0.35, points: 2.7)],
                .fm27Measured,
                source: "FM27 Match Lab, Study 31: one starter at each match sharpness, the same seven runs; standard errors of the mean "
                    + "0.08 to 0.13 attribute points (0.12 at 90%); docs/Research/fm27-condition-and-sharpness-per-player.md. "
                    + "Study 34 measured the costs again on the two clubs' own squads and agrees within about 0.25 attribute points "
                    + "(docs/Research/fm27-jadedness-in-a-match.md)"),
            sharpnessCostUntested: Parameter(
                [CostPoint(x: 0.00, points: 2.8)],
                .derived,
                source: "The first design's guess of ×0.70 below 35% sharpness, restated as the cost that gives ×0.70 on the captured squad's scale, "
                    + "to one decimal; FM27 Match Lab, Study 31 tested nothing below 35%"),
            kickOffSharpness: Parameter(
                KickOffSharpnessRule(line: 383, jadednessPerPoint: 20, floor: 0.50),
                .fm27Measured,
                source: "FM27 Match Lab, Study 34 Part 1: the sharpness of 453 players read after the engine's preparation, at every pair of "
                    + "six stored sharpness levels and eight jadedness levels; the drop is in points, not a share, and the rule misses a "
                    + "reading by 0.78 sharpness points on average; docs/Research/fm27-jadedness-in-a-match.md"),
            conditionFloor: Parameter(
                0.70, .fm27Measured,
                source: "FM27 Match Lab, Study 39: injured starters in 1,000 a match by condition at kick-off, 8.7 at 95 to 100%, "
                    + "9.8 at 85 to 89%, 11.5 at 75 to 79% and 13.0 at 70 to 74%, then 23 at 65 to 69% and 52 at 60 to 64% (39,982 "
                    + "replays, 19,735 injuries; not checked against the game): the risk is nearly flat to 75% and doubles about "
                    + "every 5 points below 70%, and the rating already charges a tired player's worse play; the owner's "
                    + "decision of 3 December 2026 (it was 0.85, the old app's rule); docs/Research/fm27-injuries-in-a-match.md"),
            injuryProneFloor: Parameter(
                InjuryProneFloorRule(fromInjuryProneness: 15, floor: 0.75), .derived,
                source: "FM27 Match Lab, Study 39: Injury Proneness 11 to 15 is x1.38 and 16 to 20 x1.50 against 1 to 5, and it "
                    + "multiplies with low condition; at 70 to 74% that takes 13 injured in 1,000 to about 19, close to the next "
                    + "band down (23 at 65 to 69%), so one band of 5 points keeps the prone player's risk at the floor near "
                    + "everyone else's. The 0.75 and the line at 15 (the line Rest's limits use) are the design's of 3 December "
                    + "2026, which the owner chose; docs/Research/fm27-injuries-in-a-match.md"),
            jadedThreshold: Parameter(
                400, .fm27Observation,
                source: "\(fitnessSource); FM Lens labels players \"Jaded\" above 400; FM27 Match Lab, Study 32, found no cost in a match up to 400; "
                    + "Study 34 found that the drop in sharpness at kick-off starts at about 383 (the kickOffSharpness rule); "
                    + "Study 39 found injury risk in a match x1.03 at 400 to 599 and x1.12 at 800 to 1,000, so the line rests on "
                    + "the cost in the match and on recovery, not on injury; kept as a hard rule at the owner's word of "
                    + "3 December 2026 (docs/Research/fm27-injuries-in-a-match.md)"),
            matchConditionCost: Parameter(
                0.237, .fm27Measured,
                source: "FM27 Match Lab, Study 36: the average outfield starter loses 29.7 points of condition over a whole match in the "
                    + "engine and the game stores 6 points more afterwards, so the stored loss is 23.7 (8,983 replays, checked against one "
                    + "match played in the game); a number of points, not a share of the condition at kick-off"),
            staminaCostPerPoint: Parameter(
                0.025, .fm27Measured,
                source: "FM27 Match Lab, Study 36: each level of Stamina moves the loss by 0.60 points, 2.5% of the stored loss. "
                    + "The owner's save found no Stamina effect in a whole match (-0.18 points a level, SE 0.23, 50 rows), too "
                    + "few rows to change it (docs/Research/fm27-training-and-recovery-in-the-save.md)"),
            positionConditionLoad: Parameter(
                Dictionary(uniqueKeysWithValues: Position.allCases.map { position in
                    switch position {
                    case .goalkeeper: (position, 0.2)
                    case .defenderCentral, .striker: (position, 0.9)
                    case .defenderLeft, .defenderRight, .wingBackLeft, .wingBackRight, .defensiveMidfielder: (position, 1.1)
                    case .midfielderLeft, .midfielderCentral, .midfielderRight, .attackingMidLeft, .attackingMidCentral,
                         .attackingMidRight: (position, 1.0)
                    }
                }),
                .fm27Measured,
                source: "FM27 Match Lab, Study 36: the stored loss by position over the outfield average: goalkeeper 0.21, centre back 0.92, "
                    + "striker 0.90, full backs, wing backs and the defensive midfielder 1.00 to 1.11, the rest 0.96 to 1.10; wide "
                    + "midfielders are taken as the rest, the saved tactics having none. In the owner's save goalkeepers lost 10.0 "
                    + "points a whole match against the 4.9 this gives (5 rows, one man), too few to change it "
                    + "(docs/Research/fm27-training-and-recovery-in-the-save.md)"),
            conditionRecoveryPerDay: Parameter(
                [CurvePoint(x: 0.70, factor: 0.0992), CurvePoint(x: 0.80, factor: 0.06504),
                 CurvePoint(x: 0.90, factor: 0.022), CurvePoint(x: 1.00, factor: 0)],
                .fm27Measured,
                source: "the owner's save, docs/Research/fm27-training-and-recovery-in-the-save.md: the fm-arena rest-day curve "
                    + "carried over from FM26 (7,000 to 8,240; 8,000 to 8,813; 9,000 to 9,275, quoted in \(fitnessSource)) times "
                    + "0.8, the factor the owner's training setting applied, is off by 0.0 a day on average over 696 days, at "
                    + "Normal and Double Intensity alike"),
            naturalFitnessRecoveryPerPoint: Parameter(
                0.0167, .carriedOverFM26,
                source: "state_simulation.py (0.5 + NF/100, relative to Natural Fitness 10), branch customizable-tactics"),
            sharpnessGainPerMinute: Parameter(
                0.001, .fm27Measured, source: "ZaZ, \(fitnessSource)"),
            sharpnessGainTaper: Parameter(
                [CurvePoint(x: 0.50, factor: 2.28), CurvePoint(x: 0.65, factor: 1.66), CurvePoint(x: 0.80, factor: 1.04),
                 CurvePoint(x: 0.90, factor: 0.63), CurvePoint(x: 1.00, factor: 0.22)],
                .fm27Measured,
                source: "the owner's save, docs/Research/fm27-training-and-recovery-in-the-save.md: a match's gain a minute fitted as 0.434 - 0.412 x the starting sharpness "
                    + "points (SEs 0.025 and 0.031, 75 rows), which over sharpnessGainPerMinute is 4.34 - 4.12 x sharpness; "
                    + "13 points for 90 minutes from 60% to 80%, 6.8 from 80% to 90%, 3.2 from 90%"),
            sharpnessDecayPerDay: Parameter(
                0.005, .fm27Measured, source: "ZaZ, \(fitnessSource); none on the day after a match"),
            sharpnessDecayNaturalFitnessPerPoint: Parameter(
                0.08, .carriedOverFM26,
                source: "docs/Research/physical-condition-claude.md: Natural Fitness 20 loses about a fifth of what 10 loses"),
            sharpnessDecayHigh: Parameter(
                SharpnessDecayStep(from: 0.90, perDay: 0.003), .fm27Measured,
                source: "the owner's save, docs/Research/fm27-training-and-recovery-in-the-save.md: a day without a match above 90% sharpness lost 0.28 points (SE 0.03, "
                    + "189 rows); at 90% and below 0.44 to 0.61, as sharpnessDecayPerDay has it"),
            sharpnessFloor: Parameter(0.35, .fm27Observation, source: fitnessSource),
            jadednessPerMatch: Parameter(
                80, .fm27Measured,
                source: "the owner's save, docs/Research/fm27-training-and-recovery-in-the-save.md: +78 (SE 3, 32 rows) for an outfield first-team player who played 84 "
                    + "minutes or more; youth matches added less to young players (+28, 41 rows), not modelled"),
            trainingRecovery: Parameter(
                TrainingRecovery(
                    lines: ConditionBandLines(poor: 0.55, fair: 0.655, good: 0.757, excellent: 0.860),
                    jadednessByChoice: [.none: 13, .half: 9.9, .normal: 6.7, .double: 4.4],
                    jadednessAfterMatch: 8),
                .fm27Measured,
                source: "the owner's save, docs/Research/fm27-training-and-recovery-in-the-save.md. The bands: the condition "
                    + "hearts read against the stored condition at five refreshes, about 60 players, no overlap (poor up to 65%, "
                    + "fair 66% to 75%, good 76% to 85%, excellent from 87%); the line between very poor and poor, 0.55, is this "
                    + "tool's guess, no heart below poor having been read. A night without a match: 13 off with no pitch or gym "
                    + "work (6 rows), 6.7 at Normal (40) and 4.4 at Double Intensity (631); Half, never set in the save, is midway "
                    + "between none and Normal, this tool's estimate. The night after a match: 8.0 off (SE 0.2, 93 rows), at "
                    + "every training"),
            jadednessFloor: Parameter(
                -500, .fm27Observation, source: "editor range; rested players sit at exactly -500 (\(fitnessSource))"),
            assumedMinutes: Parameter(
                96, .fm27Measured,
                source: "the owner's save, docs/Research/fm27-training-and-recovery-in-the-save.md: second-half stoppage of 4 to 8 minutes in five first-team matches, "
                    + "estimated from the substitutes' distances; FM27 Match Lab, Study 31: a starter at full condition plays "
                    + "93.8 minutes. The planner does not model substitutions"),
            consecutiveStartWindowDays: Parameter(
                4, .derived,
                source: "docs/Research/player-rotation-guide.md: one match a week needs little rotation; rotation matters when matches come two or three a week"),
            loanedInFactor: Parameter(
                [.high: 1.0, .medium: 0.95, .low: 0.85, .sharpness: 0.85], .carriedOverFM26, source: matchSelectorSource),
            consecutiveStartSteps: Parameter(
                Dictionary(uniqueKeysWithValues: Position.allCases.map { position in
                    switch position {
                    case .defenderLeft, .defenderRight, .wingBackLeft, .wingBackRight, .defensiveMidfielder:
                        (position, steps([(2, 0.90), (3, 0.75), (4, 0.60)]))
                    case .midfielderLeft, .midfielderCentral, .midfielderRight, .attackingMidLeft, .attackingMidCentral,
                         .attackingMidRight, .striker:
                        (position, steps([(3, 0.90), (4, 0.80), (5, 0.70)]))
                    case .defenderCentral, .goalkeeper:
                        (position, steps([(5, 0.90), (6, 0.80)]))
                    }
                }),
                .carriedOverFM26, source: readySelectorSource),
            sharpnessNeedFull: Parameter(0.91, .carriedOverFM26, source: "\(sharpnessNeedSource): 91% and above is full sharpness"),
            sharpnessNeedMost: Parameter(
                0.50, .derived, source: "the sharpness curve's 50% anchor (FM27 Match Lab), below which the need is treated as greatest"),
            sharpnessNeedStrengthLow: Parameter(
                0.50, .derived,
                source: "the owner's decision of 13 November 2026 that an unsharp regular should get the low fixtures: at 50% sharpness a player is worth about a sixth more than a fully sharp one of the same rating once his sharpness factor (×0.78 on the captured squad's scale) is counted. The branch boosted by ×1.2 to ×1.4 (\(matchSelectorSource))"),
            sharpnessNeedStrengthBuild: Parameter(
                1.0, .derived, source: "a sharpness fixture exists to build sharpness, so need counts fully; this design's choice"),
            fullySharpFactor: Parameter(0.60, .carriedOverFM26, source: matchSelectorSource),
            prospectHeadroom: Parameter(1.15, .carriedOverFM26, source: "ui/api/api_player_removal.py (branch customizable-tactics)"),
            developmentFactors: Parameter(
                [AgeFactor(upToAge: 17, factor: 1.02), AgeFactor(upToAge: 20, factor: 1.07), AgeFactor(upToAge: 23, factor: 1.10)],
                .derived,
                source: "\(developmentSource) recommendation 3: about 0.1, 0.35 and 0.5 points of ability per 90 minutes at "
                    + "15 to 17, 18 to 20 and 21 to 23 (carried over from FM26, derived from EBFM's per-season gaps); "
                    + "the factor is 1 + a fifth of the growth, so that 0.5 keeps the ×1.10 the planner gave before"),
            developmentFactorLowProfessionalism: Parameter(
                1.04, .derived,
                source: "\(developmentSource) recommendation 3: 0.2 per 90 minutes at 15 to 17 with Professionalism 14 or "
                    + "under, taken as developmentFactors takes its growth"),
            developmentLowProfessionalismUpTo: Parameter(
                14, .derived, source: "\(developmentSource) recommendation 3: Professionalism 14 or under"),
            developmentLowProfessionalismUpToAge: Parameter(
                17, .derived, source: "\(developmentSource) recommendation 3: ages 15 to 17"),
            developmentStartsPerMonth: Parameter(
                4, .carriedOverFM26,
                source: "\(developmentSource) finding 5: the development check reads at most 150 match points a month, "
                    + "which four or five full matches reach (FM24 memory analysis)"),
            developmentMonthDays: Parameter(
                30, .carriedOverFM26,
                source: "\(developmentSource) finding 5: at most 150 match points a month, read once a month"),
            successorFactorLow: Parameter(
                1.15, .derived,
                source: "the size of retrainingFactorLow, the favour a player learning a position gets for match experience "
                    + "there (the young players' development design, section 8)"),
            successorFactorMedium: Parameter(
                1.05, .derived,
                source: "the young players' development design, section 8: about 5% of the result traded in an ordinary "
                    + "league match for a successor, approved by the owner"),
            successorsFavouredAtMedium: Parameter(
                2, .derived,
                source: "the young players' development design, section 8: at most two successors favoured in one lineup at "
                    + "medium importance"),
            successorCloseOnlyUpToAge: Parameter(
                17, .derived,
                source: "the young players' development design, section 8: a player of 17 or under gets the successor's "
                    + "favour only when he is already close"),
            shopWindowFactor: Parameter(
                1.03, .derived,
                source: "this design's size, a tie-breaker: no test in any version shows that playing a player brings offers "
                    + "(docs/Research/fm27-playing-time-and-transfer-interest.md, docs/Research/fm27-selling-and-loans.md)"),
            retrainingFromFamiliarity: Parameter(1, .derived, source: retrainingLinesSource),
            retrainingFromFamiliarityMedium: Parameter(10, .derived, source: retrainingLinesSource),
            retrainingUntilFamiliarity: Parameter(20, .derived, source: retrainingLinesSource),
            retrainingFactorLow: Parameter(1.15, .carriedOverFM26, source: retrainingSource),
            retrainingFactorMedium: Parameter(1.08, .carriedOverFM26, source: retrainingSource),
            stabilityAnchorRun: Parameter(
                3, .derived, source: "rescaled from ui/api/stability.py (branch customizable-tactics); three matches running counts as holding a slot"),
            stabilityAnchorBonus: Parameter(
                0.05, .derived, source: "rescaled from ui/api/stability.py (branch customizable-tactics), which moved a rating by up to about 2 to 5 points"),
            stabilityRecentBonus: Parameter(
                0.02, .derived, source: "rescaled from ui/api/stability.py (branch customizable-tactics), which moved a rating by up to about 2 to 5 points"),
            importanceWeights: Parameter(
                [.high: 3.0, .medium: 1.5, .low: 0.8, .sharpness: 0.1], .carriedOverFM26,
                source: "scoring_parameters.py IMPORTANCE_WEIGHTS, branch customizable-tactics"),
            savingCostCeiling: Parameter(
                1_000, .derived,
                source: "five times the highest possible rating: at that cost a player starts only when nobody else can, "
                    + "and values stay far below the assignment solver's empty-slot cost"),
            omissionReasonMinimumLoss: Parameter(
                1.0, .derived,
                source: "an adjustment that costs a player less than one rating point is not given as the reason he was left out"),
            depthCoverFamiliarity: Parameter(
                1, .fm27Measured,
                source: "FM27 Match Lab, Studies 35 and 38: any outfield player covers any outfield slot for 0.75 attribute points or less "
                    + "(a position rating of 5 and one of 1 cost the same), so no rating is too low to be an option; the owner's choice of "
                    + "2 December 2026"),
            depthSolidFamiliarity: Parameter(
                10, .fm27Measured,
                source: "FM27 Match Lab, Studies 35 and 38: a position rating of 10 costs 0.5 attribute points and one of 15 costs 0.25, so 15 "
                    + "was stricter than the game; the owner's choice of 2 December 2026"),
            depthThinBelow: Parameter(2, .derived, source: "design spec 8.7's starting rule: fewer than two is thin"),
            depthCoverShare: Parameter(
                0.80, .carriedOverFM26,
                source: "docs/Research/lineup-depth-strategy.md and docs/Research/player-rotation-guide.md: cover can be about 20% "
                    + "worse than the first choice, as retrainingMinimumShare; the owner asked for it on 18 November 2026, when a "
                    + "player at 74% of the first choice was keeping a slot from being thin"),
            restLimitRules: Parameter(
                RestLimitRules(
                    oldestFromAge: 32, oldestBase: 300, olderFromAge: 30, olderBase: 350, youngUnderAge: 19, youngBase: 350,
                    naturalFitnessBelow: 10, naturalFitnessLowChange: -50, naturalFitnessFrom: 15, naturalFitnessHighChange: 50,
                    staminaBelow: 10, staminaLowChange: -50, staminaFrom: 15, staminaHighChange: 30,
                    injuryPronenessFrom: 15, injuryPronenessHighChange: -100, injuryPronenessUpTo: 8, injuryPronenessLowChange: 50,
                    lowest: 200, highest: 550),
                .carriedOverFM26,
                source: "\(readySelectorSource) _get_adjusted_fatigue_threshold; no FM27 evidence beyond the 400 line. "
                    + "FM27 Match Lab, Study 39, found no basis in a match for its Injury Proneness and age steps (jadedness moves "
                    + "injury risk by x1.12 at most, and older players were hurt less); kept at the owner's word of 3 December "
                    + "2026, since training and recovery are out of the lab's reach (docs/Research/fm27-injuries-in-a-match.md)"),
            restWatchShare: Parameter(
                0.8, .carriedOverFM26, source: "ui/api/api_rest_advisor.py (branch customizable-tactics): a warning at 80% of the limit"),
            holidayMargin: Parameter(
                200, .derived,
                source: "docs/Research/physical-condition-claude.md: warnings at 400 to 500, the rest icon near 600"),
            holidayJadednessRecoveryPerDay: Parameter(
                50, .carriedOverFM26,
                source: "docs/Research/jadedness-fatigue.md: rest sessions with a holiday recovered 152 in three days. Unconfirmed: "
                    + "the owner's save measured no holiday, and a day with no pitch or gym work there took 13 off "
                    + "(docs/Research/fm27-training-and-recovery-in-the-save.md)"),
            restConditionEstimateDays: Parameter(
                14, .derived, source: "this design's choice: an estimate is given up to two weeks ahead"),
            learnabilityRules: Parameter(
                LearnabilityRules(
                    versatilityWeight: 0.45, ageWeight: 0.25, professionalismWeight: 0.20, roomToGrowWeight: 0.10,
                    attributeMaximum: 20, lowVersatilityBelow: 10, lowVersatilityFactor: 0.3,
                    ageSteps: [AgeFactorStep(upTo: 20, factor: 1.0), AgeFactorStep(upTo: 23, factor: 0.95),
                               AgeFactorStep(upTo: 25, factor: 0.70), AgeFactorStep(upTo: 27, factor: 0.40),
                               AgeFactorStep(upTo: 29, factor: 0.15)],
                    ageAbove: 0.05, roomToGrowSpan: 30),
                .carriedOverFM26,
                source: "\(trainingAdvisorSource): the training score and calculate_age_factor_strategic's general age steps"),
            retrainingMinimumLearnability: Parameter(
                0.40, .derived,
                source: "\(trainingAdvisorSource) asked for a training score above 0.6 or an age under 24; one line between them"),
            retrainingMinimumShare: Parameter(
                0.80, .carriedOverFM26,
                source: "docs/Research/lineup-depth-strategy.md and docs/Research/player-rotation-guide.md: cover can be about 20% worse than the first choice"),
            retrainingPerPosition: Parameter(
                2, .carriedOverFM26, source: "\(trainingAdvisorSource): quotas of one or two per position"),
            retrainingTransitions: Parameter(
                RetrainingTransitions(
                    pairs: transitions([
                        // Fluid
                        (.defenderLeft, .wingBackLeft, .fluid), (.defenderRight, .wingBackRight, .fluid),
                        (.wingBackLeft, .defenderLeft, .fluid), (.wingBackRight, .defenderRight, .fluid),
                        (.defensiveMidfielder, .midfielderCentral, .fluid), (.midfielderCentral, .defensiveMidfielder, .fluid),
                        (.attackingMidLeft, .midfielderLeft, .fluid), (.attackingMidRight, .midfielderRight, .fluid),
                        (.midfielderLeft, .attackingMidLeft, .fluid), (.midfielderRight, .attackingMidRight, .fluid),
                        (.attackingMidCentral, .midfielderCentral, .fluid), (.midfielderCentral, .attackingMidCentral, .fluid),
                        (.striker, .attackingMidCentral, .fluid), (.attackingMidCentral, .striker, .fluid),
                        // Structural
                        (.defensiveMidfielder, .defenderCentral, .structural), (.defenderCentral, .defensiveMidfielder, .structural),
                        (.attackingMidCentral, .defensiveMidfielder, .structural), (.defensiveMidfielder, .attackingMidCentral, .structural),
                        (.wingBackLeft, .midfielderLeft, .structural), (.wingBackRight, .midfielderRight, .structural),
                        (.midfielderLeft, .wingBackLeft, .structural), (.midfielderRight, .wingBackRight, .structural),
                        (.wingBackLeft, .attackingMidLeft, .structural), (.wingBackRight, .attackingMidRight, .structural),
                        // Spatial
                        (.attackingMidRight, .midfielderCentral, .spatial), (.attackingMidLeft, .midfielderCentral, .spatial),
                        (.striker, .attackingMidRight, .spatial), (.striker, .attackingMidLeft, .spatial),
                        (.defenderCentral, .striker, .spatial), (.striker, .defenderCentral, .spatial),
                        // Inversion
                        (.striker, .defenderRight, .inversion), (.striker, .defenderLeft, .inversion),
                        (.goalkeeper, .defenderCentral, .inversion), (.defenderCentral, .goalkeeper, .inversion),
                        (.midfielderCentral, .goalkeeper, .inversion),
                    ]),
                    defensiveGroup: [.goalkeeper, .defenderLeft, .defenderRight, .defenderCentral, .wingBackLeft, .wingBackRight,
                                     .defensiveMidfielder],
                    attackingGroup: [.striker, .attackingMidLeft, .attackingMidRight, .attackingMidCentral],
                    sameGroupDifficulty: .structural, otherDifficulty: .spatial, fromFamiliarity: 18),
                .carriedOverFM26,
                source: "scoring_parameters.py POSITION_TRANSITIONS and get_retraining_difficulty (branch customizable-tactics); "
                    + "retraining from a position at 18 or over is this design's choice"),
            retrainingWeeks: Parameter(
                RetrainingWeeks(fluid: WeekRange(fewest: 4, most: 8), structural: WeekRange(fewest: 12, most: 20),
                                spatial: WeekRange(fewest: 24, most: 36)),
                .carriedOverFM26,
                source: "scoring_parameters.py RETRAINING_DIFFICULTY (branch customizable-tactics); an inversion is not recommended"),
            retrainingPace: Parameter(
                RetrainingPace(
                    ageSteps: [AgeFactorStep(upTo: 21, factor: 1.0), AgeFactorStep(upTo: 26, factor: 1.3),
                               AgeFactorStep(upTo: 31, factor: 1.6)],
                    ageAbove: 1.9, highVersatilityFrom: 15, highVersatilityFactor: 0.6, lowVersatilityUpTo: 9,
                    lowVersatilityFactor: 1.5,
                    headStartSteps: [FamiliarityStep(minimum: 13, factor: 0.5), FamiliarityStep(minimum: 10, factor: 0.7)],
                    minimumWeeks: 4),
                .carriedOverFM26,
                source: "ui/api/api_training_advisor.py (branch customizable-tactics): age plasticity 1.0, 0.7, 0.4 and 0.1 "
                    + "taken as 2 − plasticity, and the head start; docs/Research/position-retraining-strategy.md: three to six "
                    + "months with high Versatility, 18 months or never with low. The floor of 4 weeks is the fluid class's shortest"),
            retrainingStalledAfterWeeks: Parameter(6, .derived, source: "this design's choice"),
            retrainingBehindShare: Parameter(
                0.5, .derived,
                source: "this design's choice: under half the pace the estimate needs. The owner's two retrainings had gained 3 "
                    + "and 2 points in 21 and 20 weeks by 2 January 2027 in the save, against estimates of 21 and 39 weeks, and were shown "
                    + "as improving"),
            removalRules: Parameter(
                RemovalRules(
                    notFullTimePoints: 50, firstElevenPoints: -40, secondElevenPoints: -20, neitherElevenPoints: 15,
                    weakestShare: 0.30, weakestPoints: 30,
                    farBelowAverageShare: 0.85, farBelowAveragePoints: 25, belowAveragePoints: 10,
                    contractEndingSoonUpTo: 6, contractEndingSoonPoints: 25, contractEndingUpTo: 12, contractEndingPoints: 15,
                    consistencyLowBelow: 8, importantMatchesBelow: 8, injuryPronenessAbove: 14, injuryPronenessPoints: 25,
                    professionalismLowBelow: 8, professionalismLowPoints: 25,
                    professionalismFairUpTo: 9, professionalismFairPoints: 15,
                    ambitionBelow: 6, ambitionPoints: 25, controversyAbove: 16, controversyPoints: 25,
                    temperamentBelow: 8, temperamentPoints: 15,
                    falseProspectUpToAge: 20, falseProspectTargetAge: 24, falseProspectRateAbove: 15,
                    falseProspectProfessionalismBelow: 14,
                    stallingFromAge: 24, stallingUpToAge: 24, stallingRoomBelow: 0.10, stallingPoints: 20,
                    mentorFromAge: 30, mentorProfessionalismFrom: 16, mentorDeterminationFrom: 15,
                    mentorPoints: -40, lesserMentorPoints: -20,
                    noGrowthFromAge: 30, noGrowthRoomBelow: 0.05, noGrowthPoints: 10, oldFromAge: 32, oldPoints: 5,
                    terminateWithinMonths: 12,
                    loanReview: LoanReviewRules(
                        weakestPoints: 30, firstElevenPoints: -30, secondElevenPoints: -15, neitherElevenPoints: 20,
                        farBelowAveragePoints: 25, belowAveragePoints: 10,
                        injuryPronenessPoints: 25, endEarlyFrom: 50, doNotExtendFrom: 25)),
                .carriedOverFM26,
                source: "\(removalSource); a full-time contract with 0 months left is read as no contract, the owner's "
                    + "decision of 13 November 2026, to be double checked against the game; stalling from 24, not 23, and "
                    + "no prospect points, from the young players' development design, 7.1; the lines for Consistency and "
                    + "Important Matches (under 8) are carried over from FM26, but neither earns points: FM27 measured, both effects "
                    + "real and small (docs/Research/fm27-attribute-levels-four-tactics.md, "
                    + "fm27-learning-a-tactic-and-form-attributes.md, fm27-attribute-value-by-position.md)"),
            removalWageRules: Parameter(
                RemovalWageRules(highMultiple: 1.5, highPoints: 35, abovePoints: 20),
                .derived,
                source: "\(removalSource) compared wages with fixed amounts, which depend on the currency unit; "
                    + "here a wage is compared with the squad's median"),
            mutualTerminationShare: Parameter(
                0.55, .carriedOverFM26,
                source: "docs/Research/player-management-and-sales.md: a mutual termination often costs 50% to 60% of the remaining contract; "
                    + "\(removalSource) used 0.55"),
            contractMonthsAllowance: Parameter(
                0.5, .fm27Observation,
                source: "the owner's five release quotes in FM27 on 14 November 2026 (four full-time contracts shown with 9 months "
                    + "left, one youth contract with 22) are the wages for the whole remaining contract, with about 0.8 of a month "
                    + "more than the months FMRTE shows: its months left is whole months rounded down, so half a month is added, "
                    + "the average"),
            removalLevels: Parameter(
                RemovalLevels(critical: 80, high: 50, medium: 30), .carriedOverFM26, source: removalSource),
            developingUpToAge: Parameter(
                23, .carriedOverFM26,
                source: "18 to 23 as one band that needs matches (docs/Research/player-rotation-guide.md)"),
            growthPerSeason: Parameter(
                [GrowthStep(upToAge: 18, points: 18), GrowthStep(upToAge: 20, points: 14), GrowthStep(upToAge: 26, points: 12)],
                .derived,
                source: "EBFM tests in docs/Research/fm27-development-matches-vs-training.md finding 3: 14 and 12 with 20 to 30 "
                    + "matches; 18 = 12 with no matches + 0.75 x 8 for youth-team matches (finding 4)"),
            growthProfessionalismRates: Parameter(
                [1: 2.4, 10: 8.2, 20: 17], .carriedOverFM26, source: "docs/Research/skill-potential-factors.md"),
            growthAmbitionAtOne: Parameter(
                0.731, .carriedOverFM26,
                source: "docs/Research/fm27-development-matches-vs-training.md finding 10: Ambition 1 gives 73.1% of the growth at 10 (harvestgreen22, FM-Arena thread 13975)"),
            growthDeterminationAtOne: Parameter(
                0.66, .carriedOverFM26,
                source: "docs/Research/fm27-development-matches-vs-training.md finding 10: Determination 1 gives 66% of the growth at 10 (harvestgreen22, FM-Arena thread 13975)"),
            growthPersonalityFullFrom: Parameter(
                10, .carriedOverFM26,
                source: "docs/Research/fm27-development-matches-vs-training.md finding 10 (Ambition 20 gives 104.9%, Determination 20 gives 101%) and its recommendation 4: no bonus above 10"),
            onCourseBeforeAge: Parameter(
                24, .carriedOverFM26,
                source: "the target age Player Removal already uses (docs/Research/player-retention-strategy.md 3.1: peak age 24)"),
            markedlyLowerShare: Parameter(
                0.80, .carriedOverFM26,
                source: "docs/Research/lineup-depth-strategy.md and docs/Research/player-rotation-guide.md: cover can be about 20% "
                    + "worse than the first choice, as retrainingMinimumShare"),
            markedlyLowerShareYoungest: Parameter(
                0.70, .derived,
                source: "the young players' development design, 7.1: the estimate adds up the most seasons for the youngest "
                    + "and is least reliable for them, and a release cannot be undone"),
            youngestUpToAge: Parameter(16, .derived, source: "the young players' development design, 7.1"),
            ratingAbilityOffset: Parameter(
                90, .derived,
                source: "a least squares line, rating = a + b x ability, through the best rating of each of 22 outfield players "
                    + "of the captured first-team and U21 squads (not out on loan) at the slots of the sample 4-2-3-1 where he is "
                    + "solid in both phases, under the standard profile, with injured players kept in (an outfield player being "
                    + "one with goalkeeper familiarity under the solid level): a = 61.0, b = 0.686, R² 0.72; the offset a ÷ b is "
                    + "88.8, rounded to the nearest 5 (EndToEndTests.theRatingOffsetIsCloseToTheCapturedSquadsFit). Fitted again "
                    + "on 3 December 2026, when the role score's share became 0.05 and four emphasis cells took the lab's values: "
                    + "it was 70, from a = 57.0, b = 0.798, R² 0.82 over 20 players under the profile as it then was"),
            matchesHereShare: Parameter(
                1.0 / 3, .derived,
                source: "derived: docs/Research/fm27-development-matches-vs-training.md gives 15 full matches a season as the least "
                    + "a player of 21 or over needs (carried over from FM26); of a League Two season's 46 league matches that is "
                    + "about a third"),
            matchesHereWindowDays: Parameter(60, .derived, source: "the young players' development design: about two months of fixtures"),
            matchesHereMinimumConfirmed: Parameter(
                6, .derived, source: "the young players' development design: fewer confirmed matches say too little about a share"),
            loanOutRules: Parameter(
                LoanOutRules.fm27, .derived,
                source: "the Loans design, docs/superpowers/specs/2026-12-04-fm27-loans-tab-design.md; each rule carries "
                    + "its own label (LoanOutRules.all): the FM24 match-points code carried over, the owner's save's "
                    + "full games measured, the tiers and a regular starter's share derived"),
            loanForMatchesMonthsAbove: Parameter(
                12, .derived,
                source: "the young players' development design, 7.3: a loan for matches needs more than 12 months left, so the "
                    + "contract is not running down while he is away"),
            professionalismHoldsBackBelow: Parameter(
                10, .derived,
                source: "the young players' development design, section 6: the working says when his Professionalism holds "
                    + "him back; 10 is the middle anchor of growthProfessionalismRates, below which the rate falls fastest"),
            firstChoiceAgeNamedFrom: Parameter(
                30, .derived,
                source: "the young players' development design, section 6: a first choice of 30 or over is named with his "
                    + "age and nothing more, since decline is not measured"),
            scoutingWeakShare: Parameter(
                0.95, .derived,
                source: "the scouting design: a first choice 5% or more under the average of the outfield first choices is weak; "
                    + "the tool's own estimate, with no test behind it. On the captured first team's 4-2-3-1 the ten outfield "
                    + "first choices rate from 5.9% under to 9.2% over their average, and the line marks three"),
            importanceRules: Parameter(
                ImportanceSuggestionRules(
                    leagueBase: 80, leagueTitleRaceBase: 100, leagueMidTableBase: 60,
                    leagueNothingToPlayForBase: 20, cupBase: 60, minorCupBase: 30, friendlyBase: 10, unsetBase: 50,
                    muchStrongerFactor: 1.2, strongerFactor: 1.1, similarFactor: 1.0, weakerFactor: 0.8,
                    muchWeakerFactor: 0.6, unsetOpponentFactor: 1.0, biggerMatchFrom: 80,
                    biggerMatchSteps: [BiggerMatchStep(withinDays: 2, factor: 0.6), BiggerMatchStep(withinDays: 3, factor: 0.7),
                                       BiggerMatchStep(withinDays: 4, factor: 0.9)],
                    crowdedWindowDays: 7, crowdedMatches: 2, crowdedFactor: 0.8, restedAfterDays: 7, restedFactor: 1.1,
                    highFrom: 85, mediumFrom: 50,
                    sharpnessBelowScore: 50, sharpnessMinDaysToNext: 4, sharpnessMinPlayers: 3, sharpnessBelow: 0.70),
                .carriedOverFM26,
                source: "scoring_parameters.py (branch customizable-tactics; its automatic importance tables, never called by the old app); "
                    + "docs/Research/player-rotation-guide.md. Nothing is published for FM27. The league bases are the old table's four "
                    + "league values (title race or relegation 100, contention 80, mid-table 60, dead rubber 20); the old table gave "
                    + "100 only in the last ten league matches, and here the owner says when. A fixture does not carry the stage of "
                    + "a cup, so cup lies between its early round and quarter-final"),
            mentoringWeights: Parameter(
                [.professionalism: 3, .pressure: 2, .determination: 1, .ambition: 1], .derived,
                source: "this design's choice: they only order which group is suggested first"),
            mentoringCeilings: Parameter(
                [.professionalism: 20, .pressure: 6, .determination: 10, .ambition: 10], .carriedOverFM26,
                source: "docs/Research/fm27-mentoring.md findings 9 to 11 and section 5: Pressure matters below about 6 "
                    + "(FM24 test; FM27 measured Pressure 1), Ambition and Determination little above 10 (FM24 and older)"),
            mentoringMenteeMaxAge: Parameter(
                23, .fm27Observation,
                source: "the owner's readings of 14 November 2026: of four players of 24 and over, one took Light from two "
                    + "seniors and the others nothing in eight tries; the line at 23 is this design's"),
            mentoringStoppedAfterWeeks: Parameter(
                13, .derived, source: "this design's choice, from the research's three months, taken as thirteen weeks"),
            mentoringDynamicsStaleAfterDays: Parameter(28, .derived, source: "this design's choice"),
            mentoringGuess: Parameter(
                [.teamLeader: .average, .highlyInfluential: .light, .influential: .light, .others: .none], .derived,
                source: "the owner's readings of the game's mentoring arrows, 14 November 2026 "
                    + "(Fixtures/mentoring/arrow-readings-2026-11-14.json): 6 of the 8 arrows his two Team Leaders gave were "
                    + "Average or Significant, 1 of 18 from every other senior was, and a player at Others gave none; "
                    + "the guess for a pair not read is this design's"),
            mentoringStrengthWeights: Parameter(
                [.none: 0, .light: 1, .average: 2, .significant: 3], .derived,
                source: "this design's choice: they only order which group is suggested first"),
            mentoringTakesNothingAfter: Parameter(
                3, .derived,
                source: "this design's choice; in the owner's readings of 14 November 2026 one player took nothing from four "
                    + "seniors and another from four"),
            mentoringRegroupFactor: Parameter(
                1.5, .derived,
                source: "this design's choice: a regrouping often rests on arrows not yet read, and the guess agreed with "
                    + "104 of the owner's 124 readings of 14 November 2026, so a small difference is not shown"),
            opponentStrengthLines: Parameter(
                OpponentStrengthLines(strongerFromPercent: 5, muchStrongerFromPercent: 15), .derived,
                source: "this design's choice (docs/superpowers/specs/2026-11-15-fm27-league-situation-and-opponent-squad-design.md): "
                    + "no test relates a gap in ability to results; a ratio so the lines mean the same in every division"),
            gamePlanRules: Parameter(
                GamePlanRules(
                    muchStronger: GamePlanRule(use: [.playForTheDraw, .playForTheWin],
                                               avoid: [.settleForADraw, .strangleTheGame, .smashAndGrab]),
                    stronger: GamePlanRule(use: [.playForTheWin, .playForTheDraw], avoid: [.settleForADraw, .strangleTheGame]),
                    similar: GamePlanRule(use: [.playForTheWin, .noGamePlan], avoid: [.settleForADraw]),
                    weaker: GamePlanRule(use: [.playForTheWin, .noGamePlan], avoid: [.settleForADraw, .strangleTheGame]),
                    muchWeaker: GamePlanRule(use: [.playForTheWin, .noGamePlan], avoid: [.settleForADraw, .strangleTheGame]),
                    unset: GamePlanRule(use: [.playForTheWin], avoid: [.settleForADraw]),
                    testPoints: [.playForTheDraw: 10, .playForTheWin: 9, .leaveItLate: 8, .goForABigWin: 7, .pressureCooker: 6,
                                 .smashAndGrab: 2, .strangleTheGame: 2, .settleForADraw: 1]),
                .carriedOverFM26,
                source: "docs/Research/fm26-match-simulation-game-plans.md, its table \"Rule the tool can compute\", by the "
                    + "opponent's strength only; with docs/Research/fm27-match-simulation-game-plans.md. The one test of "
                    + "the plans (FRVR, FM26, 18 December 2025) was ten instant results a plan against one much stronger "
                    + "side, and its points are kept here; No game plan was not in it. Every rule but the one against a "
                    + "much stronger side is the research's reasoning from that test and from FM27 engine tests in which "
                    + "sitting deep cost points. Neither search covered every community, so a test may exist that it missed"),
            gamePlanAwaySteps: Parameter(
                1, .derived,
                source: "this tool's estimate, with no test of the game plans behind it: most of home advantage is the "
                    + "crowd, docs/Research/fm27-match-engine-internals.md gives about 0.2 expected goals a game at a "
                    + "full 60,000 ground, and docs/Research/fm27-form-value-weight-by-match.md a form weight moved by "
                    + "about 1 in 20. The size of the ground is not pasted, so one step is a guess, not a measure"),
            leagueStandingRules: Parameter(
                LeagueStandingRules(marginPoints: 6, marginPointsLastMatch: 3, reachPointsPerMatch: 1,
                                    topLevelInLastMatches: 10, battlingInLastMatches: 10, battlingFactor: 1.2,
                                    pointsForWin: 3, pointsForDraw: 1),
                .derived,
                source: "the weakest of its numbers. The margin of 6 points, and 3 with one match left, are the owner's rule "
                    + "of 19 November 2026 (two wins; one win in the last match). One point a match for a line to be within "
                    + "reach, and the factor of 1.2 on a match against a side he is battling, are this tool's estimate with "
                    + "no test behind them. The last ten matches are carried over from the old app's table "
                    + "(scoring_parameters.py, where 100 was given only in the last ten league matches), and are used both "
                    + "for the top situation and, by the owner's later rule, for the sides he is battling. Three points for "
                    + "a win and one for a draw are the game's rule"),
            jadednessTrendRules: Parameter(
                JadednessTrendRules(windowDays: 42, longestGapDays: 14, fewestOwnIntervals: 3, fewestSharedIntervals: 5,
                                    fewestSharedDays: 3, onCourseDays: 42, steadyPerWeek: 5, keptDays: 120,
                                    passDateWithinDays: 120),
                .derived,
                source: "every number is this design's choice of 21 November 2026 with no test behind it: windowDays (the "
                    + "weeks a trend is read over), longestGapDays (the longest interval between imports used), "
                    + "fewestOwnIntervals (for a rate of his own), fewestSharedIntervals and fewestSharedDays (for a "
                    + "squad's rate to speak for him), onCourseDays (the weeks shown), steadyPerWeek (the drift counted "
                    + "as steady), keptDays (how long readings are kept) and passDateWithinDays (how far ahead a date is given)"),
            growthRules: Parameter(
                GrowthRules(caps: [0.70, 0.75, 0.85, 0.95, 1.00], tierChances: GrowthRules.tierTable,
                            neutralFacilities: 10, stallDays: 183, stallWithinPoints: 2, stallUpToAge: 24,
                            abilityKeptDays: 400, captaincyLeadership: 9),
                .derived,
                source: "the caps are FM27, read from save files by caiograco; the tier table and the score it is rolled "
                    + "on are carried over from FM24 and a video (docs/Research/fm27-progression-tier-ca-cap.md, "
                    + "section 2, which also gives captaincyLeadership, the Leadership of 9 from which captaincy adds to the roll's score, "
                    + "carried over from FM24); the stall's six months (183 days), two points and age of 24, the neutral level of "
                    + "facilities and the 400 days a reading is kept are this tool's estimate, with no test behind them"),
            offerRules: Parameter(
                OfferRules(saleLine: 1.0, loanLinePerWeek: 1.0 / 192, counterStep: 1.2, nextFeePercent: 20,
                           appearancesForLater: 50, laterInInstalments: 0.44, instalmentMonths: 12, wageStepPercent: 10,
                           weeksPerMonthInRule: 4, noInterestBidLow: 0.05, noInterestBidHigh: 0.10, stepDown: 0.10,
                           stepsDownAtMost: 2, fewestEachWay: 5, fewestCounterDeals: 3, significantFigures: 2),
                .derived,
                source: "the weakest of its numbers, from docs/Research/fm27-sale-and-loan-offer-acceptance.md: no test in "
                    + "any version shows what a club accepts. saleLine (players a club wants go for about their value: FM24, "
                    + "reports), counterStep (clubs come up 10 to 20%: FM24, one report), nextFeePercent (the only share "
                    + "reported as accepted: FM24, two sales; 20% of profit in FM27's own Director of Football example), "
                    + "laterInInstalments and appearancesForLater (that one FM27 example), loanLinePerWeek and "
                    + "weeksPerMonthInRule (the loan rule in circulation, about FM22, no sample), wageStepPercent (an older "
                    + "version's manual and a guide), noInterestBidLow and noInterestBidHigh (FM24, one poster, about three "
                    + "players) are carried over. instalmentMonths, stepDown, stepsDownAtMost, fewestEachWay, "
                    + "fewestCounterDeals and significantFigures are the design's choice of 22 November 2026"),
            wageRangeRules: Parameter(
                WageRangeRules(lastYearMonths: 12, approachMonths: 6, keyPlayerShare: 0.075, starterShare: 0.043,
                               backupShare: 0.027, fewestWages: 3),
                .derived,
                source: "docs/Research/fm27-contract-wage-demands.md: no test in any version says what a player asks. "
                    + "approachMonths is the game's rule (carried over from FM26, official). keyPlayerShare, starterShare "
                    + "and backupShare are one author's rule of thumb on Sports Interactive's site for FM23 (30% of the "
                    + "wage budget to each of 4 key players, 7 starters and 11 backups). lastYearMonths and fewestWages "
                    + "are the design's choice of 25 November 2026"),
            declineRules: Parameter(
                DeclineRules(steps: [DeclineStep(fromAge: 30, points: 3), DeclineStep(fromAge: 32, points: 6),
                                     DeclineStep(fromAge: 35, points: 9)], seasons: 2),
                .derived,
                source: "docs/Research/fm27-age-decline.md: decline from about 30, steep after 31 (an FM24 test of ten "
                    + "seasons and the FM26 notes, carried over); the sizes and the two seasons are this tool's "
                    + "estimate, with no test in any version behind them"),
            resultsWorthRules: Parameter(
                ResultsWorthRules(pointsPerLevel: [
            // FM27 Match Lab, Study 40, at the app's positions.
            .striker: [.pace: 0.28, .jumpingReach: 0.24, .acceleration: 0.20, .stamina: 0.14, .anticipation: 0.11, .balance: 0.10, .concentration: 0.10, .finishing: 0.22],
            .attackingMidLeft: [.pace: 0.27, .stamina: 0.20, .acceleration: 0.20, .dribbling: 0.11, .jumpingReach: 0.08, .finishing: 0.22],
            .attackingMidRight: [.pace: 0.27, .stamina: 0.20, .acceleration: 0.20, .dribbling: 0.11, .jumpingReach: 0.08, .finishing: 0.22],
            .defenderLeft: [.pace: 0.24, .acceleration: 0.17, .stamina: 0.16, .jumpingReach: 0.15, .balance: 0.10, .anticipation: 0.08, .dribbling: 0.07, .composure: 0.06],
            .defenderRight: [.pace: 0.24, .acceleration: 0.17, .stamina: 0.16, .jumpingReach: 0.15, .balance: 0.10, .anticipation: 0.08, .dribbling: 0.07, .composure: 0.06],
            .defenderCentral: [.jumpingReach: 0.24, .acceleration: 0.20, .pace: 0.13, .balance: 0.09],
            .defensiveMidfielder: [.pace: 0.22, .acceleration: 0.19, .stamina: 0.14, .anticipation: 0.10],
            .midfielderCentral: [.pace: 0.22, .acceleration: 0.19, .stamina: 0.14, .anticipation: 0.10],
            // Purity's, where the lab had no player or too few.
            .attackingMidCentral: [.acceleration: 0.21, .pace: 0.29, .stamina: 0.13, .anticipation: 0.12, .strength: 0.18, .dribbling: 0.09, .balance: 0.08, .finishing: 0.08],
            .wingBackLeft: [.acceleration: 0.24, .pace: 0.29, .jumpingReach: 0.09, .stamina: 0.19, .anticipation: 0.12, .strength: 0.11],
            .wingBackRight: [.acceleration: 0.24, .pace: 0.29, .jumpingReach: 0.09, .stamina: 0.19, .anticipation: 0.12, .strength: 0.11],
            .goalkeeper: [.agility: 0.50, .reflexes: 0.45, .aerialReach: 0.19, .concentration: 0.13]
                ]),
                .fm27Measured,
                source: "FM27 Match Lab, Study 40 (39,960 replays of the owner's two saves, one tactic each), fitted at the app's "
                    + "positions with the rating's phase weights (tools/lab_scoring/worth40.py): the striker, the centre back, "
                    + "D (L), D (R), AM (L), AM (R), and one row for DM and M (C); a cell from 3 standard errors above 0, "
                    + "Finishing in real points, the rest in expected points a 38-match season; "
                    + "docs/Research/fm27-attribute-values-in-the-saved-tactic.md. For the central attacking midfielder, the "
                    + "wing backs and the goalkeeper, where the lab had too few players or none: "
                    + "Purity's real-points table for the effects confirmed in his goals table "
                    + "(docs/Research/fm27-attribute-value-by-position.md, section 2) and his goalkeeper campaign "
                    + "(docs/Research/fm27-goalkeeper-attributes.md): one club, one tactic, so a guide to the size of an "
                    + "effect and not a promise"),
            conditionRecoveryByJadedness: Parameter(
                [CurvePoint(x: -500, factor: 1), CurvePoint(x: 0, factor: 1), CurvePoint(x: 500, factor: 0.832),
                 CurvePoint(x: 1_000, factor: 0.574)],
                .derived,
                source: "Fishi, fm-arena, 13 November 2026, in docs/Research/fm27-jadedness-and-holidays.md: from 7,500 over "
                    + "the same rest a player reached 9,574 at -500 and at 0, 9,225 at 500 and 8,690 at 1,000; the anchors "
                    + "are FM27 measured, applying them day by day is this design's"),
            jadednessCeiling: Parameter(1_000, .fm27Observation, source: "the editor's range (\(fitnessSource))"))
    }()

    private static let removalSource = "ui/api/api_player_removal.py (branch customizable-tactics)"

    private static let developmentSource = "docs/Research/fm27-development-matches-vs-training.md"

    private static let trainingAdvisorSource = "fm_training_advisor.py (branch customizable-tactics)"

    private static func transitions(_ list: [(Position, Position, RetrainingDifficulty)]) -> [PositionTransition: RetrainingDifficulty] {
        Dictionary(uniqueKeysWithValues: list.map { (PositionTransition(from: $0.0, to: $0.1), $0.2) })
    }

    /// Every stored parameter, found by reflection so a new one cannot be left out.
    public var all: [(name: String, evidence: Evidence, source: String)] {
        Mirror(reflecting: self).children.compactMap { child in
            guard let label = child.label, let parameter = child.value as? any ParameterProtocol else { return nil }
            return (label, parameter.evidence, parameter.source)
        }
    }
}

/// A day's sharpness loss above a level, in place of the usual one.
public struct SharpnessDecayStep: Equatable, Sendable {
    public var from: Double
    public var perDay: Double

    public init(from: Double, perDay: Double) {
        self.from = from; self.perDay = perDay
    }
}
