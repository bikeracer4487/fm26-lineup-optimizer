import LineupEngine

/// The Squad screen's note naming the players Rest puts at holiday, in the engine's words.
public struct HolidayNote: Equatable, Sendable {
    public let heading: String
    public let lines: [String]
}

extension AppModel {
    /// Rest's advice for the players at the holiday level, from every squad, most urgent first as Rest orders them; nil
    /// when Rest cannot be worked out (the engine's parameters have problems, or a player lacks an attribute Rest needs),
    /// so the note and the tags never disagree with the Rest screen. Worked out from `Rest.advice` alone, not the whole
    /// advice, and kept until the next replan.
    var holidayAdvice: [RestAdvice]? {
        let generation = adviceGeneration
        if let cached = holidayCache, cached.generation == generation { return cached.advice }
        let advice: [RestAdvice]?
        let players = squad.book.allPlayers
        if players.isEmpty {
            advice = []
        } else {
            advice = try? Rest.advice(
                players: players, ownClub: ownClub, history: StartHistory(history.map(\.lineup)),
                asOf: planStartDay ?? settings.currentDate, training: settings.plan.training, trends: fitnessTrends,
                justPlayed: justPlayed, parameters: planParameters).filter { $0.level == .holiday }
        }
        holidayCache = (generation, advice)
        return advice
    }

    /// The note: nil when nobody needs a holiday or Rest cannot be worked out.
    public var holidayNote: HolidayNote? {
        guard let advice = holidayAdvice, !advice.isEmpty else { return nil }
        return HolidayNote(heading: AdvisorText.holidayNoteHeading, lines: advice.map {
            AdvisorText.holidayLine(name: $0.name, jadedness: $0.jadedness, limit: $0.limit, reason: $0.reasons.first)
        })
    }

    /// The players the note names.
    public var needsHoliday: Set<PlayerID> {
        Set((holidayAdvice ?? []).map(\.player))
    }

    /// Starters of the confirmed lineups dated the plan's first day that await no import: the import already holds their
    /// match, so they start the plan as having just played.
    var justPlayed: Set<PlayerID> {
        guard let start = planStartDay else { return [] }
        return Set(history.filter { $0.lineup.date == start && $0.awaitingImport.isEmpty }.flatMap(\.lineup.starters.values))
    }

    /// Sets what a condition band trains at, saves and plans again. The same choice again does nothing.
    public func setTraining(_ choice: TrainingChoice, for band: ConditionBand) {
        guard settings.plan.training[band] != choice else { return }
        var changed = settings
        changed.plan.training[band] = choice
        update(changed)
    }
}
