import Foundation
import LineupEngine

// Sets the app's rating against a FM27 Match Lab study. Two studies, two commands.
//
// Study 38 (any squad member in any slot): rates every player of the lab's squads in every slot of his match with the
// app's rating profiles, and writes the pieces (the position score at each position, the role score at each slot, the
// weaker foot's curve value, the slot rating as it is and with every attribute one lower), so that `fit.py` can
// rebuild the rating of any configuration the lab replayed and set it against the result. `study38` may be left out.
//
//     swift run -q lab-scoring [study38] <the lab's runs/study38-any-slot/squads.json> <pieces.json, outside the repository>
//
// Study 40 (attribute values in the saved tactic): see `Study40.swift`. Read its output with `fit40.py`, `cells40.py`
// and `worth40.py`.
//
//     swift run -c release -q lab-scoring study40 <the lab's runs/study40-tactic-values> <an output folder outside the repository>
//
// Study 42 (a man's fit to his role, men and roles drawn): see `Study42.swift`. Read its output with `fit42.py`.
//
//     swift run -c release -q lab-scoring study42 <the lab's runs/study42-role-fit> <an output folder outside the repository>
//
// The lab's files hold its saves' players and are private to the lab: nothing read here is written into this
// repository, and the output goes where the second argument says.

struct Squads: Decodable {
    struct PhaseSlot: Decodable { let position: String; let role: String }
    struct Slot: Decodable {
        let place: Int; let group: String
        let in_possession: PhaseSlot; let out_of_possession: PhaseSlot
    }
    struct Man: Decodable {
        let number: Int; let starts: Bool; let slot: Int?
        let attributes: [String: Double]; let ratings: [String: Int]
        let age: Int; let current_ability: Int
    }
    struct Match: Decodable { let match: Int; let slots: [Slot]; let players: [Man] }
    let matches: [Match]
}

let labPosition: [String: Position] = [
    "GK": .goalkeeper, "DL": .defenderLeft, "DC": .defenderCentral, "DCL": .defenderCentral, "DCR": .defenderCentral,
    "DR": .defenderRight, "WBL": .wingBackLeft, "WBR": .wingBackRight, "DM": .defensiveMidfielder,
    "DMC": .defensiveMidfielder, "DML": .defensiveMidfielder, "DMR": .defensiveMidfielder,
    "ML": .midfielderLeft, "MC": .midfielderCentral, "MCL": .midfielderCentral, "MCR": .midfielderCentral,
    "MR": .midfielderRight, "AML": .attackingMidLeft, "AMC": .attackingMidCentral, "AMCL": .attackingMidCentral,
    "AMCR": .attackingMidCentral, "AMR": .attackingMidRight, "ST": .striker, "STL": .striker, "STR": .striker, "STC": .striker,
]
let labAttribute: [String: Attribute] = [
    "Crossing": .crossing, "Dribbling": .dribbling, "Finishing": .finishing, "Heading": .heading, "LongShots": .longShots,
    "Marking": .marking, "OffTheBall": .offTheBall, "Passing": .passing, "PenaltyTaking": .penaltyTaking,
    "Tackling": .tackling, "Vision": .vision, "Handling": .handling, "AerialReach": .aerialReach,
    "CommandOfArea": .commandOfArea, "Communication": .communication, "Kicking": .kicking, "Throwing": .throwing,
    "Anticipation": .anticipation, "Decisions": .decisions, "OneOnOnes": .oneOnOnes, "Positioning": .positioning,
    "Reflexes": .reflexes, "FirstTouch": .firstTouch, "Technique": .technique, "LeftFoot": .leftFoot,
    "RightFoot": .rightFoot, "Flair": .flair, "Corners": .corners, "Teamwork": .teamwork, "WorkRate": .workRate,
    "LongThrows": .longThrows, "Eccentricity": .eccentricity, "RushingOut": .rushingOutTendency,
    "TendencyToPunch": .punchingTendency, "Acceleration": .acceleration, "FreeKickTaking": .freeKickTaking,
    "Strength": .strength, "Stamina": .stamina, "Pace": .pace, "JumpingReach": .jumpingReach, "Leadership": .leadership,
    "Dirtiness": .dirtiness, "Balance": .balance, "Bravery": .bravery, "Consistency": .consistency,
    "Aggression": .aggression, "Agility": .agility, "ImportantMatches": .importantMatches,
    "InjuryProneness": .injuryProneness, "Versatility": .versatility, "NaturalFitness": .naturalFitness,
    "Determination": .determination, "Composure": .composure, "Concentration": .concentration,
    // Study 40's files name the personality attributes too.
    "Adaptability": .adaptability, "Ambition": .ambition, "Loyalty": .loyalty, "Pressure": .pressure,
    "Professionalism": .professionalism, "Sportsmanship": .sportsmanship, "Temperament": .temperament,
    "Controversy": .controversy,
]
/// The lab's file has no personality attributes; the standard profile weighs Pressure. Everyone gets 10.
let absent: [Attribute] = [.adaptability, .ambition, .controversy, .loyalty, .pressure, .professionalism, .sportsmanship, .temperament]

