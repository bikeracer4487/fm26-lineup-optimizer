import Foundation
import LineupEngine

/// The confirmed lineups in the app's `history.json`, which is `{"version", "value": [{"lineup": ...}]}`.
public func loadLineups(from appDirectory: URL) throws -> [ConfirmedLineup] {
    struct File: Decodable {
        struct Record: Decodable { var lineup: ConfirmedLineup }
        var value: [Record]
    }
    guard let data = try? Data(contentsOf: appDirectory.appendingPathComponent("history.json")) else {
        throw StudyError("history.json is missing from \(appDirectory.path).")
    }
    do {
        return try JSONDecoder().decode(File.self, from: data).value.map(\.lineup)
    } catch {
        throw StudyError("history.json could not be read: \(plain(error))")
    }
}

/// What `check` found: a line for each day, what the matches' condition falls show, and each gap or oddity as a sentence.
public struct CheckReport: Equatable, Sendable {
    public var days: [String]
    public var notes: [String]
    public var problems: [String]
}

/// How many players of a squad must lose `playedConditionFall` between two refreshes for it to look like a match.
let playedPlayers = 5
let playedConditionFall = 0.10

/// Looks over the days from `from` to `to` for what would spoil the study: a day with no refresh, a date used twice, a
/// match with no refresh after it, a refresh out of the clock's order, a day with no schedule, a match the files do not
/// hold, and a name that is no one's or two players'.
public func check(snapshots: [SquadSnapshot], lineups: [ConfirmedLineup], files: StudyFiles, from: Day, to: Day,
                  ownClub: String? = nil) -> CheckReport {
    let short = AdvisorText.shortDay
    var range: [Day] = []
    var day = from
    while day <= to { range.append(day); day = day.adding(days: 1) }
    let inRange = { (day: Day) in day >= from && day <= to }
    let bySquad = Dictionary(grouping: snapshots, by: \.squad)
    func taken(_ squad: Squad, on day: Day) -> [SquadSnapshot] {
        (bySquad[squad] ?? []).filter { $0.day == day }.sorted { $0.order < $1.order }
    }
    let lineupDays = Set(lineups.map(\.date))
    let firstTeamMatchDays = Set(files.matches.filter { $0.squad == .firstTeam }.map(\.day))

    var days: [String] = []
    var problems: [String] = []

    // 1. A day with no refresh of a squad.
    for day in range {
        let counts = Squad.allCases.map { ($0, taken($0, on: day).count) }
        days.append("\(short(day)): first team \(counts[0].1), U21s \(counts[1].1), U18s \(counts[2].1)")
        let none = counts.filter { $0.1 == 0 }.map(\.0)
        if none.count == Squad.allCases.count {
            problems.append("\(short(day)) has no refresh.")
        } else if !none.isEmpty {
            problems.append("\(short(day)) has no refresh of \(list(none.map(the))).")
        }
    }
    // 2. A date used once too often: twice with no first-team match, three times with one.
    for day in range {
        let counts = Squad.allCases.map { ($0, taken($0, on: day).count) }
        if !lineupDays.contains(day) && !firstTeamMatchDays.contains(day) {
            let twice = counts.filter { $0.1 > 1 }
            if let most = twice.map(\.1).max() {
                problems.append("\(short(day)) has \(most) refreshes of \(list(twice.map { the($0.0) })) and no first-team match: "
                    + "the date may not have been moved on.")
            }
        } else {
            let thrice = counts.filter { $0.1 > 2 }
            if let most = thrice.map(\.1).max() {
                problems.append("\(short(day)) has \(most) refreshes of \(list(thrice.map { the($0.0) })) on a match day: the third "
                    + "may be the next morning's, with the date not moved on.")
            }
        }
        // The order of a day's refreshes is counted for each squad, and a match is placed by it for all of them.
        let made = counts.filter { $0.1 > 0 }
        if Set(made.map(\.1)).count > 1 {
            let each = Squad.allCases.map { squad in "\(squad == .firstTeam ? "first team" : squad == .u21 ? "U21s" : "U18s") \(taken(squad, on: day).count)" }
            problems.append("\(short(day)): the squads were not refreshed the same number of times (\(each.joined(separator: ", "))), "
                + "so the order of the day's refreshes does not line up between them.")
        }
    }
    // 3. A confirmed match with no refresh that includes it, or with none before it.
    for lineup in lineups.sorted(by: { $0.date < $1.date }) where inRange(lineup.date) {
        let ofDay = taken(.firstTeam, on: lineup.date)
        if !ofDay.contains(where: { $0.includes.contains(lineup.fixture) }) {
            problems.append("\(short(lineup.date)): no refresh of the first team includes the confirmed lineup, so none was made at "
                + "full time or the lineup was confirmed after it.")
        }
        let after = files.matches.first { $0.squad == .firstTeam && $0.day == lineup.date }?.playedAfterOrder ?? 1
        if let early = ofDay.first(where: { $0.order <= after && $0.includes.contains(lineup.fixture) }) {
            problems.append("\(short(lineup.date)): the first team's refresh \(early.order) already includes the confirmed lineup, so none "
                + "was made before the match; matches.json takes the match as played after refresh \(after).")
        }
    }
    for match in files.matches.sorted(by: { ($0.day, squadIndex($0.squad)) < ($1.day, squadIndex($1.squad)) }) where inRange(match.day) {
        if match.squad == .firstTeam && !lineupDays.contains(match.day) {
            problems.append("matches.json has a first-team match on \(short(match.day)), and the app has no confirmed lineup dated that day.")
        }
        if !match.players.contains(where: { $0.minutes > 0 }) {
            problems.append("matches.json: \(the(match.squad))'s match on \(short(match.day)) has no player with minutes.")
        }
    }
    // 4. A refresh taken before the one before it.
    for squad in Squad.allCases {
        let ordered = (bySquad[squad] ?? []).sorted { ($0.day, $0.order) < ($1.day, $1.order) }
        for (earlier, later) in zip(ordered, ordered.dropFirst()) where later.takenAt < earlier.takenAt && inRange(later.day) {
            problems.append("\(capitalised(the(squad)))'s refresh \(later.order) of \(short(later.day)) was taken before its refresh "
                + "\(earlier.order) of \(short(earlier.day)) by the Mac's clock: the date may have been moved back.")
        }
    }
    // 5. Days with no schedule.
    for squad in Squad.allCases {
        let missing = range.filter { files.schedules[squad]?[$0] == nil }
        guard let first = missing.first, let last = missing.last else { continue }
        let start = "schedules.json has no sessions for \(the(squad)) on "
        problems.append(missing.count == 1 ? "\(start)1 day: \(short(first))." : "\(start)\(missing.count) days, from \(short(first)) to \(short(last)).")
    }
    // 6 and 7. A match the files do not hold.
    problems += unheldMatchProblems(snapshots: snapshots, lineups: lineups, files: files, ownClub: ownClub, inRange: inRange)
    // 8. Names.
    let roster = Roster(snapshots)
    problems += nameProblems(in: files, roster: roster)

    return CheckReport(days: days, notes: matchNotes(snapshots: snapshots, files: files, roster: roster, inRange: inRange), problems: problems)
}

