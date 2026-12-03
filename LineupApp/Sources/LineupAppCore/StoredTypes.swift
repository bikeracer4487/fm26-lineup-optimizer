import Foundation
import LineupEngine

/// A tactic the owner has imported, with a stable identity the fixtures refer to.
public struct StoredTactic: Identifiable, Equatable, Codable, Sendable {
    public var id: UUID
    public var tactic: Tactic

    public init(id: UUID, tactic: Tactic) {
        self.id = id; self.tactic = tactic
    }
}

/// An eleven as it was last planned for a fixture, or as it was confirmed before being unlocked: the starters by
/// slot, their names then, and the tactic's name. Kept so a match that was played but never confirmed can be put right.
public struct PlannedEleven: Equatable, Codable, Sendable {
    public var starters: [SlotID: PlayerID]
    public var names: [PlayerID: String]
    public var tacticName: String

    public init(starters: [SlotID: PlayerID], names: [PlayerID: String], tacticName: String) {
        self.starters = starters; self.names = names; self.tacticName = tacticName
    }
}

/// A match to plan for, as saved. The tactic is referred to by id; nil means the primary tactic.
public struct StoredFixture: Identifiable, Equatable, Codable, Sendable {
    public var id: FixtureID
    public var date: Day
    public var opponent: String
    public var importance: Importance
    public var tacticID: UUID?
    public var overrides: [SlotID: PlayerID]
    public var rejected: Set<PlayerID>
    /// The eleven last planned for it; nil until it has been planned.
    public var lastPlanned: PlannedEleven?
    /// The kind of competition; nil until the owner says.
    public var competition: Competition?
    /// How strong the opponent is compared with the club; nil until the owner says.
    public var opponentStrength: OpponentStrength?
    /// What the last pasted squad of the opponent's showed; nil until one was pasted. The opponent's players are not kept.
    public var opponentReading: OpponentReading?
    /// Whether a ban counts in this match, as the owner said; nil until he says, when it counts in every match but a
    /// friendly (`bansApplyHere`). FMRTE shows that a player is banned, not which matches the ban is for.
    public var bansApply: Bool?
    /// Where the match is played; nil until the owner says, as for a fixture saved before venues were kept.
    public var venue: Venue?

    /// Whether a ban counts in this match: the owner's word, else every match but a friendly.
    public var bansApplyHere: Bool { bansApply ?? (competition != .friendly) }

    public init(
        id: FixtureID, date: Day, opponent: String, importance: Importance, tacticID: UUID? = nil,
        overrides: [SlotID: PlayerID] = [:], rejected: Set<PlayerID> = [], lastPlanned: PlannedEleven? = nil,
        competition: Competition? = nil, opponentStrength: OpponentStrength? = nil,
        opponentReading: OpponentReading? = nil, bansApply: Bool? = nil, venue: Venue? = nil
    ) {
        self.id = id; self.date = date; self.opponent = opponent; self.importance = importance
        self.tacticID = tacticID; self.overrides = overrides; self.rejected = rejected; self.lastPlanned = lastPlanned
        self.competition = competition; self.opponentStrength = opponentStrength
        self.opponentReading = opponentReading; self.bansApply = bansApply; self.venue = venue
    }

    private enum CodingKeys: String, CodingKey {
        case id, date, opponent, importance, tacticID, overrides, rejected, lastPlanned, competition, opponentStrength, opponentReading
        case bansApply, venue
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(FixtureID.self, forKey: .id)
        date = try c.decode(Day.self, forKey: .date)
        opponent = try c.decode(String.self, forKey: .opponent)
        importance = try c.decode(Importance.self, forKey: .importance)
        tacticID = try c.decodeIfPresent(UUID.self, forKey: .tacticID)
        overrides = try c.decode([SlotID: PlayerID].self, forKey: .overrides)
        rejected = Set(try c.decode([PlayerID].self, forKey: .rejected))
        // A fixture saved before elevens were remembered has none.
        lastPlanned = try c.decodeIfPresent(PlannedEleven.self, forKey: .lastPlanned)
        // A fixture saved before competitions were kept has neither.
        competition = try c.decodeIfPresent(Competition.self, forKey: .competition)
        opponentStrength = try c.decodeIfPresent(OpponentStrength.self, forKey: .opponentStrength)
        // A fixture saved before squads could be pasted has no reading.
        opponentReading = try c.decodeIfPresent(OpponentReading.self, forKey: .opponentReading)
        // A fixture saved before the owner could say where bans count says nothing.
        bansApply = try c.decodeIfPresent(Bool.self, forKey: .bansApply)
        // A fixture saved before venues were kept says nothing; a value that is neither home nor away fails the file.
        venue = try c.decodeIfPresent(Venue.self, forKey: .venue)
    }

