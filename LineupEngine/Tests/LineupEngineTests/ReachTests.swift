import Testing
@testable import LineupEngine

@Suite struct ReachTests {
    /// For the growth tests, where the ceiling would only move the figures; the ceiling's tests use `fm27`.
    let parameters = EngineParameters.fm27WithoutCeiling

    private func estimate(
        age: Int = 16, professionalism: Int = 20, ambition: Int = 10, determination: Int = 10,
        ability: Int = 55, potential: Int = 140
    ) throws -> ReachEstimate {
        let player = Player.fixture(
            age: age,
            attributes: [.professionalism: professionalism, .ambition: ambition, .determination: determination],
            currentAbility: ability, potentialAbility: potential)
        return try Reach.estimate(for: player, parameters: parameters)
    }

    @Test func theDesignsFirstWorkedPlayerReachesHisPotential() throws {
        let result = try estimate(age: 16, professionalism: 15, ability: 55, potential: 140)
        #expect(abs(result.seasonGrowth - 13.3) <= 0.05)
        #expect(result.reach == 140)
        #expect(result.reachesCeiling)
        #expect(result.bySeason.count == 12)
        #expect(result.bySeason.first == 55)
    }

    @Test func theDesignsSecondWorkedPlayerReachesAboutHalf() throws {
        let result = try estimate(age: 16, professionalism: 3, ambition: 4, determination: 10, ability: 40, potential: 130)
        #expect(abs(result.reach - 67) <= 0.6)
        #expect(!result.reachesCeiling)
    }

    @Test func eachAgeStepIsUsedAtAndBesideItsBoundary() throws {
        for (age, points) in [(18, 18.0), (19, 14), (20, 14), (21, 12), (26, 12)] {
            let result = try estimate(age: age)
            #expect(abs(result.seasonGrowth - points) < 1e-9, "age \(age)")
            #expect(abs(result.bySeason[1] - (55 + points)) < 1e-9, "age \(age)")
        }
        let old = try estimate(age: 27)
        #expect(old.seasonGrowth == 0)
        #expect(old.bySeason == [55])
        #expect(try estimate(age: 26).bySeason.count == 2)
    }

    @Test func growthFallsLaterOnlyWhenALaterSeasonsStepIsLower() throws {
        // 18 a season to 18, 14 to 20, 12 to 26: a later season grows less up to 20, the same from 21 on.
        for age in [16, 18, 19, 20] {
            #expect(try estimate(age: age).growthFallsLater, "age \(age)")
        }
        for age in [21, 23, 25, 26, 27] {
            #expect(try !estimate(age: age).growthFallsLater, "age \(age)")
        }
        // The cap at his potential is not a fall in his growth: at 21, a season from his potential, it still does not.
        #expect(try !estimate(age: 21, ability: 130, potential: 135).growthFallsLater)
    }

    @Test func professionalismIsReadOffStraightLines() throws {
        let rates: [Int: Double] = [1: 2.4, 5: 2.4 + 5.8 * 4 / 9, 10: 8.2, 15: 12.6, 20: 17]
        for (level, rate) in rates {
            let result = try estimate(age: 21, professionalism: level)
            #expect(abs(result.seasonGrowth - 12 * rate / 17) < 1e-9, "Professionalism \(level)")
        }
    }

    @Test func ambitionAndDeterminationCountOnlyBelowTen() throws {
        let share: [Int: Double] = [1: 0.731, 5: 0.731 + 0.269 * 4 / 9, 10: 1, 15: 1]
        for (level, expected) in share {
            let ambition = try estimate(age: 21, ambition: level)
            #expect(abs(ambition.seasonGrowth - 12 * expected) < 1e-9, "Ambition \(level)")
        }
        let shareDetermination: [Int: Double] = [1: 0.66, 5: 0.66 + 0.34 * 4 / 9, 10: 1, 15: 1]
        for (level, expected) in shareDetermination {
            let determination = try estimate(age: 21, determination: level)
            #expect(abs(determination.seasonGrowth - 12 * expected) < 1e-9, "Determination \(level)")
        }
    }