/// The matches the files do not hold: a confirmed lineup with no first-team match of its day in `matches.json`, and a
/// squad of which `playedPlayers` or more lost `playedConditionFall` of condition between two refreshes with no match of
/// its own then. Players out on loan are not counted: they play for their loan clubs. `intervals` stops on these:
/// without the match, its rows would be read as days with no match.
func unheldMatchProblems(snapshots: [SquadSnapshot], lineups: [ConfirmedLineup], files: StudyFiles, ownClub: String?,
                         inRange: (Day) -> Bool) -> [String] {
    let short = AdvisorText.shortDay
    var problems: [String] = []
    let firstTeamMatchDays = Set(files.matches.filter { $0.squad == .firstTeam }.map(\.day))
    for date in Set(lineups.map(\.date)).sorted() where inRange(date) && !firstTeamMatchDays.contains(date) {
        problems.append("matches.json has no first-team match on \(short(date)), where the app has a confirmed lineup.")
    }
    let bySquad = Dictionary(grouping: snapshots, by: \.squad)
    for squad in Squad.allCases {
        let ordered = (bySquad[squad] ?? []).sorted { ($0.day, $0.order) < ($1.day, $1.order) }
        for (earlier, later) in zip(ordered, ordered.dropFirst()) where inRange(earlier.day) && inRange(later.day) {
            let before = Dictionary(earlier.players.map { ($0.id, $0.condition) }, uniquingKeysWith: { first, _ in first })
            let tired = later.players.filter { player in
                !isOutOnLoan(player, ownClub: ownClub) && (before[player.id].map { $0 - player.condition >= playedConditionFall - 1e-9 } ?? false)
            }
            let hasMatch = files.matches.contains { $0.squad == squad && $0.day >= earlier.day && $0.day <= later.day }
            guard tired.count >= playedPlayers, !hasMatch else { continue }
            let between = earlier.day == later.day
                ? "refresh \(earlier.order) and refresh \(later.order) of \(short(later.day))"
                : "refresh \(earlier.order) of \(short(earlier.day)) and refresh \(later.order) of \(short(later.day))"
            problems.append("\(capitalised(the(squad))) look to have played between \(between) (\(tired.count) players lost "
                + "\(Int((playedConditionFall * 100).rounded())) points of condition or more) and matches.json has no match of theirs then.")
        }
    }
    return problems
}

