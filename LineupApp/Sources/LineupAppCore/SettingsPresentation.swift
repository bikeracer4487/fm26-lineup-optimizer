import Foundation
import LineupEngine

/// The settings as the Settings screen's controls read and change them.
extension AppSettings {
    /// The engine's own condition floor, used while the owner has not set one.
    public static var engineConditionFloor: Double { EngineParameters.fm27.conditionFloor.value }

    /// The figures the condition floor can be set to, in percent.
    public static let conditionFloorPercentRange = 50...100

    /// "Use the engine's 70%", with the engine's figure.
    public static var engineConditionFloorTitle: String {
        "Use the engine's \(percent(engineConditionFloor))%"
    }

    /// Whether the floor is the engine's. Turning this off starts from the engine's figure; turning it on forgets
    /// the owner's.
    public var usesEngineConditionFloor: Bool {
        get { conditionFloor == nil }
        set {
            if newValue {
                conditionFloor = nil
            } else if conditionFloor == nil {
                conditionFloor = Self.engineConditionFloor
            }
        }
    }

    /// The floor in use, in whole percent; setting it keeps it within `conditionFloorPercentRange`.
    public var conditionFloorPercent: Int {
        get { Self.percent(conditionFloor ?? Self.engineConditionFloor) }
        set {
            let range = Self.conditionFloorPercentRange
            conditionFloor = Double(min(max(newValue, range.lowerBound), range.upperBound)) / 100
        }
    }

    /// The levels the club's training facilities can be.
    public static let trainingFacilitiesRange = 1...20

    /// The level as the field shows it: empty until typed.
    public var trainingFacilitiesText: String {
        trainingFacilities.map(String.init) ?? ""
    }

    /// The level a typed text means: nil when it is empty or only spaces, so the field is cleared; the level when it is
    /// a whole number from 1 to 20; and `.refused` for anything else, which keeps the earlier level.
    public enum TypedFacilities: Equatable {
        case level(Int?)
        case refused
    }

    /// Reads the text typed in the training facilities field. Unlike an amount (`TypedNumber`), the text is not
    /// cleaned of letters and signs: "14.5" and "good" are refused, not read as 145.
    public static func readTrainingFacilities(_ typed: String) -> TypedFacilities {
        let text = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return .level(nil) }
        guard text.allSatisfy({ $0.isASCII && $0.isNumber }), let level = Int(text), trainingFacilitiesRange.contains(level)
        else { return .refused }
        return .level(level)
    }

    /// The saving-players weight, kept to tenths so a slider's steps save as the figures they show.
    public var savingPlayers: Double {
        get { plan.savingPlayers }
        set { plan.savingPlayers = (newValue * 10).rounded() / 10 }
    }

    /// "Off" for 0, else the share of the stability bonus that applies, in whole percent: "50%". A value saved by the
    /// slider when it had no steps is shown as it is ("37%") and stays until the slider is moved.
    public static func stabilityText(_ value: Double) -> String {
        value == 0 ? "Off" : "\(percent(value))%"
    }

    /// The line under Saving players for bigger fixtures.
    public static let savingPlayersExplanation = "Higher rests more of your best players before a more important "
        + "match soon after, and rests them before they are jaded. Off picks each match on its own."

    /// "Off" for 0, else the weight to one decimal place.
    public static func savingPlayersText(_ value: Double) -> String {
        value == 0 ? "Off" : String(format: "%.1f", value)
    }

    /// The line under Development, naming each importance as the app does, with the oldest age the engine favours for
    /// development and how many successors it favours at most in a medium fixture.
    public static var developmentExplanation: String {
        let parameters = EngineParameters.fm27
        let age = parameters.developingUpToAge.value, count = parameters.successorsFavouredAtMedium.value
        return "Higher starts promising players of \(age) or under more often in \(Importance.low.displayName) and "
            + "\(Importance.sharpness.displayName) fixtures, and up to \(count) who are likely to pass your first choice at "
            + "their position a little in \(Importance.medium.displayName) ones too, never in "
            + "\(Importance.high.displayName). Off leaves their growth out of every lineup."
    }

    /// "Off" for 0, else the share of each development favour that applies, in whole percent: "100%".
    public static func developmentText(_ value: Double) -> String {
        value == 0 ? "Off" : "\(percent(value))%"
    }

    /// "1 fixture", "5 fixtures".
    public static func horizonText(_ count: Int) -> String {
        count == 1 ? "1 fixture" : "\(count) fixtures"
    }

    /// The club name as typed; empty, or only spaces, means the club worked out from the squad.
    public var clubNameText: String {
        get { clubName ?? "" }
        set { clubName = Self.blankIsNil(newValue) }
    }

    /// The club name as handed to the engine: trimmed, and nil when it is empty or only spaces, so the club is
    /// then worked out from the squad.
    public var clubOverride: String? {
        clubName.flatMap(Self.blankIsNil)?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The path to FMRTE's settings file as typed; empty means FMRTE's usual place.
    public var fmrteConfigPathText: String {
        get { fmrteConfigPath ?? "" }
        set { fmrteConfigPath = Self.blankIsNil(newValue) }
    }

    /// The league's tab in FMRTE as typed; empty means the refresh looks for it.
    public var fmrteLeagueTabText: String {
        get { fmrteLeagueTab ?? "" }
        set { fmrteLeagueTab = Self.blankIsNil(newValue) }
    }

    private static func percent(_ fraction: Double) -> Int {
        Int((fraction * 100).rounded())
    }

    private static func blankIsNil(_ text: String) -> String? {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : text
    }
}

/// What a slider shows while it is dragged, kept apart from the setting until the drag ends, so the plan is not worked
/// out again at every step. A slider that is never dragged saves nothing: a value between its steps stays as it was.
public struct SliderDraft: Equatable, Sendable {
    /// Where the slider has been dragged to; nil while it is not being dragged, when the setting itself is shown.
    public private(set) var shown: Double?

    public init() {}

    public mutating func drag(to value: Double) {
        shown = value
    }

    /// The value to save: nil while the drag goes on, when there was none, and when it ended where the setting is.
    public mutating func end(editing: Bool, saved: Double) -> Double? {
        guard !editing, let shown else { return nil }
        self.shown = nil
        return shown == saved ? nil : shown
    }
}
