import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanOutTextTests {
    let points = LoanOutRules.fm27.matchPoints.value
    func league(_ name: String) throws -> LoanLeague { try #require(try LoanLeagueCatalog.bundled().league(named: name)) }

    @Test func theHeadingSaysWhyAndWhere() {
        #expect(AdvisorText.loanHeading(.develop, englandOnly: true) == "Loan him out to develop him: England only")
        #expect(AdvisorText.loanHeading(.raiseValue, englandOnly: false)
            == "Loan him out to raise his value: abroad allowed")
    }

    @Test func aTierNamesItsLeagues() throws {
        let two = try league("Sky Bet League Two"), national = try league("Enterprise National League")
        let tier = TierOption(tier: 6, options: [
            LeagueOption(league: two, perMatch: 38, startsNeeded: 4, expectedStarts: 3.68, monthly: 139),
            LeagueOption(league: national, perMatch: 37, startsNeeded: 4, expectedStarts: 3.68, monthly: 136)])
        #expect(AdvisorText.loanTierLine(tier) == "Tier 6 · Sky Bet League Two, Enterprise National League")
        let below = LoanOutRules.fm27.tiers.value.belowNationalLeague
        let seven = TierOption(tier: 7, options: [
            LeagueOption(league: below, perMatch: 36, startsNeeded: 4, expectedStarts: 3.68, monthly: 132)])
        #expect(AdvisorText.loanTierLine(seven)
            == "Tier 7 · below the National League (National League North or South, or the like abroad)")
        #expect(AdvisorText.loanStartsLine(tier.options[0])
            == "needs 4 starts a month; a regular starter there gets about 3.7")
        #expect(AdvisorText.loanMonthlyLine(tier.options[0], tier: 6)
            == "On loan at Tier 6 as a regular starter: about 139 points a month.")
    }

    @Test func theFixedLines() {
        #expect(AdvisorText.loanStatusLine == "Regular Starter or better, with a recall clause")
        #expect(AdvisorText.loanStretchLine(tier: 5) == "A stretch: Tier 5, if a club there will start him.")
        #expect(AdvisorText.loanHomeGrownWarning
            == "Any loan, in England too, sets back his progress towards home-grown at your club.")
        #expect(AdvisorText.loanJoinDateUnknown
            == "His join date is not known, so he is taken as not yet home-grown at your club.")
        #expect(AdvisorText.loanEnglandLine(slot: .D_L)
            == "Projected to pass your first choice at left back, and not yet home-grown at your club: England only.")
        #expect(AdvisorText.loanRenewFirst(monthsOrFewer: 12) == "His contract has 12 months or fewer left: renew it before a loan.")
        #expect(AdvisorText.loansFoot
            == "These thresholds come from the FM24 code as FM-Arena decoded it, carried over and not yet measured "
                + "in FM27.")
    }

    @Test func stayingIsSaidAsTheFloorOrAsGames() {
        let floor = Staying(floorBand: 4, professionalism: 16, fullGames: 6.3, fromOwner: false, monthly: 15, band: 4)
        #expect(AdvisorText.loanStayingLine(floor, rules: points)
            == "Staying here: at Professionalism 16 he is credited 100 to 124 points a month whether or not he plays.")
        let games = Staying(floorBand: nil, professionalism: nil, fullGames: 6.3, fromOwner: false, monthly: 15, band: -1)
        #expect(AdvisorText.loanStayingLine(games, rules: points)
            == "Staying here: about 6 full games a season, about 15 points a month.")
        let three = Staying(floorBand: 3, professionalism: 10, fullGames: 6.3, fromOwner: false, monthly: 15, band: 3)
        #expect(AdvisorText.loanStayingLine(three, rules: points).contains("80 to 99"))
        let two = Staying(floorBand: 2, professionalism: 4, fullGames: 6.3, fromOwner: false, monthly: 15, band: 2)
        #expect(AdvisorText.loanStayingLine(two, rules: points).contains("60 to 79"))
    }

    @Test func eachReasonToStayHasASentence() throws {
        #expect(AdvisorText.loanStayReason(.floorAtLeast(band: 4), established: nil, rules: points)
            == "He is credited 100 to 124 points a month here; no league where he would start gives more than that "
                + "as a regular starter.")
        #expect(AdvisorText.loanStayReason(.noTierReaches, established: nil, rules: points)
            == "No league where he would start gives a regular starter 125 points a month, the step where growth "
                + "moves.")
        #expect(AdvisorText.loanStayReason(.belowEstablished, established: try league("Sky Bet League One"), rules: points)
            == "Every league where he would start is below Sky Bet League One, where he is established; a match "
                + "there is worth about half.")
    }

    @Test func eachReasonNotConsideredHasASentence() {
        #expect(AdvisorText.loanNotConsidered(.tooOld)
            == "24 or over: a loan adds little growth; loan him for fitness, value or squad space, not development.")
        #expect(AdvisorText.loanNotConsidered(.youthContract) == "On a youth contract, which cannot be loaned out.")
        #expect(AdvisorText.loanNotConsidered(.firstChoice(.D_L)) == "First choice at left back.")
        #expect(AdvisorText.loanNotConsidered(.neededAsCover(.D_L)) == "Needed as cover at left back.")
        #expect(AdvisorText.loanNotConsidered(.gettingMatches) == "Getting his matches here.")
        #expect(AdvisorText.loanNotConsidered(.advisedToLeave) == "Player Removal advises moving him on.")
    }

    func check(_ state: LoanCheckState, starts: Int?) -> LoanCheck {
        LoanCheck(player: PlayerID(key: "a"), name: "A", age: 19, club: "Barnet", league: nil, leagueUnlisted: nil,
                  starts: starts, needed: 4, began: Day(year: 2030, month: 9, day: 1)!, beganAssumed: false,
                  seasonMonths: 3, state: state)
    }

    @Test func eachCheckHasASentence() {
        #expect(AdvisorText.loanCheckLine(check(.onCourse, starts: 12))
            == "On course: 12 starts at Barnet, where about 12 were needed by now.")
        #expect(AdvisorText.loanCheckLine(check(.behind, starts: 7))
            == "By now he needed about 12 starts at Barnet and has 7. Raise his playing time with their manager, "
                + "or recall him if the loan allows it.")
        #expect(AdvisorText.loanCheckLine(check(.tooSoon, starts: 1)) == "Not a month of the season yet: too soon to say.")
        #expect(AdvisorText.loanCheckLine(check(.noStats, starts: nil)) == "No starts are shown for him at Barnet yet.")
        #expect(AdvisorText.loanBeganAssumed
            == "His loan was already running at the first import that showed it, so it is counted from 1 August.")
    }

    @Test func listsAndLeaguesThatCannotBeFound() {
        #expect(AdvisorText.loanLeagueUnlisted("Vanarama North")
            == "Vanarama North is no longer in the list of leagues, so it is not used.")
        #expect(AdvisorText.loanClubLeagueNotFound("Vanarama North")
            == "Your club's league, Vanarama North, is not in the list of leagues, so a player's established level "
                + "is not set from his games here.")
        #expect(AdvisorText.loanClubLeagueNotFound(nil)
            == "Your club's league is not set in Settings, so a player's established level is not set from his "
                + "games here.")
    }
}