/// For each match on a day its squad was refreshed twice or more: the median change in its players' condition across
/// each of the day's gaps and the night after, which shows between which refreshes it was played.
private func matchNotes(snapshots: [SquadSnapshot], files: StudyFiles, roster: Roster, inRange: (Day) -> Bool) -> [String] {
    var notes: [String] = []
    for match in files.matches.sorted(by: { ($0.day, squadIndex($0.squad)) < ($1.day, squadIndex($1.squad)) }) where inRange(match.day) {
        let ofDay = snapshots.filter { $0.squad == match.squad && $0.day == match.day }.sorted { $0.order < $1.order }
        guard ofDay.count >= 2 else { continue }
        let players = Set(match.players.filter { $0.minutes > 0 }.compactMap { try? roster.id(named: $0.name) })
        guard !players.isEmpty else { continue }
        // His condition wherever he was held at that day and order, whichever squad's snapshot holds him.
        func condition(_ id: PlayerID, day: Day, order: Int) -> Double? {
            snapshots.filter { $0.day == day && $0.order == order }.sorted { squadIndex($0.squad) < squadIndex($1.squad) }
                .lazy.compactMap { $0.players.first { $0.id == id }?.condition }.first
        }
        func change(from: (Day, Int), to: (Day, Int)) -> String? {
            let changes = players.compactMap { id -> Double? in
                guard let a = condition(id, day: from.0, order: from.1), let b = condition(id, day: to.0, order: to.1) else { return nil }
                return (b - a) * 100
            }.sorted()
            guard !changes.isEmpty else { return nil }
            let median = changes.count % 2 == 1 ? changes[changes.count / 2] : (changes[changes.count / 2 - 1] + changes[changes.count / 2]) / 2
            let rounded = Int(median.rounded())
            return rounded > 0 ? "+\(rounded)" : "\(rounded)"
        }
        var parts: [String] = []
        for (earlier, later) in zip(ofDay, ofDay.dropFirst()) {
            if let moved = change(from: (match.day, earlier.order), to: (match.day, later.order)) {
                parts.append("by \(moved)\(parts.isEmpty ? " points" : "") from refresh \(earlier.order) to refresh \(later.order)")
            }
        }
        let next = match.day.adding(days: 1)
        if let last = ofDay.last, let moved = change(from: (match.day, last.order), to: (next, 1)) {
            parts.append("by \(moved)\(parts.isEmpty ? " points" : "") from refresh \(last.order) to the next day's first")
        }
        guard !parts.isEmpty else { continue }
        let who = match.squad == .firstTeam ? "First team" : capitalised(the(match.squad)).replacingOccurrences(of: "The ", with: "")
        notes.append("\(who) against \(match.opponent) on \(AdvisorText.shortDay(match.day)): its players' median condition changed "
            + list(parts) + ".")
    }
    return notes
}

func capitalised(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }
