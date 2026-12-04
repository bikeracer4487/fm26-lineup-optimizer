import Foundation
import LineupEngine

/// Every player the snapshots hold, so that a name written in one of the study's files can be matched to him. Names
/// are compared as the engine compares them: accents, case and spacing set aside.
public struct Roster: Sendable {
    private var names: [PlayerID: String] = [:]
    private var byName: [String: Set<PlayerID>] = [:]

    public init(_ snapshots: [SquadSnapshot]) {
        for snapshot in snapshots {
            for player in snapshot.players {
                names[player.id] = player.name
                byName[PlayerID.normalise(player.name), default: []].insert(player.id)
            }
        }
    }

    /// The player a file names: by his key when the text is one, else by his name. No such player, or two of the name,
    /// is an error that says which.
    public func id(named name: String) throws -> PlayerID {
        let asKey = PlayerID(key: name)
        if names[asKey] != nil { return asKey }
        let matches = byName[PlayerID.normalise(name)] ?? []
        if matches.count == 1, let only = matches.first { return only }
        if matches.isEmpty { throw StudyError("no player in the snapshots is named \"\(name)\".") }
        let example = matches.map(\.key).sorted()[0]
        throw StudyError("\(matches.count) players in the snapshots are named \"\(name)\"; write his key, such as \(example), in place of the name.")
    }

    public func name(of id: PlayerID) -> String? { names[id] }
}

/// The problems with the names in the study's files, each once, in the order matches, bands, events.
func nameProblems(in files: StudyFiles, roster: Roster) -> [String] {
    var problems: [String] = []
    func look(_ names: [String], in file: String) {
        var seen: Set<String> = []
        for name in names where seen.insert(name).inserted {
            do { _ = try roster.id(named: name) } catch { problems.append("\(file): \((error as? StudyError)?.description ?? "\(error)")") }
        }
    }
    look(files.matches.flatMap { $0.players.map(\.name) }, in: "matches.json")
    look(files.bands.flatMap { $0.bands.keys.sorted() }, in: "bands.json")
    look(files.events.map(\.name), in: "events.json")
    return problems
}

/// "the first team", "the U21s", "the U18s".
func the(_ squad: Squad) -> String {
    switch squad {
    case .firstTeam: "the first team"
    case .u21: "the U21s"
    case .u18: "the U18s"
    }
}

/// "A", "A and B", "A, B and C".
func list(_ items: [String]) -> String {
    guard items.count > 1 else { return items.first ?? "" }
    return items.dropLast().joined(separator: ", ") + " and " + items[items.count - 1]
}