    /// `rejected` is written as an array in key order, because a set has no fixed order of its own.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(date, forKey: .date)
        try c.encode(opponent, forKey: .opponent)
        try c.encode(importance, forKey: .importance)
        try c.encodeIfPresent(tacticID, forKey: .tacticID)
        try c.encode(overrides, forKey: .overrides)
        try c.encode(rejected.sorted { $0.key < $1.key }, forKey: .rejected)
        try c.encodeIfPresent(lastPlanned, forKey: .lastPlanned)
        try c.encodeIfPresent(competition, forKey: .competition)
        try c.encodeIfPresent(opponentStrength, forKey: .opponentStrength)
        try c.encodeIfPresent(opponentReading, forKey: .opponentReading)
        try c.encodeIfPresent(bansApply, forKey: .bansApply)
        try c.encodeIfPresent(venue, forKey: .venue)
    }
}

/// A lineup the owner confirmed, with the names and tactic as they were at the time.
public struct ConfirmedRecord: Equatable, Codable, Sendable {
    public var lineup: ConfirmedLineup
    public var names: [PlayerID: String]
    public var tacticName: String
    /// The squads not imported since this lineup was confirmed: their imported fitness does not include the match.
    public var awaitingImport: Set<Squad>

    public init(lineup: ConfirmedLineup, names: [PlayerID: String], tacticName: String, awaitingImport: Set<Squad> = []) {
        self.lineup = lineup; self.names = names; self.tacticName = tacticName; self.awaitingImport = awaitingImport
    }

    private enum CodingKeys: String, CodingKey {
        case lineup, names, tacticName, awaitingImport
    }

    /// A record saved before `awaitingImport` existed has nothing awaited.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        lineup = try c.decode(ConfirmedLineup.self, forKey: .lineup)
        names = try c.decode([PlayerID: String].self, forKey: .names)
        tacticName = try c.decode(String.self, forKey: .tacticName)
        awaitingImport = Set(try c.decodeIfPresent([Squad].self, forKey: .awaitingImport) ?? [])
    }

    /// `awaitingImport` is written as an array in raw-value order, because a set has no fixed order of its own.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(lineup, forKey: .lineup)
        try c.encode(names, forKey: .names)
        try c.encode(tacticName, forKey: .tacticName)
        try c.encode(awaitingImport.sorted { $0.rawValue < $1.rawValue }, forKey: .awaitingImport)
    }
}

public struct AppSettings: Equatable, Codable, Sendable {
    public var currentDate: Day
    public var plan: PlanSettings
    /// Overrides the club worked out from the squad.
    public var clubName: String?
    public var primaryTacticID: UUID?
    /// Nil: the engine's value.
    public var conditionFloor: Double?
    /// Nil: FMRTE's usual location under Application Support.
    public var fmrteConfigPath: String?
    /// Where the club stands in the league, as the owner says; nil in a file from before it was kept.
    public var leagueSituation: LeagueSituation?
    /// The club's training facilities level, 1 to 20, as the owner typed it; nil until he does, and in a file from
    /// before it was kept.
    public var trainingFacilities: Int?
    /// The name of the FMRTE tab that shows the league, found by the refresh or typed by the owner; nil at first and in
    /// a file from before it was kept.
    public var fmrteLeagueTab: String?

    /// The situation the suggestions use: the owner's, or in contention until he says.
    public var situation: LeagueSituation { leagueSituation ?? .inContention }

    public init(currentDate: Day) {
        self.currentDate = currentDate
        self.plan = .standard
        self.clubName = nil
        self.primaryTacticID = nil
        self.conditionFloor = nil
        self.fmrteConfigPath = nil
        self.leagueSituation = nil
        self.trainingFacilities = nil
        self.fmrteLeagueTab = nil
    }
}

public struct SquadState: Equatable, Codable, Sendable {
    public var book: SquadBook
    public var importedOn: [Squad: Day]

    public init() {
        self.book = SquadBook()
        self.importedOn = [:]
    }
}

/// A player's attributes as one import had them: what his growth under a training setting is measured from.
public struct AttributeReading: Equatable, Codable, Sendable {
    /// The day of the import the figures are from.
    public var day: Day
    public var age: Int
    public var currentAbility: Int
    public var potentialAbility: Int
    /// Every attribute his record holds, the hidden ones among them: personality decides how fast a player grows.
    public var attributes: [Attribute: Int]

    public init(_ player: Player, on day: Day) {
        self.day = day
        age = player.age
        currentAbility = player.currentAbility
        potentialAbility = player.potentialAbility
        attributes = player.attributes
    }

