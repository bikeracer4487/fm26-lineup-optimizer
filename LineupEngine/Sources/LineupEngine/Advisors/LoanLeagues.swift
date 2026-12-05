import Foundation

/// One league a loanee can be sent to, as the Loans advice reads it: its competition reputation on the game's 0 to 200
/// scale (whose tenth, rounded down, is the level the FM24 match-points code reads), and its league games and months a
/// season (how many starts a regular starter there can get). Each carries the evidence and source of its reputation.
public struct LoanLeague: Equatable, Codable, Sendable {
    /// As FMRTE's league tab or the game names it.
    public let name: String
    public let nation: String
    public let reputation: Int
    public let gamesPerSeason: Int
    public let monthsPerSeason: Int
    public let evidence: Evidence
    public let source: String

    public init(name: String, nation: String, reputation: Int, gamesPerSeason: Int, monthsPerSeason: Int,
                evidence: Evidence, source: String) {
        self.name = name
        self.nation = nation
        self.reputation = reputation
        self.gamesPerSeason = gamesPerSeason
        self.monthsPerSeason = monthsPerSeason
        self.evidence = evidence
        self.source = source
    }

    /// The competition's level in the FM24 match-points code: reputation ÷ 10, rounded down, at least 1.
    public var level: Int { max(1, reputation / 10) }
}

/// Why the table of leagues cannot be read.
public enum LoanLeagueError: Error, Equatable, Sendable {
    case unreadable(String)
    case reputationOutOfRange(league: String, value: Int)
    /// Fewer than one league game a season, or months a season outside 1 to 12.
    case badFormat(league: String)
    case duplicateName(String)
}

/// The leagues the research placed, in the file's order (England's first).
public struct LoanLeagueCatalog: Equatable, Sendable {
    public let leagues: [LoanLeague]

    private struct File: Decodable { let leagues: [LoanLeague] }

    public init(leagues: [LoanLeague]) throws {
        var seen: Set<String> = []
        for league in leagues {
            guard (0...200).contains(league.reputation) else {
                throw LoanLeagueError.reputationOutOfRange(league: league.name, value: league.reputation)
            }
            guard league.gamesPerSeason >= 1, (1...12).contains(league.monthsPerSeason) else {
                throw LoanLeagueError.badFormat(league: league.name)
            }
            guard seen.insert(league.name).inserted else { throw LoanLeagueError.duplicateName(league.name) }
        }
        self.leagues = leagues
    }

    public static func decode(_ data: Data) throws -> LoanLeagueCatalog {
        let file: File
        do {
            file = try JSONDecoder().decode(File.self, from: data)
        } catch {
            throw LoanLeagueError.unreadable(ErrorDescriptions.describe(error))
        }
        return try LoanLeagueCatalog(leagues: file.leagues)
    }

    /// The table bundled with the library.
    public static func bundled() throws -> LoanLeagueCatalog {
        guard let url = Bundle.module.url(forResource: "loan_leagues", withExtension: "json") else {
            throw LoanLeagueError.unreadable("loan_leagues.json is missing from the bundle")
        }
        return try decode(Data(contentsOf: url))
    }

    /// The league of this name, compared after trimming spaces; nil when the table has none.
    public func league(named name: String) -> LoanLeague? {
        let wanted = name.trimmingCharacters(in: .whitespaces)
        return leagues.first { $0.name == wanted }
    }
}
