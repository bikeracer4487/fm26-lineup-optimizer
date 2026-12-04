import Foundation
import LineupEngine

/// The training intensity the app's plan is set to, from its `settings.json`: what its forecast uses.
public func loadIntensity(from appDirectory: URL) throws -> TrainingIntensity {
    struct File: Decodable {
        struct Value: Decodable {
            struct Plan: Decodable { var trainingIntensity: TrainingIntensity }
            var plan: Plan
        }
        var value: Value
    }
    guard let data = try? Data(contentsOf: appDirectory.appendingPathComponent("settings.json")) else {
        throw StudyError("settings.json is missing from \(appDirectory.path).")
    }
    do {
        return try JSONDecoder().decode(File.self, from: data).value.plan.trainingIntensity
    } catch {
        throw StudyError("settings.json could not be read: \(plain(error))")
    }
}

/// The band lines in plain words, one band a line.
public func bandsText(_ lines: BandLines) -> String {
    guard !lines.lowestOf.isEmpty else { return "No bands were read, so no player's band or training intensity is known.\n" }
    return Band.allCases.map { band in
        let name = capitalised(words(band))
        guard let line = lines.lowestOf[band] else { return "\(name): no line; it or the band below it was not seen." }
        return "\(name) starts at \(String(format: "%.1f", line * 100))% condition."
    }.joined(separator: "\n") + "\n"
}

/// Each injury in the events with its days and cause, in day order, and the count by cause. No rate is drawn.
public func injuriesText(_ events: [Event]) -> String {
    let injuries = events.filter { $0.kind == .injury }.sorted { ($0.from, $0.name) < ($1.from, $1.name) }
    guard !injuries.isEmpty else { return "No injuries are in events.json.\n" }
    let short = AdvisorText.shortDay
    var lines = injuries.map { injury in
        let days = injury.from == injury.to ? short(injury.from) : "\(short(injury.from)) to \(short(injury.to))"
        let cause: String = switch injury.cause {
        case .training?: "in training"
        case .match?: "in a match"
        case nil: "cause not given"
        }
        return "\(injury.name): \(days), \(cause)."
    }
    func count(_ cause: Event.Cause?) -> Int { injuries.filter { $0.cause == cause }.count }
    lines.append("\(injuries.count) \(injuries.count == 1 ? "injury" : "injuries"): \(count(.training)) in training, \(count(.match)) in a match, "
        + "\(count(nil)) with no cause given. Too few for a rate.")
    return lines.joined(separator: "\n") + "\n"
}