func curveValue(_ curve: [CurvePoint], at x: Double) -> Double {
    let points = curve.sorted { $0.x < $1.x }
    guard let first = points.first, let last = points.last else { return 1 }
    if x <= first.x { return first.factor }
    if x >= last.x { return last.factor }
    for (low, high) in zip(points, points.dropFirst()) where x <= high.x {
        return low.factor + (high.factor - low.factor) * (x - low.x) / (high.x - low.x)
    }
    return last.factor
}

var arguments = CommandLine.arguments
let catalog = try RoleCatalog.fm27()
let parameters = EngineParameters.fm27
let standard = try RatingProfile.standard(), carried = try RatingProfile.carriedOver()
let profiles: [(String, RatingProfile)] = [("std", standard), ("carried", carried)]
var fallbacks = Set<String>()

if arguments.count == 4, arguments[1] == "study40" {
    try runStudy40(lab: arguments[2], out: arguments[3])
    exit(0)
}
if arguments.count == 4, arguments[1] == "study42" {
    try runStudy42(lab: arguments[2], out: arguments[3])
    exit(0)
}
if arguments.count == 4, arguments[1] == "study38" { arguments.remove(at: 1) }
guard arguments.count == 3 else {
    print("usage: lab-scoring [study38] <squads.json> <pieces.json>   or   lab-scoring study40|study42 <the lab's run folder> <output folder>")
    exit(2)
}
let squads = try JSONDecoder().decode(Squads.self, from: Data(contentsOf: URL(fileURLWithPath: arguments[1])))

@MainActor func role(_ name: String, _ phase: Phase, _ position: Position) throws -> Role {
    let fixed = name.replacingOccurrences(of: "Box-to-Box", with: "Box-To-Box")
    if let found = try? catalog.role(named: fixed, phase: phase, at: position) { return found }
    if let found = catalog.allRoles.first(where: { $0.name == fixed && $0.phase == phase }) {
        fallbacks.insert("\(name) \(phase.rawValue) at \(position.rawValue): taken from another position"); return found
    }
    if let found = catalog.allRoles.first(where: { $0.name == fixed }) {
        fallbacks.insert("\(name) \(phase.rawValue) at \(position.rawValue): taken from the other phase"); return found
    }
    throw CatalogError.unknownRole(name: name, phase: phase, position: position)
}

@MainActor func player(_ man: Squads.Man, lowered: Int = 0) -> Player {
    var attributes: [Attribute: Int] = [:]
    for (name, value) in man.attributes {
        guard let attribute = labAttribute[name] else { fatalError("unknown attribute \(name)") }
        let whole = Int(value.rounded())
        attributes[attribute] = attribute == .leftFoot || attribute == .rightFoot ? whole : max(1, whole - lowered)
    }
    for attribute in absent { attributes[attribute] = max(1, 10 - lowered) }
    var familiarity: [Position: Int] = [:]
    for (name, rating) in man.ratings { familiarity[labPosition[name]!] = rating }
    return Player(id: PlayerID(key: "n\(man.number)"), name: "n\(man.number)", squad: .firstTeam, age: man.age, positionsText: "",
                  currentAbility: man.current_ability, potentialAbility: man.current_ability, attributes: attributes,
                  familiarity: familiarity, condition: 1, sharpness: 1, jadedness: 0, isInjured: false, isBanned: false,
                  club: nil, loanedTo: nil, contractType: .fullTime, monthsLeft: nil, wagePerWeek: 0, askingPrice: nil,
                  nationalities: [], extras: [:])
}

