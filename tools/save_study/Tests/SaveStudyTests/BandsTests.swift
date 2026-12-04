import Foundation
import Testing
import LineupEngine
@testable import SaveStudy

@Suite struct BandsTests {
    private let sun = Made.day(27)

    /// Players 1 to `conditions.count` at those conditions, in one first-team snapshot, and a sheet naming each one's band.
    private func lines(_ seen: [(Double, Band)]) throws -> BandLines {
        let players = seen.enumerated().map { Made.player($0.offset + 1, condition: $0.element.0) }
        let snapshots = [Made.snapshot(day: sun, players)]
        let sheet = BandSheet(squad: .firstTeam, day: sun, order: 1,
                              bands: Dictionary(uniqueKeysWithValues: zip(players.map(\.name), seen.map(\.1))))
        return try bandLines(sheets: [sheet], snapshots: snapshots, roster: Roster(snapshots))
    }

    @Test func theLineIsMidwayBetweenNeighbours() throws {
        let lines = try lines([(0.80, .good), (0.89, .good), (0.91, .excellent), (1.00, .excellent)])
        #expect(abs((lines.lowestOf[.excellent] ?? 0) - 0.90) < 1e-9)
        #expect(lines.band(at: 0.95) == .excellent)
        #expect(IntensityGiven(lines.band(at: 0.95)) == .double)
    }

    @Test func aBandNotSeenHasNoLineAndGivesUnknown() throws {
        let lines = try lines([(0.85, .good), (0.95, .excellent)])
        #expect(lines.lowestOf[.good] == nil)
        // Good or lower cannot be told apart: nothing was seen below good.
        #expect(lines.band(at: 0.85) == nil)
        #expect(IntensityGiven(lines.band(at: 0.85)) == .unknown)
        #expect(lines.band(at: 0.95) == .excellent)
    }

    @Test func everyBandSeenGivesEveryLine() throws {
        let lines = try lines([(0.30, .veryPoor), (0.50, .poor), (0.70, .fair), (0.85, .good), (0.95, .excellent)])
        #expect(lines.band(at: 0.20) == .veryPoor)
        #expect(lines.band(at: 0.45) == .poor)
        #expect(lines.band(at: 0.75) == .fair)
        #expect(lines.band(at: 0.80) == .good)
        #expect([Band.veryPoor, .poor, .fair].map { IntensityGiven($0) } == [.none, .none, .none])
        #expect(IntensityGiven(.good) == .normal)
    }

    @Test func belowTheGoodLineIsNoTrainingWhateverTheBand() throws {
        // Fair, good and excellent were seen; poor and very poor were not, so a man at 60% has no band that can be told.
        let lines = try lines([(0.72, .fair), (0.80, .good), (0.88, .good), (0.92, .excellent)])
        #expect(lines.band(at: 0.60) == nil)
        #expect(lines.intensity(at: 0.60) == .none)
        #expect(lines.intensity(at: 0.74) == .none)
        #expect(lines.intensity(at: 0.80) == .normal)
        #expect(lines.intensity(at: 0.95) == .double)
    }

    @Test func theIntensityIsUnknownOnlyWhereALineThatDecidesItIsMissing() throws {
        // Only good and excellent seen: above excellent's line is double; below it may be normal or none.
        let top = try lines([(0.85, .good), (0.95, .excellent)])
        #expect(top.intensity(at: 0.95) == .double)
        #expect(top.intensity(at: 0.85) == .unknown)
        // Only fair and good seen: below good's line is none; above it may be normal or double.
        let low = try lines([(0.70, .fair), (0.80, .good)])
        #expect(low.intensity(at: 0.70) == .none)
        #expect(low.intensity(at: 0.90) == .unknown)
        #expect(BandLines(lowestOf: [:]).intensity(at: 0.90) == .unknown)
    }

    @Test func overlappingBandsAreAnErrorNamingBothPlayers() {
        #expect(throws: StudyError("bands.json: Player A is good at 92% and Player B is excellent at 90%: the bands overlap.")) {
            try lines([(0.92, .good), (0.90, .excellent)])
        }
    }

    @Test func aSheetForASnapshotThatIsNotThereIsAnError() {
        let snapshots = [Made.snapshot(day: sun, [Made.player(1)])]
        let sheet = BandSheet(squad: .u21, day: sun, order: 1, bands: ["Player A": .good])
        #expect(throws: StudyError("bands.json: there is no snapshot of the U21s for refresh 1 of Sun 27 Jan.")) {
            try bandLines(sheets: [sheet], snapshots: snapshots, roster: Roster(snapshots))
        }
    }

    @Test func noSheetsGiveNoLines() throws {
        let lines = try bandLines(sheets: [], snapshots: [], roster: Roster([]))
        #expect(lines.band(at: 0.95) == nil)
    }
}
