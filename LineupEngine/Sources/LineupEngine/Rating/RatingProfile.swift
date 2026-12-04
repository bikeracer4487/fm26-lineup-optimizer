import Foundation

/// How a role's key and preferable attributes combine into the role score.
public enum RoleScoreRule: Sendable, Equatable {
    /// Weighted mean over the union of key and preferable attributes (the carried-over rule).
    case weightedUnion(keyWeight: Double, preferableWeight: Double)
    /// Mean of the key attributes, with the preferable attributes' mean blended in at `preferableShare`.
    case keyWithPreferableTieBreak(preferableShare: Double)
}

/// One complete set of rating weights: the tables, how each attribute is scaled, and how the scores blend.
/// The engine takes a profile explicitly; `standard()` is the one a caller uses when it has no reason to choose.
public struct RatingProfile: Sendable {
    public let id: String
    public let name: String
    public let tables: RatingTables
    /// Attribute value 1...20 to 0...1, one point per whole value; no entry means the straight line (v - 1) / 19.
    public let curves: [Attribute: [CurvePoint]]
    public let positionShare: Parameter<Double>
    public let roleShare: Parameter<Double>
    public let consensusShare: Parameter<Double>
    /// The position score's and the role score's shares of a goalkeeper's rating, in place of `positionShare` and
    /// `roleShare`; the consensus share is the same for every position.
    public let goalkeeperPositionShare: Parameter<Double>
    public let goalkeeperRoleShare: Parameter<Double>
    public let roleScoreRule: Parameter<RoleScoreRule>
    /// A position's share, in the position score's weighted sum, for the player's weaker foot (the lower of Left Foot
    /// and Right Foot). Empty in a profile without one: both feet are then ignored.
    public let weakerFootWeights: [Position: Double]
    /// The weaker foot's level 1...20 to 0...1; empty in a profile without a weaker-foot weight.
    public let weakerFootCurve: [CurvePoint]
    /// The evidence label and source of every table and number in the profile.
    public let evidence: [(name: String, evidence: Evidence, source: String)]

    /// The attribute value on the profile's 0...1 scale: its curve, interpolated between whole-number points,
    /// or the straight line (v - 1) / 19.
    public func scaled(_ value: Int, for attribute: Attribute) -> Double {
        guard let curve = curves[attribute] else { return (Double(value) - 1) / 19 }
        return FitnessModel.evaluate(curve, at: Double(value))
    }

    /// The attribute value as rated at `position`. The curves were measured on outfield players only, so a player
    /// rated at the goalkeeper position is rated without them: every attribute on the straight line (v - 1) / 19,
    /// under every profile. Outfield positions use `scaled(_:for:)`.
    public func scaled(_ value: Int, for attribute: Attribute, at position: Position) -> Double {
        position == .goalkeeper ? (Double(value) - 1) / 19 : scaled(value, for: attribute)
    }

    /// The owner's default: the FM27 four-tactic tests profile (30 November 2026, after the comparison with the
    /// engine-tests profile, which was the default from 13 November 2026).
    public static func standard() throws -> RatingProfile {
        try fm27FourTacticTests()
    }

    /// Every profile, the standard profile first.
    public static func all() throws -> [RatingProfile] {
        let carried = try carriedOver()
        return [try fm27FourTacticTests(carriedOver: carried), carried]
    }

    // MARK: - Carried over from FM26

    private static let pythonSource = "rating_calculator.py (branch customizable-tactics)"

    /// Today's rating exactly, from `rating_tables.json`: straight-line scaling, shares 0.60, 0.35 and 0.05,
    /// and the weighted union of key and preferable attributes.
    public static func carriedOver() throws -> RatingProfile {
        func carried<V>(_ value: V, _ source: String = pythonSource) -> Parameter<V> { Parameter(value, .carriedOverFM26, source: source) }
        let positionShare = carried(0.60), roleShare = carried(0.35), consensusShare = carried(0.05)
        let rule = carried(RoleScoreRule.weightedUnion(keyWeight: 1.5, preferableWeight: 1.2),
                           "rating_calculator.py calculate_role_score, key attributes ×1.5 and preferable ×1.2 (branch customizable-tactics)")
        let tables: [(name: String, evidence: Evidence, source: String)] = [
            ("positionWeights", .carriedOverFM26,
             "rating_calculator.py POSITION_WEIGHTS (branch customizable-tactics), from FM26 engine testing"),
            ("consensusBonuses", .carriedOverFM26,
             "rating_calculator.py CONSENSUS_BONUSES (branch customizable-tactics)"),
            ("thresholds", .carriedOverFM26,
             "rating_calculator.py THRESHOLDS (branch customizable-tactics); the Python notes they are tuned for elite players "
                + "in top leagues and can be too harsh for lower-league squads; applied only in the FM26 reference configuration"),
        ]
        return RatingProfile(
            id: "carried-over", name: "Carried over from FM26", tables: try RatingTables.bundled(), curves: [:],
            positionShare: positionShare, roleShare: roleShare, consensusShare: consensusShare,
            goalkeeperPositionShare: positionShare, goalkeeperRoleShare: roleShare, roleScoreRule: rule,
            weakerFootWeights: [:], weakerFootCurve: [],
            evidence: tables + entries(positionShare, roleShare, consensusShare, rule))
    }

