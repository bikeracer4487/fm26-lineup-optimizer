import Testing
@testable import LineupEngine

@Suite struct GrowthTests {
    let parameters = EngineParameters.fm27
    let today = Day(year: 2026, month: 12, day: 1)!

    func day(_ y: Int, _ m: Int, _ d: Int) -> Day { Day(year: y, month: m, day: d)! }

    func player(_ name: String = "Kid", age: Int = 20, current: Int, potential: Int = 100) -> Player {
        Player.fixture(name: name, age: age, currentAbility: current, potentialAbility: potential)
    }

    func reading(_ day: Day, _ ability: Int?, potential: Int? = 100) -> FitnessReading {
        FitnessReading(day: day, jadedness: 0, condition: 1, sharpness: 1, isInjured: false, includes: [],
                       currentAbility: ability, potentialAbility: ability == nil ? nil : potential)
    }

    func trend(_ p: Player, _ readings: [FitnessReading]) -> GrowthTrend {
        Growth.trend(of: p, readings: readings, asOf: today, parameters: parameters)
    }

    func may() -> Day { day(2026, 5, 1) }
    func sep() -> Day { day(2026, 9, 1) }

    @Test func sixMonthsAtEightyFiveIsAStallAtTheCap() {
        let result = trend(player(current: 85), [reading(may(), 85), reading(sep(), 85)])
        #expect(result == .stalled(GrowthStall(capShare: 0.85, isAtCap: true, since: may())))
    }

    @Test func withinTwoPointsCounts() {
        let near = trend(player(current: 83), [reading(may(), 83), reading(sep(), 83)])
        #expect(near == .stalled(GrowthStall(capShare: 0.85, isAtCap: true, since: may())))
        let below = trend(player(current: 82), [reading(may(), 82), reading(sep(), 82)])
        #expect(below == .stalled(GrowthStall(capShare: 0.75, isAtCap: false, since: may())))
    }

    @Test func aboveACapBetweenTwoIsAStallNotAtTheCap() {
        let result = trend(player(current: 80), [reading(may(), 80), reading(sep(), 80)])
        #expect(result == .stalled(GrowthStall(capShare: 0.75, isAtCap: false, since: may())))
    }

    @Test func underEveryCapIsNotAStall() {
        #expect(trend(player(current: 60), [reading(may(), 60), reading(sep(), 60)]) == .unknown)
    }

    @Test func fiveMonthsIsNotYetAStall() {
        let result = trend(player(current: 85), [reading(day(2026, 7, 1), 85), reading(sep(), 85)])
        #expect(result == .unknown)
    }

    @Test func anyGrowthSinceTheBaselineIsGrowing() {
        let result = trend(player(current: 83), [reading(may(), 80), reading(sep(), 82)])
        #expect(result == .growing(points: 3, since: may()))
        // Growth is reported even when the baseline is recent.
        let recent = trend(player(current: 83), [reading(day(2026, 11, 1), 80)])
        #expect(recent == .growing(points: 3, since: day(2026, 11, 1)))
    }

    @Test func aChangedPotentialIsNotAStall() {
        let result = trend(player(current: 85, potential: 104),
                           [reading(may(), 85, potential: 100), reading(sep(), 85, potential: 104)])
        #expect(result == .unknown)
        // The same potential throughout is a stall.
        let same = trend(player(current: 85, potential: 104),
                         [reading(may(), 85, potential: 104), reading(sep(), 85, potential: 104)])
        #expect(same != .unknown)
    }

    @Test func twentyFiveIsTooOldToBeCalledStalled() {
        let readings = [reading(may(), 85), reading(sep(), 85)]
        #expect(trend(player(age: 25, current: 85), readings) == .unknown)
        #expect(trend(player(age: 24, current: 85), readings)
                == .stalled(GrowthStall(capShare: 0.85, isAtCap: true, since: may())))
    }

    @Test func readingsAfterTodayAreIgnored() {
        let readings = [reading(may(), 85), reading(sep(), 85)]
        let later = readings + [reading(day(2027, 1, 1), 95)]
        #expect(trend(player(current: 85), later) == trend(player(current: 85), readings))
        #expect(trend(player(current: 85), later) != .unknown)
    }

    @Test func oneOldReadingAndNothingSinceIsJudgedOnTheTwoPoints() {
        let result = trend(player(current: 85), [reading(day(2026, 3, 1), 85)])
        #expect(result == .stalled(GrowthStall(capShare: 0.85, isAtCap: true, since: day(2026, 3, 1))))
        #expect(trend(player(current: 60), [reading(day(2026, 3, 1), 60)]) == .unknown)
    }

    @Test func potentialOfZeroOrBelowAbilityIsNeverAStall() {
        #expect(trend(player(current: 85, potential: 0), [reading(may(), 85, potential: 0)]) == .unknown)
        let atPotential = trend(player(current: 90, potential: 80),
                                [reading(may(), 90, potential: 80), reading(sep(), 90, potential: 80)])
        #expect(atPotential == .unknown)
        let equal = trend(player(current: 80, potential: 80),
                          [reading(may(), 80, potential: 80), reading(sep(), 80, potential: 80)])
        #expect(equal == .unknown)
    }

    @Test func readingsWithoutAbilityAreSkipped() {
        let readings = [reading(day(2026, 2, 1), nil), reading(may(), 85), reading(day(2026, 10, 1), nil)]
        #expect(trend(player(current: 85), readings)
                == .stalled(GrowthStall(capShare: 0.85, isAtCap: true, since: may())))
        #expect(trend(player(current: 85), [reading(may(), nil)]) == .unknown)
        #expect(trend(player(current: 85), []) == .unknown)
    }

    @Test func contextHoldsATrendForEveryPlayerGiven() {
        let stalled = player("A Stalled", current: 85)
        let nothing = player("B Nothing", current: 85)
        let readings = [stalled.id: [reading(may(), 85), reading(sep(), 85)]]
        let context = Growth.context(players: [nothing, stalled], readings: readings, trainingFacilities: 12,
                                     asOf: today, parameters: parameters)
        #expect(context.trainingFacilities == 12)
        #expect(context.trends.count == 2)
        #expect(context.trends[stalled.id] == .stalled(GrowthStall(capShare: 0.85, isAtCap: true, since: may())))
        #expect(context.trends[nothing.id] == .unknown)
        #expect(GrowthContext.unknown.trends.isEmpty && GrowthContext.unknown.trainingFacilities == nil)
    }

    @Test func facilitiesOfZeroStopTheProgram() async {
        await #expect(processExitsWith: .failure) { _ = GrowthContext(trainingFacilities: 0, trends: [:]) }
    }

    @Test func facilitiesOfTwentyOneStopTheProgram() async {
        await #expect(processExitsWith: .failure) { _ = GrowthContext(trainingFacilities: 21, trends: [:]) }
    }

    @Test func facilitiesFromOneToTwentyOrNoneAreAccepted() {
        for level in [1, 10, 20] { #expect(GrowthContext(trainingFacilities: level, trends: [:]).trainingFacilities == level) }
        #expect(GrowthContext(trainingFacilities: nil, trends: [:]).trainingFacilities == nil)
    }
}
