import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

/// The players the owner has set in the game as advised: who is hidden, who comes back, and how it is saved.
@MainActor @Suite struct IndividualTrainingSetTests {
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

    private func report(_ model: AppModel, sourceLocation: SourceLocation = #_sourceLocation) throws -> IndividualTrainingReport {
        guard case .ready(let report) = model.individualTraining else {
            Issue.record("expected ready advice, got \(model.individualTraining)", sourceLocation: sourceLocation)
            throw CancellationError()
        }
        return report
    }

    private func list(_ model: AppModel) throws -> IndividualTrainingList {
        IndividualTrainingPresentation.list(try report(model), set: model.training.individualSet)
    }

    private func later(_ t: TestModel) { t.input.uptime += AppModel.trainingActionInterval * 2 }

    // MARK: Setting and showing

    @Test func nobodyIsHiddenUntilHeIsSet() throws {
        let t = try TestModel()
        let all = try list(try squad(t))
        #expect(all.hiddenCount == 0 && all.hiddenText == nil)
        #expect(all.groups.flatMap(\.rows).count == 23)
        #expect(all.groups.flatMap(\.rows).allSatisfy { $0.changed == nil })
    }

    @Test func aPlayerSetAsAdvisedIsHidden() throws {
        let t = try TestModel()
        let model = try squad(t)
        let first = try #require(try report(model).advice.first)
        model.markIndividualTrainingSet(first.player)
        #expect(model.training.individualSet[first.player]
            == IndividualTrainingMark(setting: first.setting, squad: first.squad))
        let now = try list(model)
        #expect(now.hiddenCount == 1)
        #expect(now.hiddenText == "1 of 23 players is hidden: set in the game as advised.")
        #expect(!now.groups.flatMap(\.rows).contains { $0.id == first.player })
        #expect(now.groups.flatMap(\.rows).count == 22)
        // Setting a player does not plan again: the plan does not use it.
        let planned = model.timesPlanned
        later(t)
        model.markIndividualTrainingSet(try #require(try report(model).advice.last).player)
        #expect(model.timesPlanned == planned)
        #expect(try list(model).hiddenText == "2 of 23 players are hidden: set in the game as advised.")
    }

    @Test func aSecondPressWithinHalfASecondSetsNobody() throws {
        let t = try TestModel()
        let model = try squad(t)
        let advice = try report(model).advice
        t.input.tick = 0
        t.input.uptime = 1_000
        model.markIndividualTrainingSet(advice[0].player)
        // The next row has moved under the pointer.
        t.input.uptime += AppModel.trainingActionInterval / 2
        model.markIndividualTrainingSet(advice[1].player)
        #expect(Set(model.training.individualSet.keys) == [advice[0].player])
        later(t)
        model.markIndividualTrainingSet(advice[1].player)
        #expect(model.training.individualSet.count == 2)
    }

    @Test func aPlayerNotAdvisedCannotBeSet() throws {
        let t = try TestModel()
        let model = try squad(t)
        model.markIndividualTrainingSet(PlayerID(key: "nobody"))
        #expect(model.training.individualSet.isEmpty)
    }

    @Test func aSetPlayerComesBackWhenTheAdviceForHimChangesAndTheRowSaysWhatChanged() throws {
        let t = try TestModel()
        let model = try squad(t)
        let winger = try #require(try report(model).advice.first { $0.slot == .AM_L })
        model.markIndividualTrainingSet(winger.player)
        #expect(try list(model).hiddenCount == 1)
        // A retraining he accepts moves the slot he is judged at, and so his roles.
        later(t)
        model.accept(RetrainingChoice(player: winger.player, position: .defenderLeft))
        let now = try list(model)
        #expect(now.hiddenCount == 0)
        let row = try #require(now.groups.flatMap(\.rows).first { $0.id == winger.player })
        let advice = try #require(try report(model).advice.first { $0.player == winger.player })
        #expect(advice.setting != winger.setting)
        #expect(row.changed == AdvisorText.changedSinceSet(advice, was: winger.setting))
        #expect(row.changed?.hasPrefix("Changed since you set him: ") == true)
        #expect(row.spokenText.contains("Changed since you set him"))
        // Set again as it is now, he is hidden again; and back where he was, he is shown once more.
        later(t)
        model.markIndividualTrainingSet(winger.player)
        #expect(try list(model).hiddenCount == 1)
        later(t)
        model.stopRetraining(RetrainingChoice(player: winger.player, position: .defenderLeft))
        #expect(try list(model).hiddenCount == 0)
    }

