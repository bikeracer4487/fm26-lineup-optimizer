import Foundation
import Testing
@testable import LineupEngine

/// The planner scenarios of the design's testing section, on `PlannerFixture`'s squad.
@Suite struct PlannerScenarioTests {
    let parameters = EngineParameters.fm27
    let planner: Planner
    let day0 = Day(year: 2026, month: 11, day: 14)!
    let tactic: Tactic
    let assignments: [SlotAssignment]

    init() throws {
        planner = Planner(catalog: try RoleCatalog.fm27(), profile: try RatingProfile.standard(), parameters: .fm27)
        tactic = try PlannerFixture.tactic()
        assignments = try tactic.assignments(catalog: RoleCatalog.fm27())
    }

    func fixture(_ id: String, _ importance: Importance, day n: Int, opponent: String? = nil) -> Fixture {
        Fixture(id: FixtureID(id), date: day0.adding(days: n), opponent: opponent ?? "Opponent \(id)",
                importance: importance, tactic: tactic)
    }

    func plan(_ fixtures: [Fixture], _ players: [Player], retraining: [Retraining] = [],
              settings: PlanSettings = .standard, marks: [PlayerID: SaleMark] = [:],
              advisedToLeave: Set<PlayerID> = [], rates: [PlayerID: JadednessRates] = [:]) throws -> Plan {
        try planner.plan(PlanRequest(fixtures: fixtures, players: players, ownClub: "Oxford City", asOf: day0,
                                     confirmed: [], retraining: retraining, marks: marks, advisedToLeave: advisedToLeave,
                                     rates: rates, settings: settings))
    }

    func id(_ slot: SlotID, _ tier: String = "first") -> PlayerID { PlannerFixture.id(slot, tier) }

    func firstChoice() -> Set<PlayerID> { Set(assignments.map { id($0.slot) }) }

    func starters(_ planned: PlannedFixture) -> Set<PlayerID> { Set(planned.lineup.picks.map(\.player)) }

    func pick(_ planned: PlannedFixture, _ slot: SlotID) -> Pick? { planned.lineup.picks.first { $0.slot == slot } }

    func changing(_ players: [Player], _ slot: SlotID, _ tier: String = "first", _ change: (inout Player) -> Void) -> [Player] {
        players.map { player in
            var player = player
            if player.id == id(slot, tier) { change(&player) }
            return player
        }
    }

    func tiers(_ players: [Player]) throws -> SquadTiers {
        try SquadTiers.compute(tactic: tactic, players: players, ownClub: "Oxford City", catalog: RoleCatalog.fm27(),
                               profile: RatingProfile.standard(), parameters: parameters)
    }

    /// The point scale the planner measures for the sample tactic on `players`.
    func scale(_ players: [Player]) throws -> PointScale {
        try LineupSelector(catalog: RoleCatalog.fm27(), profile: RatingProfile.standard(), parameters: parameters)
            .pointScale(tactic: tactic, players: players, ownClub: "Oxford City", depth: FitnessModel.scaleDepth(for: parameters))
    }

