import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

@Suite struct ScriptedFMRTETests {
    private func sample() throws -> ScriptedFMRTE {
        try ScriptedFMRTE.sample(repositoryRoot: Captures.repositoryRoot)
    }

    @Test func copyFollowsSelection() throws {
        let fmrte = try sample()
        #expect(fmrte.selectTab(at: 0))
        #expect(fmrte.selectSection("Squads"))
        #expect(fmrte.pressRefresh())
        #expect(fmrte.selectSquadRow("\(SampleData.clubName) U21"))
        #expect(fmrte.copyGrid() == (try Captures.u21))
        #expect(fmrte.copiesWithoutRefresh == 1)
        #expect(fmrte.pressRefresh())
        #expect(fmrte.copiesWithoutRefresh == 0)
    }

    @Test func refreshResetsTheRow() throws {
        let fmrte = try sample()
        #expect(fmrte.selectTab(at: 0))
        #expect(fmrte.selectSection("Squads"))
        let rows = fmrte.squadRows()
        #expect(rows.first == SampleData.clubName)
        #expect(fmrte.selectSquadRow("\(SampleData.clubName) U21"))
        #expect(fmrte.selectedRow == "\(SampleData.clubName) U21")
        #expect(fmrte.pressRefresh())
        #expect(fmrte.selectedRow == rows.first)
        #expect(fmrte.refreshPresses == 1)
    }

    @Test func competitionCopiesStandings() throws {
        let fmrte = try sample()
        let index = try #require(fmrte.tabs().firstIndex(of: "Sky Bet League One"))
        #expect(fmrte.selectTab(at: index))
        #expect(fmrte.selectedSection() == "Information")
        #expect(fmrte.copyGrid() == (try Captures.leagueTable))
    }

    @Test func theSampleHasAnU18SquadOfTheU21sLastTwoAndTwoOpponentTabs() throws {
        let fmrte = try sample()
        #expect(fmrte.tabs().filter { $0 == "Opponent A" }.count == 2)
        #expect(fmrte.selectTab(at: 0))
        #expect(fmrte.selectSection("Squads"))
        #expect(fmrte.squadRows() == [SampleData.clubName, "\(SampleData.clubName) U21", "\(SampleData.clubName) U18"])
        #expect(fmrte.selectSquadRow("\(SampleData.clubName) U18"))
        let u18 = try #require(fmrte.copyGrid())
        let lines = try Captures.u21.components(separatedBy: "\r\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        #expect(u18 == lines.suffix(2).joined(separator: "\r\n") + "\r\n")
    }

    @Test func aCopyThatNeverArrivesGivesNil() throws {
        let fmrte = try sample()
        fmrte.copyNeverArrives = ["standings"]
        let index = try #require(fmrte.tabs().firstIndex(of: "Sky Bet League One"))
        #expect(fmrte.selectTab(at: index))
        #expect(fmrte.copyGrid() == nil)
    }

    @Test func aTabClosesAfterTheScriptedCopiesAndTheWindowGoes() throws {
        let fmrte = try sample()
        fmrte.closeTab = (named: "Sky Bet League One", afterCopies: 1)
        #expect(fmrte.selectTab(at: 0))
        #expect(fmrte.selectSection("Squads"))
        _ = fmrte.copyGrid()
        #expect(!fmrte.tabs().contains("Sky Bet League One"))
        fmrte.windowGoesAfterCopies = 2
        #expect(fmrte.readiness(askingForPermission: false) == .ready)
        _ = fmrte.copyGrid()
        #expect(fmrte.readiness(askingForPermission: false) == .windowNotReadable)
        #expect(fmrte.copyGrid() == nil)
    }

    @Test func theClipboardIsKeptAndRestoredUnlessTheOwnerCopied() throws {
        let fmrte = try sample()
        fmrte.keepClipboard()
        #expect(fmrte.restoreClipboard())
        #expect(fmrte.clipboardKept && fmrte.clipboardRestored)
        let other = try sample()
        other.ownerCopiesDuringRun = true
        other.keepClipboard()
        #expect(!other.restoreClipboard())
        #expect(!other.clipboardRestored)
    }

    @Test func noFMRTEIsNotRunning() {
        let none = NoFMRTE()
        #expect(none.readiness(askingForPermission: true) == .notRunning)
        #expect(none.tabs().isEmpty && none.selectedTab() == nil && none.copyGrid() == nil && !none.pressRefresh())
    }

    @Test func partsNameThemselves() {
        #expect(RefreshPart.firstTeam.name(opponent: nil) == "First team")
        #expect(RefreshPart.u21.name(opponent: nil) == "U21s")
        #expect(RefreshPart.opponent.name(opponent: "Wycombe") == "Wycombe")
        #expect(RefreshPart.opponent.name(opponent: nil) == "Opponent")
        #expect(RefreshPart.u18.squad == .u18 && RefreshPart.leagueTable.squad == nil)
    }

    @Test func theSentencesAreTheSpecsWords() {
        #expect(RefreshText.fetchesLine(opponent: "Wycombe")
                == "Fetches the three squads, the league table and Wycombe's squad from the tabs open in FMRTE.")
        #expect(RefreshText.fetchesLine(opponent: nil)
                == "Fetches the three squads and the league table from the tabs open in FMRTE.")
        #expect(RefreshText.progressLine(.u21, index: 2, of: 5)
                == "Fetching the U21s from FMRTE (2 of 5). Don't click in FMRTE or copy anything until it's done.")
        #expect(RefreshText.noClubTab("Oxford City")
                == "No FMRTE tab for Oxford City is open, so none of the three squads was fetched. Open the club in FMRTE and refresh again.")
        #expect(RefreshText.noSquadRow(.u18, club: "Oxford City") == "FMRTE shows no Oxford City U18 squad; the U18s were not fetched.")
        #expect(RefreshText.copyNeverArrived(.u21, opponent: nil) == "FMRTE did not copy the U21s' rows; they were not fetched.")
        #expect(RefreshText.notReadable(.u21, reason: "No rows.") == "U21s: No rows.")
    }

    /// The opponent tab's copy is the first-team capture under the opponent's name, which the opponent reading takes.
    @MainActor @Test func sampleOpponentReads() throws {
        let t = try TestModel()
        t.input.clipboard = try Captures.firstTeam
        t.input.config = .data(try Captures.firstTeamGrids)
        t.model.importSquad(.firstTeam)
        let fmrte = try sample()
        let index = try #require(fmrte.tabs().firstIndex(of: "Opponent A"))
        #expect(fmrte.selectTab(at: index))
        #expect(fmrte.selectSection("Squads"))
        let copy = try #require(fmrte.copyGrid())
        let id = t.model.addFixture(date: TestModel.today.adding(days: 1), opponent: "Opponent A", importance: .medium)
        let stored = try #require(t.model.fixtures.first { $0.id == id })
        var draft = t.model.fixtureDraft(for: stored)
        t.model.readOpponentSquad(text: copy, config: try Captures.firstTeamWithIDGrids, into: &draft)
        #expect(draft.pasteProblem == nil, "\(draft.pasteProblem ?? "")")
        #expect(draft.opponentReading != nil)
    }
}
