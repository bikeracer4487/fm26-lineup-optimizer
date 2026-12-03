import Foundation

/// The retraining table and its top list in words.
extension AdvisorText {
    /// The passage over the table of every player.
    public static let retrainingTableLines = [
        "Each figure is the player's rating at that slot of the primary tactic if he were natural there, with his position rating now under it.",
        "Press a figure to have him learn that position: the Individual tab then advises a role under it, and Match Selection favours him there for minutes in lesser fixtures. Press the filled figure to stop. A player learns one position at a time: Stop one before choosing another.",
        "A position he is already natural at cannot be chosen, a goalkeeper learns only in goal, and nobody else learns there.",
    ]

    /// A suggested retraining's reasons: what each eleven would gain with him natural at the position, and the estimate
    /// of how long he would take, when there is one.
    public static func retrainingReasons(_ suggestion: RetrainingSuggestion) -> [String] {
        let position = PositionText.plain(suggestion.choice.position)
        func figure(_ gain: Double) -> String { String(format: "%.1f", abs(gain)) }
        func shows(_ gain: Double) -> Bool { figure(gain) != "0.0" }
        let first = suggestion.firstElevenGain, second = suggestion.secondElevenGain
        func verb(_ gain: Double) -> String { gain > 0 ? "lift" : "lower" }
        let effect: String
        switch (shows(first), shows(second)) {
        case (true, true):
            // The second eleven's verb is written only when it differs from the first's.
            let again = verb(second) == verb(first) ? "" : "\(verb(second)) "
            effect = "\(verb(first)) the first eleven's ratings by \(figure(first)) in all and \(again)the second eleven's by \(figure(second))"
        case (true, false): effect = "\(verb(first)) the first eleven's ratings by \(figure(first)) in all"
        case (false, true): effect = "\(verb(second)) the second eleven's ratings by \(figure(second)) in all"
        case (false, false): effect = "lift the two elevens' ratings a little"
        }
        var lines = ["As a natural at \(position) he would \(effect)"]
        if let weeks = suggestion.weeks { lines.append("About \(weeks) weeks to be rated 10 there, at his age and Versatility") }
        return lines
    }

    /// The cautions a retraining may carry, as Training's recommendations word them.
    public static let retrainingTimingsCaution = "Timings are estimates from earlier versions of the game; none is published for FM27"
    public static let mayNeverBeNatural = "He may never become natural there"
    public static let lowVersatilityCaution = "Low Versatility: this may take 18 months or more"

    /// What pressing another figure says of a player with a retraining under way.
    public static func alreadyLearning(name: String, position: Position) -> String {
        "\(name) is learning \(PositionText.plain(position)). Stop that before choosing another position for him."
    }
}