    @Test func aFactorOfOneChangesNothing() throws {
        let best = try estimate(age: 21, professionalism: 20, ambition: 10, determination: 10)
        let higher = try estimate(age: 21, professionalism: 20, ambition: 20, determination: 20)
        #expect(best.seasonGrowth == 12)
        #expect(best.bySeason == higher.bySeason)
    }

    @Test func reachIsNeverAbovePotentialNorBelowToday() throws {
        let below = try estimate(age: 18, ability: 120, potential: 100)
        #expect(below.bySeason.allSatisfy { $0 == 120 })
        #expect(!below.reachesCeiling)
        let equal = try estimate(age: 18, ability: 100, potential: 100)
        #expect(equal.bySeason.allSatisfy { $0 == 100 })
        #expect(!equal.reachesCeiling)
        let nothing = try estimate(age: 18, ability: 0, potential: 100)
        #expect(nothing.reach.isFinite)
        #expect(nothing.reach > 0 && nothing.reach <= 100)
        let capped = try estimate(age: 18, ability: 95, potential: 100)
        #expect(capped.bySeason.allSatisfy { $0 <= 100 })
        #expect(capped.reachesCeiling)
    }

    @Test func aMissingPersonalityAttributeIsAnErrorNamingHim() {
        for attribute in [Attribute.professionalism, .ambition, .determination] {
            var player = Player.fixture(name: "Young Lad", age: 17)
            player.attributes[attribute] = nil
            do {
                _ = try Reach.estimate(for: player, parameters: parameters)
                Issue.record("expected an error for \(attribute.rawValue)")
            } catch let RatingError.missingAttribute(name, missing) {
                #expect(name == "Young Lad")
                #expect(missing == attribute)
            } catch {
                Issue.record("wrong error \(error)")
            }
        }
    }

    /// The working for a 19-year-old of ability 60 and potential 190, who falls short of his potential.
    private func working(professionalism: Int = 15, ambition: Int = 10, determination: Int = 10,
                         parameters: EngineParameters? = nil) throws -> String {
        let player = Player.fixture(
            age: 19, attributes: [.professionalism: professionalism, .ambition: ambition, .determination: determination],
            currentAbility: 60, potentialAbility: 190)
        return AdvisorText.reachWorking(try Reach.estimate(for: player, parameters: parameters ?? self.parameters))
    }

    @Test func aProfessionalismUnderTheLineIsSaidToHoldHimBack() throws {
        let mentoring = "mentoring could change that."
        #expect(try estimate(professionalism: 9).professionalismHoldsBack)
        #expect(try !estimate(professionalism: 10).professionalismHoldsBack)
        #expect(try working(professionalism: 9).hasSuffix(mentoring))
        #expect(try !working(professionalism: 10).hasSuffix(mentoring))
        // The line is the parameter's.
        var q = EngineParameters.fm27
        q.professionalismHoldsBackBelow = Parameter(12, .derived, source: "test")
        #expect(try working(professionalism: 11, parameters: q).hasSuffix(mentoring))
        #expect(try !working(professionalism: 12, parameters: q).hasSuffix(mentoring))
    }

    @Test func anAmbitionOrDeterminationThatSlowsGrowthIsNamed() throws {
        #expect(try estimate(ambition: 9).ambitionSlows && !estimate(ambition: 10).ambitionSlows)
        #expect(try estimate(determination: 9).determinationSlows && !estimate(determination: 10).determinationSlows)
        #expect(try working(ambition: 9).contains("with Professionalism 15 and Ambition 9 this tool"))
        #expect(try working(ambition: 10).contains("with Professionalism 15 this tool"))
        #expect(try working(determination: 9).contains("with Professionalism 15 and Determination 9 this tool"))
        // From `growthPersonalityFullFrom`.
        var q = EngineParameters.fm27
        q.growthPersonalityFullFrom = Parameter(12, .derived, source: "test")
        #expect(try working(ambition: 11, determination: 12, parameters: q).contains("and Ambition 11 this tool"))
        #expect(try working(ambition: 12, determination: 12, parameters: q).contains("with Professionalism 15 this tool"))
    }