    /// Whether this holds the same figures as `other`, whatever their days.
    func hasTheFigures(of other: AttributeReading) -> Bool {
        age == other.age && currentAbility == other.currentAbility && potentialAbility == other.potentialAbility
            && attributes == other.attributes
    }
}

/// A player whose individual training the owner has set in the game: what was set, the squad he was in then, the
/// game's date that day, and his attributes since.
public struct IndividualTrainingMark: Equatable, Codable, Sendable {
    public var setting: TrainingSetting
    public var squad: Squad
    /// The game's date when he was set; nil only in a mark saved before dates were kept, until the next start dates it.
    public var setOn: Day?
    /// His name when he was set, for the record kept once he has left.
    public var name: String?
    /// In day order: his attributes at the import before he was set, then at each later import that found a figure
    /// changed.
    public var readings: [AttributeReading]

    public init(setting: TrainingSetting, squad: Squad, setOn: Day? = nil, name: String? = nil,
                readings: [AttributeReading] = []) {
        self.setting = setting
        self.squad = squad
        self.setOn = setOn
        self.name = name
        self.readings = readings
    }

    private enum CodingKeys: String, CodingKey { case setting, squad, setOn, name, readings }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        setting = try c.decode(TrainingSetting.self, forKey: .setting)
        squad = try c.decode(Squad.self, forKey: .squad)
        // Absent from a mark saved by the first build with the Set button.
        setOn = try c.decodeIfPresent(Day.self, forKey: .setOn)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        readings = try c.decodeIfPresent([AttributeReading].self, forKey: .readings) ?? []
    }

    /// Takes a reading of him on `day`: readings after `day` go first (the game's date was moved back), one of the
    /// same day is replaced, and a reading with the figures of the one before it is not kept.
    mutating func record(_ player: Player, on day: Day) {
        readings.removeAll { $0.day >= day }
        let reading = AttributeReading(player, on: day)
        if let last = readings.last, last.hasTheFigures(of: reading) { return }
        readings.append(reading)
    }
}

/// A focus the owner has said to move on from for a player, with the game's date that day: the game reported that it
/// was making no difference to him.
public struct SpentFocus: Equatable, Codable, Sendable {
    public var focus: String
    public var on: Day

    public init(focus: String, on: Day) {
        self.focus = focus
        self.on = on
    }
}

/// An individual training setting that has ended: who had it, what it was, from when to when by the game's date, and
/// his attributes over it. Kept so that what each setting did can be measured later.
public struct PastIndividualTraining: Equatable, Codable, Sendable {
    public var player: PlayerID
    public var name: String
    public var setting: TrainingSetting
    public var squad: Squad
    public var setOn: Day
    public var endedOn: Day
    public var readings: [AttributeReading]
}

/// The position retrainings the owner has accepted or turned down, and how each accepted one is going; and the players
/// whose individual training he has set in the game as advised.
public struct TrainingState: Equatable, Codable, Sendable {
    /// In `order`; the model keeps at most one per player, since a player learns one position at a time.
    public var accepted: [Retraining]
    public var rejected: Set<RetrainingChoice>
    /// For each accepted retraining, the player's familiarity at the position, one a day, in day order.
    public var observations: [RetrainingChoice: [FamiliarityObservation]]
    /// Each player's name as it was when a retraining of his was last accepted or turned down.
    public var names: [PlayerID: String]
    /// The players set in the game as the Individual tab advised, each with what was set. A player is hidden on that
    /// tab while the advice for him is what he was set to.
    public var individualSet: [PlayerID: IndividualTrainingMark]
    /// The settings that have ended, oldest first: replaced by another, dropped at an import, or cleared by Show all.
    public var individualPast: [PastIndividualTraining]
    /// For a player, the focuses the owner has said to move on from, in the order he said so. They are not advised for
    /// him again until he asks.
    public var individualFocusesMovedOn: [PlayerID: [SpentFocus]]

    /// `accepted` is kept in `order`, as decoding keeps it, so a state equals its own round trip.
    public init(accepted: [Retraining] = [], rejected: Set<RetrainingChoice> = [],
                observations: [RetrainingChoice: [FamiliarityObservation]] = [:], names: [PlayerID: String] = [:],
                individualSet: [PlayerID: IndividualTrainingMark] = [:], individualPast: [PastIndividualTraining] = [],
                individualFocusesMovedOn: [PlayerID: [SpentFocus]] = [:]) {
        self.accepted = accepted.sorted { Self.order(Self.choice($0), Self.choice($1)) }
        self.rejected = rejected; self.observations = observations; self.names = names
        self.individualSet = individualSet
        self.individualPast = individualPast
        self.individualFocusesMovedOn = individualFocusesMovedOn
    }

