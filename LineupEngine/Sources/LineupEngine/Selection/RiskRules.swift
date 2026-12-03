public enum Importance: String, Codable, CaseIterable, Sendable {
    case high, medium, low, sharpness
}

/// Why a player is kept out of a lineup whatever his rating.
public enum Exclusion: Equatable, Sendable {
    case injured
    case outOnLoan(to: String)
    case banned
    /// His condition, the floor that applied to him, and whether that was the floor of a player prone to injury
    /// (`EngineParameters.injuryProneFloor`) and not the standard one.
    case belowConditionFloor(condition: Double, floor: Double, injuryProne: Bool)
    case jaded(Int)
    /// Produced by the selector when the user rejects a player, never by `RiskRules`.
    case rejected
}

public enum RiskRules {
    /// The condition below which this player is left out: the standard floor, or the injury-prone floor when his
    /// Injury Proneness is at or over the rule's line and that floor is the higher. Throws
    /// `RatingError.missingAttribute` for a player with no Injury Proneness on his record.
    public static func conditionFloor(for player: Player, parameters: EngineParameters) throws -> (floor: Double, injuryProne: Bool) {
        guard let proneness = player.attributes[.injuryProneness] else {
            throw RatingError.missingAttribute(player: player.name, attribute: .injuryProneness)
        }
        let standard = parameters.conditionFloor.value, rule = parameters.injuryProneFloor.value
        return proneness >= rule.fromInjuryProneness && rule.floor > standard ? (rule.floor, true) : (standard, false)
    }

    /// First match wins: injured; out on loan; banned, in the fixture his ban is served in (`isNextFixture`: the
    /// planner's earliest fixture that takes bans); condition below his floor; jaded above the threshold unless the
    /// match is high importance. Throws as `conditionFloor(for:parameters:)` does for a player the first three do not
    /// already rule out.
    public static func exclusion(
        for player: Player, loan: LoanStatus, importance: Importance,
        isNextFixture: Bool, parameters: EngineParameters
    ) throws -> Exclusion? {
        if player.isInjured { return .injured }
        if case .loanedOut(let club) = loan { return .outOnLoan(to: club) }
        if player.isBanned && isNextFixture { return .banned }
        let own = try conditionFloor(for: player, parameters: parameters)
        if player.condition < own.floor {
            return .belowConditionFloor(condition: player.condition, floor: own.floor, injuryProne: own.injuryProne)
        }
        if player.jadedness > parameters.jadedThreshold.value && importance != .high { return .jaded(player.jadedness) }
        return nil
    }

    /// A loan is a fact the user cannot overrule: the player is at another club. The other exclusions are advice.
    /// An injury is among them (revised 18 November 2026): FMRTE says that a player is injured, not whether he can
    /// play through it, and the game passes some injured players fit to play. Nothing but the owner's choice picks him.
    public static func canBeOverridden(_ exclusion: Exclusion) -> Bool {
        switch exclusion {
        case .outOnLoan: false
        case .injured, .banned, .belowConditionFloor, .jaded, .rejected: true
        }
    }
}
