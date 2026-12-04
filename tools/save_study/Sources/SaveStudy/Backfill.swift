import Foundation
import LineupEngine

/// Writes the snapshots the app did not: one for each squad held in the app's squad file as its `current` or
/// `previous` import, dated `day` with `order`, stamped with the file's own time. For an import made before the app
/// kept snapshots. If any of the snapshots is already there, nothing is written.
@discardableResult
public func backfill(squadFile: URL, which: String, day: Day, order: Int, includes: [FixtureID], into snapshots: URL) throws -> [URL] {
    struct File: Decodable {
        struct Value: Decodable {
            struct Book: Decodable { var current: [Squad: [Player]]; var previous: [Squad: [Player]] }
            var book: Book
        }
        var value: Value
    }
    guard which == "current" || which == "previous" else { throw StudyError("\"\(which)\" is not one of current and previous.") }
    let name = squadFile.lastPathComponent
    guard let data = try? Data(contentsOf: squadFile) else { throw StudyError("\(name) is missing from \(squadFile.deletingLastPathComponent().path).") }
    let book: File.Value.Book
    do {
        book = try JSONDecoder().decode(File.self, from: data).value.book
    } catch {
        throw StudyError("\(name) could not be read: \(plain(error))")
    }
    let held = (which == "current" ? book.current : book.previous).filter { !$0.value.isEmpty }
    guard !held.isEmpty else { throw StudyError("\(name) holds no squad as its \(which) import.") }
    let attributes = try FileManager.default.attributesOfItem(atPath: squadFile.path)
    guard let takenAt = attributes[.modificationDate] as? Date else { throw StudyError("\(name) has no time of its own to stamp the snapshots with.") }

    let squads = held.keys.sorted { squadIndex($0) < squadIndex($1) }
    let targets = squads.map { snapshots.appendingPathComponent(SquadSnapshot.fileName(day: day, squad: $0, order: order)) }
    for target in targets where FileManager.default.fileExists(atPath: target.path) {
        throw StudyError("\(target.lastPathComponent) is already there; nothing was written.")
    }
    try FileManager.default.createDirectory(at: snapshots, withIntermediateDirectories: true)
    for (squad, target) in zip(squads, targets) {
        let snapshot = SquadSnapshot(squad: squad, day: day, order: order, takenAt: takenAt, includes: includes, players: held[squad] ?? [])
        try SquadSnapshot.encoder().encode(snapshot).write(to: target, options: .withoutOverwriting)
    }
    return targets
}
