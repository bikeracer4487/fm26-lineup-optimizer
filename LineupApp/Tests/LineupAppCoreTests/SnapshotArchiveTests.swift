import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

@Suite struct SnapshotArchiveTests {
    private let day = Day(year: 2030, month: 1, day: 26)!
    private let clock = Date(timeIntervalSince1970: 1_800_000_000)

    /// A new folder for one test's snapshots, not yet made; its parent is removed by `clean`.
    private func folder() -> (parent: URL, snapshots: URL) {
        let parent = FileManager.default.temporaryDirectory.appendingPathComponent("snapshot-archive-tests-\(UUID().uuidString)")
        return (parent, parent.appendingPathComponent("snapshots"))
    }

    private func players() throws -> [Player] {
        try Importer.importPlayers(clipboard: Captures.firstTeam, fmrteConfig: Captures.firstTeamGrids, squad: .firstTeam).players
    }

    private func read(_ url: URL) throws -> SquadSnapshot {
        try SquadSnapshot.decoder().decode(SquadSnapshot.self, from: Data(contentsOf: url))
    }

    @Test func theFirstOfADayIsOrderOne() throws {
        let (parent, snapshots) = folder()
        defer { try? FileManager.default.removeItem(at: parent) }
        let players = try players()
        let order = try SnapshotArchive(directory: snapshots)
            .keep(squad: .firstTeam, day: day, includes: [FixtureID("f")], players: players, takenAt: clock)
        #expect(order == 1)
        let kept = try read(snapshots.appendingPathComponent("2030-01-26-firstTeam-1.json"))
        #expect(kept == SquadSnapshot(squad: .firstTeam, day: day, order: 1, takenAt: clock, includes: [FixtureID("f")], players: players))
    }

    @Test func aSecondOnTheDayIsOrderTwoAndTheFirstIsUntouched() throws {
        let (parent, snapshots) = folder()
        defer { try? FileManager.default.removeItem(at: parent) }
        let archive = SnapshotArchive(directory: snapshots)
        let players = try players()
        _ = try archive.keep(squad: .firstTeam, day: day, includes: [], players: players, takenAt: clock)
        let first = try Data(contentsOf: snapshots.appendingPathComponent("2030-01-26-firstTeam-1.json"))
        let order = try archive.keep(squad: .firstTeam, day: day, includes: [], players: Array(players.prefix(3)),
                                     takenAt: clock.addingTimeInterval(7_200))
        #expect(order == 2)
        #expect(try Data(contentsOf: snapshots.appendingPathComponent("2030-01-26-firstTeam-1.json")) == first)
        #expect(try read(snapshots.appendingPathComponent("2030-01-26-firstTeam-2.json")).players.count == 3)
    }

    @Test func eachSquadAndEachDayCountsItsOwn() throws {
        let (parent, snapshots) = folder()
        defer { try? FileManager.default.removeItem(at: parent) }
        let archive = SnapshotArchive(directory: snapshots)
        _ = try archive.keep(squad: .firstTeam, day: day, includes: [], players: [], takenAt: clock)
        _ = try archive.keep(squad: .firstTeam, day: day, includes: [], players: [], takenAt: clock)
        #expect(try archive.keep(squad: .u21, day: day, includes: [], players: [], takenAt: clock) == 1)
        #expect(try archive.keep(squad: .firstTeam, day: day.adding(days: 1), includes: [], players: [], takenAt: clock) == 1)
    }

    @Test func orderGoesOnFromTheFilesThere() throws {
        let (parent, snapshots) = folder()
        defer { try? FileManager.default.removeItem(at: parent) }
        try FileManager.default.createDirectory(at: snapshots, withIntermediateDirectories: true)
        for name in ["2030-01-26-firstTeam-1.json", "2030-01-26-firstTeam-3.json", "2030-01-27-firstTeam-9.json"] {
            try Data("{}".utf8).write(to: snapshots.appendingPathComponent(name))
        }
        #expect(try SnapshotArchive(directory: snapshots).keep(squad: .firstTeam, day: day, includes: [], players: [], takenAt: clock) == 4)
    }

    @Test func strayFilesAreIgnored() throws {
        let (parent, snapshots) = folder()
        defer { try? FileManager.default.removeItem(at: parent) }
        try FileManager.default.createDirectory(at: snapshots, withIntermediateDirectories: true)
        for name in [".DS_Store", "notes.txt", "2030-01-26-firstTeam-x.json", "2030-01-26-firstTeam-.json",
                     "2030-01-26-firstTeam-2.json.tmp", "2030-01-26-firstTeam-12.txt"] {
            try Data("x".utf8).write(to: snapshots.appendingPathComponent(name))
        }
        #expect(try SnapshotArchive(directory: snapshots).keep(squad: .firstTeam, day: day, includes: [], players: [], takenAt: clock) == 1)
    }

    @Test func aFolderThatCannotBeMadeThrows() throws {
        let (parent, snapshots) = folder()
        defer { try? FileManager.default.removeItem(at: parent) }
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        try Data("in the way".utf8).write(to: snapshots)
        #expect(throws: SnapshotArchive.Failure.folder) {
            try SnapshotArchive(directory: snapshots).keep(squad: .firstTeam, day: day, includes: [], players: [], takenAt: clock)
        }
        #expect(try Data(contentsOf: snapshots) == Data("in the way".utf8))
    }

    @Test func aFileThatCannotBeWrittenThrowsAndNamesNoFile() throws {
        let (parent, snapshots) = folder()
        try FileManager.default.createDirectory(at: snapshots, withIntermediateDirectories: true)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: snapshots.path)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: snapshots.path)
            try? FileManager.default.removeItem(at: parent)
        }
        #expect(throws: SnapshotArchive.Failure.file) {
            try SnapshotArchive(directory: snapshots).keep(squad: .firstTeam, day: day, includes: [], players: [], takenAt: clock)
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: snapshots.path).isEmpty)
        #expect(SnapshotArchive.Failure.folder.description == "the snapshots folder could not be made")
        #expect(SnapshotArchive.Failure.file.description == "its file could not be written in the snapshots folder")
    }

    @Test func theNoticeSaysTheImportWentAhead() {
        #expect(SnapshotArchive.notKept("the disk is full")
            == "This refresh could not be kept for the save study (the disk is full). The import itself went ahead.")
    }
}
