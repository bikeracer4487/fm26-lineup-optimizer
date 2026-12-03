import Testing
@testable import LineupEngine

@Suite struct RiskRulesTests {
    private func exclusion(
        _ player: Player, loan: LoanStatus = .own, importance: Importance = .medium, isNextFixture: Bool = true,
        parameters: EngineParameters = .fm27
    ) throws -> Exclusion? {
        try RiskRules.exclusion(for: player, loan: loan, importance: importance, isNextFixture: isNextFixture, parameters: parameters)
    }

    /// A player at a condition and an Injury Proneness, everything else the fixture's.
    private func man(_ condition: Double, proneness: Int) -> Player {
        .fixture(attributes: [.injuryProneness: proneness], condition: condition)
    }

    private func below(_ condition: Double, _ floor: Double, prone: Bool = false) -> Exclusion {
        .belowConditionFloor(condition: condition, floor: floor, injuryProne: prone)
    }

    @Test func injuryComesFirstAndTheOwnerCanOverruleIt() throws {
        let player = Player.fixture(condition: 0.50, jadedness: 600, isInjured: true, isBanned: true)
        let result = try exclusion(player, loan: .loanedOut(to: "Wallingford"))
        #expect(result == .injured)
        // FMRTE says that he is injured, not whether he can play through it: the owner knows.
        #expect(RiskRules.canBeOverridden(.injured))
    }

    @Test func loanedOutPlayerIsExcluded() throws {
        let result = try exclusion(.fixture(), loan: .loanedOut(to: "Wallingford"))
        #expect(result == .outOnLoan(to: "Wallingford"))
        #expect(!RiskRules.canBeOverridden(.outOnLoan(to: "Wallingford")))
    }

    @Test func aLoanedInPlayerIsNotExcluded() throws {
        #expect(try exclusion(.fixture(), loan: .loanedIn(from: "Wallingford")) == nil)
        #expect(try exclusion(.fixture(), loan: .loanedIn(from: nil)) == nil)
    }

    @Test func aBanOnlyCountsForTheNextFixture() throws {
        let player = Player.fixture(isBanned: true)
        #expect(try exclusion(player, isNextFixture: true) == .banned)
        #expect(try exclusion(player, isNextFixture: false) == nil)
        #expect(RiskRules.canBeOverridden(.banned))
    }

    /// The floor is where FM27 Match Lab's Study 39 found injuries turn steep (it was 0.85, the old app's, until
    /// 3 December 2026).
    @Test func conditionFloorAppliesAtEveryImportance() throws {
        for importance in Importance.allCases {
            #expect(try exclusion(.fixture(condition: 0.69), importance: importance) == below(0.69, 0.70))
            #expect(try exclusion(.fixture(condition: 0.70), importance: importance) == nil)
        }
        #expect(RiskRules.canBeOverridden(below(0.69, 0.70)))
        #expect(RiskRules.canBeOverridden(below(0.72, 0.75, prone: true)))
    }

    @Test func theFloorIsSeventyAndSeventyFiveForTheInjuryProne() throws {
        #expect(try exclusion(man(0.69, proneness: 14)) == below(0.69, 0.70))
        #expect(try exclusion(man(0.70, proneness: 14)) == nil)
        #expect(try exclusion(man(0.74, proneness: 14)) == nil)
        #expect(try exclusion(man(0.74, proneness: 15)) == below(0.74, 0.75, prone: true))
        #expect(try exclusion(man(0.75, proneness: 15)) == nil)
        #expect(try exclusion(man(0.69, proneness: 20)) == below(0.69, 0.75, prone: true))
        #expect(try RiskRules.conditionFloor(for: man(1, proneness: 14), parameters: .fm27) == (0.70, false))
        #expect(try RiskRules.conditionFloor(for: man(1, proneness: 15), parameters: .fm27) == (0.75, true))
    }

    @Test func aRuleFloorNoHigherThanTheStandardOneChangesNothing() throws {
        // As the app hands the engine the owner's own floor: both numbers the same.
        func both(_ floor: Double) -> EngineParameters {
            var p = EngineParameters.fm27
            p.conditionFloor = Parameter(floor, .derived, source: "test")
            p.injuryProneFloor = Parameter(InjuryProneFloorRule(fromInjuryProneness: 15, floor: floor), .derived, source: "test")
            return p
        }
        #expect(try exclusion(man(0.79, proneness: 20), parameters: both(0.80)) == below(0.79, 0.80))
        #expect(try exclusion(man(0.80, proneness: 20), parameters: both(0.80)) == nil)
        #expect(try exclusion(man(0.60, proneness: 20), parameters: both(0.60)) == nil)
        #expect(try exclusion(man(0.59, proneness: 20), parameters: both(0.60)) == below(0.59, 0.60))
        // A standard floor above the rule's: the rule's is not the higher, so it is not the one that applies.
        var high = EngineParameters.fm27
        high.conditionFloor = Parameter(0.90, .derived, source: "test")
        #expect(try exclusion(man(0.80, proneness: 20), parameters: high) == below(0.80, 0.90))
        // The rule's own line is read from the parameters.
        var line = EngineParameters.fm27
        line.injuryProneFloor = Parameter(InjuryProneFloorRule(fromInjuryProneness: 12, floor: 0.80), .derived, source: "test")
        #expect(try exclusion(man(0.78, proneness: 12), parameters: line) == below(0.78, 0.80, prone: true))
        #expect(try exclusion(man(0.78, proneness: 11), parameters: line) == nil)
    }

    @Test func aPlayerWithNoInjuryPronenessIsAnErrorThatNamesHim() {
        var player = Player.fixture(name: "No Record")
        player.attributes[.injuryProneness] = nil
        #expect(throws: RatingError.missingAttribute(player: "No Record", attribute: .injuryProneness)) {
            try exclusion(player)
        }
        #expect(throws: RatingError.missingAttribute(player: "No Record", attribute: .injuryProneness)) {
            try RiskRules.conditionFloor(for: player, parameters: .fm27)
        }
    }

    @Test func aJadedPlayerSitsOutEverythingExceptHigh() throws {
        for importance in [Importance.medium, .low, .sharpness] {
            #expect(try exclusion(.fixture(jadedness: 401), importance: importance) == .jaded(401))
        }
        #expect(try exclusion(.fixture(jadedness: 401), importance: .high) == nil)
        for importance in Importance.allCases {
            #expect(try exclusion(.fixture(jadedness: 400), importance: importance) == nil)
        }
        #expect(RiskRules.canBeOverridden(.jaded(401)))
    }

    @Test func rejectedCanBeOverridden() {
        #expect(RiskRules.canBeOverridden(.rejected))
    }

    @Test func aFitOwnPlayerIsNotExcluded() throws {
        for importance in Importance.allCases {
            #expect(try exclusion(.fixture(condition: 1, sharpness: 1, jadedness: 0), importance: importance) == nil)
        }
    }
}
