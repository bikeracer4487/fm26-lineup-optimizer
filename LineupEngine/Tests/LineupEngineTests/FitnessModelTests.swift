import Testing
@testable import LineupEngine

extension EngineParameters {
    /// The kick-off rule with its line at 200 and 5 jadedness a point, for tests that need a player marked down by
    /// jadedness who can still be picked: at 300 he kicks off 20 points of sharpness lower (a fully sharp player at 80%,
    /// 0.733 attribute points, ×0.927 on `PointScale.tenth`), and above 400 a player is left out of every match that is not
    /// high importance.
    static var withAKickOffDropFrom200: EngineParameters {
        var parameters = EngineParameters.fm27
        parameters.kickOffSharpness = Parameter(
            KickOffSharpnessRule(line: 200, jadednessPerPoint: 5, floor: 0.50),
            .derived, source: "test: a drop from 200")
        return parameters
    }
}

@Suite struct FitnessModelTests {
    private let tolerance = 0.0001

    @Test(arguments: [(1.0, 383, 1.0), (1.0, 384, 0.9995), (1.0, 500, 0.9415), (1.0, 700, 0.8415), (1.0, 1000, 0.6915),
                      (0.75, 700, 0.5915), (0.75, 1000, 0.50), (0.60, 700, 0.50), (0.50, 850, 0.50),
                      (0.35, 600, 0.50), (0.35, 384, 0.50), (0.35, 383, 0.35), (0.35, 300, 0.35), (0.90, -500, 0.90),
                      (1.0, 1500, 0.6915)])
    func kickOffSharpness(_ sharpness: Double, _ jadedness: Int, _ expected: Double) {
        #expect(abs(FitnessModel.kickOffSharpness(sharpness: sharpness, jadedness: jadedness, parameters: .fm27) - expected) < 1e-9)
    }

    /// The lab's measured mean drop in sharpness points (Study 34 Part 1), by stored sharpness and jadedness. Stored 35%
    /// at 400 is left out: the lab read "some lifted" there.
    @Test(arguments: [
        (1.00, [400: 0.6, 500: 5.5, 600: 10.6, 700: 15.8, 850: 23.6, 1000: 30.8]),
        (0.90, [400: 0.7, 500: 5.7, 600: 10.9, 700: 16.3, 850: 23.2, 1000: 30.7]),
        (0.75, [400: 1.1, 500: 6.2, 600: 11.2, 700: 15.4, 850: 23.4, 1000: 25.0]),
        (0.60, [400: 1.3, 500: 5.5, 600: 9.9, 700: 10.0, 850: 10.0, 1000: 10.0]),
        (0.50, [400: 0.0, 500: 0.0, 600: 0.0, 700: 0.0, 850: 0.0, 1000: 0.0]),
        (0.35, [500: -15.0, 600: -15.0, 700: -15.0, 850: -15.0, 1000: -15.0]),
    ])
    func theRuleIsWithinHalfAPointOfEveryCellTheLabRead(_ sharpness: Double, _ drops: [Int: Double]) {
        for (jadedness, measured) in drops.sorted(by: { $0.key < $1.key }) {
            let kickOff = FitnessModel.kickOffSharpness(sharpness: sharpness, jadedness: jadedness, parameters: .fm27)
            #expect(abs((sharpness - kickOff) * 100 - measured) <= 0.5, "stored \(sharpness) at \(jadedness)")
        }
    }

