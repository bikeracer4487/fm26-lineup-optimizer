/// A young player whose growth has stopped, as far as his kept readings show.
public struct GrowthStall: Equatable, Sendable {
    /// The highest of the caps below 1.00 he is within `stallWithinPoints` of, or above.
    public let capShare: Double
    /// Within `stallWithinPoints` of that cap; false when he sits above it, between two caps.
    public let isAtCap: Bool
    /// The reading he has not grown since.
    public let since: Day
}

public enum GrowthTrend: Equatable, Sendable {
    case stalled(GrowthStall)
    case growing(points: Int, since: Day)
    case unknown
}

/// What is known about growth beyond the paste. `.unknown` is the command line's and a pasted candidate's.
public struct GrowthContext: Equatable, Sendable {
    /// 1...20; nil until the owner types it.
    public let trainingFacilities: Int?
    public var trends: [PlayerID: GrowthTrend]
    public static let unknown = GrowthContext(trainingFacilities: nil, trends: [:])

    /// A level outside 1 to 20 is a mistake in the caller, as an out-of-range factor is in `Adjustment` (Settings
    /// refuses one before it gets here), so it stops the program rather than being read as something else.
    public init(trainingFacilities: Int?, trends: [PlayerID: GrowthTrend]) {
        precondition(trainingFacilities.map { (1...20).contains($0) } ?? true,
                     "Training facilities must be from 1 to 20, got \(trainingFacilities ?? 0)")
        self.trainingFacilities = trainingFacilities; self.trends = trends
    }
}

public enum Growth {
    /// Whether a player has stalled, is growing or cannot be told, from the readings that hold both abilities and are
    /// dated on or before `asOf`. The six months are counted back from the day of the latest of those readings (his own
    /// data's day, which is when his squad was last imported), not from `asOf`, so a squad imported earlier than another
    /// is not judged on less than six months. The baseline is the latest of them at or before that day minus
    /// `stallDays`, else the earliest. Labelled FM27 read from save files for the caps, this tool's estimate for the
    /// six months.
    public static func trend(of player: Player, readings: [FitnessReading], asOf: Day,
                             parameters: EngineParameters) -> GrowthTrend {
        let rules = parameters.growthRules.value
        let known = readings
            .filter { $0.day <= asOf && $0.currentAbility != nil && $0.potentialAbility != nil }
            .sorted { $0.day < $1.day }
        let potential = player.potentialAbility, ability = player.currentAbility
        guard potential > 0, let earliest = known.first, let latest = known.last else { return .unknown }
        let cutoff = latest.day.adding(days: -rules.stallDays)
        let baseline = known.last { $0.day <= cutoff } ?? earliest
        // `known` holds only readings with both abilities.
        let baselineAbility = baseline.currentAbility ?? 0
        if ability > baselineAbility {
            return .growing(points: ability - baselineAbility, since: baseline.day)
        }
        guard baseline.day <= cutoff, player.age <= rules.stallUpToAge, ability < potential,
              known.filter({ $0.day >= baseline.day }).allSatisfy({ $0.potentialAbility == potential })
        else { return .unknown }
        let slack = Double(rules.stallWithinPoints), now = Double(ability), top = Double(potential)
        // A cap's product with the potential can land a hair under a whole number.
        let epsilon = 1e-9
        guard let cap = rules.caps.filter({ $0 < 1 && now >= $0 * top - slack - epsilon }).max() else { return .unknown }
        return .stalled(GrowthStall(capShare: cap, isAtCap: abs(now - cap * top) <= slack + epsilon, since: baseline.day))
    }

    /// A trend for every player handed in, a player with no readings getting `.unknown`.
    public static func context(players: [Player], readings: [PlayerID: [FitnessReading]], trainingFacilities: Int?,
                               asOf: Day, parameters: EngineParameters) -> GrowthContext {
        var trends: [PlayerID: GrowthTrend] = [:]
        for player in players.sorted(by: { $0.id.key < $1.id.key }) {
            trends[player.id] = trend(of: player, readings: readings[player.id] ?? [], asOf: asOf, parameters: parameters)
        }
        return GrowthContext(trainingFacilities: trainingFacilities, trends: trends)
    }
}
