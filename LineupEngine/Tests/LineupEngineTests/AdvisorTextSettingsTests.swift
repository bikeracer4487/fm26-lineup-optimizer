import Testing
@testable import LineupEngine

/// The sentences under three of the app's Settings: what each control does, and what its figures rest on.
@Suite struct AdvisorTextSettingsTests {
    @Test func theChoicesAndBandsAreTheGamesWords() {
        #expect(TrainingChoice.allCases.map(AdvisorText.trainingChoiceName)
            == ["No pitch or gym work", "Half Intensity", "Normal Intensity", "Double Intensity"])
        #expect(ConditionBand.allCases.map(AdvisorText.conditionBandName)
            == ["Very poor condition", "Poor condition", "Fair condition", "Good condition", "Excellent condition"])
    }

    @Test func theTrainingTableSaysWhatToSetAndWhatItRestsOn() {
        #expect(AdvisorText.trainingTableHelp
            == "Set each band as it is on the game's Training Intensity tab. A player's band is read from his condition "
            + "each day. Jadedness falls by 13 a day with no pitch or gym work, 10 at Half, 7 at Normal and 4 at Double, "
            + "and by 8 the night after a match, for a player whose own rate your imports have not yet measured "
            + "(measured in your save; Half is this tool's estimate). Training does not change how fast condition comes "
            + "back.")
        // The figures are the engine's, rounded.
        let byChoice = EngineParameters.fm27.trainingRecovery.value.jadednessByChoice
        #expect(byChoice[.none] == 13 && byChoice[.half] == 9.9 && byChoice[.normal] == 6.7 && byChoice[.double] == 4.4)
        #expect(EngineParameters.fm27.trainingRecovery.value.jadednessAfterMatch == 8)
    }

    @Test func theConditionFloorSaysWhatWasMeasuredAndWhatAnOwnFloorDoes() {
        #expect(AdvisorText.conditionFloorHelp
            == "Players below this condition are left out of every match unless you pick them yourself. In the lab's "
            + "replays about 9 starters in 1,000 were injured in a match when fresh, 13 at 70 to 74% condition, 23 at 65 "
            + "to 69% and 52 at 60 to 64% (FM27 measured). With the engine's floor, a player with Injury Proneness 15 or "
            + "over is left out below 75%; a floor of your own is the floor for everyone, so he loses that higher one.")
        // 15 and 75% are the engine's.
        let rule = EngineParameters.fm27.injuryProneFloor.value
        #expect(rule.fromInjuryProneness == 15 && rule.floor == 0.75)
        // The four counts are the measurement the floor's source gives.
        let source = EngineParameters.fm27.conditionFloor.source
        #expect(source.contains("8.7 at 95 to 100%") && source.contains("13.0 at 70 to 74%")
            && source.contains("23 at 65 to 69%") && source.contains("52 at 60 to 64%"))
    }

    @Test func lineupStabilitySaysHowMuchItAdds() {
        #expect(AdvisorText.lineupStabilityHelp
            == "At Full, a player who held a slot in his last start is rated 2% higher there, and 5% higher when he held "
            + "it in each of his last 3 starts. A lower setting gives that share of it. Off picks the best eleven each time.")
        let parameters = EngineParameters.fm27
        #expect(parameters.stabilityRecentBonus.value == 0.02 && parameters.stabilityAnchorBonus.value == 0.05
            && parameters.stabilityAnchorRun.value == 3)
    }
}
