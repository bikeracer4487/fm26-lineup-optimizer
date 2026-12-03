import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

@MainActor @Suite struct ImportFromTextTests {
    private func clubKnown() throws -> TestModel {
        let t = try TestModel()
        try t.importFirstTeam()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        return t
    }

    @Test func squadFromTextImportsWithoutPlanning() throws {
        let t = try TestModel()
        let before = t.model.timesPlanned
        let outcome = t.model.importSquad(text: try Captures.firstTeam, config: try Captures.firstTeamGrids,
                                          as: .firstTeam, replanning: false)
        guard case .imported(let summary) = outcome else { Issue.record("not imported: \(outcome)"); return }
        let paste = try TestModel()
        try paste.importFirstTeam()
        guard case .imported(let pasted)? = paste.model.lastImport else { Issue.record("paste failed"); return }
        #expect(summary.playerCount == pasted.playerCount)
        #expect(t.model.squad.importedOn[.firstTeam] == TestModel.today)
        #expect(t.model.timesPlanned == before)
    }

    @Test func squadFromTextPlansWhenAsked() throws {
        let t = try TestModel()
        let before = t.model.timesPlanned
        let outcome = t.model.importSquad(text: try Captures.firstTeam, config: try Captures.firstTeamGrids,
                                          as: .firstTeam, replanning: true)
        guard case .imported = outcome else { Issue.record("not imported: \(outcome)"); return }
        #expect(t.model.timesPlanned == before + 1)
    }

    @Test func squadFromTextRefusalChangesNothing() throws {
        let t = try TestModel()
        try t.importFirstTeam()
        let players = t.model.players
        let outcome = t.model.importSquad(text: "not a grid", config: try Captures.firstTeamGrids,
                                          as: .firstTeam, replanning: true)
        guard case .failed(let squad, let reason) = outcome else { Issue.record("not refused: \(outcome)"); return }
        #expect(squad == .firstTeam)
        #expect(!reason.isEmpty)
        #expect(t.model.players == players)
    }

    @Test func leagueFromTextKeepsTheTable() throws {
        let t = try clubKnown()
        let problem = t.model.readLeagueTable(text: try Captures.leagueTable, config: try Captures.leagueTableGrids)
        #expect(problem == nil)
        #expect(t.model.league.table?.teams.count == 24)
        #expect(t.model.league.pastedOn == TestModel.today)
    }

    @Test func leagueFromTextRefusalSays() throws {
        let t = try clubKnown()
        try t.pasteLeagueTable()
        let held = t.model.league.table
        let problem = t.model.readLeagueTable(text: "not a table", config: try Captures.leagueTableGrids)
        #expect(problem != nil)
        #expect(problem == t.model.leaguePasteProblem)
        #expect(t.model.league.table == held)
    }

    @Test func opponentFromTextSetsStrength() throws {
        let t = try TestModel()
        try t.importFirstTeamWithID()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        var draft = t.model.newFixtureDraft()
        draft.opponent = "Banbury United"
        t.model.readOpponentSquad(text: try Captures.firstTeam, config: try Captures.firstTeamGrids, into: &draft)
        #expect(draft.pasteProblem == nil)
        #expect(draft.opponentReading != nil)
    }
}
