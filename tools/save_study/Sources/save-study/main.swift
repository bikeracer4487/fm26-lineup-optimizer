// save-study: sets the app's fitness forecast against what happened in the owner's save.
//
//   save-study backfill <squad file> <current|previous> <day> <order> <snapshots dir> [--includes <id>,<id>]
//       Writes the snapshots of an import made before the app kept them, from a copy of the app's squad.json.
//
// Every path lies outside the repository: the snapshots and the study's files are the owner's save.
// A day is written 2030-01-26.
import Foundation
import LineupEngine
import SaveStudy

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(2)
}

func day(_ text: String) -> Day {
    guard let day = Day(iso: text) else { fail("\"\(text)\" is not a day; write it as 2030-01-26.") }
    return day
}

let arguments = Array(CommandLine.arguments.dropFirst())
do {
    switch arguments.first {
    case "backfill":
        var rest = Array(arguments.dropFirst())
        var includes: [FixtureID] = []
        if let flag = rest.firstIndex(of: "--includes") {
            guard flag + 1 < rest.count else { fail("--includes needs the fixtures' ids, with commas between.") }
            includes = rest[flag + 1].split(separator: ",").map { FixtureID(String($0)) }
            rest.removeSubrange(flag...(flag + 1))
        }
        guard rest.count == 5, let order = Int(rest[3]), order >= 1 else {
            fail("usage: save-study backfill <squad file> <current|previous> <day> <order> <snapshots dir> [--includes <id>,<id>]")
        }
        let written = try backfill(squadFile: URL(fileURLWithPath: rest[0]), which: rest[1], day: day(rest[2]), order: order,
                                   includes: includes, into: URL(fileURLWithPath: rest[4]))
        for url in written { print("Wrote \(url.lastPathComponent)") }
    default:
        fail("usage: save-study backfill ... (see the top of Sources/save-study/main.swift)")
    }
} catch let error as StudyError {
    fail(error.description)
} catch {
    fail(error.localizedDescription)
}
