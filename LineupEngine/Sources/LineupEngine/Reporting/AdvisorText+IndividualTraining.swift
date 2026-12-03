/// The individual training advice in words.
extension AdvisorText {
    /// The tab's passage: what the advice is, what it rests on and what the app cannot see.
    public static let individualTrainingLines = [
        "For each player: the focus and the two roles whose attributes are worth most to his rating at the slot named, above what an average attribute is worth to him.",
        "A focus moves a player's growth toward its attributes and does not add to it (FM27, one tester's young players). That the attributes the game's training screen marks are the ones trained is not measured, and nor is how fast anything grows; age is not counted.",
        "An outfield player is always given a named role: the game may not count him at the position you mean, so \"Playing position\" could train another role. A goalkeeper plays one position, and is set to it.",
        "The game marks no attributes for an Out of Possession role. The advice takes it to train the role's attributes, as Sports Interactive's FM26 guidance has it, and keeps to the roles of his position.",
        "This app cannot read what is set in the game. Press Set when a player's training is as advised: he is then hidden until the advice for him changes, he moves to another squad, or an import finds him out on loan, after which he is listed when he is back.",
        "When your staff recommend ending a player's individual training, as unlikely to bring further improvement, list the hidden players and press Change focus: the next best focus is advised, which may be none.",
    ]

    /// The game's name for training the role the tactic gives the player.
    public static let playingPosition = "Playing position"

    /// "Wide Centre-Back", or "Playing position (Ball-Playing Centre-Back)" when the advised role is the tactic's own.
    public static func ipRole(_ advice: IndividualTrainingAdvice) -> String {
        advice.ipRoleIsTheTactics ? "\(playingPosition) (\(advice.ipRole.name))" : advice.ipRole.name
    }

    /// The advised Out of Possession role's name.
    public static func oopRole(_ advice: IndividualTrainingAdvice) -> String { advice.oopRole.name }

    /// "Worth most to him at centre-back: Jumping Reach, Anticipation, Acceleration and Pace"; nil when no
    /// attribute is worth more to him than his average.
    public static func worthMost(_ advice: IndividualTrainingAdvice) -> String? {
        guard !advice.worthMost.isEmpty else { return nil }
        return "Worth most to him at \(PositionText.plain(advice.ipPosition)): \(nameList(advice.worthMost.map(\.rawValue)))"
    }

    /// Why he is judged at his slot, when it is not his place in an eleven or his best own slot, and under which
    /// position his In Possession role is chosen when that is not the slot's own; nil otherwise.
    public static func judgedAt(_ advice: IndividualTrainingAdvice) -> String? {
        // The position, not the slot: training knows one centre-back, one central midfield and one striker, whichever
        // side of the tactic the slot is on.
        let slot = PositionText.plain(advice.ipPosition)
        switch advice.basis {
        case .retraining:
            guard advice.ipRolePosition != advice.ipPosition else { return "Judged at \(slot), the position he is learning." }
            let learning = PositionText.plain(advice.ipRolePosition)
            return "Judged at \(slot), which defends at \(learning), the position he is learning: "
                + "choose his In Possession role under \(learning)."
        case .noOwnSlot: return "He is out of position at every slot of the tactic: judged at \(slot), where he rates best."
        case .firstEleven, .secondEleven, .ownSlot: return nil
        }
    }

    /// What the advice changes in a player the owner had set as `was`: "Changed since you set him: Focus (was
    /// Resistance) and Out of Possession role (was Centre-Back)."; nil when nothing has changed. A role chosen under
    /// another position is a change, since it is another entry of the game's menu.
    public static func changedSinceSet(_ advice: IndividualTrainingAdvice, was: TrainingSetting) -> String? {
        let now = advice.setting
        var parts: [String] = []
        if was.focus != now.focus { parts.append("Focus (was \(was.focus))") }
        if was.ipRole != now.ipRole || was.ipRolePosition != now.ipRolePosition {
            let role = was.ipRole ?? playingPosition
            let under = was.ipRolePosition != now.ipRolePosition ? " under \(PositionText.plain(was.ipRolePosition))" : ""
            parts.append("In Possession role (was \(role)\(under))")
        }
        if was.oopRole != now.oopRole { parts.append("Out of Possession role (was \(was.oopRole))") }
        return parts.isEmpty ? nil : "Changed since you set him: \(nameList(parts))."
    }

    /// "Moved on from Quickness and Resistance": the focuses the owner has said to move on from for a player, in the
    /// order given; nil for none.
    public static func movedOnFrom(_ focuses: [String]) -> String? {
        focuses.isEmpty ? nil : "Moved on from \(nameList(focuses))"
    }

    /// "No slot of the tactic to judge them at: A and B."; nil for nobody.
    public static func noSlotToJudge(_ names: [String]) -> String? {
        guard !names.isEmpty else { return nil }
        return "No slot of the tactic to judge \(names.count == 1 ? "him" : "them") at: \(nameList(names))."
    }
}