    @Test func showAllForgetsWhoWasSet() throws {
        let t = try TestModel()
        let model = try squad(t)
        let advice = try report(model).advice
        model.markIndividualTrainingSet(advice[0].player)
        later(t)
        model.markIndividualTrainingSet(advice[1].player)
        later(t)
        model.showAllIndividualTraining()
        #expect(model.training.individualSet.isEmpty)
        let all = try list(model)
        #expect(all.hiddenCount == 0 && all.groups.flatMap(\.rows).count == 23)
        #expect(all.groups.flatMap(\.rows).allSatisfy { $0.changed == nil })
    }

    @Test func withEveryoneSetTheListSaysSo() throws {
        let t = try TestModel()
        let model = try squad(t)
        let advice = try report(model)
        let everyone = Dictionary(uniqueKeysWithValues: advice.advice.map {
            ($0.player, IndividualTrainingMark(setting: $0.setting, squad: $0.squad))
        })
        let none = IndividualTrainingPresentation.list(advice, set: everyone)
        #expect(none.groups.isEmpty)
        #expect(none.hiddenCount == 23)
        #expect(none.hiddenText == "All 23 players are hidden: set in the game as advised.")
    }

    // MARK: Who comes back after an import

    @Test func aSetPlayerComesBackWhenHeMovesSquadGoesOnLoanOrLeaves() throws {
        let t = try TestModel()
        let model = try squad(t)
        let advice = try report(model).advice
        let stays = advice[0], moved = advice[1]
        let loaned = try #require(model.squad.book.allPlayers.first {
            if case .loanedOut = LoanStatus.of($0, ownClub: model.ownClub) { true } else { false }
        })
        model.changeTraining(replanning: false) { state in
            state.individualSet[stays.player] = IndividualTrainingMark(setting: stays.setting, squad: stays.squad)
            // Set while he was in the U21s; he is in the first team now.
            state.individualSet[moved.player] = IndividualTrainingMark(setting: moved.setting, squad: .u21)
            // Set before he went out on loan.
            state.individualSet[loaned.id] = IndividualTrainingMark(setting: stays.setting, squad: loaned.squad)
            state.individualSet[PlayerID(key: "gone")] = IndividualTrainingMark(setting: stays.setting, squad: .firstTeam)
        }
        #expect(moved.squad == .firstTeam)
        // Importing a squad again looks at who is still where he was.
        try t.importFirstTeam()
        #expect(Set(model.training.individualSet.keys) == [stays.player])
        #expect(try list(model).hiddenCount == 1)
    }

    @Test func aMarkFromAnotherSquadDoesNotHideHimEvenBeforeAnImport() throws {
        let t = try TestModel()
        let model = try squad(t)
        let advice = try report(model)
        let first = try #require(advice.advice.first)
        let shown = IndividualTrainingPresentation.list(
            advice, set: [first.player: IndividualTrainingMark(setting: first.setting, squad: .u21)])
        #expect(shown.hiddenCount == 0)
        // He moved squad, so nothing is known of what is set for him now: no line about a change.
        #expect(shown.groups.flatMap(\.rows).first { $0.id == first.player }?.changed == nil)
    }

    // MARK: Saving

    @Test func whoIsSetIsSavedAndReadBack() throws {
        let t = try TestModel()
        let model = try squad(t)
        let first = try #require(try report(model).advice.first)
        model.markIndividualTrainingSet(first.player)
        let again = t.reopened()
        #expect(again.training.individualSet == model.training.individualSet)
        #expect(again.training.individualSet.count == 1)
    }

    @Test func aTrainingFileFromBeforeTheMarksReadsAsNobodySet() throws {
        let old = Data(#"{"accepted": [], "rejected": [], "observations": [], "names": {}}"#.utf8)
        let state = try JSONDecoder().decode(TrainingState.self, from: old)
        #expect(state.individualSet.isEmpty)
        #expect(state == TrainingState())
    }

    @Test func theButtonsWordsArePlain() {
        #expect(IndividualTrainingPresentation.setTitle == "Set")
        #expect(IndividualTrainingPresentation.showAllTitle == "Show all")
    }
}
