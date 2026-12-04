// save-study: sets the app's fitness forecast against what happened in the owner's save.
//
//   save-study backfill <squad file> <current|previous> <day> <order> <snapshots dir> [--includes <id>,<id>]
//       Writes the snapshots of an import made before the app kept them, from a copy of the app's squad.json.
//
//   save-study check <app data dir> <study dir> <from day> <to day>
//       Lists each day's refreshes and names what would spoil the study: a day with no refresh, a date used twice,
//       a match with no refresh after it, a day with no schedule, a name that is no player's. Exits 1 with problems.
//
//   save-study intervals <app data dir> <study dir> <out dir> [--no-schedules] [--allow-missing-matches]
//       Pairs each player's consecutive readings and writes intervals.csv (one row a pair, with the engine's forecast of
//       the later reading beside what happened), bands.txt and injuries.txt. A day with no schedule stops it unless
//       --no-schedules is given, when such a day's sessions are left out. A match the files do not hold stops it unless
//       --allow-missing-matches is given: its rows are then read as days with no match, which no fit should use.
//       Then: python3 fit.py <out dir>.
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
                           files: try StudyFiles.load(from: URL(fileURLWithPath: arguments[2])), from: day(arguments[3]), to: day(arguments[4]),
                           ownClub: try loadClub(from: app))
        for line in report.days { print(line) }
        if !report.notes.isEmpty { print("\nMatches:") }
        for line in report.notes { print("- \(line)") }
        print(report.problems.isEmpty ? "\nNo problems." : "\nProblems:")
        for line in report.problems { print("- \(line)") }
        if !report.problems.isEmpty { exit(1) }
    case "intervals":
        var rest = Array(arguments.dropFirst())
        let withoutSchedules = rest.contains("--no-schedules"), withoutMatches = rest.contains("--allow-missing-matches")
        rest.removeAll { $0 == "--no-schedules" || $0 == "--allow-missing-matches" }
        guard rest.count == 3 else {
            fail("usage: save-study intervals <app data dir> <study dir> <out dir> [--no-schedules] [--allow-missing-matches]")
        }
        let app = URL(fileURLWithPath: rest[0]), out = URL(fileURLWithPath: rest[2])
        let snapshots = try loadSnapshots(from: app.appendingPathComponent("snapshots"))
        let files = try StudyFiles.load(from: URL(fileURLWithPath: rest[1]))
        let rows = try intervals(snapshots: snapshots, lineups: try loadLineups(from: app), files: files,
                                 intensity: try loadIntensity(from: app), parameters: .fm27, requireSchedules: !withoutSchedules,
                                 requireMatches: !withoutMatches, ownClub: try loadClub(from: app))
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        try Data(csv(rows).utf8).write(to: out.appendingPathComponent("intervals.csv"))
        try Data(bandsText(try bandLines(sheets: files.bands, snapshots: snapshots, roster: Roster(snapshots))).utf8)
            .write(to: out.appendingPathComponent("bands.txt"))
        try Data(injuriesText(files.events).utf8).write(to: out.appendingPathComponent("injuries.txt"))
        print("Wrote \(rows.count) rows to intervals.csv, with bands.txt and injuries.txt, in \(out.path)")
    default:
        fail("usage: save-study backfill | check | intervals ... (see the top of Sources/save-study/main.swift)")
    }
} catch let error as StudyError {
    fail(error.description)
} catch {
    fail(error.localizedDescription)
}
