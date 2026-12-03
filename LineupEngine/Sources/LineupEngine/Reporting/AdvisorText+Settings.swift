import Foundation

/// The sentences under three of the app's settings: what the control does and what its figures rest on. Each figure
/// but the injury counts is printed from `EngineParameters.fm27`, so a sentence cannot fall behind the engine.
extension AdvisorText {
    /// The setting's three choices in the game's own words. FM27 sets training intensity for each of five condition
    /// bands to No pitch or gym work, Half, Normal or Double; the old app's Low was light training and its High
    /// double intensity, which is where the engine's three figures come from.
    public static func trainingIntensityName(_ intensity: TrainingIntensity) -> String {
        switch intensity {
        case .low: "Half or less"
        case .medium: "Normal"
        case .high: "Double"
        }
    }

    /// Under Training intensity: which of the game's bands to read, what the setting changes in the plan, and that
    /// its figures are carried over. That the Good and Excellent bands are the ones to read is this tool's call: the
    /// engine has one figure for every condition.
    public static var trainingIntensityHelp: String {
        let recovery = EngineParameters.fm27.trainingIntensityRecovery.value
        let faster = wholePercent((recovery[.low] ?? 1) - 1), slower = wholePercent(1 - (recovery[.high] ?? 1))
        return "Set it to what your players in Good and Excellent condition train at, on the game's Training Intensity tab. "
            + "The plan brings condition back \(faster)% faster between matches at \(trainingIntensityName(.low)) and "
            + "\(slower)% slower at \(trainingIntensityName(.high)), and jadedness falls the same way for a player whose "
            + "own rate your imports have not yet measured. These figures are carried over from FM26; FM27's testers "
            + "report the direction, not the size."
    }

    /// Under Condition floor: what the floor does, the injuries the lab measured at each condition (FM27 Match Lab,
    /// Study 39, as `conditionFloor`'s source gives them: 8.7, 13.0, 23 and 52 starters in 1,000 a match), the higher
    /// floor of a player prone to injury, and that a floor of the owner's own replaces it for everyone.
    public static var conditionFloorHelp: String {
        let rule = EngineParameters.fm27.injuryProneFloor.value
        return "Players below this condition are left out of every match unless you pick them yourself. In the lab's "
            + "replays about 9 starters in 1,000 were injured in a match when fresh, 13 at 70 to 74% condition, 23 at 65 "
            + "to 69% and 52 at 60 to 64% (FM27 measured). With the engine's floor, a player with Injury Proneness "
            + "\(rule.fromInjuryProneness) or over is left out below \(wholePercent(rule.floor))%; a floor of your own is "
            + "the floor for everyone, so he loses that higher one."
    }

    /// Under Lineup stability: how much the setting at its fullest adds to a rating, and what a lower one gives.
    public static var lineupStabilityHelp: String {
        let parameters = EngineParameters.fm27
        let recent = wholePercent(parameters.stabilityRecentBonus.value)
        let anchor = wholePercent(parameters.stabilityAnchorBonus.value), run = parameters.stabilityAnchorRun.value
        return "At Full, a player who held a slot in his last start is rated \(recent)% higher there, and \(anchor)% higher "
            + "when he held it in each of his last \(run) starts. A lower setting gives that share of it. Off picks the "
            + "best eleven each time."
    }

    private static func wholePercent(_ fraction: Double) -> Int {
        Int((fraction * 100).rounded())
    }
}
