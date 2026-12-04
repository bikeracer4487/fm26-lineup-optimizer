import Foundation
import LineupEngine

/// What lay between two consecutive readings of a player.
public enum IntervalKind: String, Sendable {
    /// Two readings of one day with a match of his between them.
    case match
    /// Two readings of one day with no match of his between them.
    case sameDay
    /// From a reading taken after his match to the next day's.
    case nightAfter
    /// One night with no match of his.
    case day
    /// One night with a match of his before it, in one gap: a match with no reading at full time.
    case matchAndNight
    /// Two nights or more: a day was not read.
    case severalDays
}

/// One pair of consecutive readings of one player, with what the study's files say of the days between and the
/// engine's forecast of the later reading from the earlier.
public struct IntervalRow: Equatable, Sendable {
    public var player: PlayerID
    public var name: String
    /// The squad whose snapshot held him at the start.
    public var squad: Squad
    public var age: Int
    public var naturalFitness: Int
    public var stamina: Int
    public var injuryProneness: Int
    public var startDay: Day
    public var startOrder: Int
    public var endDay: Day
    public var endOrder: Int
    /// Nights between the two readings.
    public var days: Int
    public var kind: IntervalKind
    /// His minutes in the matches between the two readings, and his position in the last of them.
    public var minutes: Int
    public var position: Position?
    /// Days from his last match to the later reading, and his minutes in it; nil when the files hold no match of his
    /// before it.
    public var endDaysSinceMatch: Int?
    public var endLastMatchMinutes: Int?
    public var startCondition: Double
    public var startSharpness: Double
    public var startJadedness: Int
    public var endCondition: Double
    public var endSharpness: Double
    public var endJadedness: Int
    public var startInjured: Bool
    public var endInjured: Bool
    /// Away at another club at either reading: his figures are not this club's training or matches.
    public var loanedOut: Bool
    /// The kind of a holiday, rest or injury of his that touches the interval.
    public var event: Event.Kind?
    /// His condition band at the start, read from the band lines, and the training the owner's rule gives it.
    public var band: Band?
    public var intensityGiven: IntensityGiven
    /// How many sessions of each group his squad had on the interval's days, the start's included and the end's not;
    /// every group in the schedules has a count.
    public var sessionCounts: [String: Int]
    /// Those days' session names: "+" between a day's sessions, "|" between days.
    public var sessions: String
    /// The forecast as the app plans today: a full match for a starter of a confirmed lineup, days for everyone else.
    public var plan: Forecast
    /// The forecast with every match in the study's files counted; nil when one of them has no position for him.
    public var known: Forecast?
}

