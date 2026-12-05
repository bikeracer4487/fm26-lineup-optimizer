import Foundation
import Testing
@testable import LineupEngine

/// Player Removal's "Loan for matches" comes from the Loans advice, so the two never disagree.
@Suite struct LoanOutRemovalTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()
    let parameters = EngineParameters.fm27WithoutCeiling
    let asOf = Day(year: 2026, month: 11, day: 14)!

    func report(_ players: [Player], entries: [PlayerID: LoanOutEntry] = [:],
                clubLeague: String? = "Sky Bet League One") throws -> RemovalReport {
        let loans = LoanOutInputs(entries: entries, leagues: try LoanLeagueCatalog.bundled(), clubLeague: clubLeague)
        return try Removal.report(tactic: tactic, players: try PlannerFixture.squad() + players, ownClub: "Oxford City",
                                  money: .weeklyPounds, history: StartHistory([]), asOf: asOf, retraining: [],
                                  catalog: catalog, profile: profile, parameters: parameters, loans: loans)
    }

    /// A young left back of the club's own, in neither eleven, with 24 months left.
    func young(_ name: String, age: Int, all: Int = 13, professionalism: Int = 8, ability: Int = 100,
               potential: Int = 200, loanedTo: String? = nil) -> Player {
        var player = Player.fixture(name: name, squad: .u21, age: age, all: all,
                                    attributes: [.professionalism: professionalism],
                                    familiarity: [.defenderLeft: 12], currentAbility: ability,
                                    potentialAbility: potential, loanedTo: loanedTo)
        player.monthsLeft = 24
        return player
    }

    func advice(_ id: PlayerID, in report: RemovalReport) throws -> RemovalAdvice {
        try #require(report.advice.first { $0.player == id })
    }

    @Test func aSeventeenYearOldCanNowBeLoaned() throws {
        let lad = young("Lad", age: 17)
        let report = try report([lad])
        #expect(try advice(lad.id, in: report).action == .loanForMatches)
        #expect(report.loanOut.loanOut.map(\.player).contains(lad.id))
    }

    @Test func oneWhomLoansKeepsIsKeptToDevelop() throws {
        let lad = young("Lad", age: 19)
        let report = try report([lad], entries: [lad.id: LoanOutEntry(establishedLeague: "Sky Bet League One")])
        let advice = try advice(lad.id, in: report)
        #expect(advice.action == .develop)
        #expect(advice.keepReason == .stayingBetter)
        #expect(report.loanOut.betterStaying.map(\.player) == [lad.id])
    }

    @Test func aValueLoanLeavesRemovalsVerdictAndPointsToLoans() throws {
        // Attributes of 10 against the first choices' 14: cover at best, so not worth developing.
        let lad = young("Lad", age: 19, all: 10)
        let report = try report([lad])
        let advice = try advice(lad.id, in: report)
        #expect(advice.action != .loanForMatches)
        #expect(advice.loanForValue)
        #expect(report.loanOut.loanOut.first { $0.player == lad.id }?.purpose == .raiseValue)
    }

    @Test func removalLoansExactlyWhomLoansLoansOut() throws {
        let lads = [young("A", age: 17), young("B", age: 19), young("C", age: 21, ability: 120),
                    young("D", age: 22, potential: 100)]
        let report = try report(lads)
        for advice in report.advice where advice.action == .loanForMatches {
            #expect(report.loanOut.loanOut.map(\.player).contains(advice.player))
        }
        for loan in report.loanOut.loanOut where loan.purpose == .develop && !loan.renewFirst {
            #expect(try self.advice(loan.player, in: report).action == .loanForMatches)
        }
        #expect(!report.loanOut.loanOut.isEmpty)
    }

    @Test func withNoClubLeagueTheReportIsStillMade() throws {
        let lads = [young("A", age: 17), young("B", age: 20)]
        let known = try report(lads)
        for league in [nil, "Vanarama North"] {
            let unknown = try report(lads, clubLeague: league)
            #expect(unknown.loanOut.clubLeague == nil)
            #expect(unknown.loanOut.clubLeagueName == league)
            #expect(unknown.loanOut.loanOut.map(\.player) == known.loanOut.loanOut.map(\.player))
            #expect(unknown.advice.map(\.action) == known.advice.map(\.action))
        }
        #expect(known.loanOut.clubLeague?.name == "Sky Bet League One")
    }

    @Test func playersOutOnLoanAreChecked() throws {
        let away = young("Away", age: 19, loanedTo: "Barnet")
        let report = try report([away])
        #expect(report.loanOut.outOnLoan.map(\.player) == [away.id])
        #expect(!report.advice.contains { $0.player == away.id })
    }

    @Test func theFirstElevenIsNotConsidered() throws {
        let report = try report([])
        let first = PlannerFixture.id(.D_L, "first")
        #expect(report.loanOut.notConsidered.first { $0.player == first }?.reason == .tooOld)
        let young = young("Starter", age: 19, ability: 200)
        var starter = young
        starter.attributes = Dictionary(uniqueKeysWithValues: Attribute.allCases.map { ($0, 20) })
        let withStarter = try self.report([starter])
        #expect(withStarter.loanOut.notConsidered.first { $0.player == starter.id }?.reason == .firstChoice(.D_L))
    }
}