    @Test(arguments: [
        (KickOffSharpnessRule(line: 383, jadednessPerPoint: 0, floor: 0.5), "kickOffSharpness has a rate that is not a number above 0"),
        (KickOffSharpnessRule(line: 383, jadednessPerPoint: -5, floor: 0.5), "kickOffSharpness has a rate that is not a number above 0"),
        (KickOffSharpnessRule(line: 383, jadednessPerPoint: .nan, floor: 0.5), "kickOffSharpness has a rate that is not a number above 0"),
        (KickOffSharpnessRule(line: 383, jadednessPerPoint: .infinity, floor: 0.5), "kickOffSharpness has a rate that is not a number above 0"),
        (KickOffSharpnessRule(line: 383, jadednessPerPoint: 20, floor: 1.2), "kickOffSharpness has a floor outside 0 to 1"),
        (KickOffSharpnessRule(line: 383, jadednessPerPoint: 20, floor: -0.1), "kickOffSharpness has a floor outside 0 to 1"),
        (KickOffSharpnessRule(line: 383, jadednessPerPoint: 20, floor: .nan), "kickOffSharpness has a floor outside 0 to 1"),
        (KickOffSharpnessRule(line: .nan, jadednessPerPoint: 20, floor: 0.5), "kickOffSharpness has a line that is not a finite number"),
        (KickOffSharpnessRule(line: .infinity, jadednessPerPoint: 20, floor: 0.5), "kickOffSharpness has a line that is not a finite number"),
    ])
    func aRuleThatCannotBeUsedIsNamedAndLeavesSharpnessAlone(_ rule: KickOffSharpnessRule, _ problem: String) {
        var parameters = EngineParameters.fm27
        parameters.kickOffSharpness = Parameter(rule, .derived, source: "test")
        #expect(FitnessModel.problems(in: parameters) == [problem])
        #expect(FitnessModel.kickOffSharpness(sharpness: 0.8, jadedness: 700, parameters: parameters) == 0.8)
    }

