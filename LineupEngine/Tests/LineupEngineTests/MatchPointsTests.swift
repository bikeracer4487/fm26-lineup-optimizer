import Foundation
import Testing
@testable import LineupEngine

@Suite struct MatchPointsTests {
    private let rules = LoanOutRules.fm27
    private var points: MatchPointsRules { rules.matchPoints.value }
    private var tiers: LoanTierRules { rules.tiers.value }

    @Test func pointsFallInTheirBands() {
        #expect(MatchPoints.band(of: 19, rules: points) == -1)
        #expect(MatchPoints.band(of: 20, rules: points) == 0)
        #expect(MatchPoints.band(of: 99, rules: points) == 3)
        #expect(MatchPoints.band(of: 100, rules: points) == 4)
        #expect(MatchPoints.band(of: 124, rules: points) == 4)
        #expect(MatchPoints.band(of: 125, rules: points) == 5)
        #expect(MatchPoints.band(of: 150, rules: points) == 6)
    }

    @Test func theYouthFloorFollowsProfessionalismAgeAndPotential() {
        #expect(MatchPoints.youthFloorBand(age: 18, professionalism: 15, potential: 120, rules: rules) == 4)
        #expect(MatchPoints.youthFloorBand(age: 17, professionalism: 14, potential: 120, rules: rules) == 3)
        #expect(MatchPoints.youthFloorBand(age: 17, professionalism: 6, potential: 120, rules: rules) == 3)
        #expect(MatchPoints.youthFloorBand(age: 17, professionalism: 5, potential: 80, rules: rules) == 3)
        #expect(MatchPoints.youthFloorBand(age: 17, professionalism: 5, potential: 79, rules: rules) == 2)
        #expect(MatchPoints.youthFloorBand(age: 18, professionalism: 5, potential: 150, rules: rules) == 2)
        #expect(MatchPoints.youthFloorBand(age: 19, professionalism: 20, potential: 150, rules: rules) == nil)
    }

