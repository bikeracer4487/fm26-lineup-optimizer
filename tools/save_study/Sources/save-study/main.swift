// save-study: sets the app's fitness forecast against what happened in the owner's save.
//
//   save-study backfill <squad file> <current|previous> <day> <order> <snapshots dir> [--includes <id>,<id>]
//       Writes the snapshots of an import made before the app kept them, from a copy of the app's squad.json.
//
//   save-study check <app data dir> <study dir> <from day> <to day>
//       Lists each day's refreshes and names what would spoil the study: a day with no refresh, a date used twice,
//       a match with no refresh after it, a day with no schedule, a name that is no player's. Exits 1 with problems.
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
    case "check":
        guard arguments.count == 5 else { fail("usage: save-study check <app data dir> <study dir> <from day> <to day>") }
        let app = URL(fileURLWithPath: arguments[1])
        let report = check(snapshots: try loadSnapshots(from: app.appendingPathComponent("snapshots")), lineups: try loadLineups(from: app),
                           files: try StudyFiles.load(from: URL(fileURLWithPath: arguments[2])), from: day(arguments[3]), to: day(arguments[4]))
        for line in report.days { print(line) }
        if !report.notes.isEmpty { print("\nMatches:") }
        for line in report.notes { print("- \(line)") }
        print(report.problems.isEmpty ? "\nNo problems." : "\nProblems:")
        for line in report.problems { print("- \(line)") }
        if !report.problems.isEmpty { exit(1) }
    default:
        fail("usage: save-study backfill | check ... (see the top of Sources/save-study/main.swift)")
    }
} catch let error as StudyError {
    fail(error.description)
} catch {
    fail(error.localizedDescription)
}
