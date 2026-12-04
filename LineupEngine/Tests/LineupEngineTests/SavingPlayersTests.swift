import Foundation
import Testing
@testable import LineupEngine

@Suite struct SavingPlayersTests {
    let parameters = EngineParameters.fm27
    let today = Day(year: 2026, month: 11, day: 14)!
    let tactic: Tactic
    let assignments: [SlotAssignment]
    let squad: [Player]
    let tiers: SquadTiers

    init() throws {
        tactic = try PlannerFixture.tactic()
        assignments = try tactic.assignments(catalog: RoleCatalog.fm27())
        squad = try PlannerFixture.squad()
        tiers = try Self.tiers(of: squad, tactic: tactic)
    }

    static func tiers(of players: [Player], tactic: Tactic) throws -> SquadTiers {
        try SquadTiers.compute(tactic: tactic, players: players, ownClub: "Oxford City", catalog: RoleCatalog.fm27(),
                               profile: RatingProfile.standard(), parameters: .fm27)
    }

    func player(_ slot: SlotID, _ tier: String = "first", in players: [Player]? = nil,
                _ change: (inout Player) -> Void = { _ in }) -> Player {
        var p = (players ?? squad).first { $0.id == PlannerFixture.id(slot, tier) }!
        change(&p)
        return p
    }

    func position(_ slot: SlotID) -> Position { assignments.first { $0.slot == slot }!.ipPosition }

    func fixture(_ id: String, _ importance: Importance, inDays days: Int, opponent: String? = nil) -> Fixture {
        Fixture(id: FixtureID(id), date: today.adding(days: days), opponent: opponent ?? "Opponent \(id)",
                importance: importance, tactic: tactic)
    }

    /// A later fixture whose fitness factors are read on `scale`: by default a tenth of the rating for each attribute
    /// point, so the arithmetic stays plain.
    func later(_ id: String, _ importance: Importance, inDays days: Int, opponent: String? = nil,
               tiers: SquadTiers? = nil, rejected: Set<PlayerID> = [], scale: PointScale = .tenth) -> LaterFixture {
        var later = fixture(id, importance, inDays: days, opponent: opponent)
        later.rejected = rejected
        return LaterFixture(fixture: later, tiers: tiers ?? self.tiers, scale: scale)
    }

    func adjustment(_ player: Player, at slot: SlotID, today importance: Importance, _ later: [LaterFixture],
                    rates: JadednessRates? = nil, settings: PlanSettings = .standard,
                    parameters: EngineParameters? = nil) throws -> Adjustment? {
        try SavingPlayers.adjustment(for: player, fitness: ProjectedFitness(player), position: position(slot),
                                     today: fixture("today", importance, inDays: 0), later: later,
                                     rates: rates, settings: settings, parameters: parameters ?? self.parameters)
    }

    /// Worked by hand: his rating in his slot times the fall in the product of his fitness factors at a fixture
    /// `days` ahead, and his advantage there. No risk rules and no cap.
    func byHand(_ player: Player, at slot: SlotID, days: Int, tiers: SquadTiers? = nil,
                training: TrainingTable = .standard, scale: PointScale = .tenth) throws -> (ratingTimesDrop: Double, advantage: Double) {
        let t = tiers ?? self.tiers
        func product(_ f: ProjectedFitness) -> Double {
            FitnessModel.factors(condition: f.condition, sharpness: f.sharpness, jadedness: Int(f.jadedness.rounded()),
                                 scale: scale, parameters: parameters).product
        }
        let now = ProjectedFitness(player)
        let rest = try FitnessProjection.afterDays(days, now, player: player, training: training, parameters: parameters)
        let played = try FitnessProjection.afterMatch(now, player: player, position: position(slot), parameters: parameters)
        let play = try FitnessProjection.afterDays(days, played, player: player, training: training, parameters: parameters)
        let drop = max(0, product(rest) - product(play))
        let rating = try #require(t.ratings[player.id]?[slot])
        let advantage = try #require(t.advantage(of: player.id))
        return (rating * drop, advantage)
    }