    // MARK: - FM27 engine tests

    private static let research = "docs/Research/fm27-attribute-weights-and-role-thresholds.md"

    /// The resource a profile is built from, for the sentences that name it: `subject` is how a message refers to the file.
    private struct Resource {
        let file: String
        let subject: String
        static let engineTests = Resource(file: "rating_profile_fm27.json", subject: "the FM27 rating profile")
        static let fourTactics = Resource(file: "rating_profile_fm27_four_tactics.json", subject: "rating_profile_fm27_four_tactics.json")
    }

    /// Weights and curves from FM27 engine tests, built from the numbers of `rating_profile_fm27.json`, with positional
    /// emphasis from the carried-over FM26 tables: how each attribute's weight differs between outfield positions comes
    /// from `carriedOver`. A goalkeeper's weights are the effects measured in FM27's goalkeeper tests, and his rating is
    /// his position score alone (`goalkeeperRoleShare` is 0).
    ///
    /// The standard until 30 November 2026. Built only by the tests since the clean-up: they use this profile as the
    /// subject of rules the standard profile shares. Its numbers are a test fixture, not a resource of the library.
    static func fm27EngineTests(json: Data, carriedOver: RatingProfile) throws -> RatingProfile {
        struct File: Decodable {
            struct PositionalEmphasis: Decodable { let share: Double; let cap: Double }
            let outfieldBaseWeights: [String: Double]
            let curveSlopesPerPoint: [String: [Double]]
            let curveBands: [[Int]]
            let positionalEmphasis: PositionalEmphasis
            let goalkeeper: GoalkeeperFile
        }
        let r = Resource.engineTests
        let file = try decode(File.self, from: json, in: r)
        let base = try outfieldBase(file.outfieldBaseWeights, in: r)
        let share = file.positionalEmphasis.share, cap = file.positionalEmphasis.cap
        try checkEmphasis(share: share, cap: cap, section: "positionalEmphasis", in: r)

        let multipliers = fm26Multipliers(for: base.map(\.key), carriedOver: carriedOver, share: share, cap: cap)
        var weights: [Position: [Attribute: Double]] = [:]
        for position in outfieldPositions {
            let scaled = base.compactMap { attribute, weight -> (Attribute, Double)? in
                let w = weight * (multipliers[position]?[attribute] ?? 1)
                return w > 0 ? (attribute, w) : nil
            }
            weights[position] = try normalised(scaled, for: position, in: r)
        }
        let goalkeeper = try goalkeeperWeights(file.goalkeeper, in: r)
        weights[.goalkeeper] = goalkeeper.weights
        let curves = try curves(slopes: attributes(file.curveSlopesPerPoint, in: "curveSlopesPerPoint", resource: r),
                                bands: file.curveBands, in: r)

        let common = commonParameters(goalkeeperRole: goalkeeper.roleShare)
        let harvest = "harvestgreen22's FM27 attribute test (Launch Preview build, about 51,000 matches) as tabulated in "
            + "FM-Player-Analyzer issue 17, cross-checked against Fm-Match-Lab"
        let tables: [(name: String, evidence: Evidence, source: String)] = [
            ("outfieldBaseWeights", .fm27Measured, "\(harvest); \(research), recommendation D (zero weights omitted)"),
            ("curveSlopes", .fm27Measured,
             "\(harvest); the per-band table was derived by a third party from harvestgreen22's data and its standard error "
                + "is two to three points per band; \(research), section 2 and recommendation D; the optional 1.5 to 2 times "
                + "uplift for Anticipation and Concentration is not applied"),
            ("positionalEmphasis", .carriedOverFM26,
             "the FM26 position weight tables in rating_tables.json (rating_calculator.py POSITION_WEIGHTS, branch "
                + "customizable-tactics), used only for how an attribute's weight differs between positions; owner's decision of "
                + "13 November 2026 to fill FM27 gaps from FM26 research; spec 8.4; replaces the position multipliers of "
                + "\(research), recommendation D, which the research labels speculative (untested)"),
            ("positionalEmphasisShare", .derived,
             "spec 8.4; with the cap, it keeps every multiplier between 0.5 and 1.5; replaces the speculative multipliers of "
                + "\(research), recommendation D"),
            ("positionalEmphasisCap", .derived,
             "spec 8.4; with the share, it keeps every multiplier between 0.5 and 1.5; replaces the speculative multipliers of "
                + "\(research), recommendation D"),
        ]
        return RatingProfile(
            id: "fm27-engine-tests", name: "FM27 engine tests",
            tables: RatingTables(positionWeights: weights, consensusBonuses: [:], thresholds: [:]), curves: curves,
            positionShare: common.positionShare, roleShare: common.roleShare, consensusShare: common.consensusShare,
            goalkeeperPositionShare: common.goalkeeperPositionShare, goalkeeperRoleShare: common.goalkeeperRoleShare,
            roleScoreRule: common.rule, weakerFootWeights: [:], weakerFootCurve: [],
            evidence: tables + goalkeeperEntries(common) + entries(common.positionShare, common.roleShare, common.consensusShare, common.rule))
    }