    @Test func everyFaultOfTheRuleIsNamed() {
        var parameters = EngineParameters.fm27
        parameters.kickOffSharpness = Parameter(KickOffSharpnessRule(line: .nan, jadednessPerPoint: 0, floor: 1.2), .derived, source: "test")
        #expect(FitnessModel.problems(in: parameters) == [
            "kickOffSharpness has a rate that is not a number above 0", "kickOffSharpness has a floor outside 0 to 1",
            "kickOffSharpness has a line that is not a finite number",
        ])
        #expect(FitnessModel.kickOffSharpness(sharpness: 0.8, jadedness: 700, parameters: parameters) == 0.8)
    }

    // A sharpness line is written when its factor prints below ×1.00: 0.9949 prints as ×0.99, 0.9951 as ×1.00.
    @Test func aSharpnessLineIsWrittenWhenItsFactorPrintsBelowOne() {
        func written(_ sharpness: Double) -> Bool {
            FitnessFactors(condition: 1, sharpness: sharpness, kickOffSharpness: 1).sharpnessLineIsWritten
        }
        #expect(written(0.90) && written(0.99) && written(0.9949))
        #expect(!written(0.9951) && !written(0.9983) && !written(1))
        let f = FitnessFactors(condition: 0.9999, sharpness: 1, kickOffSharpness: 1)
        #expect(f.conditionLineIsWritten && !FitnessFactors(condition: 1, sharpness: 0.5, kickOffSharpness: 0.5).conditionLineIsWritten)
    }

    // On `PointScale.tenth` a factor is 1 less a tenth of the cost.
    @Test(arguments: [(1.0, 1.0), (0.90, 0.89), (0.85, 0.83), (0.80, 0.79), (0.70, 0.68), (0.60, 0.57)])
    func conditionFactor(_ condition: Double, _ expected: Double) {
        let f = FitnessModel.factors(condition: condition, sharpness: 1, jadedness: 0, scale: .tenth, parameters: .fm27)
        #expect(abs(f.condition - expected) < 1e-9)
    }

    @Test(arguments: [(1.0, 1.0), (0.90, 0.98), (0.75, 0.90), (0.60, 0.83), (0.50, 0.79), (0.35, 0.73)])
    func sharpnessFactor(_ sharpness: Double, _ expected: Double) {
        let f = FitnessModel.factors(condition: 1, sharpness: sharpness, jadedness: 0, scale: .tenth, parameters: .fm27)
        #expect(abs(f.sharpness - expected) < 1e-9)
    }

    // The sharpness cost at the sharpness he kicks off with: 0.117 points at 94.15%, 0.512 at 84.15%, 1.273 at 69.15%,
    // 1.734 at 59.15%, 2.1 at the 50% floor (a player at 35% and 600 is lifted to it), 2.7 at 35% when he is under the line.
    @Test(arguments: [(1.0, 300, 1.0), (1.0, 500, 0.9883), (1.0, 700, 0.9488), (1.0, 1000, 0.8727), (1.0, 1500, 0.8727),
                      (0.75, 700, 0.8266), (0.75, 1000, 0.79), (0.35, 600, 0.79), (0.35, 300, 0.73), (0.90, -500, 0.98)])
    func theSharpnessFactorIsReadAtKickOffSharpness(_ sharpness: Double, _ jadedness: Int, _ expected: Double) {
        let f = FitnessModel.factors(condition: 1, sharpness: sharpness, jadedness: jadedness, scale: .tenth, parameters: .fm27)
        #expect(abs(f.sharpness - expected) < 1e-4)
        #expect(f.product == f.condition * f.sharpness)
        #expect(abs(f.kickOffSharpness - FitnessModel.kickOffSharpness(sharpness: sharpness, jadedness: jadedness, parameters: .fm27)) < 1e-12)
    }

    @Test func theLiftRatesAJadedPlayerBelowTheFloorAboveARestedOne() {
        let jaded = FitnessModel.factors(condition: 1, sharpness: 0.35, jadedness: 600, scale: .tenth, parameters: .fm27)
        let rested = FitnessModel.factors(condition: 1, sharpness: 0.35, jadedness: 300, scale: .tenth, parameters: .fm27)
        #expect(jaded.kickOffSharpness == 0.50 && rested.kickOffSharpness == 0.35)
        #expect(jaded.sharpness > rested.sharpness)
    }

    @Test func atFullFitnessTheFactorIsOneWhateverTheScale() {
        // 383 is the kick-off rule's line: at it nothing comes off.
        for scale in [PointScale.tenth, PointScale(shares: [1, 0.5])] {
            let f = FitnessModel.factors(condition: 1, sharpness: 1, jadedness: 383, scale: scale, parameters: .fm27)
            #expect(f.product == 1)
            #expect(f == FitnessFactors(condition: 1, sharpness: 1, kickOffSharpness: 1))
        }
    }

    @Test func aMilderScaleGivesAMilderFactor() {
        let milder = PointScale(shares: [1, 0.95, 0.9, 0.85, 0.8, 0.75])
        let onTenth = FitnessModel.factors(condition: 0.60, sharpness: 1, jadedness: 0, scale: .tenth, parameters: .fm27)
        let onMilder = FitnessModel.factors(condition: 0.60, sharpness: 1, jadedness: 0, scale: milder, parameters: .fm27)
        // 4.3 points: ×0.57 on a tenth a point, ×0.785 on a twentieth.
        #expect(abs(onTenth.condition - 0.57) < 1e-9)
        #expect(abs(onMilder.condition - 0.785) < 1e-9)
        #expect(onMilder.condition > onTenth.condition)
    }

    @Test func curvesClampBeyondTheirEnds() {
        let high = FitnessModel.factors(condition: 1.2, sharpness: 1.2, jadedness: 0, scale: .tenth, parameters: .fm27)
        #expect(abs(high.condition - 1.0) < tolerance)
        #expect(abs(high.sharpness - 1.0) < tolerance)
        // Below 0% the untested ends hold: 6.7 points for condition, 2.8 for sharpness.
        let low = FitnessModel.factors(condition: -0.5, sharpness: -0.5, jadedness: 0, scale: .tenth, parameters: .fm27)
        #expect(abs(low.condition - 0.33) < tolerance)
        #expect(abs(low.sharpness - 0.72) < tolerance)
    }

    @Test func aPlayerAt300IsRatedTheSameAsAt100() {
        let at = { FitnessModel.factors(condition: 1, sharpness: 1, jadedness: $0, scale: .tenth, parameters: .fm27).sharpness }
        #expect(at(100) == 1 && at(300) == 1 && at(383) == 1)
        // Above 383 he kicks off less sharp: a twentieth of a point at 384 (0.001 attribute points), 15.85 points at 700
        // (0.512), 30.85 at 1,000 (1.273).
        #expect(at(384) < 1 && abs(at(384) - 0.9999) < tolerance)
        #expect(abs(at(700) - 0.9488) < tolerance && at(701) < at(700) && abs(at(1000) - 0.8727) < tolerance)
    }

    @Test func aFullyFitPlayerHasProductOne() {
        let factors = FitnessModel.factors(condition: 1, sharpness: 1, jadedness: 0, scale: .tenth, parameters: .fm27)
        #expect(abs(factors.product - 1.0) < tolerance)
    }

    @Test func theProductMultipliesTheTwoFactors() {
        // 1.1 points at 90% condition; 75% sharpness at jadedness 450 kicks off at 71.65%, 1.156 points; each a tenth of
        // the rating a point.
        let factors = FitnessModel.factors(condition: 0.90, sharpness: 0.75, jadedness: 450, scale: .tenth, parameters: .fm27)
        #expect(abs(factors.product - 0.89 * 0.88437) < tolerance)
    }

    @Test(arguments: [(1.0, 0.0), (0.95, 0.55), (0.90, 1.1), (0.85, 1.7), (0.80, 2.1), (0.75, 2.65), (0.70, 3.2), (0.60, 4.3), (0.30, 5.5), (0.0, 6.7)])
    func conditionCost(_ condition: Double, _ expected: Double) {
        #expect(abs(FitnessModel.conditionCost(condition, parameters: .fm27) - expected) < 1e-9)
    }

    @Test(arguments: [(1.0, 0.0), (0.90, 0.2), (0.75, 1.0), (0.60, 1.7), (0.50, 2.1), (0.35, 2.7), (0.0, 2.8)])
    func sharpnessCost(_ sharpness: Double, _ expected: Double) {
        #expect(abs(FitnessModel.sharpnessCost(sharpness, parameters: .fm27) - expected) < 1e-9)
    }

    @Test func aCostCurveIsHeldBeyondItsEnds() {
        let curve = [CostPoint(x: 0.5, points: 2), CostPoint(x: 1, points: 0)]
        #expect(FitnessModel.cost(curve, at: 0.2) == 2)
        #expect(FitnessModel.cost(curve, at: 1.3) == 0)
        #expect(abs(FitnessModel.cost(curve, at: 0.75) - 1) < 1e-9)
        #expect(FitnessModel.cost([], at: 0.5) == 0)
    }

    @Test func unsortedCostPointsAreSortedBeforeEvaluation() {
        let sorted = [CostPoint(x: 0.5, points: 2), CostPoint(x: 1, points: 0)]
        let unsorted = [CostPoint(x: 1, points: 0), CostPoint(x: 0.5, points: 2)]
        for x in [0.2, 0.6, 0.75, 1.0, 1.3] {
            #expect(FitnessModel.cost(unsorted, at: x) == FitnessModel.cost(sorted, at: x))
        }
    }

    @Test func theScaleDepthIsTheLargestCostRoundedUp() {
        #expect(FitnessModel.scaleDepth(for: .fm27) == 7)
        var parameters = EngineParameters.fm27
        parameters.conditionCostUntested = Parameter([CostPoint(x: 0, points: 6.0)], .derived, source: "test")
        #expect(FitnessModel.scaleDepth(for: parameters) == 6)
        parameters.conditionCostUntested = Parameter([CostPoint(x: 0, points: 0.1)], .derived, source: "test")
        parameters.conditionCost = Parameter([CostPoint(x: 1, points: 0)], .fm27Measured, source: "test")
        parameters.sharpnessCost = parameters.conditionCost
        parameters.sharpnessCostUntested = parameters.conditionCostUntested
        #expect(FitnessModel.scaleDepth(for: parameters) == 1)
    }

    @Test func problemsReportACostCurveThatIsEmptyRepeatsALevelOrGoesBelowNothing() {
        let none = Parameter<[CostPoint]>([], .derived, source: "test")
        var empty = EngineParameters.fm27
        empty.conditionCost = none
        empty.conditionCostUntested = none
        #expect(FitnessModel.problems(in: empty) == ["conditionCost is empty"])

        var repeated = EngineParameters.fm27
        repeated.sharpnessCostUntested = Parameter([CostPoint(x: 0.35, points: 3)], .derived, source: "test")
        #expect(FitnessModel.problems(in: repeated) == ["sharpnessCost has two points at the same level"])

        var below = EngineParameters.fm27
        below.conditionCost = Parameter([CostPoint(x: 1, points: 0), CostPoint(x: 0.9, points: -0.1)], .fm27Measured, source: "test")
        #expect(FitnessModel.problems(in: below) == ["conditionCost has a cost below 0"])
    }

    @Test func fm27ParametersHaveNoProblems() {
        #expect(FitnessModel.problems(in: .fm27).isEmpty)
    }

    @Test func emptyCurvesAndStepsDoNotTrap() {
        var parameters = EngineParameters.fm27
        let none = Parameter<[CostPoint]>([], .derived, source: "test")
        parameters.conditionCost = none
        parameters.conditionCostUntested = none
        parameters.sharpnessCost = none
        parameters.sharpnessCostUntested = none
        let factors = FitnessModel.factors(condition: 0.5, sharpness: 0.5, jadedness: 700, scale: .tenth, parameters: parameters)
        #expect(factors.condition == 1.0)
        #expect(factors.sharpness == 1.0)
        #expect(factors.product == 1.0)
        #expect(FitnessModel.problems(in: parameters) == ["conditionCost is empty", "sharpnessCost is empty"])
    }

    @Test func problemsReportCostCurvesWithARepeatedLevel() {
        var parameters = EngineParameters.fm27
        parameters.conditionCost = Parameter([CostPoint(x: 1, points: 0), CostPoint(x: 0.5, points: 3), CostPoint(x: 0.5, points: 4)],
                                             .derived, source: "test")
        parameters.sharpnessCost = Parameter([CostPoint(x: 0.6, points: 1), CostPoint(x: 1, points: 0), CostPoint(x: 0.6, points: 2)],
                                             .derived, source: "test")
        #expect(FitnessModel.problems(in: parameters)
            == ["conditionCost has two points at the same level", "sharpnessCost has two points at the same level"])
    }

    @Test func aSharpnessNeedRangeThatIsEmptyOrReversedIsReported() {
        // The need rule divides by sharpnessNeedFull − sharpnessNeedMost.
        for most in [0.91, 0.95, Double.nan] {
            var parameters = EngineParameters.fm27
            parameters.sharpnessNeedMost = Parameter(most, .derived, source: "test")
            #expect(FitnessModel.problems(in: parameters)
                == ["sharpnessNeedFull (0.91) is not greater than sharpnessNeedMost (\(most))"])
        }
        var below = EngineParameters.fm27
        below.sharpnessNeedMost = Parameter(0.90, .derived, source: "test")
        #expect(FitnessModel.problems(in: below).isEmpty)
    }

    @Test func aFactorThatWouldMakeAnAdjustmentNegativeOrNotFiniteIsReported() {
        for bad in [-0.1, Double.nan, .infinity] {
            func broken(_ change: (inout EngineParameters) -> Void) -> [String] {
                var parameters = EngineParameters.fm27
                change(&parameters)
                return FitnessModel.problems(in: parameters)
            }
            let reason = "is \(bad), not a finite number of 0 or more"
            #expect(broken { $0.fullySharpFactor = Parameter(bad, .derived, source: "test") } == ["fullySharpFactor \(reason)"])
            #expect(broken { $0.shopWindowFactor = Parameter(bad, .derived, source: "test") } == ["shopWindowFactor \(reason)"])
            #expect(broken { $0.retrainingFactorLow = Parameter(bad, .derived, source: "test") } == ["retrainingFactorLow \(reason)"])
            #expect(broken { $0.retrainingFactorMedium = Parameter(bad, .derived, source: "test") } == ["retrainingFactorMedium \(reason)"])
            #expect(broken {
                $0.loanedInFactor = Parameter($0.loanedInFactor.value.merging([.low: bad]) { _, new in new }, .derived, source: "test")
            } == ["loanedInFactor for low \(reason)"])
            #expect(broken {
                let steps = $0.consecutiveStartSteps.value.merging([.striker: [ConsecutiveStartStep(starts: 3, factor: bad)]]) { _, new in new }
                $0.consecutiveStartSteps = Parameter(steps, .derived, source: "test")
            } == ["consecutiveStartSteps for ST (C) at 3 starts \(reason)"])
        }
        // 0 is allowed: it is finite and not negative.
        var zero = EngineParameters.fm27
        zero.fullySharpFactor = Parameter(0, .derived, source: "test")
        #expect(FitnessModel.problems(in: zero).isEmpty)
    }

    @Test func aStrengthOrBonusThatIsNegativeOrNotFiniteIsReported() {
        for bad in [-0.1, Double.nan, -.infinity] {
            func broken(_ change: (inout EngineParameters) -> Void) -> [String] {
                var parameters = EngineParameters.fm27
                change(&parameters)
                return FitnessModel.problems(in: parameters)
            }
            let reason = "is \(bad), not a finite number of 0 or more"
            #expect(broken { $0.sharpnessNeedStrengthLow = Parameter(bad, .derived, source: "test") } == ["sharpnessNeedStrengthLow \(reason)"])
            #expect(broken { $0.sharpnessNeedStrengthBuild = Parameter(bad, .derived, source: "test") } == ["sharpnessNeedStrengthBuild \(reason)"])
            #expect(broken { $0.stabilityAnchorBonus = Parameter(bad, .derived, source: "test") } == ["stabilityAnchorBonus \(reason)"])
            #expect(broken { $0.stabilityRecentBonus = Parameter(bad, .derived, source: "test") } == ["stabilityRecentBonus \(reason)"])
        }
        var zero = EngineParameters.fm27
        zero.stabilityAnchorBonus = Parameter(0, .derived, source: "test")
        #expect(FitnessModel.problems(in: zero).isEmpty)
    }

    @Test func unsortedPointsAreSortedBeforeEvaluation() {
        var parameters = EngineParameters.fm27
        parameters.conditionCost = Parameter([CostPoint(x: 1, points: 0), CostPoint(x: 0, points: 4)], .derived, source: "test")
        parameters.conditionCostUntested = Parameter([], .derived, source: "test")
        // Half-way between 0 and 4 points: 2, so ×0.80 on a tenth a point.
        let factors = FitnessModel.factors(condition: 0.5, sharpness: 1, jadedness: 0, scale: .tenth, parameters: parameters)
        #expect(abs(factors.condition - 0.8) < tolerance)
    }
}