    func oneDecimal(_ x: Double) -> String { String(format: "%.1f", x) }

    // MARK: - Proximity and the formula

    @Test func aFirstChoicePlayerCostsMoreToUseTheDayBeforeABigMatchThanAWeekBefore() throws {
        let p = player(.ST_C)
        let soon = try #require(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2)]))
        let week = try #require(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 7)]))
        #expect(soon.cost > week.cost)
        #expect(week.cost > 0)
        #expect(soon.kind == .savedForLater && soon.factor == 1)
    }

    @Test func theCostIsTheLossTimesTheRatioOfWeights() throws {
        let p = player(.ST_C)
        let hand = try byHand(p, at: .ST_C, days: 3)
        try #require(hand.ratingTimesDrop > 0 && hand.ratingTimesDrop < hand.advantage)
        let low = try #require(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 3)]))
        let medium = try #require(try adjustment(p, at: .ST_C, today: .medium, [later("big", .high, inDays: 3)]))
        #expect(abs(low.cost - hand.ratingTimesDrop * 3.75) < 1e-9)
        #expect(abs(medium.cost - hand.ratingTimesDrop * 2) < 1e-9)
    }

    @Test func theSavingRuleReadsTheLaterFixturesScale() throws {
        let p = player(.ST_C)
        let milder = PointScale(shares: [1, 0.95, 0.9, 0.85, 0.8, 0.75, 0.7, 0.65])
        let onTenth = try #require(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 3, scale: .tenth)]))
        let onMilder = try #require(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 3, scale: milder)]))
        #expect(onTenth.cost != onMilder.cost)
        // Each worked by hand on its own scale; a twentieth of the rating for each point costs less than a tenth.
        let tenth = try byHand(p, at: .ST_C, days: 3, scale: .tenth)
        let twentieth = try byHand(p, at: .ST_C, days: 3, scale: milder)
        try #require(tenth.ratingTimesDrop < tenth.advantage)
        #expect(abs(onTenth.cost - tenth.ratingTimesDrop * 3.75) < 1e-9)
        #expect(abs(onMilder.cost - twentieth.ratingTimesDrop * 3.75) < 1e-9)
        #expect(onMilder.cost < onTenth.cost)
    }

    @Test func theLossIsNeverMoreThanHisAdvantage() throws {
        let close = try PlannerFixture.squad(first: 14, second: 13)
        let closeTiers = try Self.tiers(of: close, tactic: tactic)
        let p = player(.ST_C, in: close)
        let hand = try byHand(p, at: .ST_C, days: 1, tiers: closeTiers)
        try #require(hand.ratingTimesDrop > hand.advantage && hand.advantage > 0)
        let a = try #require(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 1, tiers: closeTiers)]))
        #expect(abs(a.cost - hand.advantage * 3.75) < 1e-9)
        #expect(a.reason.hasSuffix("would cost about \(oneDecimal(hand.advantage)) there"))
    }

    @Test func aSecondChoicePlayerCostsNothing() throws {
        let first = player(.ST_C)
        let second = player(.ST_C, "second")
        #expect(try adjustment(first, at: .ST_C, today: .low, [later("big", .high, inDays: 2)]) != nil)
        #expect(try adjustment(second, at: .ST_C, today: .low, [later("big", .high, inDays: 2)]) == nil)
    }

    @Test func aPlayerOutsideTheLaterFixturesFirstElevenCostsNothingThere() throws {
        // In the later fixture the first-choice striker is injured in the tiers, so the second choice is first there.
        let injured = squad.map { var q = $0; if q.id == PlannerFixture.id(.ST_C, "first") { q.isInjured = true }; return q }
        let thereTiers = try Self.tiers(of: injured, tactic: tactic)
        let first = player(.ST_C)
        let second = player(.ST_C, "second")
        #expect(try adjustment(first, at: .ST_C, today: .low, [later("big", .high, inDays: 2, tiers: thereTiers)]) == nil)
        #expect(try adjustment(second, at: .ST_C, today: .low, [later("big", .high, inDays: 2, tiers: thereTiers)]) != nil)
    }

