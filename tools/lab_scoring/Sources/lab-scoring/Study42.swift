import Foundation
import LineupEngine

// Study 42 (a man's fit to his role): the lab drew, at each outfield slot, the roles of both phases and the man (another
// squad member's whole record copied in a third of the time). This rates every configuration with the app's standard
// profile and writes what `fit42.py` needs to set the rating, and the familiarity cost in particular, against the
// results:
//
//   rows.f32     one row a configuration, 32-bit floats: the match, xPts, then for each outfield slot 1 to 10 the
//                position score and the role score of each phase, the rating before the familiarity cost, the same with
//                every attribute one lower, the whole rating, the man's position rating in each phase, and the
//                in-possession weight.
//   header.json  the profile's shares and, for each configuration, each slot's two positions and two roles.

struct Roles42: Decodable {
    struct Man: Decodable {
        let number: Int
        let attributes: [String: Double]; let personality: [String: Double]; let ratings: [String: Int]
        let age: Int; let current_ability: Int
    }
    struct Slot: Decodable { let place: Int; let ip_position: String; let oop_position: String }
    struct Match: Decodable { let match: Int; let players: [Man]; let slots: [Slot] }
    let matches: [Match]
}

@MainActor func player42(_ man: Roles42.Man, lowered: Int = 0) -> Player {
    var attributes: [Attribute: Int] = [:]
    for (name, value) in man.attributes {
        guard let attribute = labAttribute[name] else { fatalError("unknown attribute \(name)") }
        let whole = Int(value.rounded())
        attributes[attribute] = attribute == .leftFoot || attribute == .rightFoot ? whole : max(1, whole - lowered)
    }
    for (name, value) in man.personality {
        guard let attribute = labAttribute[name.prefix(1).uppercased() + name.dropFirst()] else { fatalError("unknown personality \(name)") }
        attributes[attribute] = max(1, Int(value.rounded()) - lowered)
    }
    // The lab's file has no Controversy; no profile weighs it.
    if attributes[.controversy] == nil { attributes[.controversy] = 10 }
    var familiarity: [Position: Int] = [:]
    for (name, rating) in man.ratings { familiarity[labPosition[name]!] = rating }
    return Player(id: PlayerID(key: "n\(man.number)"), name: "n\(man.number)", squad: .firstTeam, age: man.age, positionsText: "",
                  currentAbility: man.current_ability, potentialAbility: man.current_ability, attributes: attributes,
                  familiarity: familiarity, condition: 1, sharpness: 1, jadedness: 0, isInjured: false, isBanned: false,
                  club: nil, loanedTo: nil, contractType: .fullTime, monthsLeft: nil, wagePerWeek: 0, askingPrice: nil,
                  nationalities: [], extras: [:])
}

@MainActor func runStudy42(lab: String, out: String) throws {
    let input = try JSONDecoder().decode(Roles42.self, from: Data(contentsOf: URL(fileURLWithPath: lab + "/roles_input.json")))
    let engine = RatingEngine(profile: standard, parameters: parameters, configuration: .fm27)
    struct Prepared { let men: [Int: (full: Player, lowered: Player)]; let slots: [Int: (ip: Position, oop: Position)] }
    var prepared: [Int: Prepared] = [:]
    for match in input.matches {
        var men: [Int: (full: Player, lowered: Player)] = [:]
        for man in match.players { men[man.number] = (player42(man), player42(man, lowered: 1)) }
        var slots: [Int: (ip: Position, oop: Position)] = [:]
        for slot in match.slots { slots[slot.place] = (labPosition[slot.ip_position]!, labPosition[slot.oop_position]!) }
        prepared[match.match] = Prepared(men: men, slots: slots)
    }
    let perSlot = 10
    var floats: [Float] = []
    var configurations: [[String: Any]] = []
    var assignments: [String: SlotAssignment] = [:]
    let text = try String(contentsOf: URL(fileURLWithPath: lab + "/configs.jsonl"), encoding: .utf8)
    for line in text.split(separator: "\n") {
        guard let c = try JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any] else { continue }
        let k = c["match"] as! Int, p = prepared[k]!
        let places = c["places"] as! [[String: Any]]
        var row: [Float] = [Float(k), Float((c["xPts"] as! NSNumber).doubleValue)]
        var roles: [[String]] = []
        for place in 1...10 {
            let entry = places[place]
            let man = entry["man"] as! Int, ipName = entry["ip_role"] as! String, oopName = entry["oop_role"] as! String
            let (ip, oop) = p.slots[place]!
            let key = "\(ip.rawValue)|\(oop.rawValue)|\(ipName)|\(oopName)"
            let assignment: SlotAssignment
            if let found = assignments[key] { assignment = found } else {
                assignment = SlotAssignment(
                    slot: SlotID.allCases.first { $0.position == ip }!, ipPosition: ip, ipRole: try role(ipName, .inPossession, ip),
                    oopSlot: SlotID.allCases.first { $0.position == oop }!, oopPosition: oop, oopRole: try role(oopName, .outOfPossession, oop))
                assignments[key] = assignment
            }
            let (full, lowered) = p.men[man]!
            let r = try engine.rating(for: full, in: assignment), l = try engine.rating(for: lowered, in: assignment)
            let w = r.ipWeight
            row += [Float(r.inPossession.positionScore), Float(r.outOfPossession.positionScore),
                    Float(r.inPossession.roleScore), Float(r.outOfPossession.roleScore),
                    Float(2 * (w * r.inPossession.base + (1 - w) * r.outOfPossession.base)),
                    Float(2 * (w * l.inPossession.base + (1 - w) * l.outOfPossession.base)),
                    Float(r.value), Float(r.inPossession.familiarity), Float(r.outOfPossession.familiarity), Float(w)]
            roles.append([ip.rawValue, oop.rawValue, ipName, oopName])
        }
        floats += row
        configurations.append(["roles": roles])
    }
    try FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
    try floats.withUnsafeBufferPointer { try Data(buffer: $0).write(to: URL(fileURLWithPath: out + "/rows.f32")) }
    let header: [String: Any] = [
        "rows": configurations.count, "perSlot": perSlot, "configurations": configurations,
        "positionShare": standard.positionShare.value, "roleShare": standard.roleShare.value,
        "familiarityCostPerPoint": parameters.familiarityCost.value.perPoint,
        "familiarityCostHeldAt": parameters.familiarityCost.value.heldAt, "fallbacks": fallbacks.sorted(),
    ]
    try JSONSerialization.data(withJSONObject: header, options: [.sortedKeys]).write(to: URL(fileURLWithPath: out + "/header.json"))
    print("wrote \(configurations.count) rows; role fallbacks: \(fallbacks.sorted())")
}
