import Foundation
import Testing
import LineupEngine
@testable import SaveStudy

@Suite struct BackfillTests {
    private let day = Made.day(26)

    private func read(_ url: URL) throws -> SquadSnapshot {
        try SquadSnapshot.decoder().decode(SquadSnapshot.self, from: Data(contentsOf: url))
    }

    @Test func itWritesOneSnapshotForEachSquadHeld() throws {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = [Made.player(1), Made.player(2)], youth = [Made.player(3, squad: .u21)]
        let file = try Made.squadFile(current: [.firstTeam: first, .u21: youth], previous: [.firstTeam: [Made.player(4)]], in: folder)
        let snapshots = folder.appendingPathComponent("snapshots")
        let written = try backfill(squadFile: file, which: "current", day: day, order: 2, includes: [FixtureID("f")], into: snapshots)
        #expect(written.map(\.lastPathComponent) == ["2030-01-26-firstTeam-2.json", "2030-01-26-u21-2.json"])
        let kept = try read(written[0])
        #expect(kept.squad == .firstTeam && kept.day == day && kept.order == 2)
        #expect(kept.includes == [FixtureID("f")])
        #expect(kept.players == first)
        #expect(try read(written[1]).players == youth)
    }

    @Test func previousReadsTheImportBefore() throws {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = try Made.squadFile(current: [.firstTeam: [Made.player(1)]], previous: [.firstTeam: [Made.player(4)]], in: folder)
        let written = try backfill(squadFile: file, which: "previous", day: day, order: 1, includes: [],
                                   into: folder.appendingPathComponent("snapshots"))
        #expect(try read(written[0]).players == [Made.player(4)])
    }

    @Test func itTakesTheFilesTimeAsTheClockTime() throws {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = try Made.squadFile(current: [.firstTeam: [Made.player(1)]], previous: [:], in: folder)
        try FileManager.default.setAttributes([.modificationDate: Made.clock], ofItemAtPath: file.path)
        let written = try backfill(squadFile: file, which: "current", day: day, order: 1, includes: [],
                                   into: folder.appendingPathComponent("snapshots"))
        #expect(try read(written[0]).takenAt == Made.clock)
    }

    @Test func itRefusesToOverwriteAndThenWritesNothing() throws {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let snapshots = folder.appendingPathComponent("snapshots")
        let file = try Made.squadFile(current: [.firstTeam: [Made.player(1)], .u21: [Made.player(3, squad: .u21)]], previous: [:], in: folder)
        // Only the U21s' is already there.
        try FileManager.default.createDirectory(at: snapshots, withIntermediateDirectories: true)
        try Made.write("kept", "2030-01-26-u21-1.json", in: snapshots)
        #expect(throws: StudyError.self) {
            try backfill(squadFile: file, which: "current", day: day, order: 1, includes: [], into: snapshots)
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: snapshots.path) == ["2030-01-26-u21-1.json"])
        #expect(try String(contentsOf: snapshots.appendingPathComponent("2030-01-26-u21-1.json"), encoding: .utf8) == "kept")
    }

    @Test func whichMustBeCurrentOrPrevious() throws {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = try Made.squadFile(current: [.firstTeam: [Made.player(1)]], previous: [:], in: folder)
        #expect(throws: StudyError("\"latest\" is not one of current and previous.")) {
            try backfill(squadFile: file, which: "latest", day: day, order: 1, includes: [], into: folder.appendingPathComponent("snapshots"))
        }
    }

    @Test func anImportThatHoldsNoSquadIsAnError() throws {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = try Made.squadFile(current: [:], previous: [:], in: folder)
        #expect(throws: StudyError.self) {
            try backfill(squadFile: file, which: "previous", day: day, order: 1, includes: [], into: folder.appendingPathComponent("snapshots"))
        }
    }
}

@Suite struct SnapshotsTests {
    @Test func theyComeInDayThenOrderThenSquad() throws {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let all = [
            Made.snapshot(.u18, day: Made.day(27), [Made.player(5, squad: .u18)]),
            Made.snapshot(.firstTeam, day: Made.day(26), order: 2, [Made.player(1)]),
            Made.snapshot(.u21, day: Made.day(26), order: 1, [Made.player(3, squad: .u21)]),
            Made.snapshot(.firstTeam, day: Made.day(26), order: 1, [Made.player(1)]),
        ]
        for snapshot in all {
            try SquadSnapshot.encoder().encode(snapshot).write(to: folder.appendingPathComponent(
                SquadSnapshot.fileName(day: snapshot.day, squad: snapshot.squad, order: snapshot.order)))
        }
        try Made.write("x", ".DS_Store", in: folder)
        try Made.write("x", ".half.tmp", in: folder)
        #expect(try loadSnapshots(from: folder) == [all[3], all[2], all[1], all[0]])
    }

    @Test func aFileThatCannotBeReadIsNamed() throws {
        let folder = try Made.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        try Made.write("{}", "2030-01-26-firstTeam-1.json", in: folder)
        #expect {
            try loadSnapshots(from: folder)
        } throws: { error in
            (error as? StudyError)?.description.contains("2030-01-26-firstTeam-1.json") == true
        }
    }

    @Test func aFolderThatIsNotThereIsNamed() {
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent("save-study-none-\(UUID().uuidString)")
        #expect(throws: StudyError.self) { try loadSnapshots(from: missing) }
    }
}