let outfield = Position.allCases.filter { $0 != .goalkeeper }
var matchesOut: [[String: Any]] = []
for match in squads.matches {
    var assignments: [Int: SlotAssignment] = [:]
    var slotsOut: [[String: Any]] = []
    for slot in match.slots {
        let ip = labPosition[slot.in_possession.position]!, oop = labPosition[slot.out_of_possession.position]!
        let assignment = SlotAssignment(
            slot: SlotID.allCases.first { $0.position == ip }!, ipPosition: ip,
            ipRole: try role(slot.in_possession.role, .inPossession, ip),
            oopSlot: SlotID.allCases.first { $0.position == oop }!, oopPosition: oop,
            oopRole: try role(slot.out_of_possession.role, .outOfPossession, oop))
        assignments[slot.place] = assignment
        slotsOut.append([
            "place": slot.place, "group": slot.group, "ip": ip.rawValue, "oop": oop.rawValue,
            "ipWeight": oop.isDefensive ? parameters.defensivePhaseWeightIP.value : parameters.otherPhaseWeightIP.value,
        ])
    }
    var playersOut: [[String: Any]] = []
    for man in match.players {
        let p = player(man), lower = player(man, lowered: 1)
        var out: [String: Any] = ["number": man.number]
        let weaker = Double(min(p.attributes[.leftFoot]!, p.attributes[.rightFoot]!))
        out["footCurve"] = curveValue(standard.weakerFootCurve, at: weaker)
        var scaled: [String: Double] = [:]
        for (attribute, value) in p.attributes { scaled[attribute.rawValue] = standard.scaled(value, for: attribute) }
        out["scaled"] = scaled
        for (label, profile) in profiles {
            let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
            var pos: [String: Double] = [:], roles: [String: [Double]] = [:], values: [String: [Double]] = [:]
            for position in outfield {
                let any = catalog.roles(phase: .inPossession, at: position).first!
                let anyOut = catalog.roles(phase: .outOfPossession, at: position).first!
                let slotID = SlotID.allCases.first { $0.position == position }!
                let rating = try engine.rating(for: p, in: SlotAssignment(slot: slotID, ipPosition: position, ipRole: any,
                                                                         oopSlot: slotID, oopPosition: position, oopRole: anyOut))
                pos[position.rawValue] = rating.inPossession.positionScore
            }
            for slot in match.slots where slot.group != "GK" {
                let rating = try engine.rating(for: p, in: assignments[slot.place]!)
                let lowered = try engine.rating(for: lower, in: assignments[slot.place]!)
                roles[String(slot.place)] = [rating.inPossession.roleScore, rating.outOfPossession.roleScore]
                // The whole rating as the app gives it, and with every attribute one lower (familiarity included in both).
                values[String(slot.place)] = [rating.value, lowered.value, rating.inPossession.base, rating.outOfPossession.base,
                                              lowered.inPossession.base, lowered.outOfPossession.base]
            }
            out[label] = ["pos": pos, "role": roles, "value": values]
        }
        playersOut.append(out)
    }
    matchesOut.append(["match": match.match, "slots": slotsOut, "players": playersOut])
}

var footWeights: [String: Double] = [:]
for (position, weight) in standard.weakerFootWeights { footWeights[position.rawValue] = weight }
var positionWeights: [String: [String: Double]] = [:]
for (position, table) in standard.tables.positionWeights {
    positionWeights[position.rawValue] = Dictionary(uniqueKeysWithValues: table.map { ($0.key.rawValue, $0.value) })
}
let result: [String: Any] = [
    "positionShare": standard.positionShare.value, "roleShare": standard.roleShare.value,
    "carriedPositionShare": carried.positionShare.value, "carriedRoleShare": carried.roleShare.value,
    "carriedConsensusShare": carried.consensusShare.value,
    "footWeights": footWeights, "positionWeights": positionWeights,
    "familiaritySteps": parameters.familiaritySteps.value.map { [Double($0.minimum), $0.factor] },
    "fallbacks": fallbacks.sorted(), "matches": matchesOut,
]
try JSONSerialization.data(withJSONObject: result, options: [.sortedKeys]).write(to: URL(fileURLWithPath: arguments[2]))
print("wrote \(arguments[2]); role fallbacks: \(fallbacks.sorted())")
