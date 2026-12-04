import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The snapshot every import of a squad writes beside the app's files.
@MainActor @Suite struct SnapshotImportTests {
    private let today = TestModel.today
    private let clock = Date(timeIntervalSince1970: 1_800_000_000)

    private func snapshots(_ t: TestModel) -> URL { t.directory.appendingPathComponent("snapshots") }

    private func files(_ t: TestModel) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: snapshots(t).path)) ?? []).sorted()
    }

    private func read(_ name: String, _ t: TestModel) throws -> SquadSnapshot {
        try SquadSnapshot.decoder().decode(SquadSnapshot.self, from: Data(contentsOf: snapshots(t).appendingPathComponent(name)))
    }

    private func summary(_ t: TestModel, sourceLocation: SourceLocation = #_sourceLocation) throws -> ImportSummary {
        guard case .imported(let summary) = t.model.lastImport else {
            Issue.record("expected an import, got \(String(describing: t.model.lastImport))", sourceLocation: sourceLocation)
            throw SampleDataError(description: "no import")
        }
        return summary
    }

    @Test func anImportWritesOneSnapshot() throws {
        let t = try TestModel()
        t.input.wallClock = clock
        try t.importFirstTeam()
        #expect(files(t) == ["2026-11-13-firstTeam-1.json"])
        let kept = try read("2026-11-13-firstTeam-1.json", t)
        let players = t.model.squad.book.current[.firstTeam] ?? []
        #expect(!players.isEmpty)
        #expect(kept == SquadSnapshot(squad: .firstTeam, day: today, order: 1, takenAt: clock, includes: [], players: players))
        #expect(try summary(t).snapshotOrder == 1)
    }

    @Test func theSnapshotIncludesTheFixturesAwaitingTheImport() throws {
        let t = try TestModel()
        try t.importFirstTeam()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        let match = t.model.addFixture(date: today.adding(days: 1), opponent: "Opponent 1", importance: .medium)
        t.model.addTactic(named: "4-2-3-1")
        t.model.confirm(match)
        #expect(t.model.history.first?.awaitingImport == [.firstTeam])
        try t.importFirstTeam()
        let day = today.adding(days: 1)   // confirming moved the date up to the match's
        let kept = try read(SquadSnapshot.fileName(day: day, squad: .firstTeam, order: 1), t)
        #expect(kept.includes == [match])
        let player = try #require(kept.players.first)
        #expect(t.model.fitness.readings[player.id]?.last?.includes == kept.includes)
    }

    @Test func aSecondImportOnTheDayIsASecondFile() throws {
        let t = try TestModel()
        try t.importFirstTeam()
        try t.importFirstTeam()
        #expect(files(t) == ["2026-11-13-firstTeam-1.json", "2026-11-13-firstTeam-2.json"])
        #expect(try summary(t).snapshotOrder == 2)
        #expect(try read("2026-11-13-firstTeam-2.json", t).order == 2)
        // The readings the trend rests on are as before: one a day.
        let player = try #require(t.model.squad.book.current[.firstTeam]?.first)
        #expect(t.model.fitness.readings[player.id]?.map(\.day) == [today])
    }

    @Test func aSnapshotThatCannotBeWrittenLeavesTheImportDone() throws {
        let t = try TestModel()
        try Data("in the way".utf8).write(to: snapshots(t))
        try t.importFirstTeam()
        try t.importU21()
        try t.importFirstTeam()
        #expect(try summary(t).snapshotOrder == nil)
        #expect(t.model.squad.book.current[.firstTeam]?.isEmpty == false)
        #expect(t.model.squad.book.current[.u21]?.isEmpty == false)
        let notKept = t.model.notices.filter { $0.text.hasPrefix("This refresh could not be kept for the save study (") }
        #expect(notKept.map(\.text) == ["This refresh could not be kept for the save study (the snapshots folder could not be made). "
            + "The import itself went ahead."])
        #expect(try Data(contentsOf: snapshots(t)) == Data("in the way".utf8))
    }

    @Test func aFileThatCannotBeWrittenGivesOneNoticeForTheThreeSquads() throws {
        let t = try TestModel()
        try FileManager.default.createDirectory(at: snapshots(t), withIntermediateDirectories: true)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: snapshots(t).path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: snapshots(t).path) }
        try t.importFirstTeam()
        try t.importU21()
        let notKept = t.model.notices.filter { $0.text.hasPrefix("This refresh could not be kept") }
        #expect(notKept.map(\.text) == ["This refresh could not be kept for the save study (its file could not be written in the "
            + "snapshots folder). The import itself went ahead."])
    }

    @Test func aFailedImportWritesNothing() throws {
        let t = try TestModel()
        t.importSquad(.firstTeam, paste: "not a grid", grids: try Captures.firstTeamGrids)
        guard case .failed = t.model.lastImport else {
            Issue.record("expected a failed import")
            return
        }
        #expect(!FileManager.default.fileExists(atPath: snapshots(t).path))
    }
}
