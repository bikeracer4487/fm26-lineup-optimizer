import Testing
@testable import LineupEngine

@Suite struct FitnessProjectionTests {
    let p = EngineParameters.fm27

    func fitness(_ c: Double = 1, _ s: Double = 1, _ j: Double = -500, since: Int? = nil) -> ProjectedFitness {
        ProjectedFitness(condition: c, sharpness: s, jadedness: j, daysSinceMatch: since)
    }

    func match(_ f: ProjectedFitness, _ position: Position, stamina: Int = 10) throws -> ProjectedFitness {
        let player = Player.fixture(attributes: [.stamina: stamina])
        return try FitnessProjection.afterMatch(f, player: player, position: position, parameters: p)
    }

    func rest(_ days: Int, _ f: ProjectedFitness, nf: Int = 10, _ training: TrainingTable = .standard) throws -> ProjectedFitness {
        let player = Player.fixture(attributes: [.naturalFitness: nf])
        return try FitnessProjection.afterDays(days, f, player: player, training: training, parameters: p)
    }

    // MARK: Training by band (the owner's save, 3 December 2026)

    @Test func theBandIsReadEachDay() throws {
        // 74% is fair: no pitch or gym work, 13 off. The night takes him to 82.6%, good: Normal, 6.7 off. (Jadedness 0
        // does not slow his condition.)
        let first = try rest(1, fitness(0.74, 1, 0))
        #expect(abs(first.condition - 0.825536) < 1e-9)
        #expect(abs(first.jadedness - (-13)) < 1e-9)
        #expect(abs(try rest(2, fitness(0.74, 1, 0)).jadedness - (-19.7)) < 1e-9)
    }

    @Test func doubleTrainingFallsLessThanNone() throws {
        #expect(abs(try rest(1, fitness(0.70, 1, 300)).jadedness - 287) < 1e-9)
        #expect(abs(try rest(1, fitness(0.95, 1, 300)).jadedness - 295.6) < 1e-9)
        // Half Intensity everywhere: 9.9 off, whatever the condition.
        #expect(abs(try rest(1, fitness(0.95, 1, 300), nf: 10, .every(.half)).jadedness - 290.1) < 1e-9)
    }

    @Test func theNightAfterAMatchIsEightWhateverTheBand() throws {
        #expect(abs(try rest(1, fitness(0.70, 1, 300, since: 0)).jadedness - 292) < 1e-9)
        #expect(abs(try rest(1, fitness(0.95, 1, 300, since: 0)).jadedness - 292) < 1e-9)
        // The second night is the band's again.
        #expect(abs(try rest(2, fitness(0.95, 1, 300, since: 0)).jadedness - 287.6) < 1e-9)
    }

    @Test func conditionIsAsTodaysHighSettingWhateverTheTraining() throws {
        // The FM26 curve at the owner's old "high" setting (x 0.8): the same night for every table.
        for (start, old) in [(0.70, 0.124), (0.80, 0.0813), (0.90, 0.0275)] {
            for table in [TrainingTable.standard, .every(.none), .every(.double)] {
                #expect(abs(try rest(1, fitness(start), nf: 10, table).condition - (start + old * 0.8)) < 1e-12)
            }
        }
    }

    @Test func initialiserTakesTheImportedValues() {
        let f = ProjectedFitness(Player.fixture(condition: 0.9, sharpness: 0.8, jadedness: 120))
        #expect(f == fitness(0.9, 0.8, 120, since: nil))
    }

    @Test func aFullMatchCostsTheMeasuredConditionAtAverageStamina() throws {
        #expect(abs(try match(fitness(), .midfielderCentral).condition - 0.763) < 1e-9)
        #expect(try match(fitness(), .midfielderCentral).daysSinceMatch == 0)
    }

    @Test func staminaChangesTheCost() throws {
        #expect(abs(try match(fitness(), .midfielderCentral, stamina: 20).condition - 0.82225) < 1e-9)
        #expect(abs(try match(fitness(), .midfielderCentral, stamina: 1).condition - 0.709675) < 1e-9)
    }

    @Test func positionChangesTheCost() throws {
        #expect(abs(try match(fitness(), .defenderLeft).condition - 0.7393) < 1e-9)
        #expect(abs(try match(fitness(), .goalkeeper).condition - 0.9526) < 1e-9)
        #expect(abs(try match(fitness(), .defenderCentral).condition - 0.7867) < 1e-9)
        #expect(abs(try match(fitness(), .striker).condition - 0.7867) < 1e-9)
        #expect(abs(try match(fitness(), .wingBackRight).condition - 0.7393) < 1e-9)
        #expect(abs(try match(fitness(), .attackingMidLeft).condition - 0.763) < 1e-9)
    }

