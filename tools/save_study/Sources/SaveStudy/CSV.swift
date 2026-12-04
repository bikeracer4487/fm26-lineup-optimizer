import Foundation
import LineupEngine

/// The rows as comma-separated text with a heading line: condition and sharpness as 0 to 1 to four places, a forecast's
/// jadedness to one, and one `sessions_<group>` column for each group, in name order.
public func csv(_ rows: [IntervalRow]) -> String {
    let groups = Set(rows.flatMap(\.sessionCounts.keys)).sorted()
    func field(_ text: String) -> String {
        guard text.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" }) else { return text }
        return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
    func share(_ value: Double?) -> String { value.map { String(format: "%.4f", $0) } ?? "" }
    func whole(_ value: Int?) -> String { value.map(String.init) ?? "" }
    var lines = [(["player", "name", "squad", "age", "naturalFitness", "stamina", "injuryProneness", "startDay", "startOrder", "endDay",
                   "endOrder", "days", "kind", "minutes", "position", "endDaysSinceMatch", "endLastMatchMinutes", "startCondition",
                   "startSharpness", "startJadedness", "endCondition", "endSharpness", "endJadedness", "startInjured", "endInjured", "loanedOut", "event",
                   "band", "intensityGiven"]
        + groups.map { "sessions_" + $0.replacingOccurrences(of: " ", with: "_") }
        + ["sessions", "planCondition", "planSharpness", "planJadedness", "knownCondition", "knownSharpness", "knownJadedness"])
        .joined(separator: ",")]
    for row in rows {
        var fields: [String] = [
            row.player.key, row.name, row.squad.rawValue, String(row.age), String(row.naturalFitness), String(row.stamina),
            String(row.injuryProneness), row.startDay.iso, String(row.startOrder), row.endDay.iso, String(row.endOrder), String(row.days),
            row.kind.rawValue, String(row.minutes), row.position?.rawValue ?? "", whole(row.endDaysSinceMatch), whole(row.endLastMatchMinutes),
            share(row.startCondition), share(row.startSharpness), String(row.startJadedness),
            share(row.endCondition), share(row.endSharpness), String(row.endJadedness),
            String(row.startInjured), String(row.endInjured), String(row.loanedOut), row.event?.rawValue ?? "", row.band?.rawValue ?? "", row.intensityGiven.rawValue,
        ]
        fields += groups.map { String(row.sessionCounts[$0] ?? 0) }
        fields += [row.sessions, share(row.plan.condition), share(row.plan.sharpness), String(format: "%.1f", row.plan.jadedness),
                   share(row.known?.condition), share(row.known?.sharpness), row.known.map { String(format: "%.1f", $0.jadedness) } ?? ""]
        lines.append(fields.map(field).joined(separator: ","))
    }
    return lines.joined(separator: "\n") + "\n"
}
