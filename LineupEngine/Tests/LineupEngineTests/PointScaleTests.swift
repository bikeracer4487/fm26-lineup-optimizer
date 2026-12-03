import Foundation
import Testing
@testable import LineupEngine

@Suite struct PointScaleTests {
    @Test func aCostOfNothingIsExactlyOne() {
        #expect(PointScale.tenth.factor(pointsLower: 0) == 1)
        #expect(PointScale.tenth.factor(pointsLower: -2) == 1)
    }

    @Test func betweenWholePointsItIsAStraightLine() {
        let scale = PointScale(shares: [1, 0.9, 0.7])
        #expect(abs(scale.factor(pointsLower: 1.5) - 0.8) < 1e-12)
        #expect(scale.factor(pointsLower: 1) == 0.9)
    }

    @Test func pastTheLastPointItKeepsFallingAndStopsAtNothing() {
        let scale = PointScale(shares: [1, 0.9, 0.7])
        #expect(abs(scale.factor(pointsLower: 3) - 0.5) < 1e-12)
        #expect(scale.factor(pointsLower: 40) == 0)
        #expect(PointScale(shares: [1]).factor(pointsLower: 5) == 1)
    }

    @Test func theCapturedSquadsScale() throws {
        let scale = try capturedSquadScale(depth: 7)
        // The best eleven moved a little when a position rating's cost became the measured one (2 December 2026), and a
        // point on every attribute became a slightly larger share of a rating when the role score's share fell to 0.05
        // and the lab's cells were set (3 December 2026; it was 0.8982, 0.7906, 0.6796, 0.5694, 0.4621, 0.3595, 0.2656).
        let expected = [1, 0.8964, 0.7879, 0.6780, 0.5666, 0.4589, 0.3554, 0.2609]
        #expect(scale.shares.count == 8)
        for (got, want) in zip(scale.shares, expected) { #expect(abs(got - want) < 0.0005) }
    }

    /// The "New" column of the jadedness design's table (section 7.3), on the captured squad's scale, to two decimals.
    /// One figure moved when a point on every attribute became a slightly larger share of a rating (3 December 2026):
    /// a sharp player at 600 is 0.9746, which the table had as 0.98.
    @Test(arguments: [(1.0, 500, 0.99), (1.0, 600, 0.97), (1.0, 700, 0.95), (1.0, 850, 0.91), (1.0, 1000, 0.87),
                      (0.75, 600, 0.84), (0.75, 700, 0.82), (0.75, 1000, 0.78), (0.60, 700, 0.78), (0.60, 1000, 0.78),
                      (0.35, 600, 0.78), (0.35, 300, 0.71)])
    func onTheCapturedSquadAJadedPlayersSharpnessFactor(_ sharpness: Double, _ jadedness: Int, _ expected: Double) throws {
        let scale = try PointScaleFixture.capturedSquadScale(depth: 7)
        let f = FitnessModel.factors(condition: 1, sharpness: sharpness, jadedness: jadedness, scale: scale, parameters: .fm27)
        #expect((f.sharpness * 100).rounded() / 100 == expected, "\(f.sharpness)")
    }

    @Test func aBetterSquadHasAMilderScale() throws {
        let captured = try PointScaleFixture.capturedSquadScale(depth: 7)
        let better = try PointScaleFixture.capturedSquadScale(depth: 7, raisedBy: 2)
        #expect(better.shares[4] > captured.shares[4])
    }

    @Test func theSharesNeverRiseAndNeverGoBelowNothing() throws {
        let tactic = try PointScaleFixture.tactic()
        let assignments = try tactic.assignments(catalog: RoleCatalog.fm27())
        var attributes: [Attribute: Int] = [:]
        for (i, attribute) in Attribute.allCases.enumerated() { attributes[attribute] = i % 2 == 0 ? 1 : 2 }
        let players = assignments.map { assignment in
            Player.fixture(name: "P \(assignment.slot.rawValue)", attributes: attributes,
                           familiarity: Dictionary(uniqueKeysWithValues: Set([assignment.ipPosition, assignment.oopPosition]).map { ($0, 20) }))
        }
        let scale = try PointScaleFixture.selector().pointScale(tactic: tactic, players: players, ownClub: PointScaleFixture.ownClub, depth: 7)
        #expect(scale.shares.count == 8)
        #expect(scale.shares[0] == 1)
        for (before, after) in zip(scale.shares, scale.shares.dropFirst()) { #expect(after <= before) }
        #expect(scale.shares.allSatisfy { $0 >= 0 })
    }

    @Test func theOrderPlayersAreHandedInDoesNotMatter() throws {
        let forwards = try PointScaleFixture.capturedSquadScale(depth: 7)
        let backwards = try PointScaleFixture.capturedSquadScale(depth: 7, reversed: true)
        #expect(forwards.shares == backwards.shares)
    }

    @Test func withNoOutfieldStarterItIsTheGoalkeepers() throws {
        let keeper = Player.fixture(name: "Keeper", all: 14, familiarity: [.goalkeeper: 20])
        let scale = try PointScaleFixture.selector().pointScale(tactic: PointScaleFixture.tactic(), players: [keeper],
                                                                ownClub: PointScaleFixture.ownClub, depth: 3)
        #expect(scale.shares.count == 4)
        #expect(scale.shares[1] < 1)
    }

    @Test func withEveryoneOutOnLoanThereIsNobodyToMeasureOn() throws {
        let players = ["One", "Two"].map { Player.fixture(name: $0, all: 14, loanedTo: "Elsewhere FC") }
        let scale = try PointScaleFixture.selector().pointScale(tactic: PointScaleFixture.tactic(), players: players,
                                                                ownClub: PointScaleFixture.ownClub, depth: 3)
        #expect(scale.shares == [1])
    }

    @Test func withNobodyItHasOnePoint() throws {
        let scale = try PointScaleFixture.selector().pointScale(tactic: PointScaleFixture.tactic(), players: [],
                                                                ownClub: PointScaleFixture.ownClub, depth: 7)
        #expect(scale.shares == [1])
        #expect(scale.factor(pointsLower: 3) == 1)
    }

    @Test func theFeetAreLeftAlone() throws {
        let tactic = try PointScaleFixture.tactic()
        let assignments = try tactic.assignments(catalog: RoleCatalog.fm27())
        let engine = try PointScaleFixture.engine()
        let outfield = assignments.filter { $0.ipPosition != .goalkeeper }
        let players = outfield.map { assignment in
            Player.fixture(name: "P \(assignment.slot.rawValue)", all: 12, attributes: [.leftFoot: 9, .rightFoot: 18],
                           familiarity: Dictionary(uniqueKeysWithValues: Set([assignment.ipPosition, assignment.oopPosition]).map { ($0, 20) }))
        }
        let starters = zip(players, outfield).map { (player: $0, assignment: $1) }
        let measured = try PointScale.measure(over: starters, engine: engine, depth: 1)

        func handShare(lowerFeet: Bool) throws -> Double {
            var before = 0.0, after = 0.0
            for starter in starters {
                before += try engine.rating(for: starter.player, in: starter.assignment).value
                var shifted = starter.player
                for (attribute, value) in shifted.attributes where lowerFeet || (attribute != .leftFoot && attribute != .rightFoot) {
                    shifted.attributes[attribute] = max(1, value - 1)
                }
                after += try engine.rating(for: shifted, in: starter.assignment).value
            }
            return after / before
        }
        #expect(measured.shares[1] == (try handShare(lowerFeet: false)))
        #expect(measured.shares[1] != (try handShare(lowerFeet: true)))
    }
}