    @Test func conditionNeverGoesBelowZero() throws {
        #expect(try match(fitness(0.10), .defenderLeft).condition == 0)
    }

    @Test func aMatchRaisesSharpnessLessWhenAlreadySharp() throws {
        #expect(abs(try match(fitness(1, 0.50), .striker).sharpness - (0.50 + 0.096 * 2.28)) < 1e-9)
        #expect(abs(try match(fitness(1, 0.80), .striker).sharpness - (0.80 + 0.096 * 1.04)) < 1e-9)
        #expect(try match(fitness(1, 0.99), .striker).sharpness == 1.0)
    }

    @Test func aMatchAddsJadedness() throws {
        #expect(abs(try match(fitness(1, 1, -500), .striker).jadedness - (-420)) < 1e-9)
    }

    @Test func aDayOfRestRecoversConditionAlongTheCurve() throws {
        let one = try rest(1, fitness(0.75))
        #expect(abs(one.condition - (0.75 + (0.0992 + 0.06504) / 2)) < 1e-9)
        #expect(abs(try rest(2, fitness(0.75)).condition - 0.883335552) < 1e-9)
        let seven = try rest(7, fitness(0.75)).condition
        #expect(seven > 0.96 && seven < 0.97)
    }

    @Test func naturalFitnessScalesRecoveryAndTrainingDoesNot() throws {
        let base = try rest(1, fitness(0.75)).condition - 0.75
        #expect(abs((try rest(1, fitness(0.75), nf: 20).condition - 0.75) / base - 1.167) < 1e-9)
        #expect(abs((try rest(1, fitness(0.75), nf: 10, .every(.double)).condition - 0.75) / base - 1) < 1e-12)
        // Below 10 the term is a reduction.
        #expect(abs((try rest(1, fitness(0.75), nf: 1).condition - 0.75) / base - (1 - 9 * 0.0167)) < 1e-9)
    }

    @Test func recoveryStopsAtFull() throws {
        var f = fitness(0.999)
        for _ in 0..<10 {
            let next = try rest(1, f)
            #expect(next.condition <= 1.0 && next.condition >= f.condition)
            f = next
        }
    }

    // MARK: A match's length and sharpness (the owner's save, 3 December 2026)

    @Test func aStartFromSixtyFiveGainsAboutSixteen() throws {
        // 96 minutes at 0.001 a minute under the save's taper, 1.66 at 65%.
        #expect(abs(try match(fitness(1, 0.65), .striker).sharpness - (0.65 + 0.001 * 96 * 1.66)) < 1e-9)
    }

    @Test func aStartFromNinetyGainsAboutSix() throws {
        #expect(abs(try match(fitness(1, 0.90), .striker).sharpness - (0.90 + 0.001 * 96 * 0.63)) < 1e-9)
        // From full sharpness nothing more is gained.
        #expect(try match(fitness(1, 1.0), .striker).sharpness == 1.0)
    }

    @Test func aDayAboveNinetyLosesThreeTenths() throws {
        #expect(abs(try rest(1, fitness(1, 0.95)).sharpness - 0.947) < 1e-12)
        #expect(abs(try rest(1, fitness(1, 0.91)).sharpness - 0.907) < 1e-12)
    }

    @Test func aDayAtNinetyOrBelowLosesAHalf() throws {
        #expect(abs(try rest(1, fitness(1, 0.90)).sharpness - 0.895) < 1e-12)
        #expect(abs(try rest(1, fitness(1, 0.85)).sharpness - 0.845) < 1e-12)
        // Natural Fitness cuts both alike: 20 loses a fifth of what 10 loses.
        #expect(abs(try rest(1, fitness(1, 0.95), nf: 20).sharpness - (0.95 - 0.003 * 0.2)) < 1e-12)
    }

    @Test func aStartAddsEighty() throws {
        #expect(try match(fitness(1, 1, 100), .striker).jadedness == 180)
    }

    @Test func sharpnessDecaysHalfAPointADayButNotTheDayAfterAMatch() throws {
        #expect(abs(try rest(4, fitness(1, 0.80)).sharpness - 0.78) < 1e-9)
        #expect(abs(try rest(4, fitness(1, 0.80, since: 0)).sharpness - 0.785) < 1e-9)
    }

    @Test func naturalFitnessSlowsSharpnessDecay() throws {
        #expect(abs(try rest(10, fitness(1, 0.80), nf: 20).sharpness - 0.79) < 1e-9)
    }

    @Test func sharpnessStopsAtItsFloorAndALowerValueIsLeftAlone() throws {
        #expect(abs(try rest(10, fitness(1, 0.36)).sharpness - 0.35) < 1e-9)
        #expect(try rest(10, fitness(1, 0.30)).sharpness == 0.30)
    }