@Suite struct SharpnessBelowCheckTests {
    @Test(arguments: [-0.1, 1.5])
    func aSharpnessLineOutsideZeroToOneIsReported(_ line: Double) {
        var parameters = EngineParameters.fm27
        var rules = parameters.importanceRules.value
        rules.sharpnessBelow = line
        parameters.importanceRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: parameters)
                == ["importanceRules sharpnessBelow is \(line), not between 0 and 1"])
    }

    @Test(arguments: [0.0, 0.6, 1.0])
    func aSharpnessLineInsideZeroToOneIsNotReported(_ line: Double) {
        var parameters = EngineParameters.fm27
        var rules = parameters.importanceRules.value
        rules.sharpnessBelow = line
        parameters.importanceRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: parameters).isEmpty)
    }
}

@Suite struct LeagueBaseCheckTests {
    @Test(arguments: ["leagueTitleRaceBase", "leagueMidTableBase", "leagueNothingToPlayForBase"])
    func aLeagueBaseThatIsNotFiniteIsReported(_ name: String) {
        var parameters = EngineParameters.fm27
        var rules = parameters.importanceRules.value
        switch name {
        case "leagueTitleRaceBase": rules.leagueTitleRaceBase = .infinity
        case "leagueMidTableBase": rules.leagueMidTableBase = .infinity
        default: rules.leagueNothingToPlayForBase = .infinity
        }
        parameters.importanceRules = Parameter(rules, .derived, source: "test")
        #expect(FitnessModel.problems(in: parameters) == ["importanceRules \(name) is inf, not a finite number"])
    }