    // MARK: - FM27 four-tactic tests

    private static let fourTacticResearch = "docs/Research/fm27-attribute-levels-four-tactics.md"
    private static let positionResearch = "docs/Research/fm27-attribute-value-by-position.md"

    /// Weights, curves and the weaker foot's share from harvestgreen22's four-tactic test, built from
    /// `rating_profile_fm27_four_tactics.json`. Seven attributes' emphasis by position is Purity's measurement where it
    /// clears the position's margin; every other emphasis is the FM26 tables', but for the few cells FM27 Match Lab
    /// measured on the owner's own tactic (`labEmphasis`). The role score's share is the file's too.
    public static func fm27FourTacticTests() throws -> RatingProfile {
        try fm27FourTacticTests(carriedOver: carriedOver())
    }

    private static func fm27FourTacticTests(carriedOver: RatingProfile) throws -> RatingProfile {
        guard let url = Bundle.module.url(forResource: "rating_profile_fm27_four_tactics", withExtension: "json") else {
            throw CatalogError.malformed(reason: "rating_profile_fm27_four_tactics.json is missing from the bundle")
        }
        return try fm27FourTacticTests(json: Data(contentsOf: url), carriedOver: carriedOver)
    }

    /// Builds the four-tactic profile from the resource's numbers; the emphasis the measurement does not cover comes
    /// from `carriedOver`.
    static func fm27FourTacticTests(json: Data, carriedOver: RatingProfile) throws -> RatingProfile {
        struct File: Decodable {
            struct WeakerFoot: Decodable { let weight: Double; let slopesPerPoint: [Double] }
            struct Emphasis: Decodable { let share: Double; let cap: Double }
            struct Position: Decodable { let margin: Double; let values: [String: Double] }
            struct Measured: Decodable {
                let share: Double; let cap: Double
                let team: [String: Double]
                let positions: [String: Position]
            }
            let outfieldBaseWeights: [String: Double]
            let roleShare: Double
            let weakerFoot: WeakerFoot
            let curveBands: [[Int]]
            let curveSlopesPerPoint: [String: [Double]]
            let fm26Emphasis: Emphasis
            let measuredEmphasis: Measured
            let labEmphasis: [String: [String: Double]]
            let goalkeeper: GoalkeeperFile
        }
        let r = Resource.fourTactics
        let file = try decode(File.self, from: json, in: r)
        guard (0...1).contains(file.roleShare) else {
            throw CatalogError.malformed(reason: "\(r.file)'s outfield roleShare must be from 0 to 1, not \(file.roleShare)")
        }
        let base = try outfieldBase(file.outfieldBaseWeights, in: r)
        try checkEmphasis(share: file.fm26Emphasis.share, cap: file.fm26Emphasis.cap, section: "fm26Emphasis", in: r)
        try checkEmphasis(share: file.measuredEmphasis.share, cap: file.measuredEmphasis.cap, section: "measuredEmphasis", in: r)

        // The weaker foot: a weight above 0, and a curve from slopes that rise somewhere.
        let foot = file.weakerFoot
        guard foot.weight > 0 else {
            throw CatalogError.malformed(reason: "\(r.file) gives the weaker foot a weight of \(foot.weight) in weakerFoot; it must be above 0")
        }
        guard let footCurve = try cumulativeCurve(perPoint: foot.slopesPerPoint, bands: file.curveBands, for: "weakerFoot",
                                                  section: "weakerFoot", in: r)
        else {
            throw CatalogError.malformed(reason: "\(r.file) gives the weaker foot no rise in weakerFoot: every slope is 0")
        }

        // Purity's measured emphasis for the positions he tested.
        let measured = file.measuredEmphasis
        let teamTable = try attributes(measured.team, in: "measuredEmphasis", resource: r)
        let team = inFixedOrder(teamTable)
        guard !team.isEmpty, team.reduce(0, { $0 + $1.value }) > 0 else {
            throw CatalogError.malformed(reason: "\(r.file) gives measuredEmphasis no team value")
        }
        if let missing = team.first(where: { t in !base.contains { $0.key == t.key } }) {
            throw CatalogError.malformed(
                reason: "\(r.file) gives measuredEmphasis a team value for \(missing.key.rawValue), which has no base weight")
        }
        if let low = team.first(where: { $0.value <= 0 }) {
            throw CatalogError.malformed(
                reason: "\(r.file) gives measuredEmphasis a team value of \(low.value) for \(low.key.rawValue); it must be above 0")
        }
        var measuredMultipliers: [Position: [Attribute: Double]] = [:]
        for (name, entry) in measured.positions.sorted(by: { $0.key < $1.key }) {
            guard let position = Position(rawValue: name), position != .goalkeeper else {
                throw CatalogError.malformed(reason: "\(r.file) names a position the emphasis does not cover in measuredEmphasis: \(name)")
            }
            guard entry.margin > 0 else {
                throw CatalogError.malformed(reason: "\(r.file) gives \(name) a margin of \(entry.margin) in measuredEmphasis; it must be above 0")
            }
            let values = try attributes(entry.values, in: "measuredEmphasis", resource: r)
            if let stray = inFixedOrder(values).first(where: { teamTable[$0.key] == nil }) {
                throw CatalogError.malformed(
                    reason: "\(r.file) gives \(name) a value for \(stray.key.rawValue) in measuredEmphasis, which the team values lack")
            }
            if let absent = team.first(where: { values[$0.key] == nil }) {
                throw CatalogError.malformed(
                    reason: "\(r.file) gives \(name) no value for \(absent.key.rawValue) in measuredEmphasis")
            }
            let level = team.reduce(0) { $0 + (values[$1.key] ?? 0) } / team.reduce(0) { $0 + $1.value }
            guard level > 0 else {
                throw CatalogError.malformed(reason: "\(r.file) gives \(name) no positive value in measuredEmphasis")
            }
            var multipliers: [Attribute: Double] = [:]
            for (attribute, teamValue) in team {
                let value = values[attribute] ?? 0, expected = teamValue * level
                // A cell that does not differ from the team's by more than the margin is noise, and changes nothing.
                let ratio = abs(value - expected) > entry.margin && expected > 0 ? max(value, 0) / expected : 1
                multipliers[attribute] = (1 - measured.share) + measured.share * min(ratio, measured.cap)
            }
            measuredMultipliers[position] = multipliers
        }

        // The lab's measured cells: a multiplier for a position and an attribute, in place of the one the cell would
        // otherwise take from Purity's emphasis or FM26's.
        var labMultipliers: [Position: [Attribute: Double]] = [:]
        for (name, cells) in file.labEmphasis.sorted(by: { $0.key < $1.key }) {
            guard let position = Position(rawValue: name), position != .goalkeeper else {
                throw CatalogError.malformed(reason: "\(r.file) names a position the emphasis does not cover in labEmphasis: \(name)")
            }
            let values = try attributes(cells, in: "labEmphasis", resource: r)
            if let stray = inFixedOrder(values).first(where: { cell in !base.contains { $0.key == cell.key } }) {
                throw CatalogError.malformed(
                    reason: "\(r.file) gives \(name) a value for \(stray.key.rawValue) in labEmphasis, which has no base weight")
            }
            if let low = inFixedOrder(values).first(where: { !($0.value >= 0) }) {
                throw CatalogError.malformed(
                    reason: "\(r.file) gives \(name) a multiplier of \(low.value) for \(low.key.rawValue) in labEmphasis; it must be 0 or more")
            }
            labMultipliers[position] = values
        }

        let fm26 = fm26Multipliers(for: base.map(\.key), carriedOver: carriedOver, share: file.fm26Emphasis.share,
                                   cap: file.fm26Emphasis.cap)
        var weights: [Position: [Attribute: Double]] = [:]
        var footWeights: [Position: Double] = [:]
        for position in outfieldPositions {
            let raw = base.compactMap { attribute, weight -> (Attribute, Double)? in
                // A measured position moves the seven attributes and leaves the rest at their base weight. A cell the
                // lab measured takes the lab's multiplier whichever table the position is in.
                let multiplier = labMultipliers[position]?[attribute]
                    ?? measuredMultipliers[position].map { $0[attribute] ?? 1 } ?? fm26[position]?[attribute] ?? 1
                let w = weight * multiplier
                return w > 0 ? (attribute, w) : nil
            }
            let total = raw.reduce(0) { $0 + $1.1 } + foot.weight
            weights[position] = try normalised(raw, for: position, in: r, dividingBy: total)
            footWeights[position] = foot.weight / total
        }
        let goalkeeper = try goalkeeperWeights(file.goalkeeper, in: r)
        weights[.goalkeeper] = goalkeeper.weights
        let curves = try curves(slopes: attributes(file.curveSlopesPerPoint, in: "curveSlopesPerPoint", resource: r),
                                bands: file.curveBands, in: r)

        let common = commonParameters(
            goalkeeperRole: goalkeeper.roleShare,
            outfieldRole: (file.roleShare, .fm27Measured,
                           "the app's scoring of FM27 Match Lab's Studies 38 and 40 (tools/lab_scoring): the role score's best share "
                               + "is 0.08 (SE 0.035) and 0.04 (SE 0.025), about 0.05 together, and the position score has the rest; "
                               + "docs/Research/fm27-attribute-values-in-the-saved-tactic.md"))
        let harvest = "harvestgreen22's four-tactic test (27.1.x, about 1.05 million matches), \(fourTacticResearch)"
        let tables: [(name: String, evidence: Evidence, source: String)] = [
            ("outfieldBaseWeights", .fm27Measured, "\(harvest), section 2: the mean change in win-rate points from level 1 to 20"),
            ("weakerFoot", .fm27Measured,
             "\(harvest), section 2: the weaker foot's effect, a share of every outfield position's weighted sum, "
                + "with its own curve from the same bands"),
            ("curveSlopes", .fm27Measured,
             "\(harvest), section 2: win-rate points a level in each band of 1-4, 4-8, 8-12, 12-16 and 16-20, "
                + "a negative mean written as 0"),
            ("measuredEmphasis", .fm27Measured,
             "Purity's outfield campaign, \(positionResearch) section 2: seven attributes' value at six positions, "
                + "counted only where a cell differs from the team's value times the position's level by more than the "
                + "position's margin; design docs/superpowers/specs/2026-11-30-fm27-forum-research-changes-design.md, Part 1"),
            ("labEmphasis", .fm27Measured,
             "FM27 Match Lab, Study 40 (39,960 replays of the owner's two saves, one tactic each): each cell more than 2.5 "
                + "standard errors from the profile's former multiplier, set where the lab's ratio and the app's own fit agree "
                + "(tools/lab_scoring/cells40.py), in place of Purity's or FM26's multiplier for that cell; "
                + "docs/Research/fm27-attribute-values-in-the-saved-tactic.md. FM27 Match Lab, Study 44, in play: the cells are "
                + "worth +0.004 expected points a game (SE 0.003), weak, all of it when players are tired"),
            ("measuredEmphasisShare", .derived,
             "design docs/superpowers/specs/2026-11-30-fm27-forum-research-changes-design.md, Part 1: the emphasis is measured, "
                + "so it is applied in full (a share of \(measured.share)); with the cap, it keeps a measured multiplier from 0 "
                + "to the cap"),
            ("measuredEmphasisCap", .derived,
             "design docs/superpowers/specs/2026-11-30-fm27-forum-research-changes-design.md, Part 1: a cell over \(measured.cap) "
                + "times its expected value is held there, so one thin cell cannot swamp an attribute's weight"),
            ("fm26Emphasis", .carriedOverFM26,
             "the FM26 position weight tables in rating_tables.json (rating_calculator.py POSITION_WEIGHTS, branch "
                + "customizable-tactics), for every attribute and position Purity's outfield campaign did not measure; "
                + "owner's decision of 13 November 2026 to fill FM27 gaps from FM26 research; spec 8.4"),
            ("fm26EmphasisShare", .derived,
             "spec 8.4, the engine-tests profile's share of 0.5 carried into this profile for the seven positions Purity "
                + "had no player at; with the cap, it keeps every FM26 multiplier between \(1 - file.fm26Emphasis.share) and "
                + "\(1 - file.fm26Emphasis.share + file.fm26Emphasis.share * file.fm26Emphasis.cap)"),
            ("fm26EmphasisCap", .derived,
             "spec 8.4, the engine-tests profile's cap of 2 carried into this profile for the seven positions Purity "
                + "had no player at; with the share, it keeps every FM26 multiplier between \(1 - file.fm26Emphasis.share) and "
                + "\(1 - file.fm26Emphasis.share + file.fm26Emphasis.share * file.fm26Emphasis.cap)"),
        ]
        return RatingProfile(
            id: "fm27-four-tactic-tests", name: "FM27 four-tactic tests",
            tables: RatingTables(positionWeights: weights, consensusBonuses: [:], thresholds: [:]), curves: curves,
            positionShare: common.positionShare, roleShare: common.roleShare, consensusShare: common.consensusShare,
            goalkeeperPositionShare: common.goalkeeperPositionShare, goalkeeperRoleShare: common.goalkeeperRoleShare,
            roleScoreRule: common.rule, weakerFootWeights: footWeights, weakerFootCurve: footCurve,
            evidence: tables + goalkeeperEntries(common) + entries(common.positionShare, common.roleShare, common.consensusShare, common.rule))
    }

