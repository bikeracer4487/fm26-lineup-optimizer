import Foundation
@testable import LineupEngine

extension PointScale {
    /// A tenth of the rating for each point, to seven points: 1, 0.9, 0.8 ... 0.3.
    static let tenth = PointScale(shares: (0...7).map { 1 - 0.1 * Double($0) })
}

/// The captured squad and the engine the point scale's tests measure it with.
enum PointScaleFixture {
    static let ownClub = "Oxford City"

    static func selector() throws -> LineupSelector {
        LineupSelector(catalog: try RoleCatalog.fm27(), profile: try RatingProfile.standard(), parameters: .fm27)
    }

    static func engine() throws -> RatingEngine {
        RatingEngine(profile: try RatingProfile.standard(), parameters: .fm27, configuration: .fm27)
    }

    static func tactic() throws -> Tactic {
        try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
    }

    /// The first team and the U21, imported as the command line does.
    static func capturedSquad() throws -> [Player] {
        let grids = try Fixtures.data("captures/first-team.grids.json")
        var book = SquadBook()
        for (name, squad) in [("captures/first-team.tsv", Squad.firstTeam), ("captures/u21.tsv", Squad.u21)] {
            let result = try Importer.importPlayers(clipboard: Fixtures.text(name), fmrteConfig: grids, squad: squad)
            _ = book.apply(result, to: squad)
        }
        return book.allPlayers
    }

    static func capturedSquadScale(depth: Int, raisedBy raise: Int = 0, reversed: Bool = false) throws -> PointScale {
        var players = try capturedSquad()
        if raise != 0 {
            for i in players.indices {
                for (attribute, value) in players[i].attributes { players[i].attributes[attribute] = value + raise }
            }
        }
        if reversed { players.reverse() }
        return try selector().pointScale(tactic: tactic(), players: players, ownClub: ownClub, depth: depth)
    }
}

func capturedSquadScale(depth: Int) throws -> PointScale { try PointScaleFixture.capturedSquadScale(depth: depth) }