/// One row for each pair of consecutive readings of each player, players in key order and each one's readings in day
/// and order. A name in the files that is no player's, or two players', stops it; so does a day with no schedule for
/// his squad, unless `requireSchedules` is false, when the sessions of such a day are left out. A match the files do
/// not hold (a confirmed lineup with no first-team entry, or a squad that looks to have played with none) stops it too,
/// unless `requireMatches` is false: its rows would be read as days with no match.
public func intervals(snapshots: [SquadSnapshot], lineups: [ConfirmedLineup], files: StudyFiles, intensity: TrainingIntensity,
                      parameters: EngineParameters, requireSchedules: Bool = true, requireMatches: Bool = true,
                      ownClub: String? = nil) throws -> [IntervalRow] {
    let roster = Roster(snapshots)
    if let problem = nameProblems(in: files, roster: roster).first { throw StudyError(problem) }
    // Only over the days the snapshots cover: the app's history holds every confirmed lineup of the save.
    let read = snapshots.map(\.day)
    if requireMatches, let first = read.min(), let last = read.max(),
       let problem = unheldMatchProblems(snapshots: snapshots, lineups: lineups, files: files, ownClub: ownClub,
                                         inRange: { $0 >= first && $0 <= last }).first {
        throw StudyError(problem)
    }
    let lines = try bandLines(sheets: files.bands, snapshots: snapshots, roster: roster)

    // Each player's readings: where two squads' snapshots of one day and order hold him, the first squad's.
    var readings: [PlayerID: [Reading]] = [:]
    let ordered = snapshots.sorted { ($0.day, $0.order, squadIndex($0.squad)) < ($1.day, $1.order, squadIndex($1.squad)) }
    for snapshot in ordered {
        for player in snapshot.players {
            if let last = readings[player.id]?.last, last.day == snapshot.day, last.order == snapshot.order { continue }
            readings[player.id, default: []].append(Reading(day: snapshot.day, order: snapshot.order, squad: snapshot.squad, player: player))
        }
    }

    // The starts the app knows: a confirmed lineup's, at the slot's position, played when the first team's match was.
    func lastOrder(of squad: Squad, on day: Day) -> Int {
        snapshots.filter { $0.squad == squad && $0.day == day }.map(\.order).max() ?? 0
    }
    func afterOrder(of match: Match) -> Int {
        match.playedAfterOrder ?? (match.squad == .firstTeam ? 1 : lastOrder(of: match.squad, on: match.day))
    }
    var starts: [PlayerID: [PlayedMatch]] = [:]
    for lineup in lineups {
        let after = files.matches.first { $0.squad == .firstTeam && $0.day == lineup.date }.map(afterOrder) ?? 1
        for (slot, player) in lineup.starters {
            starts[player, default: []].append(PlayedMatch(day: lineup.date, afterOrder: after, minutes: 90, position: slot.position))
        }
    }
    // The appearances the study knows, with the lineup's position for a first-team starter.
    var appearances: [PlayerID: [PlayedMatch]] = [:]
    for match in files.matches {
        for appearance in match.players where appearance.minutes > 0 {
            let player = try roster.id(named: appearance.name)
            let started = match.squad == .firstTeam ? starts[player]?.first { $0.day == match.day }?.position : nil
            appearances[player, default: []].append(PlayedMatch(day: match.day, afterOrder: afterOrder(of: match), minutes: appearance.minutes,
                                                                 position: started ?? appearance.position))
        }
    }
    var events: [PlayerID: [Event]] = [:]
    for event in files.events { events[try roster.id(named: event.name), default: []].append(event) }
    let groups = Set(files.schedules.values.flatMap { $0.values.flatMap { $0.map(\.group) } })

    var rows: [IntervalRow] = []
    for (id, his) in readings.sorted(by: { $0.key.key < $1.key.key }) {
        let played = (appearances[id] ?? []).sorted { ($0.day, $0.afterOrder) < ($1.day, $1.afterOrder) }
        for (start, end) in zip(his, his.dropFirst()) {
            let between = played.filter { $0.isBetween(start, end) }
            let nights = start.day.days(to: end.day)
            let kind: IntervalKind
            switch nights {
            case 0: kind = between.isEmpty ? .sameDay : .match
            case 1:
                if !between.isEmpty {
                    kind = .matchAndNight
                } else if played.contains(where: { $0.day == start.day && $0.isBefore(start.day, start.order) }) {
                    kind = .nightAfter
                } else {
                    kind = .day
                }
            default: kind = .severalDays
            }
            let last = played.last { $0.isBefore(end.day, end.order) }

            // The sessions of his squad's days, the start's included and the end's not.
            var counts = Dictionary(uniqueKeysWithValues: groups.map { ($0, 0) })
            var named: [String] = []
            var day = start.day
            while day < end.day {
                if let sessions = files.schedules[start.squad]?[day] {
                    for session in sessions { counts[session.group, default: 0] += 1 }
                    named.append(sessions.map(\.name).joined(separator: "+"))
                } else if requireSchedules {
                    throw StudyError("schedules.json has no sessions for \(the(start.squad)) on \(AdvisorText.shortDay(day)).")
                }
                day = day.adding(days: 1)
            }

            func attribute(_ attribute: Attribute) throws -> Int {
                guard let value = start.player.attributes[attribute] else {
                    throw StudyError("\(start.player.name) has no \(attribute) in his snapshot of \(AdvisorText.shortDay(start.day)).")
                }
                return value
            }
            let band = lines.band(at: start.player.condition)
            let known: Forecast? = between.contains { $0.position == nil } ? nil
                : try forecast(from: start, to: end, matches: played, knowingEarlierMatches: true, intensity: intensity, parameters: parameters)
            rows.append(IntervalRow(
                player: id, name: start.player.name, squad: start.squad, age: start.player.age,
                naturalFitness: try attribute(.naturalFitness), stamina: try attribute(.stamina),
                injuryProneness: try attribute(.injuryProneness),
                startDay: start.day, startOrder: start.order, endDay: end.day, endOrder: end.order, days: nights, kind: kind,
                minutes: between.reduce(0) { $0 + $1.minutes }, position: between.last?.position,
                endDaysSinceMatch: last.map { $0.day.days(to: end.day) }, endLastMatchMinutes: last?.minutes,
                startCondition: start.player.condition, startSharpness: start.player.sharpness, startJadedness: start.player.jadedness,
                endCondition: end.player.condition, endSharpness: end.player.sharpness, endJadedness: end.player.jadedness,
                startInjured: start.player.isInjured, endInjured: end.player.isInjured,
                loanedOut: isOutOnLoan(start.player, ownClub: ownClub) || isOutOnLoan(end.player, ownClub: ownClub),
                event: (events[id] ?? []).sorted { $0.from < $1.from }.first { $0.from <= end.day && $0.to >= start.day }?.kind,
                band: band, intensityGiven: lines.intensity(at: start.player.condition), sessionCounts: counts,
                sessions: named.joined(separator: "|"),
                plan: try forecast(from: start, to: end, matches: starts[id] ?? [], knowingEarlierMatches: false, intensity: intensity,
                                   parameters: parameters),
                known: known))
        }
    }
    return rows
}