    // MARK: - What the two FM27 profiles share

    private struct GoalkeeperFile: Decodable { let pointsPerSeasonPerAttributePoint: [String: Double]; let roleShare: Double }

    private static var outfieldPositions: [Position] {
        Position.allCases.filter { $0 != .goalkeeper }.sorted { $0.rawValue < $1.rawValue }
    }

    private static func decode<T: Decodable>(_ type: T.Type, from json: Data, in r: Resource) throws -> T {
        do { return try JSONDecoder().decode(type, from: json) } catch let error as DecodingError {
            throw CatalogError.malformed(reason: "\(r.subject) cannot be read: \(ErrorDescriptions.describe(error))")
        }
    }

    /// The outfield base weights in a fixed order, none negative.
    private static func outfieldBase(_ table: [String: Double], in r: Resource) throws -> [(key: Attribute, value: Double)] {
        let base = try attributes(table, in: "outfieldBaseWeights", resource: r)
        if let negative = inFixedOrder(base).first(where: { $0.value < 0 }) {
            throw CatalogError.malformed(reason: "\(r.subject) gives \(negative.key.rawValue) a negative base weight")
        }
        return inFixedOrder(base)
    }

    private static func checkEmphasis(share: Double, cap: Double, section: String, in r: Resource) throws {
        guard (0...1).contains(share) else {
            throw CatalogError.malformed(reason: "\(r.subject)'s \(section) share must be from 0 to 1, not \(share)")
        }
        guard cap >= 1 else {
            throw CatalogError.malformed(reason: "\(r.subject)'s \(section) cap must be at least 1, not \(cap)")
        }
    }

