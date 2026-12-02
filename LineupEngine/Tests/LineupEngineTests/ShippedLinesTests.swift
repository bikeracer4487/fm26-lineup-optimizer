import Foundation
import Testing
@testable import LineupEngine

/// What follows from the lines as shipped since 2 December 2026, on the shipped parameters: every outfield player is
/// an option in Depth, a player's own slots are those he is not out of position at, and Scouting lets the ratings
/// decide where an outfield place is filled out of position.
@Suite struct ShippedLinesTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()
    let parameters = EngineParameters.shipped

    func assignment(_ slot: SlotID) throws -> SlotAssignment {
        try #require(try tactic.assignments(catalog: catalog).first { $0.slot == slot })
    }

    func named(_ slot: SlotID, _ tier: String) -> String { PlannerFixture.name(slot, tier) }

    // MARK: A player's own slots

    @Test func ownSlotsStartAtTenInBothPhases() throws {
        func own(_ familiarity: [Position: Int], _ slot: SlotID) throws -> Bool {
            try Depth.isOwnSlot(Player.fixture(familiarity: familiarity), at: try assignment(slot), parameters: parameters)
        }
        #expect(try own([.attackingMidLeft: 10, .midfielderLeft: 10], .AM_L))
        #expect(try !own([.attackingMidLeft: 20, .midfielderLeft: 9], .AM_L))
        #expect(try !own([:], .D_CL))
        #expect(try own([.goalkeeper: 20], .GK))
        // He is an option there all the same.
        #expect(try Depth.isOption(Player.fixture(), at: try assignment(.D_CL), parameters: parameters))
    }

    @Test func aCandidateIsJudgedOnlyAtHisOwnSlots() throws {
        let candidate = Player.fixture(all: 14, familiarity: [.striker: 20, .attackingMidLeft: 10, .midfielderLeft: 10,
                                                               .attackingMidCentral: 9])
        let engine = RatingEngine(profile: profile, parameters: parameters, configuration: .fm27)
        let slots = try Scouting.playableSlots(for: candidate, assignments: try tactic.assignments(catalog: catalog),
                                               engine: engine, parameters: parameters)
        #expect(slots.map(\.assignment.slot) == [.AM_L, .ST_C])
    }

    // MARK: A place filled out of position

    /// The fixture squad without `removed`, with spare strikers at every attribute `levels`.
    func squad(without removed: [String], spares levels: [Int]) throws -> [Player] {
        try PlannerFixture.squad().filter { !removed.contains($0.name) }
            + levels.enumerated().map { Player.fixture(name: "Spare \($0.offset)", all: $0.element, familiarity: [.striker: 20]) }
    }

    @Test func aSecondChoiceOutOfPositionLeavesNoOpenPlace() throws {
        let players = try squad(without: [named(.AM_L, "second")], spares: [12])
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                         profile: profile, parameters: parameters)
        let place = try #require(elevens.second.first { $0.isOutOfPosition })
        #expect(place.slot != .GK)
        #expect(!Scouting.secondPlaceIsOpen(at: place.slot, in: elevens))
        // A slot with nobody in the second eleven is open, as before.
        let short = try Elevens.report(tactic: tactic, players: try squad(without: [named(.AM_L, "second")], spares: []),
                                       ownClub: "Oxford City", catalog: catalog, profile: profile, parameters: parameters)
        let empty = try #require(short.unfilledSecond.first)
        #expect(Scouting.secondPlaceIsOpen(at: empty, in: short))
    }

    @Test func aFirstChoiceOutOfPositionIsJudgedByHisRating() throws {
        // Both left attacking midfielders are gone and a spare striker as good as the first choices fills in: he costs
        // under 4% of his rating there, which is not weak, so the slot is no need.
        let players = try squad(without: [named(.AM_L, "first"), named(.AM_L, "second")], spares: [14, 12])
        let needs = try Scouting.needs(tactic: tactic, players: players, ownClub: "Oxford City", going: [], retraining: [],
                                       catalog: catalog, profile: profile, parameters: parameters)
        #expect(needs.elevens.first.first { $0.slot == .AM_L }?.isOutOfPosition == true)
        #expect(!needs.betterPlayers.contains { $0.slot == .AM_L })
    }

    @Test func anOutfieldPlayerInGoalIsStillNobody() throws {
        let players = try squad(without: [named(.GK, "first"), named(.GK, "second")], spares: [])
        let needs = try Scouting.needs(tactic: tactic, players: players, ownClub: "Oxford City", going: [], retraining: [],
                                       catalog: catalog, profile: profile, parameters: parameters)
        #expect(needs.betterPlayers.first { $0.slot == .GK }?.kind == .nobody)
        #expect(Scouting.secondPlaceIsOpen(at: .GK, in: needs.elevens))
    }

    // MARK: Retraining towards 10

    /// A right back with `left` at D (L), quick to retrain, in the fixture squad without its second left back.
    func training(leftBackFamiliarity left: Int) throws -> (report: TrainingReport, candidate: Player) {
        let candidate = Player.fixture(name: "Right Back", age: 20, all: 13, attributes: [.versatility: 14, .professionalism: 12],
                                       familiarity: [.defenderRight: 20, .defenderLeft: left], currentAbility: 100,
                                       potentialAbility: 120)
        let players = try PlannerFixture.squad().filter { $0.name != named(.D_L, "second") } + [candidate]
        return (try Training.report(tactics: [tactic], players: players, ownClub: "Oxford City", accepted: [], rejected: [],
                                    leaving: [], catalog: catalog, profile: profile, parameters: parameters), candidate)
    }

    @Test func aPlayerShortOfTenIsAdvisedToLearnThePosition() throws {
        let (report, candidate) = try training(leftBackFamiliarity: 8)
        let recommendation = try #require(report.recommendations.first { $0.choice.player == candidate.id })
        #expect(recommendation.choice.position == .defenderLeft && recommendation.currentFamiliarity == 8)
    }

    @Test func aPlayerAlreadyAtTenIsSolidAndIsNotAdvisedAgain() throws {
        let (report, candidate) = try training(leftBackFamiliarity: 12)
        #expect(!report.recommendations.contains { $0.choice.player == candidate.id })
        // He is the slot's second player who counts as cover, so the slot is not thin and nothing is asked of anyone.
        #expect(!report.recommendations.contains { $0.needs.contains { $0.slot == .D_L } })
        #expect(!report.needsWithoutCandidates.contains { $0.slot == .D_L })
    }
}
