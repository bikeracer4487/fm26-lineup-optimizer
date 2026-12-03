import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

@MainActor @Suite struct IndividualTrainingPresentationTests {
    private func sample() throws -> AppModel { try SampleData.model(repositoryRoot: Captures.repositoryRoot) }

    private func report(_ model: AppModel, sourceLocation: SourceLocation = #_sourceLocation) -> IndividualTrainingReport? {
        guard case .ready(let report) = model.individualTraining else {
            Issue.record("expected ready advice, got \(model.individualTraining)", sourceLocation: sourceLocation)
            return nil
        }
        return report
    }

    // MARK: The state

    @Test func nothingIsAdvisedBeforeThereIsASquadAndATactic() throws {
        let t = try TestModel()
        #expect(t.model.individualTraining == .notReady(.needsSquad))
        try t.importFirstTeam()
        #expect(t.model.individualTraining == .notReady(.needsTactic([])))
    }

    @Test func theSampleIsAdvisedAsTheEngineAdvisesIt() throws {
        let model = try sample()
        let ours = try #require(report(model))
        guard case .ready(let advice) = model.adviceState else {
            Issue.record("the sample's advice is not ready")
            return
        }
        let engines = try IndividualTraining.report(
            tactic: try #require(model.primaryTactic).tactic, players: model.squad.book.allPlayers, ownClub: model.ownClub,
            elevens: advice.elevens, accepted: model.retrainingForPlan, catalog: model.catalog,
            training: try TrainingCatalog.fm27(), profile: try RatingProfile.standard(), parameters: model.planParameters)
        #expect(ours == engines)
        #expect(ours.advice.count == 23)
    }

    @Test func itIsWorkedOutWhenFirstReadAndAgainOnlyAfterAChange() throws {
        let model = try sample()
        let before = model.timesIndividualTrainingWorkedOut
        _ = model.individualTraining
        _ = model.individualTraining
        #expect(model.timesIndividualTrainingWorkedOut == before + 1)
        // An accepted retraining replans, and decides the slot its player is judged at.
        let advice = try #require(report(model)).advice
        let winger = try #require(advice.first { $0.slot == .AM_L })
        model.accept(RetrainingChoice(player: winger.player, position: .defenderLeft))
        let after = try #require(report(model)).advice
        #expect(model.timesIndividualTrainingWorkedOut == before + 2)
        let learning = try #require(after.first { $0.player == winger.player })
        #expect(learning.slot == .D_L && learning.basis == .retraining)
    }

    // MARK: The rows

    @Test func theRowsAreGroupedBySquadInTheEnginesOrder() throws {
        let advice = try #require(report(try sample()))
        let groups = IndividualTrainingPresentation.groups(advice)
        #expect(groups.map(\.heading) == ["First team", "U21s"])
        #expect(groups.map(\.squad) == [.firstTeam, .u21])
        #expect(groups.flatMap(\.rows).map(\.id) == advice.advice.map(\.player))
        #expect(groups[0].rows.count == 18 && groups[1].rows.count == 5)
    }

    @Test func aRowShowsTheEnginesWords() throws {
        let advice = try #require(report(try sample()))
        let first = try #require(advice.advice.first)
        let row = try #require(IndividualTrainingPresentation.groups(advice).first?.rows.first)
        // The sample's first row is its goalkeeper.
        #expect(row.name == first.name)
        #expect(row.ageText == "Age \(first.age)")
        #expect(row.positionText == "GK")
        #expect(row.focus == "GK Shot Stopping")
        #expect(row.ipRole == AdvisorText.ipRole(first))
        #expect(row.ipRole.hasPrefix("Playing position ("))
        #expect(row.oopRole == first.oopRole.name)
        #expect(row.worthMost == AdvisorText.worthMost(first))
        #expect(row.judgedAt == nil)
        #expect(row.spokenText == "\(first.name), Age \(first.age), GK, Focus \(row.focus), In Possession role \(row.ipRole), "
            + "Out of Possession role \(row.oopRole), \(try #require(row.worthMost))")
    }

    @Test func aSlotChosenForAnUnusualReasonIsSaidOnTheRow() throws {
        let model = try sample()
        let winger = try #require(report(model)?.advice.first { $0.slot == .AM_L })
        model.accept(RetrainingChoice(player: winger.player, position: .defenderLeft))
        let advice = try #require(report(model))
        let row = try #require(IndividualTrainingPresentation.groups(advice).flatMap(\.rows).first { $0.id == winger.player })
        #expect(row.positionText == "D L")
        #expect(row.judgedAt == "Judged at left back, the position he is learning.")
        #expect(row.spokenText.hasSuffix("Judged at left back, the position he is learning."))
    }

    @Test func aRowNamesThePositionNotTheSideOfTheTactic() throws {
        // Training knows one centre-back, one central midfield and one striker, whichever slot the tactic has him in.
        let advice = try #require(report(try sample()))
        let back = try #require(advice.advice.first { $0.slot == .D_CR })
        let row = try #require(IndividualTrainingPresentation.groups(advice).flatMap(\.rows).first { $0.id == back.player })
        #expect(row.positionText == "D C" && row.position == .defenderCentral)
        #expect(row.worthMost?.hasPrefix("Worth most to him at centre-back: ") == true)
        #expect(Position.striker.displayName == "ST")
        #expect(Position.midfielderCentral.displayName == "M C")
        #expect(Position.defensiveMidfielder.displayName == "DM")
        #expect(Position.attackingMidLeft.displayName == "AM L")
        #expect(Position.goalkeeper.displayName == "GK")
        #expect(IndividualTrainingPresentation.slotLabel == "At")
    }

    @Test func theTabsWordsAreTheEngines() {
        #expect(IndividualTrainingPresentation.explanation == AdvisorText.individualTrainingLines)
        #expect(IndividualTrainingPresentation.withoutSlot(["A"]) == AdvisorText.noSlotToJudge(["A"]))
        #expect(IndividualTrainingPresentation.withoutSlot([]) == nil)
        #expect(TrainingView.individual.title == "Individual")
    }
}
