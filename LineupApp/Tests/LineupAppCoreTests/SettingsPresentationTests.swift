import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

@Suite struct SettingsPresentationTests {
    private let today = Day(year: 2026, month: 11, day: 13)!

    @Test func theConditionFloorIsTheEnginesUntilChanged() {
        var settings = AppSettings(currentDate: today)
        let engine = EngineParameters.fm27.conditionFloor.value
        #expect(settings.usesEngineConditionFloor)
        #expect(settings.conditionFloorPercent == Int((engine * 100).rounded()))
        #expect(AppSettings.engineConditionFloorTitle == "Use the engine's \(Int((engine * 100).rounded()))%")

        settings.conditionFloorPercent = 90
        #expect(!settings.usesEngineConditionFloor)
        #expect(settings.conditionFloor == 0.9)
        #expect(settings.conditionFloorPercent == 90)
    }

    @Test func theConditionFloorStaysBetweenFiftyAndAHundredPercent() {
        var settings = AppSettings(currentDate: today)
        settings.conditionFloorPercent = 40
        #expect(settings.conditionFloor == 0.5)
        settings.conditionFloorPercent = 120
        #expect(settings.conditionFloor == 1)
        #expect(AppSettings.conditionFloorPercentRange == 50...100)
    }

    /// A value from the old slider, which had no steps, is shown as it is and not moved onto a step.
    @Test func stabilityReadsOffOrItsShare() {
        #expect(AppSettings.stabilityText(0) == "Off")
        #expect(AppSettings.stabilityText(0.5) == "50%")
        #expect(AppSettings.stabilityText(0.37) == "37%")
        #expect(AppSettings.stabilityText(1) == "100%")
    }

