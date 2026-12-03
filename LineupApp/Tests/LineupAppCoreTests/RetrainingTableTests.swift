import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The Retraining tab by choice: the table of every player's rating if natural, the top list, and choosing a position.
@MainActor @Suite struct RetrainingTableTests {
    /// Both captured squads, the club named and the starter tactic as the primary; no fixtures.
    private func squad(_ t: TestModel) throws -> AppModel {
        try t.importFirstTeam()
        try t.importU21()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        t.model.addTactic(named: "4-2-3-1")
        return t.model
    }

    private func options(_ model: AppModel, sourceLocation: SourceLocation = #_sourceLocation) throws -> RetrainingOptionsReport {
        guard case .ready(let report) = model.retrainingOptions else {
            Issue.record("expected ready options, got \(model.retrainingOptions)", sourceLocation: sourceLocation)
            throw CancellationError()
        }
        return report
    }

    private func table(_ model: AppModel) throws -> RetrainingTable { RetrainingTable(try options(model)) }
    private func later(_ t: TestModel) { t.input.uptime += AppModel.trainingActionInterval * 2 }

    @Test func nothingIsOfferedBeforeThereIsASquadAndATactic() throws {
        let t = try TestModel()
        #expect(t.model.retrainingOptions == .notReady(.needsSquad))
    }

    @Test func theOptionsAreTheEnginesForThePrimaryTactic() throws {
        let t = try TestModel()
        let model = try squad(t)
        guard case .ready(let advice) = model.adviceState else {
            Issue.record("the advice is not ready")
            return
        }
        let engines = try RetrainingOptions.report(
            tactic: try #require(model.primaryTactic).tactic, players: model.squad.book.allPlayers, ownClub: model.ownClub,
            elevens: advice.elevens, accepted: model.retrainingForPlan, rejected: model.training.rejected,
            leaving: advice.removal.advisedToLeave, catalog: model.catalog, profile: try RatingProfile.standard(), parameters: model.planParameters)
        #expect(try options(model) == engines)
        // Worked out once, however often it is read.
        let count = model.timesRetrainingOptionsWorkedOut
        _ = model.retrainingOptions
        #expect(model.timesRetrainingOptionsWorkedOut == count)
    }

    @Test func theTabsPartsAreTheTopListThoseUnderWayEveryPlayerAndThoseTurnedDown() throws {
        let t = try TestModel()
        let model = try squad(t)
        let parts = model.trainingParts
        #expect(parts.map(\.heading) == ["Recommended", "Being retrained", "Every player", "Turned down"])
        guard case .recommended(let cards, let empty) = parts[0] else {
            Issue.record("the first part is not the recommendations")
            return
        }
        let top = try options(model).top
        #expect(cards.map(\.choice) == top.map(\.choice))
        #expect(cards.count <= 5)
        if let card = cards.first, let first = top.first {
            #expect(card.headline == AdvisorText.learn(first.choice.position))
            #expect(card.reasons.map(\.text) == AdvisorText.retrainingReasons(first))
            #expect(card.familiarityText == String(first.familiarity))
            #expect(card.coversText == nil && card.cautions == first.cautions)
        }
        #expect((empty == nil) == !cards.isEmpty)
    }

    @Test func theTableHasAColumnForEachDifferentSlotAndARowAPlayerBySquad() throws {
        let t = try TestModel()
        let table = try table(try squad(t))
        #expect(table.columns.map(\.title) == ["GK", "D L", "D C", "D R", "DM", "AM L", "AM C", "AM R", "ST"])
        #expect(table.groups.map(\.heading) == ["First team", "U21s"])
        #expect(table.groups.flatMap(\.rows).count == 23)
        #expect(table.groups.allSatisfy { $0.rows.allSatisfy { $0.cells.count == 9 } })
        #expect(table.lines == AdvisorText.retrainingTableLines)
    }

    @Test func aCellShowsHisRatingIfNaturalAndHisPositionRatingNow() throws {
        let t = try TestModel()
        let model = try squad(t)
        let report = try options(model)
        let table = RetrainingTable(report)
        let source = try #require(report.rows.first { row in row.cells.contains { $0?.learns != nil } })
        let row = try #require(table.groups.flatMap(\.rows).first { $0.id == source.player })
        #expect(row.name == source.name && row.ageText == "Age \(source.age)")
        for (cell, from) in zip(row.cells, source.cells) {
            guard let from else {
                #expect(cell == nil)
                continue
            }
            let shown = try #require(cell)
            #expect(shown.ratingText == String(format: "%.0f", from.ratingIfNatural))
            #expect(shown.nowText == String(from.familiarity))
            #expect(shown.learns == from.learns)
            #expect(shown.canBeChosen == (from.learns != nil || from.isBeingLearnt))
        }
        // His highest figure is marked, once.
        let figures: [Double] = source.cells.compactMap { $0?.ratingIfNatural }
        let best = try #require(figures.max())
        #expect(row.cells.compactMap { $0 }.filter(\.isBest).count == 1)
        let marked = try #require(zip(row.cells, source.cells).first { $0.0?.isBest == true })
        #expect(marked.1?.ratingIfNatural == best)
        // A goalkeeper has a figure only in goal.
        let keeper = try #require(table.groups.flatMap(\.rows).first { $0.cells[0] != nil })
        #expect(keeper.cells.dropFirst().allSatisfy { $0 == nil })
    }