    /// Positional emphasis from the FM26 tables (spec 8.4). For each attribute, r is its FM26 weight at the position
    /// over its mean FM26 weight across the thirteen outfield positions (a position without it counts 0; r is 1 when
    /// FM26 weighs it nowhere), and the multiplier is (1 - share) + share × min(r, cap). Sums run over positions in
    /// sorted order, so the result repeats exactly.
    private static func fm26Multipliers(for attributes: [Attribute], carriedOver: RatingProfile, share: Double, cap: Double)
        -> [Position: [Attribute: Double]] {
        let fm26 = carriedOver.tables.positionWeights
        var result: [Position: [Attribute: Double]] = [:]
        for attribute in attributes {
            let mean = outfieldPositions.reduce(0) { $0 + (fm26[$1]?[attribute] ?? 0) } / Double(outfieldPositions.count)
            for position in outfieldPositions {
                let r = mean == 0 ? 1 : (fm26[position]?[attribute] ?? 0) / mean
                result[position, default: [:]][attribute] = (1 - share) + share * min(r, cap)
            }
        }
        return result
    }

    /// A goalkeeper's weights are the measured effect of each attribute on results, each over their sum.
    private static func goalkeeperWeights(_ file: GoalkeeperFile, in r: Resource) throws
        -> (weights: [Attribute: Double], roleShare: Double) {
        let measured = try attributes(file.pointsPerSeasonPerAttributePoint, in: "goalkeeper", resource: r)
        if let negative = inFixedOrder(measured).first(where: { $0.value < 0 }) {
            throw CatalogError.malformed(reason: "\(r.subject) gives a goalkeeper's \(negative.key.rawValue) a negative weight")
        }
        let weights = try normalised(inFixedOrder(measured).filter { $0.value > 0 }.map { ($0.key, $0.value) }, for: .goalkeeper, in: r)
        guard (0...1).contains(file.roleShare) else {
            throw CatalogError.malformed(
                reason: "\(r.subject)'s goalkeeper roleShare must be from 0 to 1, not \(file.roleShare)")
        }
        return (weights, file.roleShare)
    }

