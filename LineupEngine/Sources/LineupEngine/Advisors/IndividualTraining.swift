import Foundation

/// One choice in one of the game's three individual training menus, with what it is worth to the player.
public struct TrainingOption: Equatable, Sendable {
    /// The focus's or the role's name as the game's menu has it.
    public let name: String
    /// The attributes the training screen marks for it; a role's key attributes first.
    public let attributes: [Attribute]
    /// In rating points at the slot he is judged at: what he would gain if each of its attributes rose a point and that
    /// many points came off his average trainable attribute.
    public let worth: Double
}

/// What is chosen for a player in the game's three individual training menus: the record the app keeps of a player
/// the owner has set, and what the advice is compared with to tell whether it has changed.
public struct TrainingSetting: Hashable, Codable, Sendable {
    /// The focus's name, or `TrainingCatalog.noFocus`.
    public var focus: String
    /// The position the In Possession role is chosen under in the game's menu.
    public var ipRolePosition: Position
    /// The In Possession role's name; nil for "Playing position", which follows the tactic.
    public var ipRole: String?
    public var oopRole: String

    public init(focus: String, ipRolePosition: Position, ipRole: String?, oopRole: String) {
        self.focus = focus
        self.ipRolePosition = ipRolePosition
        self.ipRole = ipRole
        self.oopRole = oopRole
    }
}

/// Why a player is judged at his slot.
public enum TrainingSlotBasis: Equatable, Sendable {
    /// The position of a retraining he has accepted.
    case retraining
    /// His place in the first, or the second, eleven, which is one of his own slots.
    case firstEleven, secondEleven
    /// The best-rated of his own slots.
    case ownSlot
    /// The tactic has no slot of his own: the slot he rates best at.
    case noOwnSlot
}

/// What to set for one player on the game's individual training screen.
public struct IndividualTrainingAdvice: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let age: Int
    public let squad: Squad
    /// The slot of the tactic he is judged at.
    public let slot: SlotID
    public let basis: TrainingSlotBasis
    /// The slot's In Possession position.
    public let ipPosition: Position
    /// The position whose In Possession roles he is offered: the slot's own, or the position he is learning when the
    /// tactic uses it only out of possession. The game's role menu is set under this position.
    public let ipRolePosition: Position
    public let focus: TrainingOption
    public let ipRole: TrainingOption
    /// The advised In Possession role is set as the game's "Playing position", which trains the role the tactic gives:
    /// only for a goalkeeper whose advised role is the tactic's own.
    public let ipRoleIsTheTactics: Bool
    public let oopRole: TrainingOption
    public let oopRoleIsTheTactics: Bool
    /// Up to `IndividualTraining.attributesNamed` trainable attributes worth more to him than his average, most first.
    public let worthMost: [Attribute]

    /// The advice as it is set in the game's menus.
    public var setting: TrainingSetting {
        TrainingSetting(focus: focus.name, ipRolePosition: ipRolePosition,
                        ipRole: ipRoleIsTheTactics ? nil : ipRole.name, oopRole: oopRole.name)
    }
}

public struct IndividualTrainingReport: Equatable, Sendable {
    /// By squad, then the tactic's slot order, then name.
    public let advice: [IndividualTrainingAdvice]
    /// The names of players who are an option at no slot of the tactic, by name; they have no advice.
    public let withoutSlot: [String]
}

/// Which focus, In Possession role and Out of Possession role to set for each player, on the reading that an option
/// moves growth toward the attributes it marks and away from the rest (`docs/superpowers/specs/
/// 2026-12-02-fm27-individual-training-advice-design.md`). How much any option trains is not measured: the worths order
/// the options and forecast nothing.
public enum IndividualTraining {
    /// How many attributes `worthMost` names at most.
    static let attributesNamed = 4
    /// The game's highest attribute value: an attribute there cannot rise.
    private static let highestAttribute = 20