    @Test func leagueStandingRuleProblemsAreReported() {
        var q = EngineParameters.fm27
        var r = q.leagueStandingRules.value
        r.marginPoints = -1
        r.battlingFactor = .nan
        r.pointsForWin = 1
        q.leagueStandingRules = Parameter(r, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == [
            "leagueStandingRules marginPoints is -1, not 0 or more",
            "leagueStandingRules battlingFactor is nan, not a finite number above 0",
            "leagueStandingRules pointsForWin is 1, not over pointsForDraw (1)",
        ])
        var last = EngineParameters.fm27.leagueStandingRules.value
        last.marginPointsLastMatch = 7
        q.leagueStandingRules = Parameter(last, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["leagueStandingRules marginPointsLastMatch is 7, over marginPoints (6)"])
        #expect(FitnessModel.problems(in: .fm27).isEmpty)
    }

    @Test(arguments: ["fewestOwnIntervals", "fewestSharedIntervals", "fewestSharedDays"])
    func aCountOfZeroInTheTrendRulesIsReported(name: String) {
        var q = EngineParameters.fm27
        var r = q.jadednessTrendRules.value
        switch name {
        case "fewestOwnIntervals": r.fewestOwnIntervals = 0
        case "fewestSharedIntervals": r.fewestSharedIntervals = 0
        default: r.fewestSharedDays = 0
        }
        q.jadednessTrendRules = Parameter(r, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["jadednessTrendRules \(name) is 0, not 1 or more"])
    }

