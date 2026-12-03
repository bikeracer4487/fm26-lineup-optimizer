import Foundation
import Testing
@testable import LineupEngine

@Suite struct TrainingCatalogTests {
    private func file(focuses: String = #"[{"name": "Quickness", "for": "everyone", "attributes": ["Acceleration", "Pace"]}]"#,
                      roles: String = "[]") -> Data {
        Data(#"{"focuses": \#(focuses), "trainingScreenRoles": \#(roles)}"#.utf8)
    }

    private func reason(_ data: Data) -> String? {
        do {
            _ = try TrainingCatalog(fm27JSON: data)
            return nil
        } catch CatalogError.malformed(let reason) {
            return reason
        } catch {
            return "another error: \(error)"
        }
    }

    @Test func theBundledFileHasTheGamesTwentyEightFocuses() throws {
        let catalog = try TrainingCatalog.fm27()
        #expect(catalog.focuses.count == 28)
        #expect(catalog.focuses.first?.name == "Quickness")
        #expect(catalog.focuses.last?.name == "Long Throws")
        #expect(Set(catalog.focuses.map(\.name)).count == 28)
    }

    @Test func aGoalkeeperIsOfferedTwelveFocusesAndAnOutfieldPlayerTwentyFour() throws {
        let catalog = try TrainingCatalog.fm27()
        let keeper = catalog.focuses(forGoalkeeper: true), outfield = catalog.focuses(forGoalkeeper: false)
        #expect(keeper.count == 12)
        #expect(outfield.count == 24)
        #expect(keeper.contains { $0.name == "GK Shot Stopping" })
        #expect(!keeper.contains { $0.name == "Chance Conversion" })
        #expect(outfield.contains { $0.name == "Chance Conversion" })
        #expect(!outfield.contains { $0.name == "GK Shot Stopping" })
        // Both are offered the shared ones, and each list keeps the menu's order.
        #expect(keeper.first?.name == "Quickness" && outfield.first?.name == "Quickness")
        #expect(keeper.map(\.name) == catalog.focuses.map(\.name).filter { name in keeper.contains { $0.name == name } })
    }

    @Test func aFocusHoldsTheAttributesTheScreenMarks() throws {
        let catalog = try TrainingCatalog.fm27()
        func attributes(_ name: String) -> [Attribute]? { catalog.focuses.first { $0.name == name }?.attributes }
        #expect(attributes("Quickness") == [.acceleration, .pace])
        #expect(attributes("Ball Retention") == [.firstTouch, .composure, .concentration, .decisions, .teamwork])
        #expect(attributes("Defensive Positioning") == [.concentration, .decisions, .positioning])
        #expect(attributes("GK Sweeping") == [.commandOfArea, .communication, .oneOnOnes, .rushingOutTendency])
        #expect(attributes("Long Throws") == [.longThrows])
    }

    @Test func aRoleIsMarkedAsTheCatalogueHasItUnlessTheTrainingScreenDiffers() throws {
        let catalog = try TrainingCatalog.fm27(), roles = try RoleCatalog.fm27()
        let wingBack = try roles.role(named: "Wing-Back", phase: .inPossession, at: .wingBackLeft)
        #expect(catalog.marked(for: wingBack) == wingBack.key + wingBack.preferable)

        // The catalogue was brought into line with the screen on 3 December 2026, so no outfield role differs.
        let playmaker = try roles.role(named: "Deep-Lying Playmaker", phase: .inPossession, at: .defensiveMidfielder)
        #expect(catalog.marked(for: playmaker) == playmaker.key + playmaker.preferable)
        #expect(!catalog.marked(for: playmaker).contains(.agility))

        let keeper = try roles.role(named: "Ball-Playing Goalkeeper", phase: .inPossession, at: .goalkeeper)
        #expect(catalog.marked(for: keeper) != keeper.key + keeper.preferable)
    }

    @Test func theThreeGoalkeeperRolesAreMarkedAlikeInPossession() throws {
        let catalog = try TrainingCatalog.fm27(), roles = try RoleCatalog.fm27()
        let marked = try ["Goalkeeper", "Ball-Playing Goalkeeper", "No-Nonsense Goalkeeper"].map {
            catalog.marked(for: try roles.role(named: $0, phase: .inPossession, at: .goalkeeper))
        }
        #expect(marked[0].count == 13)
        #expect(marked[1] == marked[0])
        #expect(marked[2] == marked[0])
        // Out of possession the screen marks nothing, so the catalogue's own lists stand.
        let sweeper = try roles.role(named: "Sweeper Keeper", phase: .outOfPossession, at: .goalkeeper)
        #expect(catalog.marked(for: sweeper) == sweeper.key + sweeper.preferable)
        let plain = try roles.role(named: "Goalkeeper", phase: .outOfPossession, at: .goalkeeper)
        #expect(catalog.marked(for: plain) == plain.key + plain.preferable)
        #expect(catalog.marked(for: plain) != marked[0])
    }

    @Test func aFileTheGameCouldNotHaveWrittenIsRefusedByName() {
        #expect(reason(file()) == nil)
        #expect(reason(file(focuses: #"[{"name": "Quickness", "for": "everyone", "attributes": ["Speed"]}]"#))?
            .contains("Speed") == true)
        #expect(reason(file(focuses: #"[{"name": "Quickness", "for": "wingers", "attributes": ["Pace"]}]"#))?
            .contains("wingers") == true)
        #expect(reason(file(focuses: #"[{"name": "Quickness", "for": "everyone", "attributes": []}]"#))?
            .contains("Quickness") == true)
        let twice = #"{"name": "Quickness", "for": "everyone", "attributes": ["Pace"]}"#
        #expect(reason(file(focuses: "[\(twice), \(twice)]"))?.contains("Quickness") == true)
        #expect(reason(file(focuses: "[]"))?.contains("no focuses") == true)
        #expect(reason(file(roles: #"[{"name": "Winger", "phase": "both", "key": ["Pace"], "preferable": []}]"#))?
            .contains("both") == true)
        #expect(reason(file(roles: #"[{"name": "Winger", "phase": "ip", "key": ["Speed"], "preferable": []}]"#))?
            .contains("Speed") == true)
        #expect(reason(Data("{}".utf8)) != nil)
    }

    @Test func aRoleTheFileNamesIsMarkedAsTheFileSays() throws {
        let catalog = try TrainingCatalog(fm27JSON: file(
            roles: #"[{"name": "Winger", "phase": "ip", "key": ["Pace", "Pace"], "preferable": ["Pace", "Flair"]}]"#))
        let roles = try RoleCatalog.fm27()
        let winger = try roles.role(named: "Winger", phase: .inPossession, at: .attackingMidLeft)
        // Key first, then the preferable ones not already key, each once.
        #expect(catalog.marked(for: winger) == [.pace, .flair])
        // The same name out of possession is another role.
        let other = try roles.role(named: "Winger", phase: .outOfPossession, at: .attackingMidLeft)
        #expect(catalog.marked(for: other) == other.key + other.preferable)
    }
}
