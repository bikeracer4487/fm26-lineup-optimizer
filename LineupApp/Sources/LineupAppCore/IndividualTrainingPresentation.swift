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

    /// The row as said to assistive technology.
    public var spokenText: String {
        let parts: [String?] = [
            name, ageText, slotText,
            "\(IndividualTrainingPresentation.focusLabel) \(focus)",
            "\(IndividualTrainingPresentation.ipLabel) \(ipRole)",
            "\(IndividualTrainingPresentation.oopLabel) \(oopRole)",
            worthMost, judgedAt,
        ]
        return parts.compactMap { $0 }.joined(separator: ", ")
    }

    init(_ advice: IndividualTrainingAdvice) {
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

    /// The report's rows, one group for each squad that has any, in the engine's order.
    public static func groups(_ report: IndividualTrainingReport) -> [IndividualTrainingGroup] {
        var groups: [IndividualTrainingGroup] = []
        for squad in Squad.allCases {
            let rows = report.advice.filter { $0.squad == squad }.map(IndividualTrainingRow.init)
            if !rows.isEmpty { groups.append(IndividualTrainingGroup(squad: squad, heading: squad.displayName, rows: rows)) }
        }
        return groups
    }

    /// The engine's sentence naming the players it could judge at no slot; nil for none.
    public static func withoutSlot(_ names: [String]) -> String? { AdvisorText.noSlotToJudge(names) }
}