    /// The advice for every player of `players` the club can train: one out on loan is left out, an injured one kept.
    /// `elevens` are the squad's elevens for `tactic`, and `accepted` the retrainings under way.
    ///
    /// A player is judged at one slot: the best-rated slot at the position of a retraining he has accepted, when the
    /// tactic has that position, in possession before out of possession; else his place in the first eleven, then the second, when it is one of his own slots
    /// (`Depth.isOwnSlot`); else his best-rated own slot; else the slot he rates best at among those he is an option at
    /// (`Depth.isOption`). The earlier slot of the tactic wins a tie.
    ///
    /// What an attribute is worth to him is his rating at that slot with the attribute a point higher, less his rating
    /// now; an attribute at 20 is worth 0. His trainable attributes are those of every focus he is offered and every
    /// role of the slot's two positions, and an option is worth the sum over its attributes of the attribute's worth
    /// less the mean over his trainable attributes. No focus at all is worth 0, and is advised (`TrainingCatalog.noFocus`)
    /// when no focus is worth more. The In Possession roles are those of the slot's In Possession
    /// position, or of the position he is learning when the tactic uses it only out of possession, since the game sets
    /// the trained position through that menu; the tactic's own role is then not among them. The focus worth most is advised, the menu's order breaking a tie;
    /// and of each position's roles the one worth most, the tactic's own winning a tie and then the role's name.
    ///
    /// Throws what `Tactic.assignments` throws, `RatingError.missingAttribute` for a player with no value for a
    /// trainable attribute, and `RatingError` for other missing data.
    ///
    /// `movedOnFrom` holds, for a player, the focuses the owner has said to move on from (the game reports that a
    /// focus is making no difference to him): they are not advised for him, so the next best is, or none.
    public static func report(tactic: Tactic, players: [Player], ownClub: String?, elevens: ElevensReport,
                              accepted: [Retraining], movedOnFrom: [PlayerID: Set<String>] = [:], catalog: RoleCatalog,
                              training: TrainingCatalog, profile: RatingProfile,
                              parameters: EngineParameters) throws -> IndividualTrainingReport {
        let assignments = try tactic.assignments(catalog: catalog)
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        let slotOrder = Dictionary(uniqueKeysWithValues: assignments.enumerated().map { ($0.element.slot, $0.offset) })
        let squadOrder = Dictionary(uniqueKeysWithValues: Squad.allCases.enumerated().map { ($0.element, $0.offset) })
        let learning = Dictionary(accepted.map { ($0.player, $0.position) }, uniquingKeysWith: { first, _ in first })

        var advice: [IndividualTrainingAdvice] = []
        var withoutSlot: [String] = []
        // Sorting by key makes every list independent of input order.
        for player in players.sorted(by: { $0.id.key < $1.id.key }) {
            if case .loanedOut = LoanStatus.of(player, ownClub: ownClub) { continue }
            guard let judged = try slot(for: player, learning: learning[player.id], assignments: assignments,
                                        elevens: elevens, engine: engine, parameters: parameters) else {
                withoutSlot.append(player.name)
                continue
            }
            // A position learned for the out-of-possession half of a slot is still set under the In Possession menu.
            let menu = judged.basis == .retraining ? learning[player.id] ?? judged.assignment.ipPosition
                : judged.assignment.ipPosition
            advice.append(try advise(player, at: judged.assignment, basis: judged.basis, ipRolePosition: menu,
                                     movedOnFrom: movedOnFrom[player.id] ?? [], catalog: catalog, training: training,
                                     engine: engine))
        }
        advice.sort { a, b in
            let left = (squadOrder[a.squad] ?? 0, slotOrder[a.slot] ?? 0), right = (squadOrder[b.squad] ?? 0, slotOrder[b.slot] ?? 0)
            if left != right { return left < right }
            return a.name != b.name ? a.name < b.name : a.player.key < b.player.key
        }
        return IndividualTrainingReport(advice: advice, withoutSlot: withoutSlot.sorted())
    }

    /// The slot a player is judged at and why; nil when he is an option at no slot.
    private static func slot(for player: Player, learning: Position?, assignments: [SlotAssignment],
                             elevens: ElevensReport, engine: RatingEngine, parameters: EngineParameters) throws
        -> (assignment: SlotAssignment, basis: TrainingSlotBasis)? {
        /// The best-rated of `candidates`, the earliest winning a tie.
        func best(_ candidates: [SlotAssignment]) throws -> SlotAssignment? {
            var found: (assignment: SlotAssignment, rating: Double)?
            for candidate in candidates {
                let rating = try engine.rating(for: player, in: candidate).value
                if found.map({ rating > $0.rating }) ?? true { found = (candidate, rating) }
            }
            return found?.assignment
        }

        if let learning,
           let target = try best(assignments.filter { $0.ipPosition == learning })
            ?? best(assignments.filter { $0.oopPosition == learning }) {
            return (target, .retraining)
        }
        let own = try assignments.filter { try Depth.isOwnSlot(player, at: $0, parameters: parameters) }
        for (places, basis) in [(elevens.first, TrainingSlotBasis.firstEleven), (elevens.second, .secondEleven)] {
            if let place = places.first(where: { $0.player == player.id }),
               let assignment = own.first(where: { $0.slot == place.slot }) {
                return (assignment, basis)
            }
        }
        if let assignment = try best(own) { return (assignment, .ownSlot) }
        let options = try assignments.filter { try Depth.isOption(player, at: $0, parameters: parameters) }
        return try best(options).map { ($0, .noOwnSlot) }
    }