    private struct CommonParameters {
        let positionShare: Parameter<Double>, roleShare: Parameter<Double>, consensusShare: Parameter<Double>
        let goalkeeperPositionShare: Parameter<Double>, goalkeeperRoleShare: Parameter<Double>
        let rule: Parameter<RoleScoreRule>
    }

    /// `outfieldRole` is the role score's share of an outfield rating where a profile has its own, with its evidence
    /// and source; the position score has the rest. Without it the shares are recommendation C's 0.70 and 0.30.
    private static func commonParameters(goalkeeperRole: Double,
                                         outfieldRole: (share: Double, evidence: Evidence, source: String)? = nil)
        -> CommonParameters {
        func derived<V>(_ value: V, _ source: String) -> Parameter<V> { Parameter(value, .derived, source: "\(research), \(source)") }
        let goalkeeperSource = "docs/Research/fm27-goalkeeper-attributes.md: no test of a goalkeeper's role exists, and the "
            + "roles' key attributes count several that the FM27 goalkeeper tests found to have no measurable effect "
            + "(Communication, Positioning, Kicking, One on Ones, Decisions), so a goalkeeper is rated on the measured "
            + "weights alone; the tool's call of 28 November 2026, the owner's to change"
        return CommonParameters(
            positionShare: outfieldRole.map { Parameter(1 - $0.share, $0.evidence, source: $0.source) }
                ?? derived(0.70, "recommendation C (about 70% engine-weighted position score)"),
            roleShare: outfieldRole.map { Parameter($0.share, $0.evidence, source: $0.source) }
                ?? derived(0.30, "recommendation C (about 30% role score from key attributes)"),
            consensusShare: derived(0.0, "recommendation C folds the 5% consensus bonus into the role score"),
            goalkeeperPositionShare: Parameter(1 - goalkeeperRole, .derived, source: goalkeeperSource),
            goalkeeperRoleShare: Parameter(goalkeeperRole, .derived, source: goalkeeperSource),
            rule: derived(RoleScoreRule.keyWithPreferableTieBreak(preferableShare: 0.05),
                          "recommendation C: key attributes only, preferable attributes at most a 5% tie-breaker, "
                              + "following FM27Manager's match with the game's role stars"))
    }