    @Test func pressingAFigureHasHimLearnThePositionAndPressingItAgainStops() throws {
        let t = try TestModel()
        let model = try squad(t)
        let report = try options(model)
        let source = try #require(report.rows.first { row in row.cells.filter { $0?.learns != nil }.count >= 2 })
        let columns = source.cells.indices.filter { source.cells[$0]?.learns != nil }
        let first = try #require(source.cells[columns[0]]?.learns)
        model.chooseRetraining(source.player, column: columns[0])
        #expect(model.training.accepted.map { RetrainingChoice(player: $0.player, position: $0.position) }
            == [RetrainingChoice(player: source.player, position: first)])
        let row = try #require(try table(model).groups.flatMap(\.rows).first { $0.id == source.player })
        #expect(row.cells[columns[0]]?.isBeingLearnt == true)
        // The Individual tab follows it.
        guard case .ready(let individual) = model.individualTraining else {
            Issue.record("the individual training advice is not ready")
            return
        }
        #expect(individual.advice.first { $0.player == source.player }?.basis == .retraining)
        // Another figure does not replace it, which would forget what has been read of it: he is told to stop first.
        later(t)
        model.chooseRetraining(source.player, column: columns[1])
        #expect(model.training.accepted.map(\.position) == [first])
        #expect(model.notices.last?.text == AdvisorText.alreadyLearning(name: source.name, position: first))
        // The filled figure stops it, and then another can be chosen.
        later(t)
        model.chooseRetraining(source.player, column: columns[0])
        #expect(model.training.accepted.isEmpty)
        later(t)
        model.chooseRetraining(source.player, column: columns[1])
        #expect(model.training.accepted.first?.position == source.cells[columns[1]]?.learns)
    }

    @Test func theFilledFigureStopsARetrainingOfTheSlotsOtherPosition() throws {
        // The left attacking midfield slot defends at left midfield. A player learning left midfield has that figure
        // filled, though pressing an unfilled one there would choose left attacking midfield.
        let t = try TestModel()
        let model = try squad(t)
        let report = try options(model)
        let column = try #require(report.columns.firstIndex { $0.ipPosition == .attackingMidLeft && $0.oopPosition == .midfielderLeft })
        let source = try #require(report.rows.first { $0.cells[column]?.learns == .attackingMidLeft })
        model.accept(RetrainingChoice(player: source.player, position: .midfielderLeft))
        #expect(try #require(try options(model).rows.first { $0.player == source.player }).cells[column]?.isBeingLearnt == true)
        later(t)
        model.chooseRetraining(source.player, column: column)
        #expect(model.training.accepted.isEmpty)
    }

    @Test func aColumnIsNamedByItsPositionOnlyWhenNoOtherColumnHasThatPosition() {
        func column(_ slots: [SlotID], _ role: String) -> RetrainingColumn {
            RetrainingColumn(slots: slots, ipPosition: slots[0].position, ipRole: role, oopPosition: slots[0].position, oopRole: "x")
        }
        // Two centre backs alike: one column, named by the position.
        #expect(RetrainingTable.titles([column([.D_CL, .D_CR], "Centre-Back"), column([.ST_C], "Poacher")]) == ["D C", "ST"])
        // A back three whose outer two are alike and whose middle one differs: the names keep them apart.
        #expect(RetrainingTable.titles([column([.D_CL, .D_CR], "Wide Centre-Back"), column([.D_C], "Centre-Back")])
            == ["D CL/CR", "D C"])
        // Two that differ keep their own names.
        #expect(RetrainingTable.titles([column([.D_CL], "Centre-Back"), column([.D_CR], "Ball-Playing Centre-Back")]) == ["D CL", "D CR"])
    }

    @Test func theTopCardsCarryTheEnginesCautions() throws {
        let t = try TestModel()
        let model = try squad(t)
        guard case .recommended(let cards, _) = model.trainingParts[0] else {
            Issue.record("the first part is not the recommendations")
            return
        }
        let top = try options(model).top
        #expect(!top.isEmpty)
        #expect(cards.map(\.cautions) == top.map(\.cautions))
        #expect(cards.contains { !$0.cautions.isEmpty })
    }

    @Test func aPositionHeIsNaturalAtOrMayNotTrainAtCannotBeChosen() throws {
        let t = try TestModel()
        let model = try squad(t)
        let report = try options(model)
        // A goalkeeper outfield: no cell at all.
        let keeper = try #require(report.rows.first { $0.cells[0] != nil })
        model.chooseRetraining(keeper.player, column: 1)
        // A natural at his own slot.
        let natural = try #require(report.rows.first { row in row.cells.contains { $0 != nil && $0?.learns == nil } })
        let own = try #require(natural.cells.firstIndex { $0 != nil && $0?.learns == nil })
        later(t)
        model.chooseRetraining(natural.player, column: own)
        later(t)
        model.chooseRetraining(PlayerID(key: "nobody"), column: 1)
        #expect(model.training.accepted.isEmpty)
    }

    @Test func aRetrainingByChoiceIsNotCalledUnneeded() throws {
        let t = try TestModel()
        let model = try squad(t)
        let report = try options(model)
        let source = try #require(report.rows.first { row in row.cells.contains { $0?.learns != nil } })
        model.chooseRetraining(source.player, column: try #require(source.cells.firstIndex { $0?.learns != nil }))
        guard case .underWay(let rows) = model.trainingParts[1] else {
            Issue.record("the second part is not those under way")
            return
        }
        #expect(rows.count == 1)
        #expect(rows[0].notNeededText == nil)
    }
}