    // MARK: The ceiling

    private func sameCaps(_ a: [(share: Double, ability: Double)], _ b: [(share: Double, ability: Double)]) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy { abs($0.share - $1.share) < 1e-9 && abs($0.ability - $1.ability) < 1e-9 }
    }

    private func ceilingPlayer(professionalism: Int = 14, ambition: Int = 13, determination: Int = 12, age: Int = 18,
                               ability: Int = 60, potential: Int = 100) -> Player {
        Player.fixture(
            name: "Ceiling Lad", age: age,
            attributes: [.professionalism: professionalism, .ambition: ambition, .determination: determination],
            currentAbility: ability, potentialAbility: potential)
    }

    private func ceilingEstimate(_ player: Player, facilities: Int?, trends: [PlayerID: GrowthTrend] = [:]) throws -> ReachEstimate {
        try Reach.estimate(for: player, parameters: .fm27,
                           growth: GrowthContext(trainingFacilities: facilities, trends: trends))
    }

    @Test func aTypicalScoreStopsHimAtAboutEightyEightPercent() throws {
        let result = try ceilingEstimate(ceilingPlayer(), facilities: 16)
        #expect(result.score == 13)
        #expect(abs(result.ceiling - 88.4) < 1e-9)
        #expect(abs(result.reach - 88.4) < 1e-9)
        #expect(result.reachesCeiling)
        #expect(!result.facilitiesAssumed)
        #expect(result.stall == nil)
    }

    @Test func theScoreIsReadBetweenWholeRows() throws {
        let result = try ceilingEstimate(ceilingPlayer(), facilities: 18)
        #expect(result.score == 13.5)
        #expect(abs(result.ceiling - 88.8) < 1e-9)
    }

    @Test func facilitiesNotTypedCountAsTenAndSaySo() throws {
        let result = try Reach.estimate(for: ceilingPlayer(), parameters: .fm27, growth: .unknown)
        #expect(result.score == 11.5)
        #expect(abs(result.ceiling - 87.2) < 1e-9)
        #expect(result.facilitiesAssumed)
        // Typing the neutral level gives the same figures without the flag.
        let typed = try ceilingEstimate(ceilingPlayer(), facilities: 10)
        #expect(typed.ceiling == result.ceiling)
        #expect(!typed.facilitiesAssumed)
    }

    @Test func onlyCapsAboveHisAbilityAreCounted() throws {
        let player = ceilingPlayer(professionalism: 12, ambition: 12, determination: 12, ability: 88)
        let result = try ceilingEstimate(player, facilities: 8)
        #expect(result.score == 10)
        #expect(abs(result.ceiling - 96.0 - 2.0 / 3.0) < 1e-9)
        #expect(sameCaps(result.likelyCaps, [(share: 0.95, ability: 95), (share: 1.0, ability: 100)]))
    }

    @Test func aRowThatGivesTheCountedCapsNoChanceReadsTheTopCap() throws {
        // At ability 96 only the 100% cap counts in score 20's row, with chance 35.
        let player = ceilingPlayer(professionalism: 20, ambition: 20, determination: 20, ability: 96)
        let result = try ceilingEstimate(player, facilities: 20)
        #expect(result.ceiling == 100)
        #expect(sameCaps(result.likelyCaps, [(share: 1.0, ability: 100)]))
        // The counted caps' chances sum to 0 when the row gives them none: 1.00.
        var rules = EngineParameters.fm27.growthRules.value
        rules.tierChances[19] = [100, 0, 0, 0, 0]
        var q = EngineParameters.fm27
        q.growthRules = Parameter(rules, .derived, source: "test")
        let none = try Reach.estimate(for: player, parameters: q, growth: GrowthContext(trainingFacilities: 20, trends: [:]))
        #expect(none.ceiling == 100)
    }

    @Test func aStalledPlayerStaysWhereHeIs() throws {
        let player = ceilingPlayer()
        let stall = GrowthStall(capShare: 0.6, isAtCap: true, since: Day(year: 2026, month: 5, day: 1)!)
        let result = try ceilingEstimate(player, facilities: 16, trends: [player.id: .stalled(stall)])
        #expect(result.ceiling == 60)
        #expect(result.bySeason.allSatisfy { $0 == 60 })
        #expect(result.stall == stall)
        #expect(result.score == nil)
        #expect(result.likelyCaps.isEmpty)
        #expect(!result.reachesCeiling)
        // A growing trend, or none, leaves the ceiling as the score gives it.
        let growing = try ceilingEstimate(player, facilities: 16,
                                          trends: [player.id: .growing(points: 4, since: Day(year: 2026, month: 5, day: 1)!)])
        #expect(abs(growing.ceiling - 88.4) < 1e-9)
        #expect(growing.stall == nil)
    }

    @Test func potentialAtOrBelowAbilityGivesHisAbility() throws {
        for (ability, potential) in [(90, 0), (90, 80), (90, 90)] {
            let result = try ceilingEstimate(ceilingPlayer(ability: ability, potential: potential), facilities: 16)
            #expect(result.ceiling == Double(ability))
            #expect(result.score == nil)
            #expect(result.likelyCaps.isEmpty)
            #expect(result.bySeason.allSatisfy { $0 == Double(ability) && $0.isFinite })
            #expect(!result.reachesCeiling)
        }
    }

    @Test func aSlowGrowerUnderTheCeilingIsUnchangedByIt() throws {
        let player = ceilingPlayer(professionalism: 1, ambition: 1, determination: 1, age: 22)
        let result = try ceilingEstimate(player, facilities: 16)
        #expect(result.ceiling > result.reach)
        #expect(!result.reachesCeiling)
        // His growth, season by season, as if nothing capped him but his potential.
        for (index, value) in result.bySeason.enumerated() {
            #expect(abs(value - (60 + Double(index) * result.seasonGrowth)) < 1e-9)
        }
    }

    @Test func likelyCapsAreTheTwoLikeliest() throws {
        let result = try ceilingEstimate(ceilingPlayer(), facilities: 16)
        #expect(sameCaps(result.likelyCaps, [(share: 0.85, ability: 85), (share: 0.95, ability: 95)]))
        // A tie in chance goes to the lower cap.
        var rules = EngineParameters.fm27.growthRules.value
        rules.tierChances[12] = [0, 40, 0, 40, 20]
        var q = EngineParameters.fm27
        q.growthRules = Parameter(rules, .derived, source: "test")
        let tie = try Reach.estimate(for: ceilingPlayer(), parameters: q,
                                     growth: GrowthContext(trainingFacilities: 16, trends: [:]))
        #expect(sameCaps(tie.likelyCaps, [(share: 0.75, ability: 75), (share: 0.95, ability: 95)]))
    }

    @Test func theScoreIsClampedToOneAndTwenty() throws {
        let low = try ceilingEstimate(ceilingPlayer(professionalism: 1, ambition: 1, determination: 1, ability: 40),
                                      facilities: 1)
        #expect(low.score == 1)
        #expect(abs(low.ceiling - 75) < 1e-9)
        let high = try ceilingEstimate(ceilingPlayer(professionalism: 20, ambition: 20, determination: 20),
                                       facilities: 20)
        #expect(high.score == 20)
        #expect(abs(high.ceiling - 96.25) < 1e-9)
    }

    @Test func aCapWithNoChanceInTheRowIsNeverLikely() throws {
        // Score 1's row is 30, 60, 5, 5, 0: above 85% of his potential the counted caps are 95% and 100%, and 100% has none.
        let player = ceilingPlayer(professionalism: 1, ambition: 1, determination: 1, ability: 90)
        let result = try ceilingEstimate(player, facilities: 1)
        #expect(result.score == 1)
        #expect(sameCaps(result.likelyCaps, [(share: 0.95, ability: 95)]))
    }
}
