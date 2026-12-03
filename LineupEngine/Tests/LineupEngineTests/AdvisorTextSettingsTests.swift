import Testing
@testable import LineupEngine

/// The sentences under three of the app's Settings: what each control does, and what its figures rest on.
@Suite struct AdvisorTextSettingsTests {
    @Test func theIntensityNamesAreTheGamesWords() {
        #expect(TrainingIntensity.allCases.map(AdvisorText.trainingIntensityName) == ["Half or less", "Normal", "Double"])
    }

    @Test func trainingIntensitySaysWhatToSetAndWhatItRestsOn() {
        #expect(AdvisorText.trainingIntensityHelp
            == "Set it to what your players in Good and Excellent condition train at, on the game's Training Intensity tab. "
            + "The plan brings condition back 20% faster between matches at Half or less and 20% slower at Double, and "
            + "jadedness falls the same way for a player whose own rate your imports have not yet measured. These figures "
            + "are carried over from FM26; FM27's testers report the direction, not the size.")
        // The two 20%s are the engine's.
        let recovery = EngineParameters.fm27.trainingIntensityRecovery.value
        #expect(recovery[.low] == 1.2 && recovery[.medium] == 1.0 && recovery[.high] == 0.8)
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