    private static func goalkeeperEntries(_ common: CommonParameters) -> [(name: String, evidence: Evidence, source: String)] {
        [("goalkeeperWeights", .fm27Measured,
          "docs/Research/fm27-goalkeeper-attributes.md: league points a season for each attribute point, from Purity's "
              + "FM27 goalkeeper campaign on FM-Arena (200,000 simulated matches on the build of 12 November 2026, 27.0.x; "
              + "not measured again on 27.1.0), each over their sum. Agility, Reflexes, Aerial Reach and Concentration are "
              + "confirmed there; Acceleration, Command Of Area, Handling and Anticipation lean positive and are not "
              + "confirmed, and are counted at their measured size (the tool's call of 28 November 2026). An attribute "
              + "tested and found to have no measurable effect has no weight. One Premier League goalkeeper was tested, "
              + "and attributes under 8 thinly. Replaces the carried-over table, which had no stated source"),
         ("goalkeeperPositionShare", common.goalkeeperPositionShare.evidence, common.goalkeeperPositionShare.source),
         ("goalkeeperRoleShare", common.goalkeeperRoleShare.evidence, common.goalkeeperRoleShare.source)]
    }

    /// The cumulative curve for each attribute with slopes: per-point slopes within each band, the last band's slope
    /// continued to 20, divided by the value at 20 so the curve runs from 0 at 1 to 1 at 20.
    private static func curves(slopes: [Attribute: [Double]], bands: [[Int]], in r: Resource) throws
        -> [Attribute: [CurvePoint]] {
        _ = try checkedBands(bands, in: r)
        var curves: [Attribute: [CurvePoint]] = [:]
        for (attribute, perPoint) in inFixedOrder(slopes) {
            if let curve = try cumulativeCurve(perPoint: perPoint, bands: bands, for: attribute.rawValue,
                                               section: "curveSlopesPerPoint", in: r) {
                curves[attribute] = curve
            }
        }
        return curves
    }

