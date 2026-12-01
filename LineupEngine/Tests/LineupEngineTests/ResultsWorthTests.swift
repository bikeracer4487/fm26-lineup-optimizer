import Foundation
import Testing
@testable import LineupEngine

@Suite struct ResultsWorthTests {
    let parameters = EngineParameters.fm27

    private func slot(ip: Position, oop: Position) -> SlotAssignment {
        let ipRole = Role(name: "Probe", phase: .inPossession, positions: [ip], key: [], preferable: [])
        let oopRole = Role(name: "Probe", phase: .outOfPossession, positions: [oop], key: [], preferable: [])
        return SlotAssignment(slot: .AM_C, ipPosition: ip, ipRole: ipRole, oopSlot: .AM_C, oopPosition: oop, oopRole: oopRole)
    }

    private func points(_ figure: ResultsFigure) -> Double? {
        if case .points(let value) = figure { value } else { nil }
    }

    private func expectPoints(_ figure: ResultsFigure, _ expected: Double, _ comment: Comment? = nil) {
        guard let value = points(figure) else { Issue.record("not measured"); return }
        #expect(abs(value - expected) < 1e-9, comment)
    }

    private func figure(_ attributes: [Attribute: Int], ip: Position, oop: Position) throws -> ResultsFigure {
        let better = Player.fixture(name: "Better", attributes: attributes)
        return try ResultsWorth.figure(of: better, over: Player.fixture(name: "Other"), in: slot(ip: ip, oop: oop), parameters: parameters)
    }

    @Test func twoMorePaceAtStrikerIsWorthOnePointTwo() throws {
        expectPoints(try figure([.pace: 12], ip: .striker, oop: .striker), 1.20)
    }

    @Test func aLowerLevelCountsAgainstHim() throws {
        expectPoints(try figure([.pace: 12, .finishing: 7], ip: .striker, oop: .striker), 0.54)
    }

    @Test func anAttributeTheTestDidNotConfirmChangesNothing() throws {
        expectPoints(try figure([.passing: 20, .technique: 20], ip: .striker, oop: .striker), 0)
    }

    @Test func defensiveMidfielderCountsAccelerationAlone() throws {
        expectPoints(try figure([.acceleration: 13, .pace: 15], ip: .defensiveMidfielder, oop: .defensiveMidfielder), 0.51)
    }

    @Test func aSlotOfTwoTestedPositionsIsBlendedAsTheRatingIs() throws {
        let s = slot(ip: .wingBackLeft, oop: .defenderCentral)
        let w = RatingEngine.inPossessionWeight(for: s, parameters: parameters)
        #expect(w == parameters.defensivePhaseWeightIP.value)
        expectPoints(try figure([.jumpingReach: 14], ip: .wingBackLeft, oop: .defenderCentral), w * 0.36 + (1 - w) * 1.00)
    }

    @Test func theInPossessionWeightIsTheOtherWeightWhenTheOutOfPossessionPositionIsNotDefensive() throws {
        let s = slot(ip: .striker, oop: .attackingMidCentral)
        #expect(RatingEngine.inPossessionWeight(for: s, parameters: parameters) == parameters.otherPhaseWeightIP.value)
        let w = parameters.otherPhaseWeightIP.value
        expectPoints(try figure([.pace: 12], ip: .striker, oop: .attackingMidCentral), w * 1.20 + (1 - w) * 0.58)
    }

    @Test func eitherPositionUntestedIsNotMeasured() throws {
        #expect(try figure([.pace: 20], ip: .attackingMidLeft, oop: .midfielderLeft) == .notMeasured)
        #expect(try figure([.pace: 20], ip: .wingBackLeft, oop: .defenderLeft) == .notMeasured)
    }

    @Test func theGoalkeepersFourValuesAreTheRatingProfilesSoTheyCannotDrift() throws {
        let rules = try #require(parameters.resultsWorthRules.value.pointsPerLevel[.goalkeeper])
        #expect(Set(rules.keys) == [.agility, .reflexes, .aerialReach, .concentration])
        for object in [try RatingProfile.fm27ResourceObject(), try RatingProfile.fourTacticResourceObject()] {
            let goalkeeper = try #require(object["goalkeeper"] as? [String: Any])
            let measured = try #require(goalkeeper["pointsPerSeasonPerAttributePoint"] as? [String: Double])
            for (attribute, points) in rules {
                #expect(measured[attribute.rawValue] == points, "\(attribute.rawValue)")
            }
        }
    }

    @Test func goalkeeperHasAFigure() throws {
        expectPoints(try figure([.agility: 12, .reflexes: 11], ip: .goalkeeper, oop: .goalkeeper), 1.45)
    }

    @Test func aMissingAttributeNamesThePlayer() throws {
        var gap = Player.fixture(name: "Gap Player")
        gap.attributes[.pace] = nil
        let s = slot(ip: .striker, oop: .striker)
        #expect(throws: RatingError.missingAttribute(player: "Gap Player", attribute: .pace)) {
            try ResultsWorth.figure(of: gap, over: Player.fixture(name: "Other"), in: s, parameters: parameters)
        }
        #expect(throws: RatingError.missingAttribute(player: "Gap Player", attribute: .pace)) {
            try ResultsWorth.figure(of: Player.fixture(name: "Other"), over: gap, in: s, parameters: parameters)
        }
    }

    @Test func theSamePlayerTwiceIsZero() throws {
        let p = Player.fixture(name: "Same", attributes: [.pace: 17])
        expectPoints(try ResultsWorth.figure(of: p, over: p, in: slot(ip: .striker, oop: .striker), parameters: parameters), 0)
    }

    @Test func theRulesAreMeasuredWithASourceAndWingBacksShareARow() {
        let entry = parameters.all.first { $0.name == "resultsWorthRules" }
        #expect(entry?.evidence == .fm27Measured)
        #expect(entry?.source.isEmpty == false)
        let table = parameters.resultsWorthRules.value.pointsPerLevel
        #expect(table[.wingBackLeft] == table[.wingBackRight])
        #expect(table.count == 7)
        #expect(MemoryLayout<EngineParameters>.size <= 1024)
    }

    @Test func problemsAreFoundInTheRules() {
        #expect(ResultsWorth.problems(in: parameters.resultsWorthRules.value).isEmpty)
        func found(_ edit: (inout ResultsWorthRules) -> Void) -> [String] {
            var r = parameters.resultsWorthRules.value; edit(&r); return ResultsWorth.problems(in: r)
        }
        for sentences in [found { $0.pointsPerLevel[.striker]?[.pace] = -0.1 },
                          found { $0.pointsPerLevel[.striker]?[.pace] = .nan },
                          found { $0.pointsPerLevel[.striker] = [:] }] {
            #expect(sentences.count == 1)
            #expect(sentences.first?.contains("resultsWorthRules") == true)
        }
        var bad = parameters
        bad.resultsWorthRules = Parameter(ResultsWorthRules(pointsPerLevel: [.striker: [:]]), .derived, source: "test")
        #expect(FitnessModel.problems(in: bad).contains { $0.contains("resultsWorthRules") })
        #expect(!FitnessModel.problems(in: .fm27).contains { $0.contains("resultsWorthRules") })
    }
}