    /// Takes a reading on `day` of each of `players` who is set, as `IndividualTrainingMark.record` does.
    mutating func recordIndividualReadings(_ players: [Player], on day: Day) {
        for player in players { individualSet[player.id]?.record(player, on: day) }
    }

    /// Ends the player's setting on `day`, the game's date: it is forgotten as set and, when it has a date and a
    /// reading, kept as past, with a last reading of `player` as he is now when he is still held (`readOn` is the day
    /// of his squad's import). A mark with no date was never measured and is only forgotten.
    mutating func endIndividualTraining(of id: PlayerID, on day: Day, player: Player? = nil, readOn: Day? = nil) {
        guard var mark = individualSet.removeValue(forKey: id) else { return }
        if let player, let readOn { mark.record(player, on: readOn) }
        guard let setOn = mark.setOn, !mark.readings.isEmpty else { return }
        individualPast.append(PastIndividualTraining(
            player: id, name: mark.name ?? player?.name ?? id.key, setting: mark.setting, squad: mark.squad,
            setOn: setOn, endedOn: max(day, setOn), readings: mark.readings))
    }

    /// By the player's key, then by the position's place in `Position.allCases`.
    static func order(_ a: RetrainingChoice, _ b: RetrainingChoice) -> Bool {
        (a.player.key, place(a.position)) < (b.player.key, place(b.position))
    }

    private static func place(_ position: Position) -> Int {
        Position.allCases.firstIndex(of: position) ?? Position.allCases.count
    }

    static func choice(_ retraining: Retraining) -> RetrainingChoice {
        RetrainingChoice(player: retraining.player, position: retraining.position)
    }

    /// Records the familiarity for an accepted pair on the day: a second one that day replaces the first, and none is
    /// recorded before the day the pair was accepted or for a pair that is not accepted.
    mutating func record(_ familiarity: Int, for choice: RetrainingChoice, on day: Day) {
        guard let retraining = accepted.first(where: { Self.choice($0) == choice }), day >= retraining.acceptedOn else {
            return
        }
        var list = observations[choice, default: []].filter { $0.day != day }
        list.append(FamiliarityObservation(day: day, familiarity: familiarity))
        list.sort { $0.day < $1.day }
        observations[choice] = list
    }

    /// Keeps a name only for a player in an accepted or rejected pair.
    mutating func forgetUnusedNames() {
        let held = Set(accepted.map(\.player)).union(rejected.map(\.player))
        names = names.filter { held.contains($0.key) }
    }

    /// One pair's observations, as saved.
    private struct Observed: Codable {
        var choice: RetrainingChoice
        var observations: [FamiliarityObservation]
    }

    private enum CodingKeys: String, CodingKey {
        case accepted, rejected, observations, names, individualSet, individualPast, individualFocusesMovedOn
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        accepted = try c.decode([Retraining].self, forKey: .accepted).sorted { Self.order(Self.choice($0), Self.choice($1)) }
        rejected = Set(try c.decode([RetrainingChoice].self, forKey: .rejected))
        let observed = try c.decode([Observed].self, forKey: .observations)
        observations = Dictionary(observed.map { ($0.choice, $0.observations) }, uniquingKeysWith: { first, _ in first })
        names = try c.decode([PlayerID: String].self, forKey: .names)
        // Absent from a file saved before the Individual tab had its buttons.
        individualSet = try c.decodeIfPresent([PlayerID: IndividualTrainingMark].self, forKey: .individualSet) ?? [:]
        individualPast = try c.decodeIfPresent([PastIndividualTraining].self, forKey: .individualPast) ?? []
        individualFocusesMovedOn = try c.decodeIfPresent([PlayerID: [SpentFocus]].self, forKey: .individualFocusesMovedOn) ?? [:]
    }

    /// Every list is written in `order`, because neither a set nor a dictionary keyed by pairs has a fixed order.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(accepted.sorted { Self.order(Self.choice($0), Self.choice($1)) }, forKey: .accepted)
        try c.encode(rejected.sorted(by: Self.order), forKey: .rejected)
        let observed = observations.sorted { Self.order($0.key, $1.key) }
            .map { Observed(choice: $0.key, observations: $0.value) }
        try c.encode(observed, forKey: .observations)
        try c.encode(names, forKey: .names)
        try c.encode(individualSet, forKey: .individualSet)
        try c.encode(individualPast, forKey: .individualPast)
        try c.encode(individualFocusesMovedOn, forKey: .individualFocusesMovedOn)
    }
}