    func rating(_ player: PlayerID, at slot: SlotID, in players: [Player]) throws -> Double {
        let engine = RatingEngine(profile: try RatingProfile.standard(), parameters: parameters, configuration: .fm27)
        let p = try #require(players.first { $0.id == player })
        return try engine.rating(for: p, in: try #require(assignments.first { $0.slot == slot })).value
    }

    // MARK: - Fixture congestion

    @Test func congestion() throws {
        let players = try PlannerFixture.squad(first: 14, second: 12)
        let result = try plan([fixture("a", .medium, day: 0), fixture("b", .medium, day: 2), fixture("c", .medium, day: 4)], players)
        for planned in result.fixtures {
            #expect(planned.lineup.picks.count == 11)
            for pick in planned.lineup.picks {
                let condition = try #require(planned.fitness[pick.player]).condition
                #expect(condition >= parameters.conditionFloor.value, "\(pick.name) at \(planned.fixture.raw): \(condition)")
            }
        }
        let elevens = result.fixtures.map(starters)
        #expect(Set(elevens).count > 1)
    }

    // MARK: - A High fixture after two Low ones

    @Test func aHighFixtureAfterTwoLowOnes() throws {
        let players = try PlannerFixture.squad(first: 14, second: 12)
        let fixtures = [fixture("l1", .low, day: 0), fixture("l2", .low, day: 3), fixture("h", .high, day: 5, opponent: "Wealdstone")]
        let off = try plan(fixtures, players, settings: PlanSettings(savingPlayers: 0))
        let on = try plan(fixtures, players, settings: PlanSettings(savingPlayers: 1))
        let first = firstChoice()

        #expect(starters(off.fixtures[1]) == first)
        #expect(starters(on.fixtures[1]).intersection(first).count < first.count)
        #expect(starters(off.fixtures[2]) == first)
        #expect(starters(on.fixtures[2]) == first)

        func averageCondition(_ planned: PlannedFixture) throws -> Double {
            var total = 0.0
            for player in first.sorted(by: { $0.key < $1.key }) { total += try #require(planned.fitness[player]).condition }
            return total / Double(first.count)
        }
        #expect(try averageCondition(on.fixtures[2]) > averageCondition(off.fixtures[2]))

        let heldBack = on.fixtures[1].lineup.omissions.filter { $0.cause == .heldBack([.savedForLater]) }
        try #require(!heldBack.isEmpty)
        for omission in heldBack {
            #expect(omission.reason.hasPrefix("Left out: Kept fresher for Wealdstone on \(AdvisorText.shortDay(day0.adding(days: 5)))"))
        }
    }

    // MARK: - A squad with injuries

    @Test func aSquadWithInjuries() throws {
        let players = changing(try PlannerFixture.squad(first: 14, second: 12), .ST_C) { $0.isInjured = true }
        let fixtures = [fixture("l1", .low, day: 0), fixture("m", .medium, day: 3), fixture("h", .high, day: 6)]
        let result = try plan(fixtures, players)
        for planned in result.fixtures {
            #expect(!starters(planned).contains(id(.ST_C)))
            let omission = try #require(planned.lineup.omissions.first { $0.player == id(.ST_C) })
            #expect(omission.cause == .excluded(.injured))
            #expect(omission.reason == "Left out: injured")
        }
        #expect(pick(result.fixtures[2], .ST_C)?.player == id(.ST_C, "second"))
    }

    // MARK: - A Sharpness fixture

    @Test func aSharpnessFixture() throws {
        // ST: the first choice is short of sharpness, his cover fully sharp. AM (C): the reverse.
        // A third striker, in neither eleven, is short of sharpness too.
        var players = try PlannerFixture.squad(first: 14, second: 12)
        players = changing(players, .ST_C) { $0.sharpness = 0.80 }
        players = changing(players, .AM_C, "second") { $0.sharpness = 0.60 }
        // He is weak enough that a sharp first choice, marked down to ×0.60, still beats him out of position anywhere.
        let third = Player.fixture(name: "ST third", all: 9, attributes: [.pace: 12], familiarity: [.striker: 20], sharpness: 0.50)
        players.append(third)
        let tiers = try tiers(players)
        try #require(tiers.slot(of: third.id) == nil)

        let result = try plan([fixture("s", .sharpness, day: 0)], players)
        let planned = result.fixtures[0]
        #expect(pick(planned, .ST_C)?.player == id(.ST_C))
        #expect(pick(planned, .AM_C)?.player == id(.AM_C, "second"))
        let omission = try #require(planned.lineup.omissions.first { $0.player == id(.AM_C) })
        // His own ×0.60 is enough to explain it: without it he would start, at another slot if not his own, since a
        // place out of position costs him less than 4%.
        #expect(omission.cause == .heldBack([.needsSharpness]))
        #expect(omission.reason == "Left out: Already sharp: others need the minutes more (×0.60)")

        // The third striker would beat the first choice if being unsharp earned him what it earns the elevens; it does not.
        let st = try #require(pick(planned, .ST_C))
        let thirdValue = try rating(third.id, at: .ST_C, in: players)
            * FitnessModel.factors(condition: 1, sharpness: 0.50, jadedness: -500, scale: try scale(players), parameters: parameters).product
        let need = min(max((parameters.sharpnessNeedFull.value - 0.50)
            / (parameters.sharpnessNeedFull.value - parameters.sharpnessNeedMost.value), 0), 1)
        #expect(thirdValue * (1 + parameters.sharpnessNeedStrengthBuild.value * need) > st.value)
        #expect(thirdValue < st.value)
        #expect(!starters(planned).contains(third.id))
    }

    // MARK: - Young prospects

    @Test func youngProspectsGetTheLowFixture() throws {
        // A 19-year-old with room to grow, 5% below the first-choice striker (every attribute 13 against 14): within what
        // the floor at his age (×1.07) can overturn. Professionalism 1 slows his growth so that he is not expected to pass
        // the first choice soon: he is no successor, and the floor alone favours him.
        var players = try PlannerFixture.squad(first: 14, second: 12)
        let prospect = Player.fixture(name: "ST prospect", age: 19, all: 13, attributes: [.professionalism: 1],
                                      familiarity: [.striker: 20], currentAbility: 100, potentialAbility: 130)
        players.append(prospect)
        let gap = try rating(prospect.id, at: .ST_C, in: players) / rating(id(.ST_C), at: .ST_C, in: players)
        try #require(gap > 1 / 1.07 && gap < 1)

        let fixtures = [fixture("m", .medium, day: 0), fixture("l", .low, day: 4), fixture("h", .high, day: 8)]
        let result = try plan(fixtures, players, settings: PlanSettings(savingPlayers: 0))
        #expect(pick(result.fixtures[0], .ST_C)?.player == id(.ST_C))
        let low = try #require(pick(result.fixtures[1], .ST_C))
        #expect(low.player == prospect.id)
        #expect(low.adjustments.map(\.kind).contains(.development))
        // The first-choice striker is left out because the prospect is favoured.
        let striker = try #require(result.fixtures[1].lineup.omissions.first { $0.player == id(.ST_C) })
        guard case .preferred(let by, let kinds) = striker.cause else {
            Issue.record("expected preferred, got \(striker.cause)"); return
        }
        #expect(by == [prospect.id])
        #expect(kinds.contains(.development))
        #expect(striker.reason.hasPrefix("Left out: ST prospect is preferred: "))
        #expect(striker.reason.contains("Young player with room to grow: favoured for minutes (×1.07)"))
        #expect(pick(result.fixtures[2], .ST_C)?.player == id(.ST_C))

        // With the Development setting at 0 the planner gives no floor, and the first-choice striker starts.
        let off = try plan(fixtures, players, settings: PlanSettings(savingPlayers: 0, development: 0))
        let lowOff = try #require(pick(off.fixtures[1], .ST_C))
        #expect(lowOff.player == id(.ST_C))
        #expect(off.fixtures.allSatisfy { $0.lineup.picks.allSatisfy { !$0.adjustments.contains { $0.kind == .development } } })
    }

    @Test func aStalledProspectLosesTheFavourAndAGrowingOneKeepsIt() throws {
        // The first-choice striker is injured, so the second-choice striker and the prospect (rating about 5% under him,
        // within what the favours overturn) compete in a low fixture. Tiers keep injured players in, so the outlooks
        // are those of the full squad: with room to grow he could pass the first choice and is favoured; stalled his
        // reach is his ability, which only covers the second choice, and no favour is given.
        var players = try PlannerFixture.squad(first: 14, second: 12)
        let prospect = Player.fixture(name: "ST prospect", age: 19, all: 11, attributes: [.professionalism: 20],
                                      familiarity: [.striker: 20], currentAbility: 60, potentialAbility: 160)
        players.append(prospect)
        players = changing(players, .ST_C) { $0.isInjured = true }
        let low = fixture("l", .low, day: 4)
        func planned(_ growth: GrowthContext) throws -> Pick {
            let request = PlanRequest(fixtures: [low], players: players, ownClub: "Oxford City", asOf: day0, confirmed: [],
                                      retraining: [], settings: PlanSettings(savingPlayers: 0), growth: growth)
            return try #require(pick(try planner.plan(request).fixtures[0], .ST_C))
        }
        let growing = try planned(.unknown)
        #expect(growing.player == prospect.id)
        #expect(!growing.adjustments.isEmpty)
        let stall = GrowthStall(capShare: 0.7, isAtCap: true, since: day0.adding(days: -200))
        let stalled = try planned(GrowthContext(trainingFacilities: nil, trends: [prospect.id: .stalled(stall)]))
        #expect(stalled.player == id(.ST_C, "second"))
        #expect(stalled.adjustments.isEmpty)
        // A request with no context carries none.
        #expect(PlanRequest(fixtures: [], players: [], ownClub: nil, asOf: day0, confirmed: [], retraining: [],
                            settings: .standard).growth == .unknown)
    }

