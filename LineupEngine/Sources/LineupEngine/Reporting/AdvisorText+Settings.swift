import Foundation

/// The sentences under three of the app's settings: what the control does and what its figures rest on. Each figure
/// but the injury counts is printed from `EngineParameters.fm27`, so a sentence cannot fall behind the engine.
extension AdvisorText {
    /// A training choice in the game's own words, as its Team Intensity menus have them.
    public static func trainingChoiceName(_ choice: TrainingChoice) -> String {
        switch choice {
        case .none: "No pitch or gym work"
        case .half: "Half Intensity"
        case .normal: "Normal Intensity"
        case .double: "Double Intensity"
        }
    }

    /// A condition band in the game's own words, as its Team Intensity panel heads each one.
    public static func conditionBandName(_ band: ConditionBand) -> String {
        switch band {
        case .veryPoor: "Very poor condition"
        case .poor: "Poor condition"
        case .fair: "Fair condition"
        case .good: "Good condition"
        case .excellent: "Excellent condition"
        }
    }

    /// Under Training by condition: what to set, how a player's band is found, and the jadedness figures it moves,
    /// each rounded from the engine's.
    public static var trainingTableHelp: String {
        let parameters = EngineParameters.fm27
        let byChoice = parameters.trainingRecovery.value.jadednessByChoice
        func whole(_ value: Double?) -> Int { Int((value ?? 0).rounded()) }
        return "Set each band as it is on the game's Training Intensity tab. A player's band is read from his condition "
            + "each day. Jadedness falls by \(whole(byChoice[.none])) a day with no pitch or gym work, "
            + "\(whole(byChoice[.half])) at Half, \(whole(byChoice[.normal])) at Normal and \(whole(byChoice[.double])) at "
            + "Double, and by \(whole(parameters.trainingRecovery.value.jadednessAfterMatch)) the night after a match, for a player "
            + "whose own rate your imports have not yet measured (measured in your save; Half is this tool's estimate). "
            + "Training does not change how fast condition comes back."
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
