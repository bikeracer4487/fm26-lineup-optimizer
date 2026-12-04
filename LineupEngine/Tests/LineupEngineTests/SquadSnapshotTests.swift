import Foundation
import Testing
@testable import LineupEngine

@Suite struct SquadSnapshotTests {
    private let day = Day(year: 2030, month: 1, day: 26)!

    private func capturedPlayers() throws -> [Player] {
        try Importer.importPlayers(clipboard: Fixtures.text("captures/first-team.tsv"),
                                   fmrteConfig: Fixtures.data("captures/first-team.grids.json"), squad: .firstTeam).players
    }

    @Test func aSnapshotComesBackAsItWent() throws {
        let players = try capturedPlayers()
        #expect(players.contains { !$0.extras.isEmpty } && players.contains { !$0.familiarity.isEmpty })
        let snapshot = SquadSnapshot(squad: .firstTeam, day: day, order: 2, takenAt: Date(timeIntervalSince1970: 1_800_000_000),
                                     includes: [FixtureID("a"), FixtureID("b")], players: players)
        let data = try SquadSnapshot.encoder().encode(snapshot)
        let back = try SquadSnapshot.decoder().decode(SquadSnapshot.self, from: data)
        #expect(back == snapshot)
        #expect(back.version == SquadSnapshot.currentVersion)
        // One line, so a season of them stays small.
        #expect(!String(decoding: data, as: UTF8.self).contains("\n"))
    }

    @Test func theFileNameIsDaySquadOrder() {
        #expect(SquadSnapshot.fileName(day: day, squad: .firstTeam, order: 2) == "2030-01-26-firstTeam-2.json")
        #expect(SquadSnapshot.fileName(day: day, squad: .u18, order: 1) == "2030-01-26-u18-1.json")
    }

    @Test func aSnapshotWithNoVersionIsAnError() throws {
        let snapshot = SquadSnapshot(squad: .u21, day: day, order: 1, takenAt: Date(timeIntervalSince1970: 0), includes: [], players: [])
        let whole = try #require(JSONSerialization.jsonObject(with: SquadSnapshot.encoder().encode(snapshot)) as? [String: Any])
        for key in whole.keys {
            var object = whole
            object[key] = nil
            let data = try JSONSerialization.data(withJSONObject: object)
            #expect(throws: (any Error).self, "without \(key)") { try SquadSnapshot.decoder().decode(SquadSnapshot.self, from: data) }
        }
        #expect(whole.keys.sorted() == ["day", "includes", "order", "players", "squad", "takenAt", "version"])
    }
}
