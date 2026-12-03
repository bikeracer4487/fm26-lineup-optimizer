import Foundation

/// One column of the retraining table: the slots of the tactic that share their positions and roles in both phases.
public struct RetrainingColumn: Equatable, Sendable {
    /// In the tactic's slot order; more than one when two slots are the same to play.
    public let slots: [SlotID]
    public let ipPosition: Position
    public let ipRole: String
    public let oopPosition: Position
    public let oopRole: String

    public init(slots: [SlotID], ipPosition: Position, ipRole: String, oopPosition: Position, oopRole: String) {
        self.slots = slots
        self.ipPosition = ipPosition
        self.ipRole = ipRole
        self.oopPosition = oopPosition
        self.oopRole = oopRole
    }
}

/// One player at one column: how he rates there now, and how he would as a natural.
public struct RetrainingCell: Equatable, Sendable {
    public let ratingNow: Double
    /// His rating with both of the slot's positions at 20, everything else as it is.
    public let ratingIfNatural: Double
    /// The lower of his ratings at the slot's two positions.
    public let familiarity: Int
    /// The position choosing this cell has him learn: the slot's In Possession position while he is under 20 there,
    /// then its Out of Possession position; nil when he is natural at both.
    public let learns: Position?
    /// He is learning one of the slot's positions now.
    public let isBeingLearnt: Bool
}

public struct RetrainingOptionsRow: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let age: Int
    public let squad: Squad
    /// One for each column; nil where the game would not let him train: a goalkeeper outfield, anyone else in goal.
    public let cells: [RetrainingCell?]
    /// The position of his accepted retraining; nil with none.
    public let learning: Position?
}

/// One of the retrainings that would raise the squad's two best elevens most.
public struct RetrainingSuggestion: Equatable, Sendable {
    public let choice: RetrainingChoice
    public let name: String
    public let age: Int
    public let squad: Squad
    /// His rating at the position now.
    public let familiarity: Int
    /// The slots of the tactic that use the position, in its order.
    public let slots: [SlotID]
    /// What the first eleven's, and the second eleven's, total rating would gain with him natural at the position.
    public let firstElevenGain: Double
    public let secondElevenGain: Double
    public var benefit: Double { firstElevenGain + secondElevenGain }
    /// The estimate of how long he takes to be solid there (`Training.estimatedWeeks`); nil where it gives none.
    public let weeks: Int?
    /// What to bear in mind: the benefit is counted as a natural, which a player rated low there may never be; the
    /// timings are older games'; a player of low Versatility learns slowly.
    public let cautions: [String]
}

public struct RetrainingOptionsReport: Equatable, Sendable {
    public let tactic: String
    public let columns: [RetrainingColumn]
    /// By squad, then name.
    public let rows: [RetrainingOptionsRow]
    /// At most `RetrainingOptions.listed`, largest benefit first.
    public let top: [RetrainingSuggestion]
}

/// Where each player would rate if he learnt a position of the tactic, and which retrainings would help the squad most
/// (`docs/superpowers/specs/2026-12-02-fm27-retraining-by-choice-design.md`). Any player the club can train may learn
/// any position the tactic uses where he is rated under 20, within the game's own limits: a goalkeeper
/// (`RatingEngine.isGoalkeeper`) only in goal, and nobody else there.
public enum RetrainingOptions {
    /// How many retrainings the top list holds at most.
    static let listed = 5
    /// The game's highest position rating: a natural.
    private static let natural = 20
    /// A gain in rating points no larger than this is the noise of a sum.
    private static let gainNoise = 1e-6

