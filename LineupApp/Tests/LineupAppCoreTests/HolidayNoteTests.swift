import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The Squad screen's note naming who needs a week's holiday, and the tag in his row.
@MainActor @Suite struct HolidayNoteTests {
    /// The first-team capture with one player's jadedness set: Alfie Potter, 37, whose limit is 250, so 900 is well over
    /// his holiday line (450).
    private func firstTeam(_ t: TestModel, potterAt jadedness: Int) throws {
        let rows = try Captures.firstTeam.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let edited = rows.map { row -> String in
            guard row.contains("\"Alfie Potter\"") else { return row }
            var fields = row.components(separatedBy: "\t")
            fields[11] = "\"\(jadedness)\""
            return fields.joined(separator: "\t")
        }
        t.importSquad(.firstTeam, paste: edited.joined(separator: "\n"), grids: try Captures.firstTeamGrids)
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
    }

    private func potter(_ t: TestModel) throws -> Player {
        try #require(t.model.players.first { $0.name == "Alfie Potter" })
    }

    @Test func aPlayerOverTheHolidayLineIsNamed() throws {
        let t = try TestModel()
        try firstTeam(t, potterAt: 900)
        let note = try #require(t.model.holidayNote)
        #expect(note.heading == AdvisorText.holidayNoteHeading)
        #expect(note.lines.count == 1)
        #expect(note.lines.first == "Alfie Potter: jadedness 900, his limit 250. Jadedness 900 is more than 200 above his "
            + "limit of 250: a holiday clears it fastest.")
        let id = try potter(t).id
        #expect(t.model.needsHoliday == [id])
        let row = try #require(t.model.squadRows(in: nil, matching: "Potter").first)
        #expect(row.statuses.last == .needsHoliday)
        #expect(row.stamps.last?.text == "Needs a holiday")
        #expect(row.stamps.last?.isOut == false)
    }

    @Test func noNoteWhenNobodyIsOver() throws {
        let t = try TestModel()
        try firstTeam(t, potterAt: 400)
        #expect(t.model.holidayNote == nil)
        #expect(t.model.needsHoliday.isEmpty)
        #expect(t.model.squadRows(in: nil, matching: "").allSatisfy { !$0.statuses.contains(.needsHoliday) })
    }

    @Test func theNoteMatchesTheRestScreen() throws {
        let t = try TestModel()
        try firstTeam(t, potterAt: 900)
        t.model.addTactic(named: "4-2-3-1")
        guard case .ready(let report) = t.model.adviceState else {
            Issue.record("expected advice, got \(t.model.adviceState)")
            return
        }
        let restHoliday = Set(report.rest.filter { $0.level == .holiday }.map(\.player))
        #expect(!restHoliday.isEmpty)
        #expect(t.model.needsHoliday == restHoliday)
    }

    @Test func theNoteNamesEverySquad() throws {
        let t = try TestModel()
        try firstTeam(t, potterAt: 900)
        try t.importU21()
        // The table shows the U21s only; Potter, first team, is still named.
        #expect(t.model.squadRows(in: .u21, matching: "").allSatisfy { $0.squad == .u21 })
        #expect(t.model.holidayNote?.lines.contains { $0.hasPrefix("Alfie Potter:") } == true)
    }

    @Test func noHolidayNoteWhenRestCannotBeWorkedOut() throws {
        let t = try TestModel()
        try firstTeam(t, potterAt: 900)
        // A player with no Stamina in the book: Rest throws, and the note and tags say nothing.
        t.model.changePlayers(of: .firstTeam) { $0[0].attributes[.stamina] = nil }
        #expect(t.model.holidayNote == nil)
        #expect(t.model.needsHoliday.isEmpty)
    }

    @Test func aLoanedOutPlayerIsNotNamed() throws {
        let t = try TestModel()
        try firstTeam(t, potterAt: 900)
        t.model.changePlayers(of: .firstTeam) { players in
            if let index = players.firstIndex(where: { $0.name == "Alfie Potter" }) { players[index].loanedTo = "Elsewhere Town" }
        }
        #expect(t.model.holidayNote == nil)
    }

    @Test func justPlayedIsTodaysImportedStarters() throws {
        let t = try TestModel()
        try firstTeam(t, potterAt: 100)
        let id = try potter(t).id
        let today = TestModel.today
        let fixture = FixtureID("f")
        // A lineup dated the import day, its import already holding it: its starters have just played.
        t.model.history = [ConfirmedRecord(lineup: ConfirmedLineup(fixture: fixture, date: today, starters: [.ST_C: id]),
                                           names: [id: "Alfie Potter"], tacticName: "4-2-3-1", awaitingImport: [])]
        #expect(t.model.justPlayed == [id])
        // Still awaiting the first team's import: none.
        t.model.history[0].awaitingImport = [.firstTeam]
        #expect(t.model.justPlayed.isEmpty)
        // A day earlier: none.
        t.model.history = [ConfirmedRecord(lineup: ConfirmedLineup(fixture: fixture, date: today.adding(days: -1), starters: [.ST_C: id]),
                                           names: [id: "Alfie Potter"], tacticName: "4-2-3-1", awaitingImport: [])]
        #expect(t.model.justPlayed.isEmpty)
    }

    @Test func setTrainingSavesAndReplans() throws {
        let t = try TestModel()
        try firstTeam(t, potterAt: 100)
        let planned = t.model.timesPlanned
        t.model.setTraining(.half, for: .good)
        #expect(t.model.settings.plan.training[.good] == .half)
        #expect(t.model.timesPlanned == planned + 1)
        #expect(t.reopened().settings.plan.training[.good] == .half)
        // The same choice again changes nothing.
        t.model.setTraining(.half, for: .good)
        #expect(t.model.timesPlanned == planned + 1)
    }
}