    private static func checkedBands(_ bands: [[Int]], in r: Resource) throws -> [[Int]] {
        guard !bands.isEmpty else { throw CatalogError.malformed(reason: "\(r.subject) has no curve bands") }
        var start = 1
        for band in bands {
            guard band.count == 2, band[0] == start, band[1] > band[0], band[1] <= 20 else {
                throw CatalogError.malformed(reason: "\(r.subject)'s curve bands must run on from 1 without gaps")
            }
            start = band[1]
        }
        return bands
    }

    /// One curve from its per-point slopes, or nil when every slope is 0 (the caller decides what that means).
    private static func cumulativeCurve(perPoint: [Double], bands: [[Int]], for name: String, section: String,
                                        in r: Resource) throws -> [CurvePoint]? {
        let bands = try checkedBands(bands, in: r)
        guard perPoint.count == bands.count else {
            throw CatalogError.malformed(
                reason: "\(r.subject) gives \(name == section ? "the weaker foot" : name) \(perPoint.count) slopes for \(bands.count) bands in \(section)")
        }
        guard perPoint.allSatisfy({ $0 >= 0 }) else {
            throw CatalogError.malformed(reason: "\(r.subject) gives \(name) a negative slope")
        }
        guard perPoint.contains(where: { $0 > 0 }) else { return nil }
        var cumulative = [0.0]   // at 1
        for v in 2...20 {
            // The band holding the step from v - 1 to v; past the last band, the last band's slope.
            let band = bands.firstIndex { $0[0] <= v - 1 && v <= $0[1] } ?? bands.count - 1
            cumulative.append(cumulative[cumulative.count - 1] + perPoint[band])
        }
        let top = cumulative[cumulative.count - 1]
        return cumulative.enumerated().map { CurvePoint(x: Double($0.offset + 1), factor: $0.element / top) }
    }

    // MARK: - Helpers

    private static func attributes<V>(_ table: [String: V], in owner: String, resource: Resource) throws -> [Attribute: V] {
        var result: [Attribute: V] = [:]
        for (name, value) in table.sorted(by: { $0.key < $1.key }) {
            guard let attribute = Attribute(catalogName: name) else {
                throw unknownAttribute(name, in: owner, resource: resource)
            }
            result[attribute] = value
        }
        return result
    }

    /// Names the resource and the section, so the sentence does not read as though a role were at fault.
    private static func unknownAttribute(_ name: String, in section: String, resource: Resource) -> CatalogError {
        .malformed(reason: "\(resource.file) names an attribute the engine does not know in \(section): \(name)")
    }

    /// Divides each weight by the total, summed in the order given (a fixed order, so the result is reproducible).
    /// `total` is the sum when omitted; a caller that shares the whole with another term passes the larger total.
    private static func normalised(_ weights: [(Attribute, Double)], for position: Position, in r: Resource,
                                   dividingBy total: Double? = nil) throws -> [Attribute: Double] {
        let sum = weights.reduce(0) { $0 + $1.1 }
        let total = total ?? sum
        guard sum > 0, total > 0 else {
            throw CatalogError.malformed(reason: "\(r.subject) leaves no weights for \(position.rawValue)")
        }
        return Dictionary(uniqueKeysWithValues: weights.map { ($0.0, $0.1 / total) })
    }

    private static func inFixedOrder<V>(_ table: [Attribute: V]) -> [(key: Attribute, value: V)] {
        table.sorted { $0.key.rawValue < $1.key.rawValue }
    }

    private static func entries(_ positionShare: Parameter<Double>, _ roleShare: Parameter<Double>,
                                _ consensusShare: Parameter<Double>, _ rule: Parameter<RoleScoreRule>)
        -> [(name: String, evidence: Evidence, source: String)] {
        [("positionShare", positionShare.evidence, positionShare.source),
         ("roleShare", roleShare.evidence, roleShare.source),
         ("consensusShare", consensusShare.evidence, consensusShare.source),
         ("roleScoreRule", rule.evidence, rule.source)]
    }
}
