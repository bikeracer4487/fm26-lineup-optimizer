import LineupEngine

extension AppModel {
    /// Sets the club's training facilities from what was typed: a whole number from 1 to 20 is kept, an empty field
    /// sets it back to not set, and anything else keeps the earlier value and shows the engine's refusal. Young
    /// players' reach is then worked out again.
    public func setTrainingFacilities(_ typed: String) {
        switch AppSettings.readTrainingFacilities(typed) {
        case .level(let level):
            guard level != settings.trainingFacilities else { return }
            var changed = settings
            changed.trainingFacilities = level
            update(changed)
        case .refused:
            notices.append(Notice(text: AdvisorText.trainingFacilitiesRefused(typed)))
        }
    }
}
