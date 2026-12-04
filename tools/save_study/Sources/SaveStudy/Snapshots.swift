import Foundation
import LineupEngine

/// Every snapshot in the app's `snapshots` folder, by day, then order, then squad (first team, U21s, U18s). A file
/// whose name does not end `.json` or starts with a full stop is not a snapshot and is passed over; one that is named
/// as a snapshot and cannot be read is an error naming it.
public func loadSnapshots(from directory: URL) throws -> [SquadSnapshot] {
    guard let names = try? FileManager.default.contentsOfDirectory(atPath: directory.path) else {
        throw StudyError("There is no snapshots folder at \(directory.path).")
    }
    let decoder = SquadSnapshot.decoder()
    var snapshots: [SquadSnapshot] = []
    for name in names.sorted() where name.hasSuffix(".json") && !name.hasPrefix(".") {
        do {
            snapshots.append(try decoder.decode(SquadSnapshot.self, from: Data(contentsOf: directory.appendingPathComponent(name))))
        } catch {
            throw StudyError("\(name) could not be read as a snapshot: \(plain(error))")
        }
    }
    return snapshots.sorted { inOrder($0, $1) }
}

func squadIndex(_ squad: Squad) -> Int { Squad.allCases.firstIndex(of: squad) ?? 0 }

private func inOrder(_ a: SquadSnapshot, _ b: SquadSnapshot) -> Bool {
    (a.day, a.order, squadIndex(a.squad)) < (b.day, b.order, squadIndex(b.squad))
}
