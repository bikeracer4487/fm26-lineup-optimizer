public struct FixtureID: Hashable, Codable, Sendable {
    public let raw: String
    public init(_ raw: String) { self.raw = raw }

    public init(from decoder: any Decoder) throws {
        raw = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(raw)
    }
}

/// The kind of competition a fixture belongs to; the importance suggestion starts from it.
public enum Competition: String, Codable, CaseIterable, Sendable { case league, cup, minorCup, friendly }

/// Where the club stands in the league, which sets how much a league match is worth; the owner says which.
public enum LeagueSituation: String, Codable, CaseIterable, Sendable {
    case titleRaceOrRelegationFight, inContention, midTable, nothingToPlayFor
}

/// How strong the opponent is compared with the club.
public enum OpponentStrength: String, Codable, CaseIterable, Sendable {
    case muchStronger, stronger, similar, weaker, muchWeaker
}

extension OpponentStrength {
    /// Weakest to strongest, written out here so a step does not depend on the order the cases are declared in.
    private static let weakestFirst: [OpponentStrength] = [.muchWeaker, .weaker, .similar, .stronger, .muchStronger]

    /// This strength moved `steps` towards `.muchStronger`, stopping there. A step count of 0 or less leaves it as it is.
    func stepped(towardsMuchStronger steps: Int) -> OpponentStrength {
        let index = Self.weakestFirst.firstIndex(of: self)!
        return Self.weakestFirst[min(index + max(steps, 0), Self.weakestFirst.count - 1)]
    }
}

/// Where a match is played.
public enum Venue: String, Codable, CaseIterable, Sendable {
    case home, away
}

/// One match to plan for. Not `Codable`: it embeds an already resolved tactic.
public struct Fixture: Equatable, Sendable {
    public var id: FixtureID
    public var date: Day
    public var opponent: String
    public var importance: Importance
    /// Already resolved; choosing the primary tactic when none is set is the app's job.
    public var tactic: Tactic
    public var overrides: [SlotID: PlayerID]
    public var rejected: Set<PlayerID>
    /// Only read by the importance suggestion; the planner uses `importance`.
    public var competition: Competition?
    public var opponentStrength: OpponentStrength?
    /// Whether a ban counts in this match. FMRTE says that a player is banned, not which matches the ban is for, so
    /// the owner says where it does not count. A banned player misses the earliest planned fixture where it does.
    public var bansApply: Bool
    /// Only read by the game-plan advice; the planner and the importance suggestion do not read it. Nil when not set.
    public var venue: Venue?

    public init(
        id: FixtureID, date: Day, opponent: String, importance: Importance, tactic: Tactic,
        overrides: [SlotID: PlayerID] = [:], rejected: Set<PlayerID> = [],
        competition: Competition? = nil, opponentStrength: OpponentStrength? = nil, bansApply: Bool = true,
        venue: Venue? = nil
    ) {
        self.venue = venue
        self.competition = competition; self.opponentStrength = opponentStrength; self.bansApply = bansApply
        self.id = id; self.date = date; self.opponent = opponent
        self.importance = importance; self.tactic = tactic
        self.overrides = overrides; self.rejected = rejected
    }
}

/// The starters the manager confirmed for a played fixture.
public struct ConfirmedLineup: Equatable, Codable, Sendable {
    public var fixture: FixtureID
    public var date: Day
    public var starters: [SlotID: PlayerID]

    public init(fixture: FixtureID, date: Day, starters: [SlotID: PlayerID]) {
        self.fixture = fixture; self.date = date; self.starters = starters
    }
}

/// The owner's mark on a player of the club's own whom he means to sell or to loan out. The app stores the raw values.
public enum SaleMark: String, Codable, CaseIterable, Sendable {
    case toSell, toLoanOut
}

/// A position change the manager accepted for a player.
public struct Retraining: Equatable, Codable, Sendable {
    public var player: PlayerID
    public var position: Position
    public var acceptedOn: Day

    public init(player: PlayerID, position: Position, acceptedOn: Day) {
        self.player = player; self.position = position; self.acceptedOn = acceptedOn
    }
}

public struct PlanSettings: Equatable, Codable, Sendable {
    /// What each condition band trains at, as the game's Team Intensity table has it.
    public var training: TrainingTable
    /// 0...1: how strongly the plan prefers repeating the previous lineup.
    public var stability: Double
    /// 0 turns saving players for later fixtures off.
    public var savingPlayers: Double
    /// How many fixtures ahead to plan, 1 to 20.
    public var horizon: Int
    /// 0...1: how much of each development favour applies; 0 turns them off.
    public var development: Double

    public init(
        training: TrainingTable = .standard, stability: Double = 0.5,
        savingPlayers: Double = 1, horizon: Int = 5, development: Double = 1
    ) {
        self.training = training; self.stability = stability
        self.savingPlayers = savingPlayers; self.horizon = horizon; self.development = development
    }

    private enum CodingKeys: String, CodingKey {
        case training, stability, savingPlayers, horizon, development
        /// The one intensity settings held before the table (3 December 2026); read only to know the file is that old.
        case trainingIntensity
    }

    /// Settings saved before Development existed have no `development` and read it as 1, so nobody's favour shrinks
    /// unasked. Settings saved before the training table have `trainingIntensity` in its place and read the owner's
    /// table (`TrainingTable.standard`): the old figure has no meaning per band. Every other key is required.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if container.contains(.training) || !container.contains(.trainingIntensity) {
            training = try container.decode(TrainingTable.self, forKey: .training)
        } else {
            training = .standard
        }
        stability = try container.decode(Double.self, forKey: .stability)
        savingPlayers = try container.decode(Double.self, forKey: .savingPlayers)
        horizon = try container.decode(Int.self, forKey: .horizon)
        development = try container.decodeIfPresent(Double.self, forKey: .development) ?? 1
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(training, forKey: .training)
        try container.encode(stability, forKey: .stability)
        try container.encode(savingPlayers, forKey: .savingPlayers)
        try container.encode(horizon, forKey: .horizon)
        try container.encode(development, forKey: .development)
    }

    public static let standard = PlanSettings()

    /// One plain-words sentence per setting that is out of range.
    public func problems() -> [String] {
        var found: [String] = []
        // A closed range never contains NaN or infinity, so this also requires a finite number.
        if !(0...1).contains(stability) {
            found.append("Stability must be between 0 and 1, but is \(stability)")
        }
        // At most 10 keeps every saving cost far below the selector's solver limit. NaN and infinity fail both checks.
        if !(0...10).contains(savingPlayers) {
            found.append("Saving players must be between 0 and 10, but is \(savingPlayers)")
        }
        if !(0...1).contains(development) {
            found.append("Development must be between 0 and 1, but is \(development)")
        }
        if horizon < 1 {
            found.append("Horizon must be at least 1 fixture, but is \(horizon)")
        }
        // A cap on the number of later fixtures a saving cost can add up; `savingCostCeiling` caps the cost itself.
        if horizon > 20 {
            found.append("Horizon must be at most 20 fixtures, but is \(horizon)")
        }
        return found
    }
}
