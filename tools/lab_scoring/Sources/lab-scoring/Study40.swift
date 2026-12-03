import Foundation
import LineupEngine

// Study 40 (attribute values in the saved tactic): rates every configuration the lab replayed with the app's standard
// profile, each starter with his saved attributes plus the configuration's changes, and writes what `fit40.py`,
// `cells40.py` and `worth40.py` need to set the rating against the results and to try other weights:
//
//   rows.f32     one row a configuration, 32-bit floats: the match, xPts, xGF, xGA, GF, GA, the goalkeeper's change in
//                rating, then for each outfield slot 1 to 10 the change in every weighed attribute on the profile's
//                scale, the same in levels, the change in the foot's curve value, in the role score of each phase, in
//                the position score of each phase, and in the whole rating.
//   header.json  the weighed attributes in the rows' order, the profile's position weights, foot weights and shares,
//                and each match's slots with the saved starter's rating as it is and with every attribute one lower.

struct Squads40: Decodable {
    struct Man: Decodable {
        let number: Int; let starts: Bool; let slot: Int?
        let attributes: [String: Double]; let personality: [String: Double]; let ratings: [String: Int]
        let weaker_foot: String; let age: Int; let current_ability: Int
    }
    struct Match: Decodable { let match: Int; let slots: [Squads.Slot]; let players: [Man] }
    let matches: [Match]
}

@MainActor func baseAttributes40(_ man: Squads40.Man) -> [Attribute: Int] {
    var attributes: [Attribute: Int] = [:]
    for (name, value) in man.attributes {
        guard let attribute = labAttribute[name] else { fatalError("unknown attribute \(name)") }
        attributes[attribute] = Int(value.rounded())
    }
    for (name, value) in man.personality {
        guard let attribute = labAttribute[name.prefix(1).uppercased() + name.dropFirst()] else { fatalError("unknown personality \(name)") }
        attributes[attribute] = Int(value.rounded())
    }
    // The lab's file has no Controversy; no profile weighs it.
    if attributes[.controversy] == nil { attributes[.controversy] = 10 }
    return attributes
}

@MainActor func player40(_ man: Squads40.Man, _ attributes: [Attribute: Int]) -> Player {
    var familiarity: [Position: Int] = [:]
    for (name, rating) in man.ratings { familiarity[labPosition[name]!] = rating }
    return Player(id: PlayerID(key: "n\(man.number)"), name: "n\(man.number)", squad: .firstTeam, age: man.age, positionsText: "",
                  currentAbility: man.current_ability, potentialAbility: man.current_ability, attributes: attributes,
                  familiarity: familiarity, condition: 1, sharpness: 1, jadedness: 0, isInjured: false, isBanned: false,
                  club: nil, loanedTo: nil, contractType: .fullTime, monthsLeft: nil, wagePerWeek: 0, askingPrice: nil,
                  nationalities: [], extras: [:])
}