    @Test(arguments: ["windowDays", "longestGapDays", "onCourseDays", "keptDays", "passDateWithinDays"])
    func aDayCountOfZeroInTheTrendRulesIsReported(name: String) {
        var q = EngineParameters.fm27
        var r = q.jadednessTrendRules.value
        switch name {
        case "windowDays": r.windowDays = 0
        case "longestGapDays": r.longestGapDays = 0
        case "onCourseDays": r.onCourseDays = 0
        case "keptDays": r.keptDays = 0
        default: r.passDateWithinDays = 0
        }
        q.jadednessTrendRules = Parameter(r, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["jadednessTrendRules \(name) is 0, not 1 or more"])
    }

    @Test func aNegativeSteadyFigureIsReported() {
        var q = EngineParameters.fm27
        var r = q.jadednessTrendRules.value
        r.steadyPerWeek = -1
        q.jadednessTrendRules = Parameter(r, .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["jadednessTrendRules steadyPerWeek is -1.0, not a finite number of 0 or more"])
    }

    @Test func theRecoveryCurveByJadednessIsChecked() {
        var q = EngineParameters.fm27
        q.conditionRecoveryByJadedness = Parameter([], .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["conditionRecoveryByJadedness has no points"])
        q.conditionRecoveryByJadedness = Parameter(
            [CurvePoint(x: 0, factor: 0.5), CurvePoint(x: 500, factor: 0.8)], .derived, source: "test")
        let rising = FitnessModel.problems(in: q)
        #expect(rising.count == 1)
        #expect(rising.first?.contains("conditionRecoveryByJadedness rises with jadedness") == true)
        q.conditionRecoveryByJadedness = Parameter(
            [CurvePoint(x: 0, factor: 1.5), CurvePoint(x: 500, factor: 0.8)], .derived, source: "test")
        #expect(FitnessModel.problems(in: q) == ["conditionRecoveryByJadedness has a factor outside 0 to 1"])
    }

    @Test func aCeilingNotAboveTheFloorIsReported() {
        var q = EngineParameters.fm27
        q.jadednessCeiling = Parameter(-500, .fm27Observation, source: "test")
        #expect(FitnessModel.problems(in: q) == ["jadednessCeiling (-500.0) is not above jadednessFloor (-500.0)"])
        #expect(FitnessModel.problems(in: .fm27).isEmpty)
    }
}
