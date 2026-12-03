import Foundation
import LineupEngine

/// One player's individual training as his row shows it: who, the slot he is judged at, and the three settings to make
/// in the game, in the engine's words.
public struct IndividualTrainingRow: Identifiable, Equatable, Sendable {
    public let id: PlayerID
    public let name: String
    /// "Age 22".
    public let ageText: String
    public let slot: SlotID
    /// The slot's short name, "D L".
    public let slotText: String
    public var line: PitchLine { PitchLine(slot) }
    public let focus: String
    /// The engine's words: the role's name, or "Playing position (Wing-Back)".
    public let ipRole: String
    public let oopRole: String
    /// The engine's sentence naming the attributes worth most to him; nil with none.
    public let worthMost: String?
    /// The engine's sentence for a slot chosen for a reason that needs saying; nil otherwise.
    public let judgedAt: String?
    /// The engine's sentence for what the advice changes in a player the owner had set; nil for one he has not set.
    public let changed: String?

    /// The row as said to assistive technology.
    public var spokenText: String {
        let parts: [String?] = [
            name, ageText, slotText,
            "\(IndividualTrainingPresentation.focusLabel) \(focus)",
            "\(IndividualTrainingPresentation.ipLabel) \(ipRole)",
            "\(IndividualTrainingPresentation.oopLabel) \(oopRole)",
            worthMost, judgedAt, changed,
        ]
        return parts.compactMap { $0 }.joined(separator: ", ")
    }

    init(_ advice: IndividualTrainingAdvice, was: TrainingSetting? = nil) {
        changed = was.flatMap { AdvisorText.changedSinceSet(advice, was: $0) }
        id = advice.player
        name = advice.name
        ageText = "Age \(advice.age)"
        slot = advice.slot
        slotText = advice.slot.displayName
        focus = advice.focus.name
        ipRole = AdvisorText.ipRole(advice)
        oopRole = AdvisorText.oopRole(advice)
        worthMost = AdvisorText.worthMost(advice)
        judgedAt = AdvisorText.judgedAt(advice)
    }
}

/// One squad's rows under its name.
public struct IndividualTrainingGroup: Identifiable, Equatable, Sendable {
    public var id: Squad { squad }
    public let squad: Squad
    /// The squad's name as the app writes it everywhere.
    public let heading: String
    public let rows: [IndividualTrainingRow]
}

/// The Individual tab's rows: the players still to set, by squad, and how many are hidden as set.
public struct IndividualTrainingList: Equatable, Sendable {
    /// One group for each squad with a player to show.
    public let groups: [IndividualTrainingGroup]
    /// The players set in the game as the advice still has them.
    public let hiddenCount: Int
    /// "3 of 23 players are hidden: set in the game as advised."; nil when nobody is hidden.
    public let hiddenText: String?
}

public enum IndividualTrainingPresentation {
    /// The engine's passage on what the advice is and what it rests on.
    public static var explanation: [String] { AdvisorText.individualTrainingLines }
    public static let playerLabel = "Player"
    public static let slotLabel = "For"
    public static let focusLabel = "Focus"
    public static let ipLabel = "In Possession role"
    public static let oopLabel = "Out of Possession role"
    public static let failedLead = "The individual training advice could not be worked out."
    public static let nobody = "Nobody to list."

    public static let setTitle = "Set"
    public static let showAllTitle = "Show all"
    /// What the Set button does, for assistive technology and the pointer's tip.
    public static let setHelp = "His training is set in the game as shown here: hide him until it changes"

    /// The report's rows, one group for each squad that has any, in the engine's order.
    public static func groups(_ report: IndividualTrainingReport) -> [IndividualTrainingGroup] {
        list(report, set: [:]).groups
    }

    /// The rows to show and the count of those hidden. A player is hidden while he is set (`set`), in the squad he was
    /// set in, and the advice for him is what he was set to. One the advice has changed for is shown with the engine's
    /// sentence on what changed; one set in another squad is shown as if never set, since nothing is known of what
    /// the game holds for him now.
    public static func list(_ report: IndividualTrainingReport, set: [PlayerID: IndividualTrainingMark]) -> IndividualTrainingList {
        var groups: [IndividualTrainingGroup] = []
        var hidden = 0
        for squad in Squad.allCases {
            var rows: [IndividualTrainingRow] = []
            for advice in report.advice where advice.squad == squad {
                let mark = set[advice.player].flatMap { $0.squad == advice.squad ? $0 : nil }
                if let mark, mark.setting == advice.setting {
                    hidden += 1
                } else {
                    rows.append(IndividualTrainingRow(advice, was: mark?.setting))
                }
            }
            if !rows.isEmpty { groups.append(IndividualTrainingGroup(squad: squad, heading: squad.displayName, rows: rows)) }
        }
        return IndividualTrainingList(groups: groups, hiddenCount: hidden,
                                      hiddenText: hiddenText(hidden, of: report.advice.count))
    }

    private static func hiddenText(_ hidden: Int, of all: Int) -> String? {
        guard hidden > 0 else { return nil }
        let reason = "set in the game as advised."
        if hidden == all { return "All \(all) players are hidden: \(reason)" }
        return "\(hidden) of \(all) players \(hidden == 1 ? "is" : "are") hidden: \(reason)"
    }

    /// The engine's sentence naming the players it could judge at no slot; nil for none.
    public static func withoutSlot(_ names: [String]) -> String? { AdvisorText.noSlotToJudge(names) }
}
