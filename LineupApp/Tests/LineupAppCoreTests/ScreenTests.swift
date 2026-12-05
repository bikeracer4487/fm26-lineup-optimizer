import Testing
@testable import LineupAppCore

@Suite struct ScreenTests {
    @Test func theFourteenScreensComeInOrderWithContractsAfterPlayerRemovalAndScoutingAfterContracts() {
        #expect(Screen.allCases == [.squad, .tactics, .fixtures, .league, .matchSelection, .elevens, .rest, .training, .removal,
                                    .contracts, .scouting, .offers, .loans, .settings])
    }

    @Test func eachScreenHasItsTitle() {
        #expect(Screen.allCases.map(\.title) == ["Squad", "Tactics", "Fixtures", "League", "Match Selection", "Elevens", "Rest",
                                                 "Training", "Player Removal", "Contracts", "Scouting", "Offers", "Loans",
                                                 "Settings"])
    }

    @Test func offersStandsAfterScoutingAndLoansBeforeSettings() throws {
        let index = try #require(Screen.allCases.firstIndex(of: .offers))
        #expect(Screen.allCases[index - 1] == .scouting)
        #expect(Screen.allCases[index + 1] == .loans)
        #expect(Screen.allCases[index + 2] == .settings)
        #expect(Screen.offers.title == "Offers")
        #expect(Screen.offers.id == "offers")
    }

    @Test func theLeagueScreenComesStraightAfterFixtures() throws {
        let index = try #require(Screen.allCases.firstIndex(of: .fixtures))
        #expect(Screen.allCases[index + 1] == .league)
        #expect(Screen.league.title == "League")
    }

    @Test func aScreenIsIdentifiedByItsRawValue() {
        #expect(Screen.matchSelection.id == "matchSelection")
        #expect(Screen.removal.id == "removal")
        #expect(Screen.scouting.id == "scouting")
        #expect(Screen.contracts.id == "contracts")
        #expect(Set(Screen.allCases.map(\.id)).count == Screen.allCases.count)
    }
}
