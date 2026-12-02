import Foundation
import Testing
@testable import LineupEngine

@Suite struct ElevensTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()

    func report(_ players: [Player], ownClub: String? = "Oxford City") throws -> ElevensReport {
        try Elevens.report(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                           profile: profile, parameters: .fm27OnTheOldLines)
    }

    @Test func theReportListsBothElevensInSlotOrderWithTheirRatings() throws {
        let r = try report(PlannerFixture.squad())
        let assignments = try tactic.assignments(catalog: catalog)
        #expect(r.first.map(\.slot) == assignments.map(\.slot))
        #expect(r.second.map(\.slot) == assignments.map(\.slot))
        #expect(r.unfilledFirst.isEmpty && r.unfilledSecond.isEmpty)
        let engine = RatingEngine(profile: profile, parameters: .fm27OnTheOldLines, configuration: .fm27)
        let squad = try PlannerFixture.squad()
        for place in r.first + r.second {
            let player = try #require(squad.first { $0.id == place.player })
            let assignment = try #require(assignments.first { $0.slot == place.slot })
            #expect(place.rating == (try engine.rating(for: player, in: assignment)))
            #expect(place.name == player.name)
            #expect(!place.isInjured)
        }
        #expect(r.first.map(\.player) == assignments.map { r.tiers.first[$0.slot]! })
        #expect(r.second.map(\.player) == assignments.map { r.tiers.second[$0.slot]! })
    }

    @Test func anInjuredFirstChoiceIsListedAndMarked() throws {
        let squad = try PlannerFixture.squad().map { p -> Player in
            var p = p; if p.id == PlannerFixture.id(.ST_C, "first") { p.isInjured = true }; return p
        }
        let r = try report(squad)
        let place = try #require(r.first.first { $0.slot == .ST_C })
        #expect(place.player == PlannerFixture.id(.ST_C, "first"))
        #expect(place.isInjured)
        #expect(r.first.filter(\.isInjured).count == 1)
        #expect(r.second.allSatisfy { !$0.isInjured })
    }

    @Test func averagesAreTheMeanOfTheRatings() throws {
        let r = try report(PlannerFixture.squad())
        let f = r.first.map(\.rating.value), s = r.second.map(\.rating.value)
        #expect(abs(try #require(r.firstAverage) - f.reduce(0, +) / Double(f.count)) < 1e-9)
        #expect(abs(try #require(r.secondAverage) - s.reduce(0, +) / Double(s.count)) < 1e-9)
        #expect(try #require(r.firstAverage) > #require(r.secondAverage))
    }

    @Test func aSquadOfFifteenLeavesSecondElevenSlotsUnfilled() throws {
        let all = try PlannerFixture.squad()
        let firsts = all.filter { $0.name.hasSuffix("first") }
        let seconds = all.filter { $0.name.hasSuffix("second") }.prefix(4)
        let r = try report(firsts + seconds)
        #expect(r.first.count == 11 && r.unfilledFirst.isEmpty)
        #expect(r.second.count == 4)
        #expect(r.unfilledSecond.count == 7)
        #expect(Set(r.unfilledSecond).isDisjoint(with: r.second.map(\.slot)))
        let mean = r.second.map(\.rating.value).reduce(0, +) / 4
        #expect(abs(try #require(r.secondAverage) - mean) < 1e-9)
    }

    @Test func noPlayersGivesEmptyElevensAndNoAverages() throws {
        let r = try report([])
        #expect(r.first.isEmpty && r.second.isEmpty)
        #expect(r.firstAverage == nil && r.secondAverage == nil)
        #expect(r.unfilledFirst.count == 11 && r.unfilledSecond.count == 11)
    }

    @Test func aPlayerOutOnLoanIsNotInTheElevens() throws {
        let squad = try PlannerFixture.squad().map { p -> Player in
            var p = p; if p.id == PlannerFixture.id(.AM_C, "first") { p.loanedTo = "Elsewhere FC"; p.isInjured = true }; return p
        }
        let r = try report(squad)
        #expect(!r.first.contains { $0.player == PlannerFixture.id(.AM_C, "first") })
        #expect(!r.second.contains { $0.player == PlannerFixture.id(.AM_C, "first") })
    }

    @Test func eachPlaceCarriesHisFamiliarityInEachPhase() throws {
        let name = PlannerFixture.name(.AM_L, "first")
        let squad = try PlannerFixture.squad().map { p -> Player in
            var p = p
            if p.name == name { p.familiarity[.attackingMidLeft] = 18; p.familiarity[.midfielderLeft] = 12 }
            return p
        }
        let r = try report(squad)
        let place = try #require(r.first.first { $0.slot == .AM_L })
        #expect(place.player == PlannerFixture.id(.AM_L, "first"))
        #expect(place.ipFamiliarity == 18 && place.oopFamiliarity == 12)
        #expect(!place.isOutOfPosition, "12 is above the cover line")
        let natural = try #require(r.first.first { $0.slot == .ST_C })
        #expect(natural.ipFamiliarity == 20 && natural.oopFamiliarity == 20)
    }

    /// The squad with both left attacking midfielders replaced by one player at `ip` and `oop` familiarity in the
    /// slot's in-possession and out-of-possession positions, and 1 everywhere else.
    func oneLeftAttackingMid(ip: Int, oop: Int) throws -> (report: ElevensReport, place: ElevenPlace) {
        let squad = try PlannerFixture.squad().filter { !$0.name.hasPrefix(SlotID.AM_L.rawValue + " ") }
            + [Player.fixture(name: "Odd One", all: 14, familiarity: [.attackingMidLeft: ip, .midfielderLeft: oop])]
        let r = try report(squad)
        return (r, try #require(r.first.first { $0.slot == .AM_L }))
    }

    @Test func aPlayerBelowTheCoverLineInEitherPhaseIsOutOfPosition() throws {
        let cover = EngineParameters.fm27OnTheOldLines.depthCoverFamiliarity.value
        let (r, place) = try oneLeftAttackingMid(ip: 20, oop: cover - 1)
        #expect(place.name == "Odd One")
        #expect(place.ipFamiliarity == 20 && place.oopFamiliarity == cover - 1)
        #expect(place.isOutOfPosition)
        #expect(r.first.filter(\.isOutOfPosition).count == 1)
        let (_, inPossession) = try oneLeftAttackingMid(ip: cover - 1, oop: 20)
        #expect(inPossession.name == "Odd One" && inPossession.isOutOfPosition)
    }

    @Test func onTheShippedLinesTheMarkIsStillAtTen() throws {
        // Everyone outfield is an option since 2 December 2026, and the mark keeps its own line, `outOfPositionBelow`.
        func place(ip: Int, oop: Int) throws -> ElevenPlace {
            let squad = try PlannerFixture.squad().filter { !$0.name.hasPrefix(SlotID.AM_L.rawValue + " ") }
                + [Player.fixture(name: "Odd One", all: 16, familiarity: [.attackingMidLeft: ip, .midfielderLeft: oop])]
            let r = try Elevens.report(tactic: tactic, players: squad, ownClub: "Oxford City", catalog: catalog, profile: profile,
                                       parameters: .shipped)
            return try #require(r.first.first { $0.name == "Odd One" })
        }
        #expect(try place(ip: 20, oop: 9).isOutOfPosition)
        #expect(try place(ip: 9, oop: 20).isOutOfPosition)
        #expect(try !place(ip: 10, oop: 10).isOutOfPosition)
        #expect(EngineParameters.shipped.depthCoverFamiliarity.value < 9)
    }

    @Test func aPlayerAtTheCoverLineInBothPhasesIsNotOutOfPosition() throws {
        let cover = EngineParameters.fm27OnTheOldLines.depthCoverFamiliarity.value
        let (r, place) = try oneLeftAttackingMid(ip: cover, oop: cover)
        #expect(place.name == "Odd One")
        #expect(!place.isOutOfPosition)
        #expect(r.first.allSatisfy { !$0.isOutOfPosition })
    }

    @Test func inputOrderDoesNotMatter() throws {
        let squad = try PlannerFixture.squad()
        let a = try report(squad)
        #expect(try report(squad.reversed()) == a)
        #expect(try report(Array(squad[7...] + squad[..<7])) == a)
    }
}
