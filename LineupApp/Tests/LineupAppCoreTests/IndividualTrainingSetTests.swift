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
        IndividualTrainingPresentation.list(try report(model), set: model.training.individualSet,
                                            movedOn: model.training.individualFocusesMovedOn)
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
        let mark = try #require(model.training.individualSet[first.player])
        #expect(mark.setting == first.setting && mark.squad == first.squad)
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

    @Test func aChangeOfTheClubsNameDropsWhoNowReadsAsOutOnLoan() throws {
        let t = try TestModel()
        let model = try squad(t)
        let away = try #require(model.squad.book.allPlayers.first {
            if case .loanedOut = LoanStatus.of($0, ownClub: model.ownClub) { true } else { false }
        })
        // Named as the club he is on loan to, the app reads him as on loan here, and he can be set.
        var settings = model.settings
        let borrower: String = try #require(away.loanedTo)
        settings.clubName = borrower
        model.update(settings)
        let advice = try report(model).advice
        let stays = try #require(advice.first { $0.player != away.id })
        #expect(advice.contains { $0.player == away.id })
        model.markIndividualTrainingSet(away.id)
        later(t)
        model.markIndividualTrainingSet(stays.player)
        #expect(Set(model.training.individualSet.keys) == [away.id, stays.player])
        // A change that leaves the club's name alone drops nobody.
        settings.currentDate = try #require(Day(iso: "2026-11-14"))
        model.update(settings)
        #expect(model.training.individualSet.count == 2)
        // The name put right, he reads as out on loan: nothing is known of his training now.
        settings.clubName = "Oxford City"
        model.update(settings)
        #expect(Set(model.training.individualSet.keys) == [stays.player])
    }

    @Test func aPlayerWhoseAdviceGoesBackToWhatHeWasSetToIsHiddenAgain() throws {
        let t = try TestModel()
        let model = try squad(t)
        let winger = try #require(try report(model).advice.first { $0.slot == .AM_L })
        model.markIndividualTrainingSet(winger.player)
        later(t)
        model.accept(RetrainingChoice(player: winger.player, position: .defenderLeft))
        #expect(try list(model).hiddenCount == 0)
        later(t)
        model.stopRetraining(RetrainingChoice(player: winger.player, position: .defenderLeft))
        // The record is of what the game holds, and the advice is that again.
        #expect(try list(model).hiddenCount == 1)
    }

    @Test func showAllWithinHalfASecondOfSettingIsIgnored() throws {
        let t = try TestModel()
        let model = try squad(t)
        t.input.tick = 0
        t.input.uptime = 1_000
        model.markIndividualTrainingSet(try #require(try report(model).advice.first).player)
        t.input.uptime += AppModel.trainingActionInterval / 2
        model.showAllIndividualTraining()
        #expect(model.training.individualSet.count == 1)
    }

    @Test func theSameMarksSetInAnotherOrderAreSavedAsTheSameBytes() throws {
        let setting = TrainingSetting(focus: "Quickness", ipRolePosition: .defenderLeft, ipRole: nil, oopRole: "Full-Back")
        let marks = (1...6).map { (PlayerID(key: "p\($0)"), IndividualTrainingMark(setting: setting, squad: .firstTeam)) }
        func bytes(_ pairs: [(PlayerID, IndividualTrainingMark)]) throws -> Data {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent("marks-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var state = TrainingState()
            for (id, mark) in pairs { state.individualSet[id] = mark }
            try Store(directory: directory).save(state, to: .training)
            return try Data(contentsOf: directory.appendingPathComponent("training.json"))
        }
        #expect(try bytes(marks) == bytes(marks.reversed()))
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

    // MARK: The hidden players, and moving on from a focus

    @Test func theHiddenPlayersCanBeListedWithWhatWasSetAndWhen() throws {
        let t = try TestModel()
        let model = try squad(t)
        let winger = try #require(try report(model).advice.first { $0.slot == .AM_L })
        model.markIndividualTrainingSet(winger.player)
        let hidden = try list(model).hidden
        #expect(hidden.count == 1)
        let row = try #require(hidden.first)
        #expect(row.id == winger.player && row.name == winger.name && row.positionText == "AM L")
        #expect(row.settingsText == "\(winger.focus.name) · \(AdvisorText.ipRole(winger)) · \(winger.oopRole.name)")
        #expect(row.setOnText == "Set \(DayText.short(model.settings.currentDate))")
        #expect(row.canChangeFocus)
        #expect(row.spokenText == "\(winger.name), AM L, \(row.settingsText), \(try #require(row.setOnText))")
    }

    @Test func changingAHiddenPlayersFocusBringsHimBackWithTheNextBest() throws {
        let t = try TestModel()
        let model = try squad(t)
        let winger = try #require(try report(model).advice.first { $0.slot == .AM_L })
        #expect(winger.focus.name == "Quickness")
        model.markIndividualTrainingSet(winger.player)
        later(t)
        // The game says his focus is making no difference.
        model.changeIndividualFocus(winger.player)
        #expect(model.training.individualFocusesMovedOn[winger.player]
            == [SpentFocus(focus: "Quickness", on: model.settings.currentDate)])
        let now = try list(model)
        #expect(now.hiddenCount == 0)
        let row = try #require(now.groups.flatMap(\.rows).first { $0.id == winger.player })
        #expect(row.focus != "Quickness")
        #expect(row.changed == "Changed since you set him: Focus (was Quickness).")
        #expect(now.movedOn == [IndividualTrainingMovedOnRow(id: winger.player, name: winger.name, text: "Moved on from Quickness")])
        // Set with the next focus, he is hidden again; and that one can be moved on from too.
        later(t)
        model.markIndividualTrainingSet(winger.player)
        #expect(try list(model).hiddenCount == 1)
        later(t)
        model.changeIndividualFocus(winger.player)
        #expect(model.training.individualFocusesMovedOn[winger.player]?.map(\.focus) == ["Quickness", row.focus])
        // A second press before he is set again adds nothing: what the game holds has not changed.
        later(t)
        model.changeIndividualFocus(winger.player)
        #expect(model.training.individualFocusesMovedOn[winger.player]?.count == 2)
    }

    @Test func aFocusCannotBeChangedForAPlayerWhoIsNotSet() throws {
        let t = try TestModel()
        let model = try squad(t)
        let first = try #require(try report(model).advice.first)
        model.changeIndividualFocus(first.player)
        #expect(model.training.individualFocusesMovedOn.isEmpty)
    }

    @Test func offeringAgainForgetsTheFocusesMovedOnFrom() throws {
        let t = try TestModel()
        let model = try squad(t)
        let winger = try #require(try report(model).advice.first { $0.slot == .AM_L })
        model.markIndividualTrainingSet(winger.player)
        later(t)
        model.changeIndividualFocus(winger.player)
        later(t)
        model.offerFocusesAgain(winger.player)
        #expect(model.training.individualFocusesMovedOn.isEmpty)
        // The advice is Quickness again, which is what the game still holds for him.
        let now = try list(model)
        #expect(now.hiddenCount == 1 && now.movedOn.isEmpty)
    }

    @Test func aHiddenPlayerCanBeMarkedNotSet() throws {
        let t = try TestModel()
        let model = try squad(t)
        let advice = try report(model).advice
        model.markIndividualTrainingSet(advice[0].player)
        later(t)
        model.markIndividualTrainingSet(advice[1].player)
        later(t)
        model.unsetIndividualTraining(advice[0].player)
        #expect(Set(model.training.individualSet.keys) == [advice[1].player])
        #expect(model.training.individualPast.map(\.player) == [advice[0].player])
        let now = try list(model)
        #expect(now.hiddenCount == 1)
        #expect(now.groups.flatMap(\.rows).first { $0.id == advice[0].player }?.changed == nil)
    }

    @Test func theFocusesMovedOnFromAreSavedAndForgottenWhenThePlayerLeaves() throws {
        let t = try TestModel()
        let model = try squad(t)
        let winger = try #require(try report(model).advice.first { $0.slot == .AM_L })
        model.markIndividualTrainingSet(winger.player)
        later(t)
        model.changeIndividualFocus(winger.player)
        model.changeTraining(replanning: false) {
            $0.individualFocusesMovedOn[PlayerID(key: "gone")] = [SpentFocus(focus: "Quickness", on: TestModel.today)]
        }
        #expect(t.reopened().training.individualFocusesMovedOn == model.training.individualFocusesMovedOn)
        try t.importFirstTeam()
        #expect(Set(model.training.individualFocusesMovedOn.keys) == [winger.player])
        // A file from before reads as none.
        let old = Data(#"{"accepted": [], "rejected": [], "observations": [], "names": {}}"#.utf8)
        #expect(try JSONDecoder().decode(TrainingState.self, from: old).individualFocusesMovedOn.isEmpty)
    }

    // MARK: What is measured from the day a player is set

    @Test func settingAPlayerKeepsTheGamesDateHisNameAndHisAttributes() throws {
        let t = try TestModel()
        let model = try squad(t)
        let first = try #require(try report(model).advice.first)
        let player = try #require(model.squad.book.allPlayers.first { $0.id == first.player })
        model.markIndividualTrainingSet(first.player)
        let mark = try #require(model.training.individualSet[first.player])
        #expect(mark.setOn == model.settings.currentDate)
        #expect(mark.name == player.name)
        #expect(mark.readings == [AttributeReading(player, on: try #require(model.squad.importedOn[player.squad]))])
        let reading = try #require(mark.readings.first)
        #expect(reading.attributes == player.attributes)
        #expect(reading.age == player.age && reading.currentAbility == player.currentAbility
                && reading.potentialAbility == player.potentialAbility)
    }

    @Test func aReadingIsAddedOnlyWhenSomethingHasChanged() throws {
        let t = try TestModel()
        let model = try squad(t)
        let first = try #require(try report(model).advice.first)
        var player = try #require(model.squad.book.allPlayers.first { $0.id == first.player })
        model.markIndividualTrainingSet(first.player)
        var state = model.training
        let start = try #require(state.individualSet[first.player]?.readings.first?.day)
        let later = try #require(Day(iso: "2026-12-20")), later2 = try #require(Day(iso: "2027-01-10"))
        #expect(start < later)
        // Nothing has moved: no reading.
        state.recordIndividualReadings([player], on: later)
        #expect(state.individualSet[first.player]?.readings.count == 1)
        // An attribute has risen: a reading that day.
        let attribute = try #require(player.attributes.keys.sorted { $0.rawValue < $1.rawValue }.first { player.attributes[$0]! < 20 })
        player.attributes[attribute]! += 1
        state.recordIndividualReadings([player], on: later)
        #expect(state.individualSet[first.player]?.readings.map(\.day) == [start, later])
        #expect(state.individualSet[first.player]?.readings.last?.attributes[attribute] == player.attributes[attribute])
        // A second import the same day replaces that day's reading.
        player.currentAbility += 1
        state.recordIndividualReadings([player], on: later)
        #expect(state.individualSet[first.player]?.readings.map(\.day) == [start, later])
        #expect(state.individualSet[first.player]?.readings.last?.currentAbility == player.currentAbility)
        // A birthday alone is a change too, since age decides how a player grows.
        player.age += 1
        state.recordIndividualReadings([player], on: later2)
        #expect(state.individualSet[first.player]?.readings.count == 3)
        // The game's date moved back: readings after it are from a timeline the game no longer has.
        state.recordIndividualReadings([player], on: later)
        #expect(state.individualSet[first.player]?.readings.map(\.day) == [start, later])
        // A player who is not set has no readings kept.
        let other = try #require(model.squad.book.allPlayers.first { $0.id != first.player })
        state.recordIndividualReadings([other], on: later)
        #expect(state.individualSet.count == 1)
    }

    @Test func anImportTakesAReadingOfEachSetPlayerOfThatSquad() throws {
        let t = try TestModel()
        let model = try squad(t)
        let first = try #require(try report(model).advice.first)
        model.markIndividualTrainingSet(first.player)
        // The same squad imported again a week on: nothing has changed, so no second reading.
        var settings = model.settings
        settings.currentDate = try #require(Day(iso: "2026-11-20"))
        model.update(settings)
        try t.importFirstTeam()
        #expect(model.training.individualSet[first.player]?.readings.count == 1)
        #expect(model.training.individualPast.isEmpty)
    }

    @Test func aTrainingThatEndsIsKeptWithItsReadings() throws {
        let t = try TestModel()
        let model = try squad(t)
        let advice = try report(model).advice
        let winger = try #require(advice.first { $0.slot == .AM_L })
        model.markIndividualTrainingSet(winger.player)
        later(t)
        model.markIndividualTrainingSet(advice[0].player)
        #expect(model.training.individualPast.isEmpty)
        // Set again with other advice: the first setting is kept as past.
        later(t)
        model.accept(RetrainingChoice(player: winger.player, position: .defenderLeft))
        later(t)
        var settings = model.settings
        settings.currentDate = try #require(Day(iso: "2026-11-27"))
        model.update(settings)
        model.markIndividualTrainingSet(winger.player)
        let past = try #require(model.training.individualPast.first)
        #expect(model.training.individualPast.count == 1)
        #expect(past.player == winger.player && past.name == winger.name && past.setting == winger.setting)
        #expect(past.setOn == TestModel.today && past.endedOn == settings.currentDate)
        #expect(past.readings.count == 1)
        #expect(model.training.individualSet[winger.player]?.setOn == settings.currentDate)
        // Show all ends the rest, and keeps them too.
        later(t)
        model.showAllIndividualTraining()
        #expect(model.training.individualSet.isEmpty)
        #expect(model.training.individualPast.count == 3)
        #expect(Set(model.training.individualPast.map(\.player)) == [winger.player, advice[0].player])
        #expect(t.reopened().training.individualPast == model.training.individualPast)
    }

    @Test func aSetPlayerDroppedAtAnImportIsKeptAsPast() throws {
        let t = try TestModel()
        let model = try squad(t)
        let advice = try report(model).advice
        model.markIndividualTrainingSet(advice[1].player)
        // He is recorded as set in the U21s; he is in the first team.
        model.changeTraining(replanning: false) { $0.individualSet[advice[1].player]?.squad = .u21 }
        try t.importFirstTeam()
        #expect(model.training.individualSet.isEmpty)
        #expect(model.training.individualPast.map(\.player) == [advice[1].player])
    }

    @Test func aMarkMadeBeforeDatesWereKeptIsDatedFromTheNextStart() throws {
        let t = try TestModel()
        let model = try squad(t)
        let first = try #require(try report(model).advice.first)
        // As the first build with the button saved it: no date, no name, no readings.
        model.changeTraining(replanning: false) {
            $0.individualSet[first.player] = IndividualTrainingMark(setting: first.setting, squad: first.squad)
        }
        let again = t.reopened()
        let mark = try #require(again.training.individualSet[first.player])
        #expect(mark.setOn == again.settings.currentDate)
        #expect(mark.name == first.name)
        #expect(mark.readings.count == 1)
        #expect(mark.setting == first.setting)
        // And it is saved so, once.
        #expect(t.reopened().training.individualSet == again.training.individualSet)
    }

    @Test func aMarkSavedWithoutADateStillReads() throws {
        let old = Data(#"{"setting": {"focus": "Quickness", "ipRolePosition": "D (L)", "oopRole": "Full-Back"}, "squad": "firstTeam"}"#.utf8)
        let mark = try JSONDecoder().decode(IndividualTrainingMark.self, from: old)
        #expect(mark.setOn == nil && mark.name == nil && mark.readings.isEmpty)
        #expect(mark.setting == TrainingSetting(focus: "Quickness", ipRolePosition: .defenderLeft, ipRole: nil, oopRole: "Full-Back"))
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
        #expect(IndividualTrainingPresentation.changeFocusTitle == "Change focus")
        #expect(IndividualTrainingPresentation.notSetTitle == "Not set")
        #expect(IndividualTrainingPresentation.listHiddenTitle(open: false) == "List hidden")
        #expect(IndividualTrainingPresentation.listHiddenTitle(open: true) == "Close list")
    }
}
