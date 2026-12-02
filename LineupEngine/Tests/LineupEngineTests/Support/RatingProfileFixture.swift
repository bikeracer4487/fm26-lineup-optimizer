import Foundation
import Testing
@testable import LineupEngine

extension RatingProfile {
    /// This profile with its tables replaced, for tests that need custom tables.
    func with(tables: RatingTables) -> RatingProfile {
        RatingProfile(id: id, name: name, tables: tables, curves: curves, positionShare: positionShare, roleShare: roleShare,
                      consensusShare: consensusShare, goalkeeperPositionShare: goalkeeperPositionShare,
                      goalkeeperRoleShare: goalkeeperRoleShare, roleScoreRule: roleScoreRule,
                      weakerFootWeights: weakerFootWeights, weakerFootCurve: weakerFootCurve, evidence: evidence)
    }

    /// This profile with its curves replaced.
    func with(curves: [Attribute: [CurvePoint]]) -> RatingProfile {
        RatingProfile(id: id, name: name, tables: tables, curves: curves, positionShare: positionShare, roleShare: roleShare,
                      consensusShare: consensusShare, goalkeeperPositionShare: goalkeeperPositionShare,
                      goalkeeperRoleShare: goalkeeperRoleShare, roleScoreRule: roleScoreRule,
                      weakerFootWeights: weakerFootWeights, weakerFootCurve: weakerFootCurve, evidence: evidence)
    }

    /// This profile with a weaker-foot weight at `positions` and the straight-line curve from level 1 to 20.
    func with(weakerFootWeight weight: Double, at positions: [Position]) -> RatingProfile {
        RatingProfile(id: id, name: name, tables: tables, curves: curves, positionShare: positionShare, roleShare: roleShare,
                      consensusShare: consensusShare, goalkeeperPositionShare: goalkeeperPositionShare,
                      goalkeeperRoleShare: goalkeeperRoleShare, roleScoreRule: roleScoreRule,
                      weakerFootWeights: Dictionary(uniqueKeysWithValues: positions.map { ($0, weight) }),
                      weakerFootCurve: [CurvePoint(x: 1, factor: 0), CurvePoint(x: 20, factor: 1)], evidence: evidence)
    }

    /// The engine-tests profile's numbers, the standard until 30 November 2026, kept as a fixture.
    static func fm27ResourceObject() throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: Fixtures.data("profiles/rating_profile_fm27.json")) as! [String: Any]
    }

    /// The engine-tests profile, which only the tests can build since the clean-up.
    static func engineTests() throws -> RatingProfile { try fm27(from: fm27ResourceObject()) }

    /// A profile by id: one of `all()`, or the tests' own engine-tests profile.
    static func named(_ id: String) throws -> RatingProfile {
        if id == "fm27-engine-tests" { return try engineTests() }
        return try #require(try all().first { $0.id == id }, "no profile has the id \(id)")
    }

    /// The library's `rating_profile_fm27_four_tactics.json` as a JSON object, read from the source tree.
    static func fourTacticResourceObject() throws -> [String: Any] {
        try resourceObject(named: "rating_profile_fm27_four_tactics")
    }

    private static func resourceObject(named name: String) throws -> [String: Any] {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/LineupEngine/Resources/\(name).json")
        return try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
    }

    /// The four-tactic profile built from `object` through the same loader as the bundled resource.
    static func fourTactics(from object: [String: Any]) throws -> RatingProfile {
        try fm27FourTacticTests(json: JSONSerialization.data(withJSONObject: object), carriedOver: carriedOver())
    }

    /// The engine-tests profile built from `object` through its loader, which only the tests call since the clean-up.
    static func fm27(from object: [String: Any]) throws -> RatingProfile {
        try fm27EngineTests(json: JSONSerialization.data(withJSONObject: object), carriedOver: carriedOver())
    }

    /// The FM27 profile loaded with its positional emphasis set to `share` and `cap`.
    static func fm27(positionalEmphasisShare share: Double, cap: Double = 2.0) throws -> RatingProfile {
        var object = try fm27ResourceObject()
        object["positionalEmphasis"] = ["share": share, "cap": cap]
        return try fm27(from: object)
    }
}

extension RatingConfiguration {
    /// The FM27 configuration with the FM26 role thresholds switched back on.
    static let thresholdsOn = RatingConfiguration(appliesCurrentAbilityFactor: false, roundsLikeThePythonReference: false,
                                                  appliesRoleThresholds: true, usesFamiliarityCost: true)
}
