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

    /// The striker's row is the lab's since 3 December 2026, about half Purity's (Pace was 0.60 a level).
    @Test func twoMorePaceAtStrikerIsWorthAboutHalfAPoint() throws {
        expectPoints(try figure([.pace: 11], ip: .striker, oop: .striker), 0.28)
        expectPoints(try figure([.pace: 12], ip: .striker, oop: .striker), 0.56)
    }

    @Test func aLowerLevelCountsAgainstHim() throws {
        // 2 × 0.28 for Pace less 3 × 0.22 for Finishing.
        expectPoints(try figure([.pace: 12, .finishing: 7], ip: .striker, oop: .striker), -0.10)
    }

    /// The table, cell for cell: the lab's rows fitted at the app's positions, and Purity's kept where the lab had no player.
    @Test func theTableIsTheLabsWhereItMeasuredAndPuritysElsewhere() {
        let table = parameters.resultsWorthRules.value.pointsPerLevel
        let wide: [Attribute: Double] = [.pace: 0.27, .stamina: 0.20, .acceleration: 0.20, .dribbling: 0.11, .jumpingReach: 0.08, .finishing: 0.22]
        let fullBack: [Attribute: Double] = [.pace: 0.24, .acceleration: 0.17, .stamina: 0.16, .jumpingReach: 0.15, .balance: 0.10,
                                             .anticipation: 0.08, .dribbling: 0.07, .composure: 0.06]
        let midfield: [Attribute: Double] = [.pace: 0.22, .acceleration: 0.19, .stamina: 0.14, .anticipation: 0.10]
        let wingBack: [Attribute: Double] = [.acceleration: 0.24, .pace: 0.29, .jumpingReach: 0.09, .stamina: 0.19, .anticipation: 0.12, .strength: 0.11]
        #expect(table[.striker] == [.pace: 0.28, .jumpingReach: 0.24, .acceleration: 0.20, .stamina: 0.14, .anticipation: 0.11,
                                    .balance: 0.10, .concentration: 0.10, .finishing: 0.22])
        #expect(table[.attackingMidLeft] == wide && table[.attackingMidRight] == wide)
        #expect(table[.defenderLeft] == fullBack && table[.defenderRight] == fullBack)
        #expect(table[.defenderCentral] == [.jumpingReach: 0.24, .acceleration: 0.20, .pace: 0.13, .balance: 0.09])
        #expect(table[.defensiveMidfielder] == midfield && table[.midfielderCentral] == midfield)
        // Purity's, as they were.
        #expect(table[.attackingMidCentral] == [.acceleration: 0.21, .pace: 0.29, .stamina: 0.13, .anticipation: 0.12, .strength: 0.18,
                                                .dribbling: 0.09, .balance: 0.08, .finishing: 0.08])
        #expect(table[.wingBackLeft] == wingBack && table[.wingBackRight] == wingBack)
        #expect(table[.goalkeeper] == [.agility: 0.50, .reflexes: 0.45, .aerialReach: 0.19, .concentration: 0.13])
        #expect(table[.midfielderLeft] == nil && table[.midfielderRight] == nil)
        #expect(table.count == 12)
    }

    @Test func theNewRowsGiveAFigureWhereThereWasNone() throws {
        expectPoints(try figure([.pace: 12], ip: .defenderLeft, oop: .defenderLeft), 0.48)
        expectPoints(try figure([.stamina: 13], ip: .attackingMidRight, oop: .attackingMidRight), 0.60)
        expectPoints(try figure([.anticipation: 11], ip: .midfielderCentral, oop: .midfielderCentral), 0.10)
        // A slot that is M (C) in possession and DM out of it blends two equal rows.
        expectPoints(try figure([.stamina: 11], ip: .midfielderCentral, oop: .defensiveMidfielder), 0.14)
        // Two levels of Pace at full back, as the sentence gives it.
        let comparison = ResultsComparison(slot: .D_L, against: PlayerID(key: "a"), againstName: "A",
                                           figure: try figure([.pace: 12], ip: .defenderLeft, oop: .defenderLeft),
                                           isGoalkeeperSlot: false, againstIsNextBest: false)
        #expect(AdvisorText.resultsLine(comparison) == "Worth about +0.5 league points a season over A (FM27 measured on one tactic).")
    }

    @Test func anAttributeTheTestDidNotConfirmChangesNothing() throws {
        expectPoints(try figure([.passing: 20, .technique: 20], ip: .striker, oop: .striker), 0)
    }

    /// The defensive midfielder's row was Acceleration alone (Purity's, 0.17) until 3 December 2026.
    @Test func theDefensiveMidfielderCountsTheLabsFour() throws {
        // 3 × 0.19 for Acceleration and 5 × 0.22 for Pace.
        expectPoints(try figure([.acceleration: 13, .pace: 15], ip: .defensiveMidfielder, oop: .defensiveMidfielder), 1.67)
        expectPoints(try figure([.jumpingReach: 20, .strength: 20], ip: .defensiveMidfielder, oop: .defensiveMidfielder), 0)
    }

    @Test func aSlotOfTwoTestedPositionsIsBlendedAsTheRatingIs() throws {
        let s = slot(ip: .wingBackLeft, oop: .defenderCentral)
        let w = RatingEngine.inPossessionWeight(for: s, parameters: parameters)
        #expect(w == parameters.defensivePhaseWeightIP.value)
        // Purity's wing back (0.09 a level) and the lab's centre back (0.24).
        expectPoints(try figure([.jumpingReach: 14], ip: .wingBackLeft, oop: .defenderCentral), w * 0.36 + (1 - w) * 0.96)
    }

    @Test func theInPossessionWeightIsTheOtherWeightWhenTheOutOfPossessionPositionIsNotDefensive() throws {
        let s = slot(ip: .striker, oop: .attackingMidCentral)
        #expect(RatingEngine.inPossessionWeight(for: s, parameters: parameters) == parameters.otherPhaseWeightIP.value)
        let w = parameters.otherPhaseWeightIP.value
        // The lab's striker (0.28 a level) and Purity's central attacking midfielder (0.29).
        expectPoints(try figure([.pace: 12], ip: .striker, oop: .attackingMidCentral), w * 0.56 + (1 - w) * 0.58)
    }

    @Test func eitherPositionUntestedIsNotMeasured() throws {
        // M (L) and M (R) have no row: no test had a player there.
        #expect(try figure([.pace: 20], ip: .attackingMidLeft, oop: .midfielderLeft) == .notMeasured)
        #expect(try figure([.pace: 20], ip: .midfielderRight, oop: .defenderRight) == .notMeasured)
        #expect(try figure([.pace: 20], ip: .midfielderLeft, oop: .midfielderLeft) == .notMeasured)
        // A wing back in possession who is a full back out of it has both since 3 December 2026.
        #expect(try figure([.pace: 20], ip: .wingBackLeft, oop: .defenderLeft) != .notMeasured)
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
        #expect(entry?.source.contains("FM27 Match Lab, Study 40") == true)
        #expect(entry?.source.contains("tools/lab_scoring/worth40.py") == true)
        #expect(entry?.source.contains("docs/Research/fm27-attribute-values-in-the-saved-tactic.md") == true)
        #expect(entry?.source.contains("Purity") == true)
        let table = parameters.resultsWorthRules.value.pointsPerLevel
        #expect(table[.wingBackLeft] == table[.wingBackRight])
        #expect(table.count == 12)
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