@MainActor func runStudy40(lab: String, out: String) throws {
    let squads = try JSONDecoder().decode(Squads40.self, from: Data(contentsOf: URL(fileURLWithPath: lab + "/squads.json")))
    let engine = RatingEngine(profile: standard, parameters: parameters, configuration: .fm27)

    // The base attributes the standard profile weighs at an outfield position, in a fixed order.
    let weighed: [Attribute] = Array(Set(standard.tables.positionWeights.filter { $0.key != .goalkeeper }.flatMap { $0.value.keys }))
        .sorted { $0.rawValue < $1.rawValue }
    let perSlot = 2 * weighed.count + 6

    struct Prepared {
        let men: [Int: Squads40.Man]          // by slot place
        let base: [Int: [Attribute: Int]]
        let assignments: [Int: SlotAssignment]
        let baseline: [Int: SlotRating]
    }
    var prepared: [Int: Prepared] = [:]
    var matchesOut: [[String: Any]] = []
    for match in squads.matches {
        var assignments: [Int: SlotAssignment] = [:], men: [Int: Squads40.Man] = [:], base: [Int: [Attribute: Int]] = [:]
        var baseline: [Int: SlotRating] = [:]
        var slotsOut: [[String: Any]] = []
        for man in match.players { guard man.starts, let s = man.slot else { continue }; men[s] = man; base[s] = baseAttributes40(man) }
        for slot in match.slots {
            let ip = labPosition[slot.in_possession.position]!, oop = labPosition[slot.out_of_possession.position]!
            let a = SlotAssignment(
                slot: SlotID.allCases.first { $0.position == ip }!, ipPosition: ip,
                ipRole: try role(slot.in_possession.role, .inPossession, ip),
                oopSlot: SlotID.allCases.first { $0.position == oop }!, oopPosition: oop,
                oopRole: try role(slot.out_of_possession.role, .outOfPossession, oop))
            assignments[slot.place] = a
            let man = men[slot.place]!
            let r = try engine.rating(for: player40(man, base[slot.place]!), in: a)
            baseline[slot.place] = r
            var lowered = base[slot.place]!
            for (k, v) in lowered where k != .leftFoot && k != .rightFoot { lowered[k] = max(1, v - 1) }
            let low = try engine.rating(for: player40(man, lowered), in: a)
            slotsOut.append([
                "place": slot.place, "group": slot.group, "ip": ip.rawValue, "oop": oop.rawValue, "ipWeight": r.ipWeight,
                "value": r.value, "lowered": low.value,
            ])
        }
        prepared[match.match] = Prepared(men: men, base: base, assignments: assignments, baseline: baseline)
        matchesOut.append(["match": match.match, "slots": slotsOut])
    }

    var positionWeights: [String: [String: Double]] = [:]
    for (position, table) in standard.tables.positionWeights {
        positionWeights[position.rawValue] = Dictionary(uniqueKeysWithValues: table.map { ($0.key.rawValue, $0.value) })
    }
    var footWeights: [String: Double] = [:]
    for (position, weight) in standard.weakerFootWeights { footWeights[position.rawValue] = weight }

    let text = try String(contentsOf: URL(fileURLWithPath: lab + "/configs.jsonl"), encoding: .utf8)
    var floats: [Float] = []
    var count = 0
    for line in text.split(separator: "\n") {
        guard let c = try JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any] else { continue }
        let k = c["match"] as! Int, p = prepared[k]!
        let changes = c["changes"] as! [String: [String: Any]]
        func num(_ key: String) -> Float { Float((c[key] as! NSNumber).doubleValue) }
        var row: [Float] = [Float(k), num("xPts"), num("xGF"), num("xGA"), num("GF"), num("GA")]
        var gk: Float = 0
        var slotRows: [Float] = []
        for place in 0...10 {
            let man = p.men[place]!
            var attributes = p.base[place]!
            // The lab's changes are in levels and already held within 1 to 20; the weaker foot's is on his weaker foot.
            for (name, raw) in changes[String(place)] ?? [:] {
                let delta = (raw as! NSNumber).intValue
                if name == "WeakerFoot" {
                    let foot: Attribute = man.weaker_foot == "left" ? .leftFoot : .rightFoot
                    attributes[foot] = min(20, max(1, attributes[foot]! + delta)); continue
                }
                guard let attribute = labAttribute[name] else { fatalError("unknown change \(name)") }
                attributes[attribute] = min(20, max(1, attributes[attribute]! + delta))
            }
            let r = try engine.rating(for: player40(man, attributes), in: p.assignments[place]!), b = p.baseline[place]!
            if place == 0 { gk = Float(r.value - b.value); continue }
            let old = p.base[place]!
            for a in weighed { slotRows.append(Float(standard.scaled(attributes[a]!, for: a) - standard.scaled(old[a]!, for: a))) }
            for a in weighed { slotRows.append(Float(attributes[a]! - old[a]!)) }
            let weaker = { (t: [Attribute: Int]) in Double(min(t[.leftFoot]!, t[.rightFoot]!)) }
            slotRows.append(Float(curveValue(standard.weakerFootCurve, at: weaker(attributes)) - curveValue(standard.weakerFootCurve, at: weaker(old))))
            slotRows.append(Float(r.inPossession.roleScore - b.inPossession.roleScore))
            slotRows.append(Float(r.outOfPossession.roleScore - b.outOfPossession.roleScore))
            slotRows.append(Float(r.inPossession.positionScore - b.inPossession.positionScore))
            slotRows.append(Float(r.outOfPossession.positionScore - b.outOfPossession.positionScore))
            slotRows.append(Float(r.value - b.value))
        }
        row.append(gk); row += slotRows
        floats += row
        count += 1
    }
    try FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
    try floats.withUnsafeBufferPointer { try Data(buffer: $0).write(to: URL(fileURLWithPath: out + "/rows.f32")) }
    let header: [String: Any] = [
        "weighed": weighed.map(\.rawValue), "perSlot": perSlot, "rowLength": 7 + 10 * perSlot, "rows": count,
        "positionShare": standard.positionShare.value, "roleShare": standard.roleShare.value,
        "positionWeights": positionWeights, "footWeights": footWeights,
        "fallbacks": fallbacks.sorted(), "matches": matchesOut,
    ]
    try JSONSerialization.data(withJSONObject: header, options: [.sortedKeys]).write(to: URL(fileURLWithPath: out + "/header.json"))
    print("wrote \(count) rows; role fallbacks: \(fallbacks.sorted())")
}