    @Test func aPlayerRejectedForTheLaterFixtureCostsNothingThere() throws {
        let p = player(.ST_C)
        #expect(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2)]) != nil)
        #expect(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2, rejected: [p.id])]) == nil)
        // Rejecting someone else changes nothing.
        let other = PlannerFixture.id(.GK, "first")
        #expect(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2, rejected: [other])])
            == adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2)]))
    }

    @Test func whenRejectedForOneOfTwoLaterFixturesOnlyTheOtherCounts() throws {
        let p = player(.ST_C)
        let near = try byHand(p, at: .ST_C, days: 2)
        let far = try byHand(p, at: .ST_C, days: 5)
        try #require(near.ratingTimesDrop < near.advantage && far.ratingTimesDrop < far.advantage)
        let fixtures = [later("wealdstone", .high, inDays: 2, opponent: "Wealdstone", rejected: [p.id]),
                        later("barnet", .high, inDays: 5, opponent: "Barnet")]
        let a = try #require(try adjustment(p, at: .ST_C, today: .low, fixtures))
        #expect(abs(a.cost - far.ratingTimesDrop * 3.75) < 1e-9)
        #expect(a.reason == "Kept fresher for Barnet on \(AdvisorText.shortDay(today.adding(days: 5))): "
            + "starting today would cost about \(oneDecimal(far.ratingTimesDrop)) there")
    }

    // MARK: - Importance

    @Test func nothingIsSavedAtAHighFixture() throws {
        let p = player(.ST_C)
        #expect(try adjustment(p, at: .ST_C, today: .high, [later("big", .high, inDays: 2)]) == nil)
        #expect(try adjustment(p, at: .ST_C, today: .high, [later("big", .high, inDays: 1), later("next", .medium, inDays: 3)]) == nil)
    }

    @Test func nothingIsSavedForALesserOrEqualFixture() throws {
        let p = player(.ST_C)
        #expect(try adjustment(p, at: .ST_C, today: .medium, [later("m", .medium, inDays: 2)]) == nil)
        #expect(try adjustment(p, at: .ST_C, today: .medium, [later("l", .low, inDays: 2)]) == nil)
        #expect(try adjustment(p, at: .ST_C, today: .sharpness, [later("s", .sharpness, inDays: 2)]) == nil)
        #expect(try adjustment(p, at: .ST_C, today: .low, [later("l", .low, inDays: 2)]) == nil)
        // A greater one does count.
        #expect(try adjustment(p, at: .ST_C, today: .sharpness, [later("l", .low, inDays: 2)]) != nil)
        #expect(try adjustment(p, at: .ST_C, today: .low, [later("m", .medium, inDays: 2)]) != nil)
    }

    // MARK: - Fitness

    @Test func anUnsharpPlayerWhoGainsFromPlayingCostsNothing() throws {
        let unsharp = player(.ST_C) { $0.sharpness = 0.55 }
        #expect(try adjustment(unsharp, at: .ST_C, today: .low, [later("big", .high, inDays: 7)]) == nil)
        let sharp = player(.ST_C)
        #expect(try adjustment(sharp, at: .ST_C, today: .low, [later("big", .high, inDays: 7)]) != nil)
    }

    @Test func aStartThatWouldPutHimBelowTheFloorCostsHisWholeAdvantage() throws {
        // From 78% a start at left back leaves him under 70% the next day, and a day's rest does not.
        let p = player(.D_L) { $0.condition = 0.78 }
        let hand = try byHand(p, at: .D_L, days: 1)
        let a = try #require(try adjustment(p, at: .D_L, today: .low, [later("big", .high, inDays: 1)]))
        #expect(abs(a.cost - hand.advantage * 3.75) < 1e-9)
    }

    /// The floor a start would put him below is his own: prone to injury, a start that leaves him at 72% for the big
    /// match breaks the rule, and for a team-mate a point under the line it does not.
    @Test func aStartThatWouldPutAnInjuryPronePlayerBelowHisOwnFloorCostsHisWholeAdvantage() throws {
        let wide = try PlannerFixture.squad(first: 16, second: 6)
        let wideTiers = try Self.tiers(of: wide, tactic: tactic)
        // Find a condition from which a start and a day's rest leave him between the two floors.
        var start = 0.99
        func after(_ condition: Double) throws -> Double {
            let p = player(.D_L, in: wide) { $0.condition = condition }
            let played = try FitnessProjection.afterMatch(ProjectedFitness(p), player: p, position: position(.D_L), parameters: parameters)
            return try FitnessProjection.afterDays(1, played, player: p, training: .standard, parameters: parameters).condition
        }
        while try after(start) >= 0.745 { start -= 0.005 }
        let landed = try after(start)
        try #require(landed > 0.705 && landed < 0.745, "a start from \(start) leaves him at \(landed)")
        func cost(_ proneness: Int) throws -> (cost: Double?, hand: (ratingTimesDrop: Double, advantage: Double)) {
            let p = player(.D_L, in: wide) { $0.condition = start; $0.attributes[.injuryProneness] = proneness }
            let hand = try byHand(p, at: .D_L, days: 1, tiers: wideTiers)
            return (try adjustment(p, at: .D_L, today: .low, [later("big", .high, inDays: 1, tiers: wideTiers)])?.cost, hand)
        }
        let prone = try cost(15), other = try cost(14)
        try #require(prone.hand.ratingTimesDrop < prone.hand.advantage)
        #expect(abs((prone.cost ?? 0) - prone.hand.advantage * 3.75) < 1e-9)
        #expect(abs((other.cost ?? 0) - other.hand.ratingTimesDrop * 3.75) < 1e-9)
    }

    @Test func theFloorRuleCostsTheWholeAdvantageEvenWhenTheFitnessDropIsSmaller() throws {
        let wide = try PlannerFixture.squad(first: 16, second: 6)
        let wideTiers = try Self.tiers(of: wide, tactic: tactic)
        let p = player(.D_L, in: wide) { $0.condition = 0.78 }
        let hand = try byHand(p, at: .D_L, days: 1, tiers: wideTiers)
        try #require(hand.ratingTimesDrop < hand.advantage)
        let a = try #require(try adjustment(p, at: .D_L, today: .low, [later("big", .high, inDays: 1, tiers: wideTiers)]))
        #expect(abs(a.cost - hand.advantage * 3.75) < 1e-9)
    }

    @Test func aRuleRestingWouldBreakAnywayDoesNotCostTheWholeAdvantage() throws {
        let wide = try PlannerFixture.squad(first: 16, second: 6)
        let wideTiers = try Self.tiers(of: wide, tactic: tactic)
        // Resting a day from 50% leaves him still below the floor of 70%.
        let p = player(.D_L, in: wide) { $0.condition = 0.50 }
        let rested = try FitnessProjection.afterDays(1, ProjectedFitness(p), player: p, training: .standard, parameters: parameters)
        try #require(rested.condition < parameters.conditionFloor.value)
        let hand = try byHand(p, at: .D_L, days: 1, tiers: wideTiers)
        try #require(hand.ratingTimesDrop > 0 && hand.ratingTimesDrop < hand.advantage)
        let a = try #require(try adjustment(p, at: .D_L, today: .low, [later("big", .high, inDays: 1, tiers: wideTiers)]))
        #expect(abs(a.cost - hand.ratingTimesDrop * 3.75) < 1e-9)
    }

    @Test func aStartThatWouldLeaveHimJadedCostsHisWholeAdvantageUnlessTheFixtureIsHigh() throws {
        let wide = try PlannerFixture.squad(first: 16, second: 6)
        let wideTiers = try Self.tiers(of: wide, tactic: tactic)
        // After a start he is at 420 the next day; resting, at 360.
        let p = player(.ST_C, in: wide) { $0.jadedness = 380 }
        let hand = try byHand(p, at: .ST_C, days: 1, tiers: wideTiers)
        try #require(hand.ratingTimesDrop < hand.advantage)
        let medium = try #require(try adjustment(p, at: .ST_C, today: .low, [later("m", .medium, inDays: 1, tiers: wideTiers)]))
        #expect(abs(medium.cost - hand.advantage * 1.5 / 0.8) < 1e-9)
        let high = try #require(try adjustment(p, at: .ST_C, today: .low, [later("h", .high, inDays: 1, tiers: wideTiers)]))
        #expect(abs(high.cost - hand.ratingTimesDrop * 3.75) < 1e-9)
    }

    @Test func measuredRatesChangeTheCostOfStartingToday() throws {
        let wide = try PlannerFixture.squad(first: 16, second: 6)
        let wideTiers = try Self.tiers(of: wide, tactic: tactic)
        let p = player(.ST_C, in: wide) { $0.jadedness = 350 }
        let hand = try byHand(p, at: .ST_C, days: 7, tiers: wideTiers)
        let measured = JadednessRates(drift: MeasuredRate(-2, .own(intervals: 5)), gain: MeasuredRate(120, .own(intervals: 5)))
        let fixtures = [later("m", .medium, inDays: 7, tiers: wideTiers)]
        // Starting leaves him at 350 + 120 - 14 = 456, resting at 336: the start breaks the jaded rule, resting does not.
        let with = try #require(try adjustment(p, at: .ST_C, today: .low, fixtures, rates: measured))
        #expect(abs(with.cost - hand.advantage * 1.5 / 0.8) < 1e-9)
        // With none, the fixed figures: he is at 350 + 60 - 140 after a start, nowhere near 400.
        let without = try #require(try adjustment(p, at: .ST_C, today: .low, fixtures, rates: nil))
        #expect(abs(without.cost - min(hand.advantage, hand.ratingTimesDrop) * 1.5 / 0.8) < 1e-9)
        #expect(with.cost != without.cost)
    }

    @Test func theTrainingIsTheSettingsTable() throws {
        // At 370 a start takes him over the 400 line for the next match at Double Intensity but not with no training,
        // so the table the settings hold decides the cost.
        let p = player(.ST_C) { $0.jadedness = 370 }
        let noTraining = PlanSettings(training: .every(.none))
        let hand = try byHand(p, at: .ST_C, days: 3, training: .every(.none))
        let a = try #require(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 3)], settings: noTraining))
        #expect(abs(a.cost - min(hand.advantage, hand.ratingTimesDrop) * 3.75) < 1e-9)
        let doubled = try #require(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 3)],
                                                  settings: PlanSettings(training: .every(.double))))
        #expect(a.cost != doubled.cost)
    }

    @Test func aFixtureOnOrBeforeTodayIsIgnored() throws {
        let p = player(.ST_C)
        #expect(try adjustment(p, at: .ST_C, today: .low, [later("same", .high, inDays: 0), later("past", .high, inDays: -2)]) == nil)
    }

    @Test func aMissingStaminaIsAnError() throws {
        let p = player(.ST_C) { $0.attributes[.stamina] = nil }
        #expect(throws: RatingError.missingAttribute(player: p.name, attribute: .stamina)) {
            try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2)])
        }
    }

    @Test func aMissingNaturalFitnessIsAnError() throws {
        let p = player(.ST_C) { $0.attributes[.naturalFitness] = nil }
        #expect(throws: RatingError.missingAttribute(player: p.name, attribute: .naturalFitness)) {
            try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2)])
        }
    }

    // MARK: - Advantage

    @Test func aFirstChoiceWhoseCoverRatesHigherCostsNothing() throws {
        let p = player(.ST_C)
        let cover = PlannerFixture.id(.ST_C, "second")
        func handBuilt(coverRating: Double) -> SquadTiers {
            SquadTiers(first: [.ST_C: p.id], second: [.ST_C: cover], ratings: [p.id: [.ST_C: 60], cover: [.ST_C: coverRating]])
        }
        #expect(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2, tiers: handBuilt(coverRating: 61))]) == nil)
        #expect(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2, tiers: handBuilt(coverRating: 50))]) != nil)
        // Nor does it take anything off what another fixture costs.
        let alone = try #require(try adjustment(p, at: .ST_C, today: .low, [later("next", .high, inDays: 3)]))
        let both = try #require(try adjustment(p, at: .ST_C, today: .low,
                                               [later("big", .high, inDays: 2, tiers: handBuilt(coverRating: 61)), later("next", .high, inDays: 3)]))
        #expect(both == alone)
    }

    // MARK: - Setting

    @Test func aSettingOfZeroTurnsItOff() throws {
        let p = player(.ST_C)
        let off = PlanSettings(savingPlayers: 0)
        #expect(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2)], settings: off) == nil)
    }

    @Test func theSettingScalesTheCost() throws {
        let p = player(.ST_C)
        let one = try #require(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2)]))
        let two = try #require(try adjustment(p, at: .ST_C, today: .low, [later("big", .high, inDays: 2)],
                                              settings: PlanSettings(savingPlayers: 2)))
        #expect(abs(two.cost - 2 * one.cost) < 1e-9)
        #expect(two.reason == one.reason)
    }

    @Test func aCostAboveTheCeilingComesBackAsTheCeiling() throws {
        // A start puts him below the floor the next day, so each later fixture costs his whole advantage.
        let p = player(.D_L) { $0.condition = 0.78 }
        let cover = PlannerFixture.id(.D_L, "second")
        func handBuilt(advantage: Double) -> SquadTiers {
            SquadTiers(first: [.D_L: p.id], second: [.D_L: cover], ratings: [p.id: [.D_L: 200], cover: [.D_L: 200 - advantage]])
        }
        let ceiling = parameters.savingCostCeiling.value
        // 200 × (3.0 / 0.1) × 10 = 60,000.
        let capped = try #require(try adjustment(p, at: .D_L, today: .sharpness, [later("big", .high, inDays: 1, tiers: handBuilt(advantage: 200))],
                                                 settings: PlanSettings(savingPlayers: 10)))
        #expect(capped.cost == ceiling)
        #expect(capped.reason.hasSuffix("would cost about 200.0 there"))
        // 20 × (3.0 / 0.8) = 75, below the ceiling: unchanged.
        let below = try #require(try adjustment(p, at: .D_L, today: .low, [later("big", .high, inDays: 1, tiers: handBuilt(advantage: 20))]))
        #expect(abs(below.cost - 75) < 1e-9)
    }

    @Test func theCeilingIsListedWithEvidenceAndSource() {
        let c = parameters.savingCostCeiling
        #expect(c.value == 1_000)
        #expect(c.evidence == .derived)
        #expect(c.source == "five times the highest possible rating: at that cost a player starts only when nobody else can, "
            + "and values stay far below the assignment solver's empty-slot cost")
        #expect(parameters.all.contains { $0.name == "savingCostCeiling" })
    }

    // MARK: - Several fixtures and the reason

    @Test func theReasonNamesTheFixtureThatMattersMost() throws {
        let p = player(.ST_C)
        let fixtures = [later("barnet", .medium, inDays: 5, opponent: "Barnet"), later("wealdstone", .high, inDays: 2, opponent: "Wealdstone")]
        let a = try #require(try adjustment(p, at: .ST_C, today: .low, fixtures))
        let near = try byHand(p, at: .ST_C, days: 2)
        let far = try byHand(p, at: .ST_C, days: 5)
        try #require(near.ratingTimesDrop < near.advantage && far.ratingTimesDrop < far.advantage)
        #expect(a.reason == "Kept fresher for Wealdstone on \(AdvisorText.shortDay(today.adding(days: 2))): "
            + "starting today would cost about \(oneDecimal(near.ratingTimesDrop)) there")
        #expect(abs(a.cost - (near.ratingTimesDrop * 3.75 + far.ratingTimesDrop * 1.5 / 0.8)) < 1e-9)
    }

    @Test func theOrderOfTheLaterFixturesDoesNotMatter() throws {
        let p = player(.ST_C)
        let fixtures = [later("c", .medium, inDays: 5), later("a", .high, inDays: 2), later("b", .high, inDays: 9)]
        let forward = try adjustment(p, at: .ST_C, today: .low, fixtures)
        let reversed = try adjustment(p, at: .ST_C, today: .low, fixtures.reversed())
        #expect(forward != nil)
        #expect(forward == reversed)
    }

    @Test func whenTwoFixturesMatterEquallyTheReasonNamesTheEarlier() throws {
        let p = player(.ST_C)
        // Same day, same importance: equal contributions, so the fixture id decides.
        let fixtures = [later("b", .high, inDays: 2, opponent: "Barnet"), later("a", .high, inDays: 2, opponent: "Aldershot")]
        let a = try #require(try adjustment(p, at: .ST_C, today: .low, fixtures))
        #expect(a.reason.hasPrefix("Kept fresher for Aldershot on "))
        let b = try #require(try adjustment(p, at: .ST_C, today: .low, fixtures.reversed()))
        #expect(b.reason == a.reason)
    }

    // MARK: - Weights

    @Test func theWeightsAreListedWithEvidenceAndSource() {
        let w = parameters.importanceWeights
        #expect(w.value == [.high: 3.0, .medium: 1.5, .low: 0.8, .sharpness: 0.1])
        #expect(w.evidence == .carriedOverFM26)
        #expect(w.source.contains("scoring_parameters.py"))
        #expect(w.source.contains("customizable-tactics"))
        #expect(parameters.all.contains { $0.name == "importanceWeights" })
    }

    @Test func aMissingOrNonPositiveWeightGivesNoAdjustment() throws {
        let p = player(.ST_C)
        let fixtures = [later("big", .high, inDays: 2)]
        #expect(try adjustment(p, at: .ST_C, today: .low, fixtures) != nil)
        for broken in [[Importance.high: 3.0, .medium: 1.5, .sharpness: 0.1],
                       [.high: 3.0, .medium: 1.5, .low: 0, .sharpness: 0.1],
                       [.medium: 1.5, .low: 0.8, .sharpness: 0.1],
                       [.high: -3.0, .medium: 1.5, .low: 0.8, .sharpness: 0.1],
                       [.high: .infinity, .medium: 1.5, .low: 0.8, .sharpness: 0.1],
                       [.high: 3.0, .medium: 1.5, .low: .nan, .sharpness: 0.1]] {
            var q = parameters
            q.importanceWeights = Parameter(broken, .derived, source: "test")
            #expect(try adjustment(p, at: .ST_C, today: .low, fixtures, parameters: q) == nil, "\(broken)")
        }
    }

    @Test func missingAndNonPositiveWeightsAreReported() {
        #expect(FitnessModel.problems(in: parameters).isEmpty)
        var q = parameters
        q.importanceWeights = Parameter([.high: .infinity, .medium: 0, .sharpness: -1], .derived, source: "test")
        let found = FitnessModel.problems(in: q).filter { $0.contains("importanceWeights") }
        #expect(found.count == 4)
        #expect(found.contains { $0.contains("high") })
        #expect(found.contains { $0.contains("low") })
        #expect(found.contains { $0.contains("medium") })
        #expect(found.contains { $0.contains("sharpness") })
    }
}