    @Test func withDevelopmentOffAYoungPlayerMissingAPersonalityValueDoesNotStopThePlan() throws {
        var players = try PlannerFixture.squad(first: 14, second: 12)
        var young = Player.fixture(name: "ST young", age: 19, all: 12, attributes: [.pace: 13], familiarity: [.striker: 20],
                                   currentAbility: 100, potentialAbility: 130)
        young.attributes[.ambition] = nil
        players.append(young)
        let fixtures = [fixture("m", .medium, day: 0), fixture("l", .low, day: 4), fixture("s", .sharpness, day: 8)]
        // At 0 no outlook is worked out, so nothing reads his Ambition.
        let off = try plan(fixtures, players, settings: PlanSettings(savingPlayers: 0, development: 0))
        #expect(off.fixtures.count == 3)
        #expect(off.fixtures.allSatisfy { planned in
            planned.lineup.picks.allSatisfy { !$0.adjustments.contains { $0.kind == .development || $0.kind == .successor } }
        })
        // Without him, a plan at 0 is the plan of a planner with every development favour's factor at 1.
        let others = players.filter { $0.id != young.id }
        var without = parameters
        without.successorFactorLow = Parameter(1, .derived, source: "test")
        without.successorFactorMedium = Parameter(1, .derived, source: "test")
        without.developmentFactors = Parameter([], .derived, source: "test")
        without.developmentFactorLowProfessionalism = Parameter(1, .derived, source: "test")
        let plain = try Planner(catalog: RoleCatalog.fm27(), profile: RatingProfile.standard(), parameters: without)
            .plan(PlanRequest(fixtures: fixtures, players: others, ownClub: "Oxford City", asOf: day0, confirmed: [],
                              retraining: [], settings: PlanSettings(savingPlayers: 0)))
        #expect(try plan(fixtures, others, settings: PlanSettings(savingPlayers: 0, development: 0)) == plain)
        // At any other setting his outlook is needed, and the missing value is an error naming him.
        for development in [1.0, 0.5] {
            #expect(throws: RatingError.missingAttribute(player: "ST young", attribute: .ambition)) {
                try plan(fixtures, players, settings: PlanSettings(savingPlayers: 0, development: development))
            }
        }
    }

    @Test func anInjuredYoungPlayersOutlookIsWhatItIsWhenFit() throws {
        var players = try PlannerFixture.squad(first: 14, second: 12)
        let young = Player.fixture(name: "ST young", age: 19, all: 12, attributes: [.pace: 13], familiarity: [.striker: 20],
                                   currentAbility: 100, potentialAbility: 130)
        players.append(young)
        let low = fixture("l", .low, day: 0)
        func outlook(_ squad: [Player]) throws -> Outlook {
            try #require(try planner.developmentOutlooks(for: low, players: squad, ownClub: "Oxford City", retraining: [], growth: .unknown)[young.id])
        }
        let fit = try outlook(players)
        let level = try #require(fit.level)
        #expect(fit.best?.slot == .ST_C)
        #expect(fit.best?.firstChoice?.player == id(.ST_C))
        // Injured, he is rated and compared as when fit.
        let injured = players.map { player in
            var player = player
            if player.id == young.id { player.isInjured = true }
            return player
        }
        #expect(try outlook(injured) == fit)
        // An injured first choice is still the one he is compared with.
        let firstInjured = changing(players, .ST_C) { $0.isInjured = true }
        let comparedWithInjured = try outlook(firstInjured)
        #expect(comparedWithInjured.level == level)
        #expect(comparedWithInjured.best?.firstChoice?.player == id(.ST_C))
        // The planner's own tiers, which leave injured players out, would not have rated him at all.
        let withoutInjured = try SquadTiers.compute(tactic: tactic, players: injured, ownClub: "Oxford City",
                                                    catalog: RoleCatalog.fm27(), profile: RatingProfile.standard(),
                                                    parameters: parameters)
        let fromThose = try Development.outlooks(players: injured, ownClub: "Oxford City", assignments: assignments,
                                                 tiers: withoutInjured, retraining: [], parameters: parameters)
        #expect(fromThose[young.id]?.slots.isEmpty == true)
    }

    @Test func thePlanHandsTheRulesOutlooksWithInjuredPlayersKeptIn() throws {
        // Both strikers of the elevens are injured, and the young striker is the best of those fit to play there (a second
        // choice from another slot rates lower out of position than he does at 12 throughout). Compared
        // with them, as when they are fit, his reach is markedly lower and he gets no floor; tiers that left them out
        // would make him first choice, with nobody to be markedly lower than, and favour him.
        var players = try PlannerFixture.squad(first: 18, second: 12)
        players = changing(players, .ST_C) { $0.isInjured = true }
        players = changing(players, .ST_C, "second") { $0.isInjured = true }
        let young = Player.fixture(name: "ST young", age: 19, all: 12, familiarity: [.striker: 20],
                                   currentAbility: 100, potentialAbility: 115)
        players.append(young)
        let low = fixture("l", .low, day: 0)
        let outlook = try #require(try planner.developmentOutlooks(for: low, players: players, ownClub: "Oxford City",
                                                                   retraining: [], growth: .unknown)[young.id])
        try #require(outlook.isMarkedlyLower)
        try #require(try tiers(players).tier(of: young.id) == .first(.ST_C))

        let planned = try plan([low], players, settings: PlanSettings(savingPlayers: 0)).fixtures[0]
        let pick = try #require(pick(planned, .ST_C))
        #expect(pick.player == young.id)
        #expect(!pick.adjustments.contains { $0.kind == .development || $0.kind == .successor })
    }

    @Test func plannedStartsCountTowardsTheMonthlyStop() throws {
        // A 19-year-old with room to grow, 5% below the first-choice striker, whom the floor (×1.07) puts ahead in a low
        // fixture. Professionalism 1 slows his growth, so he is no successor and is favoured by the floor alone. Five low
        // fixtures a week apart: the plan starts him in the first four, and by the fifth he has had four starts in the
        // thirty days before it.
        var players = try PlannerFixture.squad(first: 14, second: 12)
        let prospect = Player.fixture(name: "ST prospect", age: 19, all: 13, attributes: [.professionalism: 1],
                                      familiarity: [.striker: 20], currentAbility: 100, potentialAbility: 130)
        players.append(prospect)
        let fixtures = (0..<5).map { fixture("l\($0)", .low, day: 7 * $0) }
        let result = try plan(fixtures, players, settings: PlanSettings(savingPlayers: 0))
        for planned in result.fixtures.prefix(4) {
            let striker = try #require(pick(planned, .ST_C))
            #expect(striker.player == prospect.id, "\(planned.fixture.raw)")
            #expect(striker.adjustments.contains { $0.kind == .development }, "\(planned.fixture.raw)")
        }
        let fifth = try #require(pick(result.fixtures[4], .ST_C))
        #expect(fifth.player == id(.ST_C))
        #expect(result.fixtures[4].lineup.picks.allSatisfy { pick in
            !pick.adjustments.contains { $0.kind == .development || $0.kind == .successor }
        })

        // With room for a fifth start in the month he would have been favoured and started the fifth too.
        var roomy = parameters
        roomy.developmentStartsPerMonth = Parameter(5, .derived, source: "test")
        let unstopped = try Planner(catalog: RoleCatalog.fm27(), profile: RatingProfile.standard(), parameters: roomy)
            .plan(PlanRequest(fixtures: fixtures, players: players, ownClub: "Oxford City", asOf: day0, confirmed: [],
                              retraining: [], settings: PlanSettings(savingPlayers: 0)))
        let favoured = try #require(pick(unstopped.fixtures[4], .ST_C))
        #expect(favoured.player == prospect.id)
        #expect(favoured.adjustments.contains { $0.kind == .development })
    }

    // MARK: - A successor

    /// The attributes that put the successor at 100 against the first choice's 104 (a share of 0.9615, within 0.005):
    /// under the standard rating Finishing and Composure weigh little, so Pace at 14 carries most of the difference.
    var atOneHundred: [Attribute: Int] { [.finishing: 15, .composure: 15, .pace: 14] }

    /// A 19-year-old striker, natural there, a little below the first-choice striker and expected to pass him within a
    /// season or a few: a successor at striker.
    func successor(_ attributes: [Attribute: Int]) -> Player {
        Player.fixture(name: "ST young", age: 19, all: 13, attributes: attributes, familiarity: [.striker: 20],
                       currentAbility: 100, potentialAbility: 130)
    }

    /// His rating at striker as a share of the first choice's, after checking that he is a successor there.
    func successorShare(_ young: Player, in players: [Player]) throws -> Double {
        let outlooks = try planner.developmentOutlooks(for: fixture("m", .medium, day: 0), players: players,
                                                       ownClub: "Oxford City", retraining: [], growth: .unknown)
        let striker = try #require(outlooks[young.id]?.slots.first { $0.slot == .ST_C })
        try #require(striker.firstChoice?.player == id(.ST_C))
        try #require(striker.band == .close || striker.band == .onCourse)
        return try rating(young.id, at: .ST_C, in: players) / rating(id(.ST_C), at: .ST_C, in: players)
    }

    @Test func aSuccessorAtOneHundredAgainstOneHundredAndFourStartsAMediumFixture() throws {
        // On the day of the import, so fitness is level and the match-day values are the ratings.
        let young = successor(atOneHundred)
        let players = try PlannerFixture.squad(first: 14, second: 12) + [young]
        let share = try successorShare(young, in: players)
        try #require(abs(share - 100.0 / 104) < 0.005)

        let planned = try plan([fixture("m", .medium, day: 0)], players, settings: PlanSettings(savingPlayers: 0)).fixtures[0]
        let striker = try #require(pick(planned, .ST_C))
        #expect(striker.player == young.id)
        #expect(striker.reasons.contains("Close to passing ST_C first at striker: favoured for matches there (×1.05)"))
        #expect(striker.adjustments.map(\.kind) == [.successor])
        let omitted = try #require(planned.lineup.omissions.first { $0.player == id(.ST_C) })
        guard case .preferred(let by, let kinds) = omitted.cause else {
            Issue.record("expected preferred, got \(omitted.cause)"); return
        }
        #expect(by == [young.id])
        #expect(kinds == [.successor])
    }

    @Test func advisedToLeaveHeDoesNotStartTheMediumOrLowFixtureOnTheFavour() throws {
        let young = successor(atOneHundred)
        let players = try PlannerFixture.squad(first: 14, second: 12) + [young]
        try #require(abs(try successorShare(young, in: players) - 100.0 / 104) < 0.005)
        let settings = PlanSettings(savingPlayers: 0)
        for importance in [Importance.medium, .low] {
            let favoured = try plan([fixture("f", importance, day: 0)], players, settings: settings).fixtures[0]
            #expect(pick(favoured, .ST_C)?.player == young.id, "\(importance)")
            // Advised to leave, he loses the favour, and the first choice starts.
            let leaving = try plan([fixture("f", importance, day: 0)], players, settings: settings,
                                   advisedToLeave: [young.id]).fixtures[0]
            #expect(pick(leaving, .ST_C)?.player == id(.ST_C), "\(importance)")
            #expect(!starters(leaving).contains(young.id), "\(importance)")
            // Someone else advised to leave changes nothing.
            #expect(try plan([fixture("f", importance, day: 0)], players, settings: settings,
                             advisedToLeave: [id(.GK, "second")]).fixtures[0] == favoured, "\(importance)")
        }
        // Fixed at striker by the owner, he plays with neither favour.
        var fixed = fixture("f", .low, day: 0)
        fixed.overrides = [.ST_C: young.id]
        let forced = try #require(pick(try plan([fixed], players, settings: settings, advisedToLeave: [young.id]).fixtures[0],
                                       .ST_C))
        #expect(forced.player == young.id)
        #expect(!forced.adjustments.contains { $0.kind == .development || $0.kind == .successor })
    }

    @Test func aLoanedInYoungPlayerGetsNeitherFavour() throws {
        // The owner's word: a loanee is used when needed and no more; his own players are developed. The same young
        // striker, on loan from another club, fixed at striker so his adjustments can be read.
        var loanee = successor(atOneHundred)
        loanee.club = "Elsewhere FC"
        let players = try PlannerFixture.squad(first: 14, second: 12) + [loanee]
        let outlooks = try planner.developmentOutlooks(for: fixture("m", .medium, day: 0), players: players,
                                                       ownClub: "Oxford City", retraining: [], growth: .unknown)
        #expect(outlooks[loanee.id] == nil)
        let settings = PlanSettings(savingPlayers: 0)
        for importance in [Importance.medium, .low, .sharpness] {
            // In a sharpness fixture the first choice, sharp already, is held back, and still the loanee does not start.
            let unfixed = try plan([fixture("f", importance, day: 0)], players, settings: settings).fixtures[0]
            #expect(!starters(unfixed).contains(loanee.id), "\(importance)")
            var fixed = fixture("f", importance, day: 0)
            fixed.overrides = [.ST_C: loanee.id]
            let pick = try #require(pick(try plan([fixed], players, settings: settings).fixtures[0], .ST_C))
            #expect(pick.player == loanee.id, "\(importance)")
            #expect(pick.adjustments.contains { $0.kind == .loanedIn }, "\(importance)")
            #expect(!pick.adjustments.contains { $0.kind == .development || $0.kind == .successor }, "\(importance)")
        }
    }

    @Test func atNinetyEightHeDoesNot() throws {
        let young = successor([.finishing: 11, .composure: 12])
        let players = try PlannerFixture.squad(first: 14, second: 12) + [young]
        let share = try successorShare(young, in: players)
        try #require(abs(share - 98.0 / 104) < 0.005)

        let planned = try plan([fixture("m", .medium, day: 0)], players, settings: PlanSettings(savingPlayers: 0)).fixtures[0]
        #expect(pick(planned, .ST_C)?.player == id(.ST_C))
        #expect(!starters(planned).contains(young.id))
    }

    @Test func heDoesNotStartAHighFixtureOnIt() throws {
        let young = successor(atOneHundred)
        let players = try PlannerFixture.squad(first: 14, second: 12) + [young]
        try #require(abs(try successorShare(young, in: players) - 100.0 / 104) < 0.005)
        let planned = try plan([fixture("h", .high, day: 0)], players, settings: PlanSettings(savingPlayers: 0)).fixtures[0]
        let striker = try #require(pick(planned, .ST_C))
        #expect(striker.player == id(.ST_C))
        #expect(planned.lineup.picks.allSatisfy { $0.adjustments.isEmpty })
    }

    @Test func withDevelopmentAtZeroTheLineupIsTheOneWithoutTheRule() throws {
        // The successor of the medium example, short of sharpness, in a medium, a low and a sharpness fixture, so that
        // each part of the rule has something to change.
        var players = try PlannerFixture.squad(first: 14, second: 12)
        let young = successor(atOneHundred)
        players.append(young)
        players = players.map { player in
            var player = player
            if player.id == young.id { player.sharpness = 0.75 }
            return player
        }
        let fixtures = [fixture("m", .medium, day: 0), fixture("l", .low, day: 4), fixture("s", .sharpness, day: 8)]
        let off = try plan(fixtures, players, settings: PlanSettings(savingPlayers: 0, development: 0))

        // Without the rule: the same planner with every development favour's factor at 1.
        var without = parameters
        without.successorFactorLow = Parameter(1, .derived, source: "test")
        without.successorFactorMedium = Parameter(1, .derived, source: "test")
        without.developmentFactors = Parameter([], .derived, source: "test")
        without.developmentFactorLowProfessionalism = Parameter(1, .derived, source: "test")
        let plain = try Planner(catalog: RoleCatalog.fm27(), profile: RatingProfile.standard(), parameters: without)
            .plan(PlanRequest(fixtures: fixtures, players: players, ownClub: "Oxford City", asOf: day0, confirmed: [],
                              retraining: [], settings: PlanSettings(savingPlayers: 0)))
        #expect(off == plain)
        // And the rule changes it at 1.
        let on = try plan(fixtures, players, settings: PlanSettings(savingPlayers: 0))
        #expect(on != off)
        #expect(on.fixtures.contains { planned in planned.lineup.picks.contains { $0.adjustments.contains { $0.kind == .successor } } })
    }

    @Test func theTwoAtMediumAreSuccessorsWhoCanBePicked() throws {
        // Three 19-year-olds, each natural at one slot, each a little below its first choice and within what ×1.05 can
        // overturn: at striker the closest, at left back the next, at central attacking midfield the furthest.
        func young(_ name: String, at slot: SlotID, _ attributes: [Attribute: Int]) throws -> Player {
            let assignment = try #require(assignments.first { $0.slot == slot })
            return Player.fixture(name: name, age: 19, all: 14, attributes: attributes,
                                  familiarity: Dictionary(uniqueKeysWithValues: Set([assignment.ipPosition,
                                                                                     assignment.oopPosition]).map { ($0, 20) }),
                                  currentAbility: 100, potentialAbility: 130)
        }
        let closest = try young("Young striker", at: .ST_C, [.anticipation: 11])
        let next = try young("Young left back", at: .D_L, [.pace: 11])
        let furthest = try young("Young playmaker", at: .AM_C, [.pace: 10])
        let squad = try PlannerFixture.squad(first: 14, second: 12)
        let players = squad + [closest, next, furthest]
        let shares = try [(closest, SlotID.ST_C), (next, .D_L), (furthest, .AM_C)].map { player, slot in
            try rating(player.id, at: slot, in: players) / rating(id(slot), at: slot, in: players)
        }
        try #require(shares[0] > shares[1] && shares[1] > shares[2] && shares[2] > 1 / 1.05 && shares[0] < 1)
        let outlooks = try planner.developmentOutlooks(for: fixture("m", .medium, day: 0), players: players,
                                                       ownClub: "Oxford City", retraining: [], growth: .unknown)
        for (player, slot) in [(closest, SlotID.ST_C), (next, .D_L), (furthest, .AM_C)] {
            let band = try #require(outlooks[player.id]?.slots.first { $0.slot == slot }?.band)
            try #require(band == .close || band == .onCourse)
        }

        func favoured(_ planned: PlannedFixture) -> Set<PlayerID> {
            Set(planned.lineup.picks.filter { $0.adjustments.contains { $0.kind == .successor } }.map(\.player))
        }
        // All three can be picked: the two closest are favoured and start, the furthest does not.
        let all = try plan([fixture("m", .medium, day: 0)], players, settings: PlanSettings(savingPlayers: 0)).fixtures[0]
        #expect(favoured(all) == [closest.id, next.id])
        #expect(!starters(all).contains(furthest.id))
        // The closest is injured: he takes no place, so the other two are favoured and start.
        let injured = players.map { player in
            var player = player
            if player.id == closest.id { player.isInjured = true }
            return player
        }
        let without = try plan([fixture("m", .medium, day: 0)], injured, settings: PlanSettings(savingPlayers: 0)).fixtures[0]
        #expect(favoured(without) == [next.id, furthest.id])
        #expect(starters(without).isSuperset(of: [next.id, furthest.id]))
        // So does one the owner has turned down for the fixture.
        var rejectedFixture = fixture("m", .medium, day: 0)
        rejectedFixture.rejected = [closest.id]
        let rejected = try plan([rejectedFixture], players, settings: PlanSettings(savingPlayers: 0)).fixtures[0]
        #expect(favoured(rejected) == [next.id, furthest.id])
    }

    @Test func theOutlooksForATacticServeEveryFixtureOnItAndThePlanIsUnchanged() throws {
        // A successor at striker and a prospect the floor favours, so the outlooks change picks. Renaming a fixture's
        // tactic makes it a different tactic to the planner, so a plan whose every fixture has its own renamed copy
        // works the outlooks out for each fixture; with one tactic they are worked out once. The plans must be the same.
        var players = try PlannerFixture.squad(first: 14, second: 12)
        players.append(successor(atOneHundred))
        players.append(Player.fixture(name: "D_L prospect", age: 20, all: 13, attributes: [.professionalism: 1],
                                      familiarity: [.defenderLeft: 20], currentAbility: 100, potentialAbility: 130))
        // The same shape with the striker on the left: the young striker's slot is ST_L there, not ST_C.
        var target = tactic
        target.name = "Sample 4-2-3-1, striker on the left"
        target.inPossession[.ST_L] = target.inPossession.removeValue(forKey: .ST_C)
        target.outOfPossession[.ST_L] = target.outOfPossession.removeValue(forKey: .ST_C)
        target.mapping[.ST_C] = nil
        target.mapping[.ST_L] = .ST_L
        let importances: [Importance] = [.medium, .low, .sharpness, .medium, .low]
        func fixtures(_ tactics: [Tactic]) -> [Fixture] {
            importances.indices.map { i in
                Fixture(id: FixtureID("f\(i)"), date: day0.adding(days: 4 * i), opponent: "Opponent \(i)",
                        importance: importances[i], tactic: tactics[i])
            }
        }
        func renamed(_ tactics: [Tactic]) -> [Tactic] {
            tactics.enumerated().map { i, tactic in
                var copy = tactic
                copy.name += " (\(i))"
                return copy
            }
        }
        // The same plan but for the tactics' names, which each fixture's kept selection carries.
        func expectSame(_ a: Plan, _ b: Plan, sourceLocation: SourceLocation = #_sourceLocation) {
            #expect(a.fixtures.map(\.fixture) == b.fixtures.map(\.fixture), sourceLocation: sourceLocation)
            #expect(a.fixtures.map(\.lineup) == b.fixtures.map(\.lineup), sourceLocation: sourceLocation)
            #expect(a.fixtures.map(\.fitness) == b.fixtures.map(\.fitness), sourceLocation: sourceLocation)
            #expect(a.fixtures.map(\.fitnessIsProjected) == b.fixtures.map(\.fitnessIsProjected), sourceLocation: sourceLocation)
            #expect(a.fixtures.map(\.selection.adjustments) == b.fixtures.map(\.selection.adjustments), sourceLocation: sourceLocation)
            #expect(a.fixtures.map(\.selection.slotAdjustments) == b.fixtures.map(\.selection.slotAdjustments),
                    sourceLocation: sourceLocation)
        }
        let settings = PlanSettings(savingPlayers: 0)
        let same = Array(repeating: tactic, count: importances.count)
        let once = try plan(fixtures(same), players, settings: settings)
        expectSame(once, try plan(fixtures(renamed(same)), players, settings: settings))
        #expect(once.fixtures.contains { planned in planned.lineup.picks.contains { $0.adjustments.contains { $0.kind == .successor } } })
        #expect(once.fixtures.contains { planned in planned.lineup.picks.contains { $0.adjustments.contains { $0.kind == .development } } })

        // Two tactics in turn: each fixture gets its own tactic's outlooks, in which the young striker's slot differs.
        let young = PlayerID(key: PlayerID.normalise("ST young"))
        let slots = try [tactic, target].map { tactic in
            try #require(try planner.developmentOutlooks(
                for: Fixture(id: FixtureID("x"), date: day0, opponent: "X", importance: .low, tactic: tactic),
                players: players, ownClub: "Oxford City", retraining: [], growth: .unknown)[young]).slots.map(\.slot)
        }
        // He is an option at every outfield slot of each tactic, and only the second has a left striker's.
        #expect(slots.map(\.count) == [10, 10])
        #expect(slots[0].contains(.ST_C) && !slots[0].contains(.ST_L) && slots[1].contains(.ST_L))
        let mixed = [tactic, target, tactic, target, tactic]
        let alternating = try plan(fixtures(mixed), players, settings: settings)
        expectSame(alternating, try plan(fixtures(renamed(mixed)), players, settings: settings))
        // On the left-striker tactic he is favoured at ST_L, which only that tactic's outlooks hold.
        #expect(alternating.fixtures[1].lineup.picks.contains { pick in
            pick.slot == .ST_L && pick.adjustments.contains { $0.kind == .successor }
        })
    }

    // MARK: - Marked to sell or loan out

    /// A striker of 28 with no room to grow, so no other rule favours him, a little below the first-choice striker.
    func nearStriker() -> Player {
        Player.fixture(name: "ST near", age: 28, all: 14, attributes: [.finishing: 12, .composure: 12],
                       familiarity: [.striker: 20], currentAbility: 100, potentialAbility: 100)
    }

    @Test func aMarkedPlayerWinsANearTieInALowFixture() throws {
        // Between 97.2% and 100% of the first-choice striker: inside what ×1.03 can overturn.
        var players = try PlannerFixture.squad(first: 14, second: 12)
        let marked = nearStriker()
        players.append(marked)
        let gap = try rating(marked.id, at: .ST_C, in: players) / rating(id(.ST_C), at: .ST_C, in: players)
        try #require(gap > 0.972 && gap < 1)

        // One fixture on the day of the import, so fitness is level and only the mark separates the two.
        let marks: [PlayerID: SaleMark] = [marked.id: .toSell]
        let result = try plan([fixture("l", .low, day: 0)], players, settings: PlanSettings(savingPlayers: 0), marks: marks)
        let low = try #require(pick(result.fixtures[0], .ST_C))
        #expect(low.player == marked.id)
        #expect(low.adjustments.map(\.kind).contains(.shopWindow))
        let striker = try #require(result.fixtures[0].lineup.omissions.first { $0.player == id(.ST_C) })
        #expect(striker.reason.contains("Marked to sell: favoured for minutes, an untested way to bring offers (×1.03)"))
    }

    @Test func aMarkedPlayerDoesNotWinTheNearTieInAMediumOrHighFixture() throws {
        var players = try PlannerFixture.squad(first: 14, second: 12)
        let marked = nearStriker()
        players.append(marked)
        for importance in [Importance.medium, .high] {
            let result = try plan([fixture("f", importance, day: 0)], players, settings: PlanSettings(savingPlayers: 0),
                                  marks: [marked.id: .toSell])
            #expect(pick(result.fixtures[0], .ST_C)?.player == id(.ST_C))
        }
    }

    @Test func withoutTheMarkTheNearTieGoesToTheBetterPlayer() throws {
        var players = try PlannerFixture.squad(first: 14, second: 12)
        players.append(nearStriker())
        let result = try plan([fixture("l", .low, day: 0)], players, settings: PlanSettings(savingPlayers: 0))
        #expect(pick(result.fixtures[0], .ST_C)?.player == id(.ST_C))
    }

    @Test func aMarkedPlayerWhoIsClearlyWorseDoesNotStart() throws {
        // 5% below the first-choice striker (every attribute 13 against 14), as the prospect scenario's player is.
        var players = try PlannerFixture.squad(first: 14, second: 12)
        let marked = Player.fixture(name: "ST marked", age: 28, all: 13, familiarity: [.striker: 20],
                                    currentAbility: 100, potentialAbility: 100)
        players.append(marked)
        let gap = try rating(marked.id, at: .ST_C, in: players) / rating(id(.ST_C), at: .ST_C, in: players)
        try #require(gap < 0.97)
        let result = try plan([fixture("l", .low, day: 0)], players, settings: PlanSettings(savingPlayers: 0),
                              marks: [marked.id: .toLoanOut])
        #expect(pick(result.fixtures[0], .ST_C)?.player == id(.ST_C))
    }

    // MARK: - Resting before the line

    /// Falls 2 a day without a start, and a start adds `gain`.
    func falling(gain: Double = 60) -> JadednessRates {
        JadednessRates(drift: MeasuredRate(-2, .own(intervals: 5)), gain: MeasuredRate(gain, .own(intervals: 5)))
    }

    /// Low today, medium in 7 days and in 14; the first-choice striker at 330, falling 2 a day, a start adding 60.
    func beforeTheLine(settings: PlanSettings = .standard, overrides: [SlotID: PlayerID] = [:]) throws -> Plan {
        let players = changing(try PlannerFixture.squad(first: 14, second: 12), .ST_C) { $0.jadedness = 330 }
        var low = fixture("l", .low, day: 0)
        low.overrides = overrides
        return try plan([low, fixture("m1", .medium, day: 7), fixture("m2", .medium, day: 14, opponent: "Buxton")],
                        players, settings: settings, rates: [id(.ST_C): falling()])
    }

    @Test func aPlayerIsRestedInTheLesserFixtureBeforeHePassesTheLine() throws {
        let result = try beforeTheLine()
        #expect(!starters(result.fixtures[0]).contains(id(.ST_C)))
        let omission = try #require(result.fixtures[0].lineup.omissions.first { $0.player == id(.ST_C) })
        // The saving rule costs him a little too, for the slower recovery, but not enough on its own to rest him.
        #expect(omission.cause == .heldBack([.savedForLater, .restedBeforeLine]))
        let players = changing(try PlannerFixture.squad(first: 14, second: 12), .ST_C) { $0.jadedness = 330 }
        let striker = try #require(players.first { $0.id == id(.ST_C) })
        let laterTiers = try tiers(players)
        let laterScale = try scale(players)
        let position = try #require(assignments.first { $0.slot == .ST_C }).ipPosition
        let advantage = try #require(laterTiers.advantage(of: id(.ST_C)))
        let saving = try #require(try SavingPlayers.adjustment(
            for: striker, fitness: ProjectedFitness(striker), position: position, today: fixture("l", .low, day: 0),
            later: [LaterFixture(fixture: fixture("m1", .medium, day: 7), tiers: laterTiers, scale: laterScale),
                    LaterFixture(fixture: fixture("m2", .medium, day: 14, opponent: "Buxton"), tiers: laterTiers, scale: laterScale)],
            rates: falling(), settings: .standard, parameters: parameters))
        #expect(saving.cost < advantage, "advantage \(advantage), saving \(saving.cost)")
        #expect(omission.reason.contains("Rested before he passes 400: at about +60 a start, starting today would leave him "
            + "jaded for Buxton on \(AdvisorText.shortDay(day0.adding(days: 14)))"))
        // Rested, he is at 316 before the first medium match and 362 before the second: he starts both.
        #expect(pick(result.fixtures[1], .ST_C)?.player == id(.ST_C))
        #expect(pick(result.fixtures[2], .ST_C)?.player == id(.ST_C))
    }

    @Test func withSavingPlayersOffHeStartsTwoAndMissesTheThirdJaded() throws {
        let result = try beforeTheLine(settings: PlanSettings(savingPlayers: 0))
        #expect(pick(result.fixtures[0], .ST_C)?.player == id(.ST_C))
        #expect(pick(result.fixtures[1], .ST_C)?.player == id(.ST_C))
        #expect(!starters(result.fixtures[2]).contains(id(.ST_C)))
        let omission = try #require(result.fixtures[2].lineup.omissions.first { $0.player == id(.ST_C) })
        #expect(omission.cause == .excluded(.jaded(422)))
    }

    @Test func theOwnersChoiceStillStartsHim() throws {
        let result = try beforeTheLine(overrides: [.ST_C: id(.ST_C)])
        #expect(pick(result.fixtures[0], .ST_C)?.player == id(.ST_C))
    }

    @Test func whenBothRulesNameTheSameFixtureOnlyOneCostIsKept() throws {
        let players = changing(try PlannerFixture.squad(first: 14, second: 12), .ST_C) { $0.jadedness = 350 }
        let rates = [id(.ST_C): falling(gain: 120)]
        // Starting leaves him at 456 before the medium match, resting at 336: both rules name it, and the saving rule's
        // cost, the whole advantage weighted alike, is kept on the tie.
        let both = try plan([fixture("l", .low, day: 0), fixture("m", .medium, day: 7)], players, rates: rates)
        #expect(!starters(both.fixtures[0]).contains(id(.ST_C)))
        let kept = try #require(both.fixtures[0].lineup.omissions.first { $0.player == id(.ST_C) })
        #expect(kept.cause == .heldBack([.savedForLater]))
        // Where the saving rule breaks no risk rule, both costs are kept and the rest rule's acts: low today, medium in
        // 7 days and in 14. Starting today leaves him at 362 before Buxton with no later start, so the saving rule's
        // risk branch is silent; starting the first medium match as well takes him past the line before Buxton.
        let striker = changing(try PlannerFixture.squad(first: 14, second: 12), .ST_C) { $0.jadedness = 330 }
        let him = try #require(striker.first { $0.id == id(.ST_C) })
        let laterTiers = try tiers(striker)
        let laterScale = try scale(striker)
        let position = try #require(assignments.first { $0.slot == .ST_C }).ipPosition
        let saving = try #require(try SavingPlayers.assessment(
            for: him, fitness: ProjectedFitness(him), position: position,
            today: fixture("l", .low, day: 0),
            later: [LaterFixture(fixture: fixture("m1", .medium, day: 7), tiers: laterTiers, scale: laterScale),
                    LaterFixture(fixture: fixture("m2", .medium, day: 14, opponent: "Buxton"), tiers: laterTiers, scale: laterScale)],
            rates: falling(), settings: .standard, parameters: parameters))
        #expect(saving.brokeAt.isEmpty)
        let result = try beforeTheLine()
        let rested = try #require(result.fixtures[0].lineup.omissions.first { $0.player == id(.ST_C) })
        #expect(rested.cause == .heldBack([.savedForLater, .restedBeforeLine]))
    }

    @Test func whenTheSavingRuleBrokeARiskRuleAtTheRestRulesFixtureButNamedAnotherOnlyOneCostIsKept() throws {
        // A second-choice striker close behind him: 14 on everything but four attributes at 13, about 1.7 below him.
        var players = changing(try PlannerFixture.squad(first: 14, second: 12), .ST_C) { $0.jadedness = 350 }
        players = changing(players, .ST_C, "second") { player in
            for attribute in Attribute.allCases { player.attributes[attribute] = 14 }
            for attribute in [Attribute.finishing, .composure, .offTheBall, .acceleration] { player.attributes[attribute] = 13 }
        }
        let rates = [id(.ST_C): falling(gain: 120)]
        let fixtures = [fixture("l", .low, day: 0), fixture("m", .medium, day: 7), fixture("x", .high, day: 10)]
        // Starting today leaves him at 456 before the medium match and resting at 336: both rules count its whole
        // advantage. The high match three days later weighs more, and starting today costs him about 1.3 there, which
        // weighted (×3.75) is more than the medium match's whole advantage weighted (1.7 × 1.875): the saving rule names
        // the high match, not the medium one.
        let laterTiers = try tiers(players)
        let laterScale = try scale(players)
        let him = try #require(players.first { $0.id == id(.ST_C) })
        let position = try #require(assignments.first { $0.slot == .ST_C }).ipPosition
        let saving = try #require(try SavingPlayers.assessment(
            for: him, fitness: ProjectedFitness(him), position: position,
            today: fixtures[0], later: fixtures.dropFirst().map { LaterFixture(fixture: $0, tiers: laterTiers, scale: laterScale) },
            rates: rates[id(.ST_C)], settings: .standard, parameters: parameters))
        #expect(saving.named == FixtureID("x"))
        #expect(saving.brokeAt.contains(FixtureID("m")))
        let restDue = try #require(RestBeforeLine.adjustment(
            for: him, jadedness: 350, today: fixtures[0],
            later: fixtures.dropFirst().map { LaterFixture(fixture: $0, tiers: laterTiers, scale: laterScale) },
            rates: rates[id(.ST_C)], settings: .standard, parameters: parameters))
        #expect(restDue.fixture == FixtureID("m"))

        let result = try plan(fixtures, players, rates: rates)
        #expect(!starters(result.fixtures[0]).contains(id(.ST_C)))
        let omission = try #require(result.fixtures[0].lineup.omissions.first { $0.player == id(.ST_C) })
        #expect(omission.cause == .heldBack([.savedForLater]))
        #expect(!omission.reason.contains("Rested before he passes"))
    }

    // MARK: - Retraining

    func retrainee(familiarity: Int) -> Player {
        // Natural nowhere in the tactic; learning D (L). A little quicker than the first choice, by about a quarter of an
        // attribute point: at familiarity 12 (0.4 points) he rates below him, at 17 (0.15 points) above.
        Player.fixture(name: "D_L retrainee", all: 14, attributes: [.pace: 15, .acceleration: 15], familiarity: [.defenderLeft: familiarity])
    }

    func retrainingPlan(_ importance: Importance, familiarity: Int) throws -> PlannedFixture {
        let player = retrainee(familiarity: familiarity)
        let players = try PlannerFixture.squad(first: 14, second: 12) + [player]
        let retraining = [Retraining(player: player.id, position: .defenderLeft, acceptedOn: day0.adding(days: -30))]
        return try plan([fixture("f", importance, day: 0)], players, retraining: retraining).fixtures[0]
    }

    @Test func aPlayerBeingRetrainedGetsHisNewPositionInALowFixture() throws {
        let player = retrainee(familiarity: 12)
        let low = try retrainingPlan(.low, familiarity: 12)
        let atLow = try #require(pick(low, .D_L))
        #expect(atLow.player == player.id)
        #expect(atLow.reasons.contains { $0.hasPrefix("Retraining at left back (familiarity 12)") })

        let medium = try retrainingPlan(.medium, familiarity: 12)
        #expect(pick(medium, .D_L)?.player == id(.D_L))
        #expect(!starters(medium).contains(player.id))

        let later = try retrainingPlan(.medium, familiarity: 17)
        let atMedium = try #require(pick(later, .D_L))
        #expect(atMedium.player == player.id)
        #expect(atMedium.reasons.contains { $0.hasPrefix("Retraining at left back (familiarity 17)") })
    }
}