    /// The table and the top list for `tactic`, whose elevens for these players are `elevens`. A player out on loan is
    /// left out; one with an accepted retraining (`accepted`) is in the table and not in the top list, and nor is one
    /// in `leaving`, whom Player Removal advises moving on; a pair in `rejected` is not listed either.
    ///
    /// A candidate for the top list is a player and a position he may learn, where his rating as a natural at some slot
    /// using the position beats the second eleven's rating at that slot (or the slot has no second choice), or beats
    /// his own rating at the slot he holds in an eleven. Its benefit is found by solving the two elevens again with his
    /// rating at that one position set to 20: the rise in each eleven's total rating. Largest benefit first, then the
    /// first eleven's rise, then name and position; only benefits above 0 are listed, and a player once, at his best.
    ///
    /// Throws what `Tactic.assignments` throws, and `RatingError` for a player with missing data.
    public static func report(tactic: Tactic, players: [Player], ownClub: String?, elevens: ElevensReport,
                              accepted: [Retraining], rejected: Set<RetrainingChoice>, leaving: Set<PlayerID> = [],
                              catalog: RoleCatalog, profile: RatingProfile,
                              parameters: EngineParameters) throws -> RetrainingOptionsReport {
        let assignments = try tactic.assignments(catalog: catalog)
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        let learning = Dictionary(accepted.map { ($0.player, $0.position) }, uniquingKeysWith: { first, _ in first })
        let squadOrder = Dictionary(uniqueKeysWithValues: Squad.allCases.enumerated().map { ($0.element, $0.offset) })

        // Slots that are the same to play share a column, kept in the tactic's order.
        var columns: [RetrainingColumn] = []
        var columnOf: [SlotID: Int] = [:]
        for assignment in assignments {
            if let index = columns.firstIndex(where: {
                $0.ipPosition == assignment.ipPosition && $0.ipRole == assignment.ipRole.name
                    && $0.oopPosition == assignment.oopPosition && $0.oopRole == assignment.oopRole.name
            }) {
                let column = columns[index]
                columns[index] = RetrainingColumn(slots: column.slots + [assignment.slot], ipPosition: column.ipPosition,
                                                  ipRole: column.ipRole, oopPosition: column.oopPosition, oopRole: column.oopRole)
                columnOf[assignment.slot] = index
            } else {
                columnOf[assignment.slot] = columns.count
                columns.append(RetrainingColumn(slots: [assignment.slot], ipPosition: assignment.ipPosition,
                                                ipRole: assignment.ipRole.name, oopPosition: assignment.oopPosition,
                                                oopRole: assignment.oopRole.name))
            }
        }
        // One slot stands for its column: the others rate the same.
        let representatives = columns.map { column in assignments.first { $0.slot == column.slots[0] }! }

        func familiarity(_ player: Player, _ position: Position) throws -> Int {
            guard let value = player.familiarity[position] else {
                throw RatingError.missingFamiliarity(player: player.name, position: position)
            }
            return value
        }
        /// Whether the game lets him train at the slot: goal for goalkeepers only, and only goal for them.
        func mayTrain(_ player: Player, at assignment: SlotAssignment) -> Bool {
            let inGoal = assignment.ipPosition == .goalkeeper || assignment.oopPosition == .goalkeeper
            return inGoal == RatingEngine.isGoalkeeper(player, parameters: parameters)
        }
        func asNatural(_ player: Player, at positions: [Position]) -> Player {
            var copy = player
            for position in positions { copy.familiarity[position] = natural }
            return copy
        }

        let trainable = players.sorted { $0.id.key < $1.id.key }.filter {
            if case .loanedOut = LoanStatus.of($0, ownClub: ownClub) { return false }
            return true
        }

        var rows: [RetrainingOptionsRow] = []
        for player in trainable {
            var cells: [RetrainingCell?] = []
            for assignment in representatives {
                guard mayTrain(player, at: assignment) else {
                    cells.append(nil)
                    continue
                }
                let ip = try familiarity(player, assignment.ipPosition), oop = try familiarity(player, assignment.oopPosition)
                let now = try engine.rating(for: player, in: assignment).value
                let learns: Position? = ip < natural ? assignment.ipPosition : (oop < natural ? assignment.oopPosition : nil)
                let ifNatural = learns == nil ? now
                    : try engine.rating(for: asNatural(player, at: [assignment.ipPosition, assignment.oopPosition]), in: assignment).value
                let position = learning[player.id]
                cells.append(RetrainingCell(
                    ratingNow: now, ratingIfNatural: ifNatural, familiarity: min(ip, oop), learns: learns,
                    isBeingLearnt: position != nil && (position == assignment.ipPosition || position == assignment.oopPosition)))
            }
            rows.append(RetrainingOptionsRow(player: player.id, name: player.name, age: player.age, squad: player.squad,
                                      cells: cells, learning: learning[player.id]))
        }
        rows.sort { a, b in
            let left = squadOrder[a.squad] ?? 0, right = squadOrder[b.squad] ?? 0
            if left != right { return left < right }
            return a.name != b.name ? a.name < b.name : a.player.key < b.player.key
        }

        // The top list. The two elevens are solved as `SquadTiers.compute` solves them, from the ratings it already
        // made: a candidate changes only his own ratings at the slots that use the position, so nothing else is rated
        // again.
        let tiers = elevens.tiers
        let eligible = trainable.filter { tiers.ratings[$0.id] != nil }
        let index = Dictionary(uniqueKeysWithValues: eligible.enumerated().map { ($0.element.id, $0.offset) })
        // values[slot][candidate], slots in the tactic's order.
        let values: [[Double]] = assignments.map { assignment in
            eligible.map { tiers.ratings[$0.id]?[assignment.slot] ?? 0 }
        }
        /// The first and the second eleven's total rating for these values.
        func totals(_ values: [[Double]]) -> (first: Double, second: Double) {
            let firstChoice = AssignmentSolver.maximise(values: values.map { $0.map { Optional($0) } })
            var used = Set<Int>()
            var first = 0.0
            for (slot, choice) in firstChoice.enumerated() {
                guard let choice else { continue }
                first += values[slot][choice]
                used.insert(choice)
            }
            let remaining = eligible.indices.filter { !used.contains($0) }
            let secondChoice = AssignmentSolver.maximise(values: values.map { row in remaining.map { Optional(row[$0]) } })
            var second = 0.0
            for (slot, choice) in secondChoice.enumerated() {
                guard let choice else { continue }
                second += values[slot][remaining[choice]]
            }
            return (first, second)
        }
        let now = totals(values)
        // The positions the tactic uses, in the order its slots first use them.
        var positions: [Position] = []
        for assignment in assignments {
            for position in [assignment.ipPosition, assignment.oopPosition] where !positions.contains(position) {
                positions.append(position)
            }
        }

        var suggestions: [RetrainingSuggestion] = []
        for player in trainable where learning[player.id] == nil && !leaving.contains(player.id) {
            guard let candidate = index[player.id] else { continue }
            let held = tiers.slot(of: player.id).flatMap { tiers.ratings[player.id]?[$0.slot] }
            for position in positions {
                let choice = RetrainingChoice(player: player.id, position: position)
                let rated = try familiarity(player, position)
                guard rated < natural, !rejected.contains(choice) else { continue }
                let using = assignments.enumerated().filter {
                    ($0.element.ipPosition == position || $0.element.oopPosition == position) && mayTrain(player, at: $0.element)
                }
                guard !using.isEmpty else { continue }
                let learnt = asNatural(player, at: [position])
                var changed = values
                var couldEnter = false
                for (slot, assignment) in using {
                    let rating = try engine.rating(for: learnt, in: assignment).value
                    changed[slot][candidate] = rating
                    let second = tiers.second[assignment.slot].flatMap { tiers.ratings[$0]?[assignment.slot] }
                    if second.map({ rating > $0 }) ?? true || held.map({ rating > $0 }) ?? false { couldEnter = true }
                }
                guard couldEnter else { continue }
                let after = totals(changed)
                let first = after.first - now.first, second = after.second - now.second
                // More than the last bits of a sum: two elevens that only swap equal slots are no gain.
                guard first + second > gainNoise else { continue }
                let weeks = (try? Training.estimatedWeeks(for: player, learning: position, from: rated, parameters: parameters))
                    .flatMap { $0 }.flatMap { $0 > 0 ? $0 : nil }
                var cautions: [String] = []
                if weeks != nil { cautions.append(AdvisorText.retrainingTimingsCaution) }
                if rated < parameters.outOfPositionBelow.value { cautions.append(AdvisorText.mayNeverBeNatural) }
                if let versatility = player.attributes[.versatility],
                   versatility < parameters.learnabilityRules.value.lowVersatilityBelow {
                    cautions.append(AdvisorText.lowVersatilityCaution)
                }
                suggestions.append(RetrainingSuggestion(
                    choice: choice, name: player.name, age: player.age, squad: player.squad, familiarity: rated,
                    slots: using.map(\.element.slot), firstElevenGain: first, secondElevenGain: second, weeks: weeks,
                    cautions: cautions))
            }
        }
        suggestions.sort { a, b in
            if a.benefit != b.benefit { return a.benefit > b.benefit }
            if a.firstElevenGain != b.firstElevenGain { return a.firstElevenGain > b.firstElevenGain }
            if a.name != b.name { return a.name < b.name }
            return a.choice.position.rawValue < b.choice.position.rawValue
        }
        // A player learns one position at a time, so he is listed once, at the position that helps most.
        var seen = Set<PlayerID>()
        let best = suggestions.filter { seen.insert($0.choice.player).inserted }
        return RetrainingOptionsReport(tactic: tactic.name, columns: columns, rows: rows, top: Array(best.prefix(listed)))
    }
}
