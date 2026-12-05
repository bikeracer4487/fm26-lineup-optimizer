import Foundation
import Testing
@testable import LineupEngine

@Suite struct LoanLeaguesTests {
    private func json(_ leagues: [String]) -> Data {
        Data(("{\"leagues\": [" + leagues.joined(separator: ",") + "]}").utf8)
    }

    private func league(_ name: String = "X", reputation: Int = 100, games: Int = 46, months: Int = 10) -> String {
        "{\"name\": \"\(name)\", \"nation\": \"England\", \"reputation\": \(reputation), \"gamesPerSeason\": \(games), "
            + "\"monthsPerSeason\": \(months), \"evidence\": \"derived\", \"source\": \"test\"}"
    }

    @Test func theBundledFileReads() throws {
        let catalog = try LoanLeagueCatalog.bundled()
        #expect(catalog.leagues.count == 27)
        #expect(catalog.league(named: "Sky Bet League One")?.level == 10)
        #expect(catalog.league(named: "Premier League")?.level == 18)
        #expect(catalog.league(named: "Enterprise National League")?.level == 7)
        #expect(catalog.leagues.allSatisfy { !$0.source.isEmpty })
        #expect(catalog.leagues.prefix(5).allSatisfy { $0.nation == "England" })
    }

    @Test func levelIsReputationOverTenRoundedDown() throws {
        let catalog = try LoanLeagueCatalog.decode(json([league("A", reputation: 9), league("B", reputation: 135)]))
        #expect(catalog.league(named: "A")?.level == 1)
        #expect(catalog.league(named: "B")?.level == 13)
    }

    @Test func aReputationOutOfRangeNamesTheLeague() {
        #expect(throws: LoanLeagueError.reputationOutOfRange(league: "X", value: 201)) {
            try LoanLeagueCatalog.decode(json([league(reputation: 201)]))
        }
        #expect(throws: LoanLeagueError.reputationOutOfRange(league: "X", value: -1)) {
            try LoanLeagueCatalog.decode(json([league(reputation: -1)]))
        }
    }

    @Test func aBadFormatNamesTheLeague() {
        #expect(throws: LoanLeagueError.badFormat(league: "X")) { try LoanLeagueCatalog.decode(json([league(games: 0)])) }
        #expect(throws: LoanLeagueError.badFormat(league: "X")) { try LoanLeagueCatalog.decode(json([league(months: 13)])) }
    }

    @Test func aNameUsedTwiceIsRefused() {
        #expect(throws: LoanLeagueError.duplicateName("X")) { try LoanLeagueCatalog.decode(json([league(), league()])) }
    }

    @Test func aFileThatIsNotTheTableIsUnreadable() {
        #expect(throws: LoanLeagueError.self) { try LoanLeagueCatalog.decode(Data("not json".utf8)) }
    }

    @Test func anUnknownNameFindsNothingAndANameIsTrimmed() throws {
        let catalog = try LoanLeagueCatalog.bundled()
        #expect(catalog.league(named: "Vanarama North") == nil)
        #expect(catalog.league(named: "  Sky Bet League Two ")?.level == 8)
    }

    @Test func theErrorsHaveSentences() {
        let errors: [LoanLeagueError] = [.unreadable("bad"), .reputationOutOfRange(league: "Liga X", value: 250),
                                         .badFormat(league: "Liga X"), .duplicateName("Liga X")]
        for error in errors {
            let text = ErrorDescriptions.describe(error as Error)
            #expect(!text.hasPrefix("Unexpected error"))
            #expect(!text.contains("("))
        }
        #expect(ErrorDescriptions.describe(LoanLeagueError.reputationOutOfRange(league: "Liga X", value: 250))
            .contains("Liga X"))
        #expect(ErrorDescriptions.describe(LoanLeagueError.badFormat(league: "Liga X")).contains("Liga X"))
        #expect(ErrorDescriptions.describe(LoanLeagueError.duplicateName("Liga X")).contains("Liga X"))
    }
}