    private static func advise(_ player: Player, at assignment: SlotAssignment, basis: TrainingSlotBasis,
                               ipRolePosition: Position, movedOnFrom: Set<String>, catalog: RoleCatalog, training: TrainingCatalog, engine: RatingEngine) throws
        -> IndividualTrainingAdvice {
        let focuses = training.focuses(forGoalkeeper: assignment.ipPosition == .goalkeeper)
        let ipRoles = catalog.roles(phase: .inPossession, at: ipRolePosition)
        // The tactic's own role wins a tie in the slot's own menu.
        let tacticsIPRole = ipRolePosition == assignment.ipPosition ? assignment.ipRole.name : nil
        // Only a goalkeeper is set to "Playing position": he plays one position. The game may count an outfield player
        // at another position than the one meant, and "Playing position" would then train another role (the owner's
        // word of 2 December 2026), so his role is always named.
        let playingPosition = assignment.ipPosition == .goalkeeper ? tacticsIPRole : nil
        let oopRoles = catalog.roles(phase: .outOfPossession, at: assignment.oopPosition)

        var trainable = Set(focuses.flatMap(\.attributes))
        for role in ipRoles + oopRoles { trainable.formUnion(training.marked(for: role)) }
        // Sums depend on order, so every sum over attributes runs in this one.
        let ordered = trainable.sorted { $0.rawValue < $1.rawValue }

        let now = try engine.rating(for: player, in: assignment).value
        var worth: [Attribute: Double] = [:]
        for attribute in ordered {
            guard let value = player.attributes[attribute] else {
                throw RatingError.missingAttribute(player: player.name, attribute: attribute)
            }
            guard value < highestAttribute else {
                worth[attribute] = 0
                continue
            }
            var raised = player
            raised.attributes[attribute] = value + 1
            worth[attribute] = try engine.rating(for: raised, in: assignment).value - now
        }
        let average = ordered.isEmpty ? 0 : ordered.reduce(0.0) { $0 + (worth[$1] ?? 0) } / Double(ordered.count)

        func option(_ name: String, _ attributes: [Attribute]) -> TrainingOption {
            let marked = Set(attributes)
            let total = ordered.reduce(0.0) { marked.contains($1) ? $0 + (worth[$1] ?? 0) - average : $0 }
            return TrainingOption(name: name, attributes: attributes, worth: total)
        }
        /// The option worth most: `preferred` on a tie with it, otherwise the earliest.
        func pick(_ options: [TrainingOption], preferred: String? = nil) -> TrainingOption? {
            guard let top = options.map(\.worth).max() else { return nil }
            return options.first { $0.worth == top && $0.name == preferred } ?? options.first { $0.worth == top }
        }

        // No focus moves nothing, so it is worth 0: a focus is advised only when it is worth more than that.
        let none = TrainingOption(name: TrainingCatalog.noFocus, attributes: [], worth: 0)
        // A focus he has moved on from still counts among his trainable attributes: only the choice leaves it out.
        let offered = focuses.filter { !movedOnFrom.contains($0.name) }
        let focus = pick(offered.map { option($0.name, $0.attributes) }).flatMap { $0.worth > 0 ? $0 : nil } ?? none
        // A tactic's slot has its own role in each phase's list.
        let ipRole = pick(ipRoles.map { option($0.name, training.marked(for: $0)) }, preferred: tacticsIPRole)
            ?? option(assignment.ipRole.name, training.marked(for: assignment.ipRole))
        let oopRole = pick(oopRoles.map { option($0.name, training.marked(for: $0)) }, preferred: assignment.oopRole.name)
            ?? option(assignment.oopRole.name, training.marked(for: assignment.oopRole))

        let worthMost = ordered.filter { (worth[$0] ?? 0) > average }
            .sorted { (worth[$0] ?? 0) != (worth[$1] ?? 0) ? (worth[$0] ?? 0) > (worth[$1] ?? 0) : $0.rawValue < $1.rawValue }
            .prefix(attributesNamed)

        return IndividualTrainingAdvice(
            player: player.id, name: player.name, age: player.age, squad: player.squad, slot: assignment.slot, basis: basis,
            ipPosition: assignment.ipPosition, ipRolePosition: ipRolePosition,
            focus: focus, ipRole: ipRole, ipRoleIsTheTactics: ipRole.name == playingPosition,
            oopRole: oopRole, oopRoleIsTheTactics: oopRole.name == assignment.oopRole.name, worthMost: Array(worthMost))
    }
}
