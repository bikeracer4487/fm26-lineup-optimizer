import Foundation
import Testing
@testable import LineupEngine

@Suite struct RetrainingOptionsTests {
    let tactic = try! PlannerFixture.tactic()
    let catalog = try! RoleCatalog.fm27()
    let profile = try! RatingProfile.standard()

    func report(_ players: [Player], accepted: [Retraining] = [], rejected: Set<RetrainingChoice> = [],
                leaving: Set<PlayerID> = [], ownClub: String? = "Oxford City") throws -> RetrainingOptionsReport {
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                                         profile: profile, parameters: .fm27)
        return try RetrainingOptions.report(tactic: tactic, players: players, ownClub: ownClub, elevens: elevens,
                                            accepted: accepted, rejected: rejected, leaving: leaving, catalog: catalog, profile: profile,
                                            parameters: .fm27)
    }

    func named(_ slot: SlotID, _ tier: String) -> String { PlannerFixture.name(slot, tier) }
    func row(_ r: RetrainingOptionsReport, _ name: String) throws -> RetrainingOptionsRow { try #require(r.rows.first { $0.name == name }) }
    func column(_ r: RetrainingOptionsReport, _ slot: SlotID) throws -> Int {
        try #require(r.columns.firstIndex { $0.slots.contains(slot) })
    }
    func cell(_ r: RetrainingOptionsReport, _ name: String, _ slot: SlotID) throws -> RetrainingCell? {
        try row(r, name).cells[try column(r, slot)]
    }
    func assignment(_ slot: SlotID) throws -> SlotAssignment {
        try #require(try tactic.assignments(catalog: catalog).first { $0.slot == slot })
    }
    let day = Day(iso: "2026-11-13")!

    /// A versatile outsider: every attribute at `all`, natural in central midfield, which the tactic does not use.
    func outsider(_ name: String = "Outsider", all: Int = 16) -> Player {
        Player.fixture(name: name, all: all, familiarity: [.midfielderCentral: 20])
    }

    // MARK: The table

    @Test func slotsWithTheSamePositionsAndRolesShareAColumn() throws {
        let r = try report(try PlannerFixture.squad())
        #expect(r.columns.map(\.slots) == [[.GK], [.D_L], [.D_CL, .D_CR], [.D_R], [.DM_L, .DM_R], [.AM_L], [.AM_C], [.AM_R], [.ST_C]])
        let centre = r.columns[2]
        #expect(centre.ipPosition == .defenderCentral && centre.ipRole == "Ball-Playing Centre-Back")
        #expect(centre.oopPosition == .defenderCentral && centre.oopRole == "Centre-Back")
    }

    @Test func aCellHoldsHisRatingNowAndHisRatingIfHeWereNaturalThere() throws {
        let players = try PlannerFixture.squad()
        let r = try report(players)
        let back = try #require(players.first { $0.name == named(.D_L, "first") })
        let engine = RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27)
        // At his own slot he is natural: nothing to learn, and the two ratings are one.
        let own = try #require(try cell(r, back.name, .D_L))
        #expect(own.learns == nil && own.ratingIfNatural == own.ratingNow && own.familiarity == 20)
        #expect(own.ratingNow == (try engine.rating(for: back, in: try assignment(.D_L)).value))
        // At the left attacking midfield slot, which defends at left midfield, he is rated 1 at both.
        let wing = try #require(try cell(r, back.name, .AM_L))
        var natural = back
        natural.familiarity[.attackingMidLeft] = 20
        natural.familiarity[.midfielderLeft] = 20
        #expect(wing.ratingNow == (try engine.rating(for: back, in: try assignment(.AM_L)).value))
        #expect(wing.ratingIfNatural == (try engine.rating(for: natural, in: try assignment(.AM_L)).value))
        #expect(wing.ratingIfNatural > wing.ratingNow)
        #expect(wing.familiarity == 1)
        // The In Possession position is learnt first; with that at 20, the Out of Possession one.
        #expect(wing.learns == .attackingMidLeft)
        var half = players
        half[try #require(half.firstIndex { $0.name == back.name })].familiarity[.attackingMidLeft] = 20
        #expect(try cell(try report(half), back.name, .AM_L)?.learns == .midfielderLeft)
    }

    @Test func aGoalkeeperLearnsOnlyInGoalAndNobodyElseDoes() throws {
        let r = try report(try PlannerFixture.squad())
        let keeper = try row(r, named(.GK, "first"))
        #expect(keeper.cells.compactMap { $0 }.count == 1)
        #expect(keeper.cells[try column(r, .GK)] != nil)
        let back = try row(r, named(.D_L, "first"))
        #expect(back.cells[try column(r, .GK)] == nil)
        #expect(back.cells.compactMap { $0 }.count == r.columns.count - 1)
    }

    @Test func aRetrainingUnderWayIsMarkedOnItsCells() throws {
        let players = try PlannerFixture.squad()
        let id = PlannerFixture.id(.D_L, "first")
        let r = try report(players, accepted: [Retraining(player: id, position: .attackingMidLeft, acceptedOn: day)])
        #expect(try row(r, named(.D_L, "first")).learning == .attackingMidLeft)
        #expect(try cell(r, named(.D_L, "first"), .AM_L)?.isBeingLearnt == true)
        #expect(try cell(r, named(.D_L, "first"), .AM_R)?.isBeingLearnt == false)
        #expect(try row(r, named(.D_R, "first")).learning == nil)
    }

    @Test func thePlayersRunBySquadThenNameAndAPlayerOutOnLoanIsLeftOut() throws {
        var players = try PlannerFixture.squad()
        let youth = try #require(players.firstIndex { $0.name == named(.ST_C, "second") })
        players[youth].squad = .u21
        let away = try #require(players.firstIndex { $0.name == named(.AM_C, "second") })
        players[away].loanedTo = "Elsewhere"
        let r = try report(players)
        #expect(r.rows.count == 21)
        #expect(r.rows.last?.name == named(.ST_C, "second"))
        #expect(r.rows.dropLast().map(\.name) == r.rows.dropLast().map(\.name).sorted())
        #expect(!r.rows.contains { $0.name == named(.AM_C, "second") })
        #expect(try report(players.reversed()) == r)
    }

    // MARK: The top five

    /// The sum of the two elevens' ratings for `players`.
    func totals(_ players: [Player]) throws -> (first: Double, second: Double) {
        let tiers = try SquadTiers.compute(tactic: tactic, players: players, ownClub: "Oxford City", catalog: catalog,
                                           profile: profile, parameters: .fm27, ignoringInjuries: true)
        func total(_ eleven: [SlotID: PlayerID]) -> Double {
            SlotID.allCases.reduce(0.0) { sum, slot in sum + (eleven[slot].flatMap { tiers.ratings[$0]?[slot] } ?? 0) }
        }
        return (total(tiers.first), total(tiers.second))
    }

    @Test func aRetrainingsBenefitIsWhatTheTwoElevensGainWithHimNaturalThere() throws {
        // Better than everyone, and natural nowhere the tactic plays: he starts somewhere, out of position.
        let players = try PlannerFixture.squad() + [outsider()]
        let r = try report(players)
        let best = try #require(r.top.first)
        #expect(best.name == "Outsider")
        #expect(best.benefit > 0)
        var natural = players
        natural[natural.count - 1].familiarity[best.choice.position] = 20
        let before = try totals(players), after = try totals(natural)
        #expect(abs(best.firstElevenGain - (after.first - before.first)) < 1e-9)
        #expect(abs(best.secondElevenGain - (after.second - before.second)) < 1e-9)
        #expect(abs(best.benefit - (best.firstElevenGain + best.secondElevenGain)) < 1e-12)
        #expect(best.familiarity == 1)
        #expect(!best.slots.isEmpty)
    }

    @Test func theListHoldsAtMostFiveLargestBenefitFirst() throws {
        let players = try PlannerFixture.squad() + (1...6).map { outsider("Outsider \($0)", all: 14 + $0) }
        let r = try report(players)
        #expect(r.top.count == 5)
        #expect(r.top.map(\.benefit) == r.top.map(\.benefit).sorted(by: >))
        #expect(r.top.allSatisfy { $0.benefit > 0 })
        // A player is listed once, at the position that helps most: he learns one at a time.
        #expect(Set(r.top.map(\.choice.player)).count == 5)
    }

    @Test func aSquadOfNaturalsWithNobodyBetterElsewhereHasNothingToList() throws {
        // Two naturals a slot, the second weaker everywhere: no retraining lifts either eleven.
        #expect(try report(try PlannerFixture.squad()).top.isEmpty)
    }

    @Test func aSuggestionCarriesTheCautionsThatApplyToHim() throws {
        let players = try PlannerFixture.squad() + [outsider()]
        let best = try #require(try report(players).top.first)
        // Rated 1 there: the benefit is counted as a natural, which he may never be.
        #expect(best.cautions.contains("He may never become natural there"))
        #expect(best.cautions.contains("Timings are estimates from earlier versions of the game; none is published for FM27"))
        #expect(!best.cautions.contains { $0.hasPrefix("Low Versatility") })
        var stiff = players
        stiff[stiff.count - 1].attributes[.versatility] = 1
        #expect(try #require(try report(stiff).top.first).cautions.contains("Low Versatility: this may take 18 months or more"))
        // Rated 10 or more there, the first caution does not apply.
        var half = players
        for position in Position.allCases where position != .goalkeeper { half[half.count - 1].familiarity[position] = 12 }
        half[half.count - 1].familiarity[.midfielderCentral] = 20
        let halfway = try #require(try report(half).top.first)
        #expect(halfway.familiarity == 12)
        #expect(!halfway.cautions.contains("He may never become natural there"))
    }

    @Test func aPlayerAdvisedToLeaveIsInTheTableAndNotInTheList() throws {
        let players = try PlannerFixture.squad() + [outsider()]
        let id = try #require(players.last?.id)
        let r = try report(players, leaving: [id])
        #expect(!r.top.contains { $0.choice.player == id })
        #expect(r.rows.contains { $0.player == id })
    }

    @Test func aRetrainingTurnedDownOrUnderWayIsNotListedAgain() throws {
        let players = try PlannerFixture.squad() + [outsider()]
        let first = try #require(try report(players).top.first)
        let withoutIt = try report(players, rejected: [first.choice])
        #expect(!withoutIt.top.contains { $0.choice == first.choice })
        let underWay = try report(players, accepted: [Retraining(player: first.choice.player, position: first.choice.position, acceptedOn: day)])
        #expect(!underWay.top.contains { $0.choice.player == first.choice.player })
    }
}
