import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The Loans tab's sections and rows, laid out from the engine's advice on the captured squads.
@MainActor @Suite struct LoansPresentationTests {
    private func listing(leagueTab: String? = "Sky Bet League One") throws -> TestModel {
        let t = try TestModel()
        try t.importFirstTeam()
        try t.importU21()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        settings.fmrteLeagueTab = leagueTab
        t.model.update(settings)
        let url = Captures.repositoryRoot
            .appendingPathComponent("LineupEngine/Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json")
        let tactic = try JSONDecoder().decode(Tactic.self, from: Data(contentsOf: url))
        let id = t.model.addTactic(named: tactic.name)
        t.model.update(StoredTactic(id: id, tactic: tactic))
        return t
    }

    private func report(_ model: AppModel) throws -> AdvisorsReport {
        guard case .ready(let report) = model.adviceState else {
            Issue.record("expected advice, got \(model.adviceState)")
            throw CancellationError()
        }
        return report
    }

    @Test func theSectionsAreInOrderAndEmptyOnesLeftOut() throws {
        let t = try listing()
        let sheet = t.model.loansSheet(try report(t.model))
        #expect(sheet.sections.map(\.title) == ["Loan him out (3)", "Out on loan (1)", "Not considered (20)"])
        #expect(sheet.foot == AdvisorText.loansFoot)
        #expect(sheet.clubLeagueLine == nil)
    }

    @Test func aLoanOutRowIsTheEnginesLines() throws {
        let t = try listing()
        let report = try report(t.model)
        let sheet = t.model.loansSheet(report)
        let parameters = t.model.planParameters
        for (row, advice) in zip(sheet.sections[0].rows, report.removal.loanOut.loanOut) {
            #expect(row.player == advice.player)
            #expect(row.lines == AdvisorText.loanLines(advice, rules: parameters.loanOutRules.value,
                                                       monthsOrFewer: parameters.loanForMatchesMonthsAbove.value))
            #expect(row.title.hasPrefix("\(advice.name) · \(advice.age)"))
            #expect(row.title.hasSuffix("CA \(advice.ability)"))
            #expect((row.fullGames != nil) == (advice.staying.floorBand == nil))
            #expect(row.established?.selected == "Youth only")
            #expect(row.loanLeague == nil)
        }
    }

    @Test func theLeagueMenusListEnglandFirst() throws {
        let t = try listing()
        let sheet = t.model.loansSheet(try report(t.model))
        let menu = try #require(sheet.sections[0].rows.first?.established)
        #expect(Array(menu.choices.prefix(6)) == ["Youth only", "Premier League", "Sky Bet Championship",
                                                  "Sky Bet League One", "Sky Bet League Two",
                                                  "Enterprise National League"])
        #expect(menu.choices.count == 28)
        let loan = try #require(sheet.sections[1].rows.first?.loanLeague)
        #expect(loan.selected == "Not set")
        #expect(loan.choices.first == "Not set")
    }

    @Test func aRunningLoanIsItsCheck() throws {
        let t = try listing()
        let report = try report(t.model)
        let row = try #require(t.model.loansSheet(report).sections[1].rows.first)
        let check = try #require(report.removal.loanOut.outOnLoan.first)
        #expect(row.title == "Max Treml · 18 · at Wallingford")
        #expect(row.lines.first == AdvisorText.loanCheckLine(check))
        #expect(row.fullGames == nil && row.established == nil)
    }

    @Test func notConsideredIsOneRowAReason() throws {
        let t = try listing()
        let rows = t.model.loansSheet(try report(t.model)).sections[2].rows
        #expect(rows.map(\.title) == ["24 or over (12)", "First choice at a slot (3)", "Needed as cover (1)",
                                      "Getting his matches here (2)", "Player Removal advises moving him on (2)"])
        #expect(rows.first?.lines.first?.hasPrefix("Alfie Potter, Canice Carroll") == true)
    }

    @Test func withNoLeagueTabTheSheetSaysSo() throws {
        let t = try listing(leagueTab: nil)
        #expect(t.model.loansSheet(try report(t.model)).clubLeagueLine == AdvisorText.loanClubLeagueNotFound(nil))
    }

    @Test func choosingFromAMenuSetsOrClears() throws {
        let t = try listing()
        let id = try #require(t.model.players.first { $0.name == "Brayden Daniel" }).id
        t.model.chooseEstablished("Sky Bet Championship", for: id)
        #expect(t.model.loans.entries[id]?.establishedLeague == "Sky Bet Championship")
        t.model.chooseEstablished("Youth only", for: id)
        #expect(t.model.loans.entries[id]?.establishedLeague == nil)
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        t.model.chooseLoanLeague("Sky Bet League Two", for: treml)
        #expect(t.model.loans.entries[treml]?.loanLeague == "Sky Bet League Two")
        t.model.chooseLoanLeague("Not set", for: treml)
        #expect(t.model.loans.entries[treml]?.loanLeague == nil)
    }

    @Test func theTabSitsBetweenPlayerRemovalAndContracts() {
        let navigation = Navigation()
        navigation.show(AreaTab.loans)
        #expect(navigation.screen == .loans && navigation.area == .transfers)
        #expect(AreaTab.loans.title == "Loans")
    }
}