    @Test func aSavedStabilityBetweenStepsIsLeftAsItIs() throws {
        var settings = AppSettings(currentDate: today)
        settings.plan.stability = 0.37
        let read = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))
        #expect(read.plan.stability == 0.37)
        #expect(read == settings)
    }

    /// A slider that is shown and never dragged saves nothing, so a value between its steps stays as it was.
    @Test func aSliderSavesOnlyWhenADragEndsSomewhereNew() {
        var draft = SliderDraft()
        #expect(draft.shown == nil)
        #expect(draft.end(editing: false, saved: 0.37) == nil, "never dragged")

        draft.drag(to: 0.35)
        #expect(draft.shown == 0.35)
        #expect(draft.end(editing: true, saved: 0.37) == nil, "still dragging")
        #expect(draft.shown == 0.35)
        #expect(draft.end(editing: false, saved: 0.37) == 0.35)
        #expect(draft.shown == nil, "the setting is shown again once the drag has ended")

        draft.drag(to: 0.5)
        #expect(draft.end(editing: false, saved: 0.5) == nil, "let go where it was")
        #expect(draft.shown == nil)
    }

    @Test func theTrainingChoicesAreTheGamesAndAreSavedByTheirNames() {
        #expect(TrainingChoice.allCases.map(AdvisorText.trainingChoiceName)
            == ["No pitch or gym work", "Half Intensity", "Normal Intensity", "Double Intensity"])
        #expect(TrainingChoice.allCases.map(\.rawValue) == ["none", "half", "normal", "double"])
        #expect(ConditionBand.allCases.map(\.rawValue) == ["veryPoor", "poor", "fair", "good", "excellent"])
    }

    @Test func theButtonNamesTheEnginesSeventyPercent() {
        #expect(AppSettings.engineConditionFloor == 0.70)
        #expect(AppSettings.engineConditionFloorTitle == "Use the engine's 70%")
    }

    @Test func developmentSaysWhatItDoesInTheAppsWordsWithTheEnginesNumbers() {
        #expect(AppSettings.developmentExplanation
            == "Higher starts promising players of 23 or under more often in Low and Sharpness fixtures, and up to 2 who "
            + "are likely to pass your first choice at their position a little in Medium ones too, never in High. Off "
            + "leaves their growth out of every lineup.")
        // The importance names are the app's, the age and the count the engine's.
        let parameters = EngineParameters.fm27
        let (age, count) = (parameters.developingUpToAge.value, parameters.successorsFavouredAtMedium.value)
        let (low, sharpness) = (Importance.low.displayName, Importance.sharpness.displayName)
        let (medium, high) = (Importance.medium.displayName, Importance.high.displayName)
        #expect(AppSettings.developmentExplanation
            == "Higher starts promising players of \(age) or under more often in \(low) and \(sharpness) fixtures, and up "
            + "to \(count) who are likely to pass your first choice at their position a little in \(medium) ones too, "
            + "never in \(high). Off leaves their growth out of every lineup.")
    }

    @Test func usingTheEnginesFloorAgainForgetsTheOwnersAndTurningItOffStartsFromTheEngines() {
        var settings = AppSettings(currentDate: today)
        settings.conditionFloorPercent = 70
        settings.usesEngineConditionFloor = true
        #expect(settings.conditionFloor == nil)
        settings.usesEngineConditionFloor = false
        #expect(settings.conditionFloor == EngineParameters.fm27.conditionFloor.value)
        // Turning it off again keeps a figure the owner set.
        settings.conditionFloorPercent = 70
        settings.usesEngineConditionFloor = false
        #expect(settings.conditionFloor == 0.7)
    }

    @Test func savingPlayersSaysItRestsPlayersBeforeTheyAreJaded() {
        #expect(AppSettings.savingPlayersExplanation
            == "Higher rests more of your best players before a more important match soon after, and rests them "
            + "before they are jaded. Off picks each match on its own.")
    }

    @Test func savingPlayersMovesInTenthsAndZeroIsOff() {
        var settings = AppSettings(currentDate: today)
        settings.savingPlayers = 0.30000000000000004
        #expect(settings.plan.savingPlayers == 0.3)
        settings.savingPlayers = 1.26
        #expect(settings.plan.savingPlayers == 1.3)
        #expect(AppSettings.savingPlayersText(0) == "Off")
        #expect(AppSettings.savingPlayersText(1) == "1.0")
        #expect(AppSettings.savingPlayersText(1.5) == "1.5")
        #expect(AppSettings.savingPlayersText(2) == "2.0")
    }

    @Test func developmentReadsAsAPercentageAndOffAtZero() {
        #expect(AppSettings.developmentText(0) == "Off")
        #expect(AppSettings.developmentText(1) == "100%")
        #expect(AppSettings.developmentText(0.5) == "50%")
        #expect(AppSettings.developmentText(0.05) == "5%")
        // A slider's step read back with floating-point error still reads as the step.
        #expect(AppSettings.developmentText(0.35000000000000003) == "35%")
        #expect(AppSettings.developmentText(0.15000000000000002) == "15%")
    }

    @Test func horizonTextCountsFixtures() {
        #expect(AppSettings.horizonText(1) == "1 fixture")
        #expect(AppSettings.horizonText(5) == "5 fixtures")
    }

    @Test func leagueTabBlankIsNil() {
        var settings = AppSettings(currentDate: today)
        #expect(settings.fmrteLeagueTab == nil && settings.fmrteLeagueTabText == "")
        settings.fmrteLeagueTabText = "Sky Bet League One"
        #expect(settings.fmrteLeagueTab == "Sky Bet League One")
        settings.fmrteLeagueTabText = "  "
        #expect(settings.fmrteLeagueTab == nil)
    }

    @Test func anEmptyClubNameOrPathMeansTheUsualOne() {
        var settings = AppSettings(currentDate: today)
        #expect(settings.clubNameText == "" && settings.fmrteConfigPathText == "")
        settings.clubNameText = "Oxford City"
        settings.fmrteConfigPathText = "~/config.json"
        #expect(settings.clubName == "Oxford City" && settings.fmrteConfigPath == "~/config.json")
        // Spaces are kept while typing, so a name with a space in it can be typed.
        settings.clubNameText = "Oxford "
        #expect(settings.clubName == "Oxford ")
        settings.clubNameText = "  "
        settings.fmrteConfigPathText = ""
        #expect(settings.clubName == nil && settings.fmrteConfigPath == nil)
    }

    @Test func theClubHandedOnIsTrimmedAndABlankNameIsNone() {
        var settings = AppSettings(currentDate: today)
        #expect(settings.clubOverride == nil)
        settings.clubName = "  Oxford City "
        #expect(settings.clubOverride == "Oxford City")
        settings.clubName = "   "
        #expect(settings.clubOverride == nil)
        settings.clubName = ""
        #expect(settings.clubOverride == nil)
    }

    @MainActor @Test func theModelsClubIsTheTrimmedNameOrTheOneWorkedOut() throws {
        let t = try TestModel()
        var settings = t.model.settings
        settings.clubName = " Oxford City  "
        t.model.update(settings)
        #expect(t.model.ownClub == "Oxford City")
        settings.clubName = "  "
        t.model.update(settings)
        #expect(t.model.ownClub == nil)
    }

    // MARK: Training facilities

    @MainActor @Test func typingFourteenStoresItAndTheAdviceIsWorkedOutAgain() throws {
        let t = try TestModel()
        try t.importFirstTeam()
        t.model.addTactic(named: "4-2-3-1")
        #expect(t.model.settings.trainingFacilities == nil && t.model.settings.trainingFacilitiesText == "")
        _ = t.model.adviceState
        let advised = t.model.timesAdvised
        t.model.setTrainingFacilities(" 14 ")
        #expect(t.model.settings.trainingFacilities == 14 && t.model.settings.trainingFacilitiesText == "14")
        #expect(t.model.growthContext.trainingFacilities == 14)
        _ = t.model.adviceState
        #expect(t.model.timesAdvised == advised + 1)
        #expect(t.model.notices.isEmpty)
        // Saved with the settings.
        #expect(t.reopened().settings.trainingFacilities == 14)
        // Typing the same again changes nothing.
        t.model.setTrainingFacilities("14")
        _ = t.model.adviceState
        #expect(t.model.timesAdvised == advised + 1)
    }

    @MainActor @Test func zeroTwentyOneAndTextAreRefusedAndTheOldValueKept() throws {
        let t = try TestModel()
        t.model.setTrainingFacilities("12")
        for typed in ["0", "21", "good", "14.5"] {
            t.model.setTrainingFacilities(typed)
            #expect(t.model.settings.trainingFacilities == 12, "\(typed)")
            #expect(t.model.notices.last?.text == AdvisorText.trainingFacilitiesRefused(typed))
        }
        #expect(t.model.notices.last?.text == "Training facilities must be a whole number from 1 to 20, not 14.5.")
        // The edges are accepted.
        t.model.setTrainingFacilities("1")
        #expect(t.model.settings.trainingFacilities == 1)
        t.model.setTrainingFacilities("20")
        #expect(t.model.settings.trainingFacilities == 20)
    }

    @MainActor @Test func clearingTheFieldSetsItBackToNotSet() throws {
        let t = try TestModel()
        t.model.setTrainingFacilities("9")
        t.model.setTrainingFacilities("")
        #expect(t.model.settings.trainingFacilities == nil)
        t.model.setTrainingFacilities("9")
        t.model.setTrainingFacilities("   ")
        #expect(t.model.settings.trainingFacilities == nil && t.model.notices.isEmpty)
    }

    @MainActor @Test func aSavedFigureOutsideOneToTwentyIsLeftOutOfTheContextNotHandedToTheEngine() throws {
        let t = try TestModel()
        var settings = t.model.settings
        settings.trainingFacilities = 99
        t.model.update(settings)
        #expect(t.model.growthContext.trainingFacilities == nil)
    }
}
