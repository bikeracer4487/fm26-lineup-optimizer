import Foundation
import LineupEngine

/// The training the owner's rule gives a player by his condition band: none up to fair, normal at good, double at
/// excellent; unknown where his band cannot be told.
public enum IntensityGiven: String, Sendable {
    case none, normal, double, unknown

    public init(_ band: Band?) {
        switch band {
        case .veryPoor?, .poor?, .fair?: self = .none
        case .good?: self = .normal
        case .excellent?: self = .double
        case nil: self = .unknown
        }
    }
}

/// The condition at which each band starts, worked out from the bands the owner read off the game at a snapshot.
/// The lowest band starts at 0; another has a line only when it and the band below it were both seen.
public struct BandLines: Equatable, Sendable {
    public var lowestOf: [Band: Double]

    /// The training the owner's rule gives a condition: double from excellent's line, none below good's, normal between
    /// them. It needs only those two lines, and only the one that decides: a man below good's line trains at nothing
    /// whichever of the lower bands he is in.
    public func intensity(at condition: Double) -> IntensityGiven {
        let good = lowestOf[.good], excellent = lowestOf[.excellent]
        if let excellent, condition >= excellent { return .double }
        if let good, condition < good { return .none }
        if good != nil, excellent != nil { return .normal }
        return .unknown
    }

    /// The band a condition falls in; nil when the line above or below it is not known.
    public func band(at condition: Double) -> Band? {
        let bands = Band.allCases
        guard let index = bands.lastIndex(where: { lowestOf[$0].map { condition >= $0 } ?? false }) else { return nil }
        if index + 1 < bands.count, lowestOf[bands[index + 1]] == nil { return nil }
        return bands[index]
    }
}

/// The lines between the bands: midway between the highest condition seen in a band and the lowest seen in the band
/// above. Two neighbouring bands that overlap are an error naming the two players.
public func bandLines(sheets: [BandSheet], snapshots: [SquadSnapshot], roster: Roster) throws -> BandLines {
    var seen: [Band: [(condition: Double, name: String)]] = [:]
    for sheet in sheets {
        let atOnce = snapshots.filter { $0.day == sheet.day && $0.order == sheet.order }.sorted { squadIndex($0.squad) < squadIndex($1.squad) }
        guard atOnce.contains(where: { $0.squad == sheet.squad }) else {
            throw StudyError("bands.json: there is no snapshot of \(the(sheet.squad)) for refresh \(sheet.order) of \(AdvisorText.shortDay(sheet.day)).")
        }
        for (name, band) in sheet.bands.sorted(by: { $0.key < $1.key }) {
            let id: PlayerID
            do { id = try roster.id(named: name) } catch { throw StudyError("bands.json: \((error as? StudyError)?.description ?? "\(error)")") }
            guard let player = atOnce.lazy.compactMap({ $0.players.first { $0.id == id } }).first else {
                throw StudyError("bands.json: \(name) is in no snapshot for refresh \(sheet.order) of \(AdvisorText.shortDay(sheet.day)).")
            }
            seen[band, default: []].append((player.condition, name))
        }
    }
    var lowestOf: [Band: Double] = sheets.isEmpty ? [:] : [.veryPoor: 0]
    for (lower, upper) in zip(Band.allCases, Band.allCases.dropFirst()) {
        guard let top = seen[lower]?.max(by: { $0.condition < $1.condition }),
              let bottom = seen[upper]?.min(by: { $0.condition < $1.condition }) else { continue }
        guard top.condition < bottom.condition else {
            func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }
            throw StudyError("bands.json: \(top.name) is \(words(lower)) at \(percent(top.condition)) and \(bottom.name) is "
                + "\(words(upper)) at \(percent(bottom.condition)): the bands overlap.")
        }
        lowestOf[upper] = (top.condition + bottom.condition) / 2
    }
    return BandLines(lowestOf: lowestOf)
}

func words(_ band: Band) -> String {
    switch band {
    case .veryPoor: "very poor"
    case .poor: "poor"
    case .fair: "fair"
    case .good: "good"
    case .excellent: "excellent"
    }
}
