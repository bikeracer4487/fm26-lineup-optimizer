import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanOutTests {
    let asOf = Day(year: 2030, month: 12, day: 1)!
    let rules = LoanOutRules.fm27

    func lad(_ name: String = "Lad", age: Int = 19, ability: Int = 104, professionalism: Int = 10,
             potential: Int = 150, joined: String? = nil, monthsLeft: Int? = 24, loanedTo: String? = nil,
             starts: String? = nil) -> Player {
        var player = Player.fixture(name: name, squad: .u21, age: age, attributes: [.professionalism: professionalism],
                                    currentAbility: ability, potentialAbility: potential, loanedTo: loanedTo)
        player.monthsLeft = monthsLeft
        if let joined { player.extras["JoinedClubDate"] = joined }
        if let starts { player.extras["StatsContainer.OverallClub.Starts"] = starts }
        return player
    }

    func inputs(_ entries: [PlayerID: LoanOutEntry] = [:], leagues: LoanLeagueCatalog? = nil) throws -> LoanOutInputs {
        LoanOutInputs(entries: entries, leagues: try leagues ?? LoanLeagueCatalog.bundled(),
                      clubLeague: "Sky Bet League One")
    }

    let developing = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: nil)

    func place(_ player: Player, prospect: LoanOutProspect? = nil, gettingMatches: Bool = false,
               firstChoiceAt: SlotID? = nil, neededAt: SlotID? = nil, onYouthContract: Bool = false,
               entries: [PlayerID: LoanOutEntry] = [:], leagues: LoanLeagueCatalog? = nil,
               rules: LoanOutRules? = nil) throws -> LoanOutPlacement {
        try LoanOut.placement(for: player, prospect: prospect ?? developing, gettingMatches: gettingMatches,
                              firstChoiceAt: firstChoiceAt, neededAt: neededAt, onYouthContract: onYouthContract,
                              inputs: try inputs(entries, leagues: leagues), asOf: asOf, rules: rules ?? self.rules,
                              renewAtMonthsOrFewer: 12)
    }

    func advice(_ player: Player, prospect: LoanOutProspect? = nil, entries: [PlayerID: LoanOutEntry] = [:],
                leagues: LoanLeagueCatalog? = nil, rules: LoanOutRules? = nil) throws -> LoanOutAdvice {
        guard case .advice(let advice) = try place(player, prospect: prospect, entries: entries, leagues: leagues,
                                                    rules: rules) else {
            Issue.record("expected advice")
            throw CancellationError()
        }
        return advice
    }

    // MARK: Who is considered

    @Test func playersOutsideTheAdviceAreNotConsidered() throws {
        #expect(try place(lad(age: 24)) == .notConsidered(.tooOld))
        #expect(try place(lad(), onYouthContract: true) == .notConsidered(.youthContract))
        #expect(try place(lad(), firstChoiceAt: .D_L) == .notConsidered(.firstChoice(.D_L)))
        #expect(try place(lad(), neededAt: .M_C) == .notConsidered(.neededAsCover(.M_C)))
        #expect(try place(lad(), gettingMatches: true) == .notConsidered(.gettingMatches))
    }

    @Test func aPlayerOf23IsConsidered() throws {
        guard case .advice = try place(lad(age: 23)) else { Issue.record("not considered at 23"); return }
    }

    @Test func aMissingProfessionalismNamesThePlayer() throws {
        var player = lad(age: 18)
        player.attributes[.professionalism] = nil
        #expect(throws: RatingError.missingAttribute(player: "Lad", attribute: .professionalism)) { try place(player) }
    }

    // MARK: Staying against a loan

    @Test func anEighteenYearOldLoansWhereHeWouldStartEveryWeek() throws {
        let advice = try advice(lad(age: 18, ability: 95, professionalism: 16))
        #expect(advice.loanHimOut)
        #expect(advice.staying.floorBand == 4)
        #expect(advice.optimal?.tier == 6)
        #expect(advice.optimal?.options.first?.league.name == "Sky Bet League Two")
        #expect(advice.optimal?.options.first?.monthly == 139)
    }

    @Test func aYouthWhoseLeaguesFallShortStays() throws {
        let thin = LoanLeague(name: "Thin League", nation: "England", reputation: 80, gamesPerSeason: 30,
                              monthsPerSeason: 10, evidence: .derived, source: "test")
        var tiers = rules.tiers.value
        tiers.belowNationalLeague = LoanLeague(name: "below the National League", nation: "England", reputation: 60,
                                               gamesPerSeason: 30, monthsPerSeason: 10, evidence: .derived, source: "test")
        var thinRules = rules
        thinRules.tiers = Parameter(tiers, .derived, source: "test")
        let advice = try advice(lad(age: 18, ability: 95, professionalism: 16),
                                leagues: try LoanLeagueCatalog(leagues: [thin]), rules: thinRules)
        #expect(!advice.loanHimOut)
        #expect(advice.stayReason == .floorAtLeast(band: 4))
    }

    @Test func aNineteenYearOldOfCA104LoansToTierSixAndSeven() throws {
        let advice = try advice(lad())
        #expect(advice.loanHimOut)
        #expect(advice.optimal?.tier == 6)
        #expect(advice.optimal?.options.map(\.league.name) == ["Sky Bet League Two", "Enterprise National League"])
        #expect(advice.optimal?.options.map(\.monthly) == [139, 136])
        #expect(advice.minimum?.tier == 7)
        #expect(advice.minimum?.options.first?.monthly == 132)
        #expect(advice.stretchTier == 5)
        #expect(advice.staying.monthly == 15)
        #expect(advice.staying.band == -1)
        #expect(!advice.staying.fromOwner)
        #expect(!advice.englandOnly)
    }

    @Test func anEstablishedLeagueOnePlayerIsNeverSentBelow() throws {
        let player = lad()
        let advice = try advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        #expect(!advice.loanHimOut)
        #expect(advice.stayReason == .belowEstablished)
        #expect(advice.established?.name == "Sky Bet League One")
    }

    @Test func atHisEstablishedLevelTheBonusIsOneSeason() throws {
        let player = lad(age: 20, ability: 115)
        let established = try advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        #expect(!established.loanHimOut)
        #expect(established.stayReason == .noTierReaches)
        let youthOnly = try advice(player)
        #expect(youthOnly.loanHimOut)
        #expect(youthOnly.optimal?.tier == 5)
        #expect(youthOnly.optimal?.options.first?.league.name == "Sky Bet League One")
        #expect(youthOnly.optimal?.options.first?.perMatch == 45)
    }

    @Test func aStayingBandOfFiveNeedsTheBandAbove() throws {
        // 50 full games a season is 125 points a month here: a loan must reach 150, which League Two's 139 does not.
        let player = lad(age: 20)
        let advice = try advice(player, entries: [player.id: LoanOutEntry(fullGames: 50)])
        #expect(advice.staying.band == 5)
        #expect(!(advice.optimal?.options.contains { $0.league.name == "Sky Bet League Two" } ?? false))
    }

    @Test func ownersFullGamesReplaceTheDefault() throws {
        let player = lad(age: 20)
        let advice = try advice(player, entries: [player.id: LoanOutEntry(fullGames: 20)])
        #expect(advice.staying.monthly == 50)
        #expect(advice.staying.band == 1)
        #expect(advice.staying.fromOwner)
    }

    @Test func renewFirstAtTwelveMonthsOrFewer() throws {
        #expect(try advice(lad(monthsLeft: 12)).renewFirst)
        #expect(try advice(lad(monthsLeft: nil)).renewFirst)
        #expect(try !advice(lad(monthsLeft: 13)).renewFirst)
    }

    @Test func thePurposeFollowsWorthDeveloping() throws {
        #expect(try advice(lad()).purpose == .develop)
        #expect(try advice(lad(), prospect: LoanOutProspect(worthDeveloping: false, couldPassFirstAt: nil)).purpose
            == .raiseValue)
    }

    // MARK: England or abroad

    @Test func aFutureFirstElevenPlayerNotHomeGrownIsEnglandOnly() throws {
        let advice = try advice(lad(joined: "12/1/2028"),
                                prospect: LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L))
        #expect(advice.englandOnly)
        #expect(advice.projectedFirstAt == .D_L)
        #expect(advice.homeGrown == .no(yearsBefore21: 2))
        let leagues = (advice.optimal?.options ?? []) + (advice.minimum?.options ?? [])
        #expect(leagues.allSatisfy { $0.league.nation == "England" })
    }

    @Test func aHomeGrownFutureFirstElevenPlayerMayGoAbroad() throws {
        let advice = try advice(lad(joined: "12/1/2026"),
                                prospect: LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L))
        #expect(advice.homeGrown == .yes)
        #expect(!advice.englandOnly)
    }

    @Test func aBenchPlayerMayGoAbroad() throws {
        #expect(try !advice(lad(joined: "12/1/2029")).englandOnly)
    }

    @Test func noJoinDateReadsUnknownAndKeepsEnglandOnly() throws {
        let future = LoanOutProspect(worthDeveloping: true, couldPassFirstAt: .D_L)
        let missing = try advice(lad(), prospect: future)
        #expect(missing.homeGrown == .unknown)
        #expect(missing.englandOnly)
        #expect(try advice(lad(joined: "2029-02-01"), prospect: future).homeGrown == .unknown)
    }

    @Test func homeGrownCountsYearsBeforeTwentyOne() {
        let rule = rules.homeGrown.value
        #expect(LoanOut.homeGrown(joined: "12/1/2025", age: 23, asOf: asOf, rule: rule) == .yes)
        #expect(LoanOut.homeGrown(joined: "12/1/2026", age: 23, asOf: asOf, rule: rule) == .no(yearsBefore21: 2))
        #expect(LoanOut.homeGrown(joined: "12/2/2027", age: 18, asOf: asOf, rule: rule) == .no(yearsBefore21: 2))
        #expect(LoanOut.homeGrown(joined: nil, age: 18, asOf: asOf, rule: rule) == .unknown)
    }

    @Test func anUnlistedEstablishedLeagueReadsAsNotSet() throws {
        let player = lad()
        let advice = try advice(player, entries: [player.id: LoanOutEntry(establishedLeague: "Vanarama North")])
        #expect(advice.established == nil)
        #expect(advice.establishedUnlisted == "Vanarama North")
        #expect(advice.loanHimOut)
    }

    // MARK: Loans running

    func check(_ player: Player, entry: LoanOutEntry? = nil) throws -> LoanCheck {
        LoanOut.check(for: player, inputs: try inputs(entry.map { [player.id: $0] } ?? [:]), asOf: asOf, rules: rules)
    }

    @Test func aLoanOnCourseAndOneBehind() throws {
        let seen = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1))
        // No league set: measured against the league below the National League, 36 a match, 125 ÷ 36 a month.
        let onCourse = try check(lad(loanedTo: "Barnet", starts: "11"), entry: seen)
        #expect(onCourse.seasonMonths == 3)
        #expect(abs(onCourse.needed - 125.0 / 36) < 0.001)
        #expect(onCourse.neededByNow == 11)
        #expect(onCourse.leagueAssumed)
        #expect(onCourse.state == .onCourse)
        #expect(try check(lad(loanedTo: "Barnet", starts: "10"), entry: seen).state == .behind)
    }

    @Test func aLoanJustBegunIsTooSoon() throws {
        let seen = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 11, day: 20))
        #expect(try check(lad(loanedTo: "Barnet", starts: "2"), entry: seen).state == .tooSoon)
    }

    @Test func blankStartsAreNoStats() throws {
        let seen = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1))
        #expect(try check(lad(loanedTo: "Barnet", starts: ""), entry: seen).state == .noStats)
        #expect(try check(lad(loanedTo: "Barnet"), entry: seen).state == .noStats)
    }

    @Test func aRunningLoanCountsFromAugust() throws {
        let check = try check(lad(loanedTo: "Barnet", starts: "14"))
        #expect(check.began == Day(year: 2030, month: 8, day: 1))
        #expect(check.beganAssumed)
        #expect(check.seasonMonths == 4)
        #expect(check.neededByNow == 14)
        #expect(check.state == .onCourse)
        let earlierClub = try self.check(lad(loanedTo: "Barnet", starts: "16"),
                                         entry: LoanOutEntry(loanClub: "Bradford", loanSeen: Day(year: 2030, month: 10, day: 1)))
        #expect(earlierClub.beganAssumed)
    }

    @Test func theLoanLeagueSetsTheStartsNeeded() throws {
        let entry = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1),
                                 loanLeague: "Sky Bet Championship")
        let check = try check(lad(loanedTo: "Barnet", starts: "8"), entry: entry)
        #expect(check.league?.name == "Sky Bet Championship")
        #expect(abs(check.needed - 125.0 / 51) < 0.001)
        #expect(check.neededByNow == 8)
        #expect(!check.leagueAssumed)
        #expect(check.state == .onCourse)
    }

    @Test func aRegularStarterInTheLeagueRecommendedIsOnCourse() throws {
        // League Two as recommended: a regular starter's 3.68 starts a month for 4 months is 14.7, over the 14 needed.
        let entry = LoanOutEntry(loanClub: "Barnet", loanLeague: "Sky Bet League Two")
        let check = try check(lad(loanedTo: "Barnet", starts: "14"), entry: entry)
        #expect(check.neededByNow == 14)
        #expect(check.state == .onCourse)
    }

    @Test func aLoanBelowHisLevelIsMeasuredAtHalfTheWorth() throws {
        let entry = LoanOutEntry(establishedLeague: "Sky Bet League One", loanClub: "Barnet",
                                 loanSeen: Day(year: 2030, month: 9, day: 1), loanLeague: "Sky Bet League Two")
        let check = try check(lad(loanedTo: "Barnet", starts: "12"), entry: entry)
        #expect(check.belowEstablished)
        #expect(abs(check.needed - 125.0 / 19) < 0.001)
        #expect(check.state == .behind)
    }

    @Test func anUnlistedLoanLeagueReadsAsNotSet() throws {
        let entry = LoanOutEntry(loanClub: "Barnet", loanSeen: Day(year: 2030, month: 9, day: 1),
                                 loanLeague: "Vanarama North")
        let check = try check(lad(loanedTo: "Barnet", starts: "12"), entry: entry)
        #expect(check.league == nil)
        #expect(check.leagueUnlisted == "Vanarama North")
        #expect(check.leagueAssumed)
    }
}
