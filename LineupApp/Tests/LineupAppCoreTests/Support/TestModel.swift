import Foundation
import Synchronization
import LineupEngine
@testable import LineupAppCore

/// The engine's captured FMRTE pastes and their grid layouts.
enum Captures {
    static let repositoryRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()   // Support
        .deletingLastPathComponent()   // LineupAppCoreTests
        .deletingLastPathComponent()   // Tests
        .deletingLastPathComponent()   // LineupApp
        .deletingLastPathComponent()

    static let directory = repositoryRoot.appendingPathComponent("LineupEngine/Tests/LineupEngineTests/Fixtures/captures")

    static func text(_ name: String) throws -> String {
        try String(contentsOf: directory.appendingPathComponent(name), encoding: .utf8)
    }

    static func data(_ name: String) throws -> Data {
        try Data(contentsOf: directory.appendingPathComponent(name))
    }

    static var firstTeam: String { get throws { try text("first-team.tsv") } }
    static var firstTeamGrids: Data { get throws { try data("first-team.grids.json") } }
    /// The same men as `firstTeam`, from a grid that has FMRTE's `Id` column, so they are keyed by id.
    static var firstTeamWithID: String { get throws { try text("first-team-with-id.tsv") } }
    static var firstTeamWithIDGrids: Data { get throws { try data("first-team-with-id.grids.json") } }
    static var u21: String { get throws { try text("u21.tsv") } }
    static var u21Grids: Data { get throws { try data("u21.grids.json") } }
    /// The U21 paste with its club made another, as a search of another club's players would paste them.
    static var u21AtAnotherClub: String { get throws { try u21.replacingOccurrences(of: "Oxford City", with: "Banbury United") } }
    /// The owner's search result of 19 November 2026: 109 players of other clubs and of none, in dollars a month.
    /// Fifteen have no club, and FMRTE left their contract cells blank.
    static var scoutingSearch: String { get throws { try text("scouting-search.tsv") } }
    static var scoutingSearchGrids: Data { get throws { try grids(try data("scouting-search.grids.json"), wages: "Monthly") } }
    /// The U21s from the team grid, which carries no club and no asking price.
    static var u21TeamGrid: String { get throws { try text("u21-team-grid.tsv") } }
    static var u21TeamGridGrids: Data { get throws { try data("u21-team-grid.grids.json") } }

    /// The owner's league table of 24 teams, and the grid layouts that read it.
    static var leagueTable: String { get throws { try text("league-table.tsv") } }
    static var leagueTableGrids: Data { get throws { try data("league-table.grids.json") } }

    /// The paste with every pound sign made a dollar, as FMRTE pastes it when set to show dollars.
    static func inDollars(_ paste: String) -> String { paste.replacingOccurrences(of: "£", with: "$") }

    /// FMRTE's settings file holding `grids`' column layouts and a top-level `Wages` entry of `wages`, as FMRTE writes it
    /// when set to show wages by that period. The captures hold only the layouts.
    static func grids(_ grids: Data, wages: String) throws -> Data {
        guard var root = try JSONSerialization.jsonObject(with: grids) as? [String: Any] else {
            throw SampleDataError(description: "the grid layouts are not a JSON object")
        }
        root["Wages"] = wages
        return try JSONSerialization.data(withJSONObject: root)
    }
}

/// A model on a new temporary directory with a scripted environment; the directory is removed when this is freed.
@MainActor final class TestModel {
    static let today = Day(year: 2026, month: 11, day: 13)!

    let directory: URL
    let input: ScriptedInput
    let model: AppModel

    /// `fmrte`: the scripted FMRTE the environment passes on; nil gives `NoFMRTE`.
    init(today: Day = TestModel.today, fmrte: ScriptedFMRTE? = nil) throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("app-model-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        input = ScriptedInput(today: today, fmrte: fmrte)
        model = AppModel(store: Store(directory: directory), environment: input.environment)
    }

    /// A second model on the same directory, as the app would load it on its next start.
    func reopened() -> AppModel {
        AppModel(store: Store(directory: directory), environment: input.environment)
    }

    /// Puts the paste and its grid layout where the model reads them, then imports.
    func importSquad(_ squad: Squad, paste: String, grids: Data) {
        input.clipboard = paste
        input.config = .data(grids)
        model.importSquad(squad)
    }

    func importFirstTeam() throws { importSquad(.firstTeam, paste: try Captures.firstTeam, grids: try Captures.firstTeamGrids) }
    func importFirstTeamWithID() throws {
        importSquad(.firstTeam, paste: try Captures.firstTeamWithID, grids: try Captures.firstTeamWithIDGrids)
    }
    func importU21() throws { importSquad(.u21, paste: try Captures.u21, grids: try Captures.u21Grids) }

    /// The first team as FMRTE pastes it when set to show wages monthly in dollars.
    func importFirstTeamInDollarsMonthly() throws {
        importSquad(.firstTeam, paste: Captures.inDollars(try Captures.firstTeam),
                    grids: try Captures.grids(try Captures.firstTeamGrids, wages: "Monthly"))
    }

    /// Puts the league table (or `paste`) and its grid layout where the model reads them, then pastes it.
    func pasteLeagueTable(_ paste: String? = nil) throws {
        input.clipboard = try paste ?? Captures.leagueTable
        input.config = .data(try Captures.leagueTableGrids)
        model.pasteLeagueTable()
    }

    deinit {
        try? FileManager.default.removeItem(at: directory)
    }
}

/// Which files a store refuses to save, changed by a test as it goes.
final class Refusals: Sendable {
    struct Refused: Error {}
    private let refused = Mutex<Set<StoreFile>>([])

    var files: Set<StoreFile> {
        get { refused.withLock { $0 } }
        set { refused.withLock { $0 = newValue } }
    }

    func error(for file: StoreFile) -> (any Error)? {
        files.contains(file) ? Refused() : nil
    }
}

extension AppModel {
    /// The captured U21 players, at 76 to 82% condition, made 15 points more tired, as an import would bring them: below
    /// the condition floor of 70%, as they were below the old one of 85% when they were captured. For tests that need
    /// players short of condition on the captured squads.
    @MainActor func tireTheU21(by points: Double = 0.15) {
        guard var players = squad.book.current[.u21] else { return }
        for index in players.indices { players[index].condition -= points }
        _ = squad.book.apply(ImportResult(grid: "test", players: players, warnings: [], money: squad.book.money ?? .weeklyPounds),
                             to: .u21)
        save(.squad)
        replan()
    }

    /// Changes the players of `squad` as `change` says, as an import of them would, then plans again.
    @MainActor func changePlayers(of target: Squad, _ change: (inout [Player]) -> Void) {
        guard var players = squad.book.current[target] else { return }
        change(&players)
        _ = squad.book.apply(ImportResult(grid: "test", players: players, warnings: [], money: squad.book.money ?? .weeklyPounds),
                             to: target)
        save(.squad)
        replan()
    }
}
