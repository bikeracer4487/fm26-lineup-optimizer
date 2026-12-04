import Foundation
import LineupEngine

/// Keeps each import of a squad whole, one file for each under one folder, so that what the days between matches do
/// to a player can be measured later (`tools/save_study`). The app only ever adds a file here: it never reads, thins or
/// deletes one, so the folder costs nothing at launch.
struct SnapshotArchive: Sendable {
    /// The snapshots folder itself, made when the first snapshot is kept.
    let directory: URL

    init(directory: URL) {
        self.directory = directory
    }

    /// Why a snapshot was not kept, in words for the notice: no file's name, since the file is written under a random
    /// one first and three squads' imports must give one notice.
    enum Failure: Error, Equatable, CustomStringConvertible {
        case folder, file

        var description: String {
            switch self {
            case .folder: "the snapshots folder could not be made"
            case .file: "its file could not be written in the snapshots folder"
            }
        }
    }

    /// Writes the squad as the next snapshot of its day and returns its order: one more than the highest order among
    /// the files already named for that day and squad, so a second import on a day is a second file and a file is
    /// never written over. Other files in the folder are ignored.
    func keep(squad: Squad, day: Day, includes: [FixtureID], players: [Player], takenAt: Date) throws -> Int {
        let fileManager = FileManager.default
        guard (try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)) != nil,
              let names = try? fileManager.contentsOfDirectory(atPath: directory.path) else { throw Failure.folder }
        let start = "\(day.iso)-\(squad.rawValue)-"
        let end = ".json"
        let orders = names.compactMap { name -> Int? in
            guard name.hasPrefix(start), name.hasSuffix(end), name.count > start.count + end.count else { return nil }
            let digits = name.dropFirst(start.count).dropLast(end.count)
            return digits.allSatisfy(\.isASCII) && digits.allSatisfy(\.isNumber) ? Int(digits) : nil
        }
        let order = (orders.max() ?? 0) + 1
        let snapshot = SquadSnapshot(squad: squad, day: day, order: order, takenAt: takenAt, includes: includes, players: players)
        guard let data = try? SquadSnapshot.encoder().encode(snapshot) else { throw Failure.file }
        // Written beside its place and moved there, so a file under a snapshot's name is always whole; the move
        // refuses a name that is taken.
        let temporary = directory.appendingPathComponent(".\(UUID().uuidString).tmp")
        do {
            try data.write(to: temporary)
            try fileManager.moveItem(at: temporary, to: directory.appendingPathComponent(
                SquadSnapshot.fileName(day: day, squad: squad, order: order)))
        } catch {
            try? fileManager.removeItem(at: temporary)
            throw Failure.file
        }
        return order
    }

    /// The notice for a snapshot that could not be written. The import is not undone for it.
    static func notKept(_ reason: String) -> String {
        "This refresh could not be kept for the save study (\(reason)). The import itself went ahead."
    }
}
