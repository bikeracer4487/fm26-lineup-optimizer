import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The owner's loan entries: kept in their own file, updated at each import, and handed to the advice.
@MainActor @Suite struct LoansTests {
    /// Both captured squads imported, the club named, the league tab set and the sample 4-2-3-1 its primary tactic.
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

    private func loans(_ model: AppModel) throws -> LoanOutReport {
        guard case .ready(let report) = model.adviceState else {
            Issue.record("expected advice, got \(model.adviceState)")
            throw CancellationError()
        }
        return report.removal.loanOut
    }

    private func someone(_ model: AppModel) throws -> PlayerID {
        try #require(model.players.first { $0.name == "Brayden Daniel" }).id
    }

    @Test func aTypedNumberOfFullGamesIsKept() throws {
        let t = try listing()
        let id = try someone(t.model)
        t.model.setFullGames(text: "7.5", for: id)
        #expect(t.model.loans.entries[id]?.fullGames == 7.5)
        #expect(t.reopened().loans.entries[id]?.fullGames == 7.5)
    }

    @Test func aBadNumberIsRefused() throws {
        let t = try listing()
        let id = try someone(t.model)
        t.model.setFullGames(text: "6", for: id)
        for text in ["abc", "-1", "61", "6.25"] {
            t.model.setFullGames(text: text, for: id)
            #expect(t.model.loans.entries[id]?.fullGames == 6, "\(text)")
        }
    }

    @Test func blankClearsIt() throws {
        let t = try listing()
        let id = try someone(t.model)
        t.model.setFullGames(text: "6", for: id)
        t.model.setFullGames(text: " ", for: id)
        #expect(t.model.loans.entries[id]?.fullGames == nil)
    }

    @Test func theLeaguesSetAreKept() throws {
        let t = try listing()
        let id = try someone(t.model)
        t.model.setEstablishedLeague("Sky Bet Championship", for: id)
        t.model.setLoanLeague("Sky Bet League Two", for: id)
        let reopened = t.reopened()
        #expect(reopened.loans.entries[id]?.establishedLeague == "Sky Bet Championship")
        #expect(reopened.loans.entries[id]?.loanLeague == "Sky Bet League Two")
        t.model.setEstablishedLeague(nil, for: id)
        #expect(t.model.loans.entries[id]?.establishedLeague == nil)
    }

    @Test func aLoanInASquadsFirstImportIsTakenAsRunning() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        #expect(t.model.loans.entries[treml]?.loanClub == "Wallingford")
        #expect(t.model.loans.entries[treml]?.loanSeen == nil)
    }

    @Test func aLoanRunningBeforeTheImportIsTakenAsRunning() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        // An entry file from before the loan was recorded, and the squad as held before showing him on loan already.
        t.model.loans.entries = [:]
        try t.importU21()
        #expect(t.model.loans.entries[treml]?.loanClub == "Wallingford")
        #expect(t.model.loans.entries[treml]?.loanSeen == nil)
    }

    @Test func aNewLoanIsSeenOnTheImportsDay() throws {
        let t = try listing()
        let treml = try #require(t.model.players.first { $0.name == "Max Treml" }).id
        t.model.changePlayers(of: .u21) { players in
            for index in players.indices where players[index].id == treml { players[index].loanedTo = nil }
        }
        t.model.loans.entries = [:]
        try t.importU21()
        #expect(t.model.loans.entries[treml]?.loanSeen == TestModel.today)
    }

    @Test func anUnreadableLoansFileStartsFresh() throws {
        let t = try listing()
        try Data("not json".utf8).write(to: t.directory.appendingPathComponent("loans.json"))
        let reopened = t.reopened()
        #expect(reopened.loans.entries.isEmpty)
        #expect(reopened.notices.contains { $0.text.contains("loans.unreadable-1.json") })
    }

    @Test func theAdviceIsHandedTheEntries() throws {
        let t = try listing()
        let id = try someone(t.model)
        #expect(try loans(t.model).loanOut.first { $0.player == id }?.staying.fromOwner == false)
        t.model.setFullGames(text: "20", for: id)
        let advice = try loans(t.model).loanOut.first { $0.player == id }
        #expect(advice?.staying.fromOwner == true)
        #expect(advice?.staying.monthly == 50)
    }

    @Test func noLeagueTabStillGivesLoans() throws {
        let t = try listing(leagueTab: nil)
        let report = try loans(t.model)
        #expect(report.clubLeague == nil)
        #expect(!report.loanOut.isEmpty)
    }
}