    @Test func jadednessRecoversToItsFloor() throws {
        // Full condition is excellent: Double Intensity, 4.4 a night.
        #expect(abs(try rest(3, fitness(1, 1, 0)).jadedness - (-13.2)) < 1e-9)
        #expect(try rest(3, fitness(1, 1, -496)).jadedness == -500)
        #expect(abs(try rest(1, fitness(1, 1, 0), nf: 10, .every(.none)).jadedness - (-13)) < 1e-9)
    }

    @Test func daysSinceMatchCountsUpOnlyWhenSet() throws {
        #expect(try rest(3, fitness(since: 2)).daysSinceMatch == 5)
        #expect(try rest(3, fitness(since: nil)).daysSinceMatch == nil)
    }

    @Test func zeroDaysChangesNothing() throws {
        let f = fitness(0.7, 0.6, 100, since: 3)
        #expect(try rest(0, f) == f)
    }

    @Test func valuesStayInRangeOverALongRun() throws {
        var f = fitness(1, 0.5, -500)
        for _ in 0..<30 {
            f = try match(f, .defenderLeft, stamina: 1)
            f = try rest(1, f, nf: 1, .every(.double))
            #expect((0...1).contains(f.condition))
            #expect(f.sharpness >= 0.35 && f.sharpness <= 1)
            #expect(f.jadedness >= -500)
        }
    }

    @Test func aMissingStaminaIsAnErrorThatNamesThePlayer() {
        var player = Player.fixture(name: "No Stamina")
        player.attributes[.stamina] = nil
        #expect(throws: RatingError.missingAttribute(player: "No Stamina", attribute: .stamina)) {
            try FitnessProjection.afterMatch(fitness(), player: player, position: .striker, parameters: p)
        }
    }

    @Test func aMissingNaturalFitnessIsAnErrorThatNamesThePlayer() {
        var player = Player.fixture(name: "No NF")
        player.attributes[.naturalFitness] = nil
        #expect(throws: RatingError.missingAttribute(player: "No NF", attribute: .naturalFitness)) {
            try FitnessProjection.afterDays(1, fitness(), player: player, training: .standard, parameters: p)
        }
    }

    let rates = JadednessRates(drift: MeasuredRate(-4, .squad(.firstTeam)), gain: MeasuredRate(31, .own(intervals: 3)))
    func rising(_ perDay: Double) -> JadednessRates {
        JadednessRates(drift: MeasuredRate(perDay, .own(intervals: 3)), gain: MeasuredRate(60, .club))
    }

    @Test func aStartAddsHisMeasuredGainInPlaceOfTheFixedFigure() throws {
        let player = Player.fixture()
        #expect(try FitnessProjection.afterMatch(fitness(1, 1, 100), player: player, position: .striker, rates: rates, parameters: p).jadedness == 131)
        #expect(try FitnessProjection.afterMatch(fitness(1, 1, 100), player: player, position: .striker, parameters: p).jadedness == 180)
    }

    @Test func aDayAddsHisMeasuredDriftWhicheverWayItPoints() throws {
        let player = Player.fixture()
        func after(_ r: JadednessRates?, _ t: TrainingTable) throws -> Double {
            try FitnessProjection.afterDays(3, fitness(1, 1, 100), player: player, training: t, rates: r, parameters: p).jadedness
        }
        #expect(try after(rates, .standard) == 88)
        #expect(try after(rates, .every(.none)) == 88)
        #expect(try after(rising(2.5), .standard) == 107.5)
        // No rates: full condition is excellent, Double Intensity, 4.4 a night.
        #expect(abs(try after(nil, .standard) - 86.8) < 1e-9)
    }

    @Test func jadednessStaysBetweenTheFloorAndTheCeiling() throws {
        #expect(FitnessProjection.jadednessAfterDays(2, -495, measured: rates, parameters: p) == -500)
        #expect(FitnessProjection.jadednessAfterMatch(980, rates: rising(0), parameters: p) == 1_000)
        #expect(FitnessProjection.jadednessAfterDays(2, 990, measured: rising(30), parameters: p) == 1_000)
        #expect(FitnessProjection.jadednessAfterNight(-495, choice: .none, afterMatch: false, rates: nil, parameters: p) == -500)
    }

    @Test(arguments: [(-500.0, 1.0), (0.0, 1.0), (250.0, 0.916), (500.0, 0.832), (1_000.0, 0.574)])
    func conditionComesBackMoreSlowlyAboveJadednessZero(jadedness: Double, factor: Double) throws {
        // Natural Fitness 10 recovers 0.06504 from 80% in a day.
        let after = try rest(1, fitness(0.80, 1, jadedness))
        #expect(abs(after.condition - (0.80 + 0.06504 * factor)) < 1e-9)
    }
}