    @Test func theRatioIsCappedForAYouthAndRefusedBelowHisLevel() throws {
        #expect(MatchPoints.ratio(level: 8, established: nil, leagueGames: 46, rules: points) == 2.0)
        #expect(MatchPoints.ratio(level: 8, established: 10, leagueGames: 46, rules: points) == nil)
        #expect(abs(try #require(MatchPoints.ratio(level: 13, established: 10, leagueGames: 46, rules: points)) - 1.95)
            < 0.0001)
        // At his own level he is taken to have a season of its games: 1.5 − 0.5 × 46 ÷ 60.
        #expect(abs(try #require(MatchPoints.ratio(level: 10, established: 10, leagueGames: 46, rules: points)) - 1.11667)
            < 0.0001)
        #expect(MatchPoints.ratio(level: 18, established: 13, leagueGames: 38, rules: points) == 2.0)
    }

    @Test func aFullMatchForAYouthOnly() {
        // League Two, Tier 6: (9 + 8 + 6) ÷ 40 + 0.5 = 1.075; floor(1.075 × 2 × 18) = 38.
        #expect(MatchPoints.perFullMatch(level: 8, tier: 6, established: nil, leagueGames: 46, rules: rules) == 38)
        // The National League, level 7: 1.05 → 37.
        #expect(MatchPoints.perFullMatch(level: 7, tier: 6, established: nil, leagueGames: 46, rules: rules) == 37)
        // The Championship, Tier 3: (13 + 13 + 11) ÷ 40 + 0.5 = 1.425 → 51.
        #expect(MatchPoints.perFullMatch(level: 13, tier: 3, established: nil, leagueGames: 46, rules: rules) == 51)
        // Below the National League, Tier 7: 0.975, held at 1.0 → 36.
        #expect(MatchPoints.perFullMatch(level: 6, tier: 7, established: nil, leagueGames: 46, rules: rules) == 36)
    }

    @Test func aFullMatchAtAndBelowHisEstablishedLevel() {
        // League One at League One: 1.275 × 1.1167 × 18 = 25.6 → 25.
        #expect(MatchPoints.perFullMatch(level: 10, tier: 5, established: 10, leagueGames: 46, rules: rules) == 25)
        #expect(MatchPoints.perFullMatch(level: 8, tier: 6, established: 10, leagueGames: 46, rules: rules) == nil)
    }

    @Test func stayingIsHisFullGamesAtAYouthGamesPointsOverTheSeason() {
        #expect(MatchPoints.stayingMonthly(fullGames: 6.3, rules: rules) == 15)
        #expect(MatchPoints.stayingMonthly(fullGames: 0, rules: rules) == 0)
    }

    @Test func levelsAndAbilityMapToTiers() {
        #expect(MatchPoints.tier(ofLevel: 18, rules: tiers) == 1)
        #expect(MatchPoints.tier(ofLevel: 16, rules: tiers) == 2)
        #expect(MatchPoints.tier(ofLevel: 13, rules: tiers) == 3)
        #expect(MatchPoints.tier(ofLevel: 10, rules: tiers) == 5)
        #expect(MatchPoints.tier(ofLevel: 7, rules: tiers) == 6)
        #expect(MatchPoints.tier(ofLevel: 6, rules: tiers) == 7)
        #expect(MatchPoints.comfortableTier(ability: 85, rules: tiers) == 7)
        #expect(MatchPoints.comfortableTier(ability: 90, rules: tiers) == 6)
        #expect(MatchPoints.comfortableTier(ability: 109, rules: tiers) == 6)
        #expect(MatchPoints.comfortableTier(ability: 110, rules: tiers) == 5)
        #expect(MatchPoints.comfortableTier(ability: 129, rules: tiers) == 5)
        #expect(MatchPoints.comfortableTier(ability: 130, rules: tiers) == 4)
        #expect(MatchPoints.comfortableTier(ability: 145, rules: tiers) == 3)
        #expect(MatchPoints.comfortableTier(ability: 150, rules: tiers) == 2)
    }

    @Test func aRegularStarterGetsAShareOfTheLeaguesMatchesEachMonth() throws {
        let catalog = try LoanLeagueCatalog.bundled()
        let leagueTwo = try #require(catalog.league(named: "Sky Bet League Two"))
        let allsvenskan = try #require(catalog.league(named: "Allsvenskan"))
        #expect(abs(MatchPoints.expectedStarts(league: leagueTwo, rules: rules) - 3.68) < 0.0001)
        #expect(abs(MatchPoints.expectedStarts(league: allsvenskan, rules: rules) - 3.0) < 0.0001)
    }

    @Test func theStartsNeededReachThePointsNeeded() {
        #expect(abs(MatchPoints.startsNeeded(perMatch: 38, points: 125) - 3.2895) < 0.001)
        #expect(abs(MatchPoints.startsNeeded(perMatch: 51, points: 125) - 2.451) < 0.001)
        #expect(abs(MatchPoints.startsNeeded(perMatch: 25, points: 150) - 6.0) < 0.001)
    }

    @Test func thePointsNeededAreTheTargetOrTheBandAboveStaying() {
        #expect(MatchPoints.pointsNeeded(stayingBand: -1, rules: points) == 125)
        #expect(MatchPoints.pointsNeeded(stayingBand: 4, rules: points) == 125)
        #expect(MatchPoints.pointsNeeded(stayingBand: 5, rules: points) == 150)
    }

    @Test func belowHisLevelAMatchIsCostedAtTheRatiosFloor() {
        // League Two for a player established at League One: 1.075 × 1.0 × 18 = 19.
        #expect(MatchPoints.perFullMatch(level: 8, tier: 6, established: 10, leagueGames: 46, rules: rules,
                                         belowLevelAtFloor: true) == 19)
        #expect(MatchPoints.perFullMatch(level: 8, tier: 6, established: 10, leagueGames: 46, rules: rules) == nil)
    }

    @Test func everyRuleIsListedWithItsLabel() {
        let all = rules.all
        #expect(all.count == 9)
        #expect(all.allSatisfy { !$0.source.isEmpty })
        #expect(all.first { $0.name == "stayingFullGames" }?.evidence == .fm27Measured)
        #expect(all.first { $0.name == "tiers" }?.evidence == .derived)
        #expect(all.first { $0.name == "matchPoints" }?.evidence == .carriedOverFM26)
        #expect(rules.tiers.value.belowNationalLeague.level == 6)
    }
}
