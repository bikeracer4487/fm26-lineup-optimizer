import Foundation

/// The Loans tab's words (docs/superpowers/specs/2026-12-04-fm27-loans-tab-design.md, section 7).
extension AdvisorText {
    /// "Loan him out to develop him: England only".
    public static func loanHeading(_ purpose: LoanOutPurpose, englandOnly: Bool) -> String {
        let why = switch purpose {
        case .develop: "to develop him"
        case .raiseValue: "to raise his value"
        }
        return "Loan him out \(why): " + (englandOnly ? "England only" : "abroad allowed")
    }

    /// "Tier 6 · Sky Bet League Two, Enterprise National League"; Tier 7 named by description.
    public static func loanTierLine(_ option: TierOption) -> String {
        let names = option.options.map(\.league.name)
        let below = LoanOutRules.fm27.tiers.value.belowNationalLeague.name
        if names == [below] {
            return "Tier \(option.tier) · below the National League (National League North or South, or the like abroad)"
        }
        return "Tier \(option.tier) · " + names.joined(separator: ", ")
    }

    public static let loanStatusLine = "Regular Starter or better, with a recall clause"

    /// "He needs about 3.3 starts a month; a regular starter there gets about 3.7."
    public static func loanStartsLine(_ option: LeagueOption) -> String {
        "He needs about \(oneDecimal(option.startsNeeded)) starts a month; a regular starter there gets about "
            + oneDecimal(option.expectedStarts) + "."
    }

    /// "On loan at Tier 6 as a regular starter: about 139 points a month."
    public static func loanMonthlyLine(_ option: LeagueOption, tier: Int) -> String {
        "On loan at Tier \(tier) as a regular starter: about \(option.monthly) points a month."
    }

    public static func loanStretchLine(tier: Int) -> String {
        "A stretch: Tier \(tier), if a club there will start him."
    }

    /// The month's points if he stays: the credit on the youth path, else his full games.
    public static func loanStayingLine(_ staying: Staying, rules: MatchPointsRules) -> String {
        if let band = staying.floorBand, let professionalism = staying.professionalism {
            return "Staying here: at Professionalism \(professionalism) he is credited \(bandRange(band, rules: rules)) "
                + "points a month whether or not he plays."
        }
        let games = Int(staying.fullGames.rounded())
        return "Staying here: about \(games) full \(games == 1 ? "game" : "games") a season, about \(staying.monthly) "
            + "points a month."
    }

    public static func loanEnglandLine(slot: SlotID) -> String {
        "Projected to pass your first choice at \(PositionText.plain(slot)), and not yet home-grown at your club: "
            + "England only."
    }

    public static let loanHomeGrownWarning =
        "Any loan, in England too, sets back his progress towards home-grown at your club."

    public static let loanJoinDateUnknown =
        "His join date is not known, so he is taken as not yet home-grown at your club."

    public static func loanRenewFirst(monthsOrFewer months: Int) -> String {
        "His contract has \(months) months or fewer left: renew it before a loan."
    }

    public static func loanStayReason(_ reason: StayReason, established: LoanLeague?, rules: MatchPointsRules) -> String {
        switch reason {
        case .floorAtLeast(let band):
            "He is credited \(bandRange(band, rules: rules)) points a month here; no league where he would start gives "
                + "more than that as a regular starter."
        case .noTierReaches:
            "No league where he would start gives a regular starter \(rules.targetPoints) points a month, the step "
                + "where growth moves."
        case .belowEstablished:
            "Every league where he would start is below \(established?.name ?? "the level he is established at"), "
                + "where he is established; a match there is worth about half."
        }
    }

    public static func loanNotConsidered(_ reason: NotConsideredReason) -> String {
        switch reason {
        case .tooOld: "24 or over: a loan adds little growth; loan him for fitness, value or squad space, not development."
        case .youthContract: "On a youth contract, which cannot be loaned out."
        case .firstChoice(let slot): "First choice at \(PositionText.plain(slot))."
        case .neededAsCover(let slot): "Needed as cover at \(PositionText.plain(slot))."
        case .gettingMatches: "Getting his matches here."
        case .advisedToLeave: "Player Removal advises moving him on."
        }
    }

    public static func loanCheckLine(_ check: LoanCheck) -> String {
        switch check.state {
        case .onCourse:
            "On course: \(check.starts ?? 0) starts at \(check.club), where about \(check.neededByNow) were needed by now."
        case .behind:
            "By now he needed about \(check.neededByNow) starts at \(check.club) and has \(check.starts ?? 0). Raise his "
                + "playing time with their manager, or recall him if the loan allows it."
        case .tooSoon: "Not a month of the season yet: too soon to say."
        case .noStats: "No starts are shown for him at \(check.club) yet."
        }
    }

    public static let loanLeagueAssumed =
        "His loan club's league is not set, so he is measured against the lowest English level; set it for his "
            + "league's own figure."

    public static func loanBelowEstablished(club: String) -> String {
        "\(club)'s league is below the level he is established at: a match there is worth about half."
    }

    /// A running loan's lines: the check, then the league being assumed or below his level, the start assumed, and a
    /// listed league gone.
    public static func loanCheckLines(_ check: LoanCheck) -> [String] {
        var lines = [loanCheckLine(check)]
        if check.leagueAssumed { lines.append(loanLeagueAssumed) }
        if check.belowEstablished { lines.append(loanBelowEstablished(club: check.club)) }
        if check.beganAssumed { lines.append(loanBeganAssumed) }
        if let unlisted = check.leagueUnlisted { lines.append(loanLeagueUnlisted(unlisted)) }
        return lines
    }

    public static let loanBeganAssumed =
        "His loan was already running at the first import that showed it, so it is counted from 1 August."

    public static func loanLeagueUnlisted(_ name: String) -> String {
        "\(name) is no longer in the list of leagues, so it is not used."
    }

    public static func loanClubLeagueNotFound(_ name: String?) -> String {
        guard let name else {
            return "Your club's league is not set in Settings, so a player's established level is not set from his "
                + "games here."
        }
        return "Your club's league, \(name), is not in the list of leagues, so a player's established level is not set "
            + "from his games here."
    }

    /// A row's lines, in order, for the Loans tab and the command line: to loan out, the heading, the optimal tier with
    /// its status and starts, the minimum when it is another tier, the stretch, staying, the loan's month, then England
    /// and home-grown, a listed league gone, and renewing first; better staying, staying and the reason.
    public static func loanLines(_ advice: LoanOutAdvice, rules: LoanOutRules, monthsOrFewer: Int) -> [String] {
        let points = rules.matchPoints.value
        var lines: [String] = []
        if advice.loanHimOut {
            lines.append(loanHeading(advice.purpose, englandOnly: advice.englandOnly))
            if let optimal = advice.optimal, let first = optimal.options.first {
                lines += ["Optimal tier: " + loanTierLine(optimal), loanStatusLine, loanStartsLine(first)]
            }
            if let minimum = advice.minimum, minimum.tier != advice.optimal?.tier, let first = minimum.options.first {
                lines.append("Minimum tier: " + loanTierLine(minimum))
                if advice.optimal == nil { lines.append(loanStatusLine) }
                lines.append(loanStartsLine(first))
            }
            if let stretch = advice.stretchTier { lines.append(loanStretchLine(tier: stretch)) }
            lines.append(loanStayingLine(advice.staying, rules: points))
            if let best = advice.optimal ?? advice.minimum, let first = best.options.first {
                lines.append(loanMonthlyLine(first, tier: best.tier))
            }
            if advice.englandOnly {
                if let slot = advice.projectedFirstAt { lines.append(loanEnglandLine(slot: slot)) }
                lines.append(loanHomeGrownWarning)
                if advice.homeGrown == .unknown { lines.append(loanJoinDateUnknown) }
            }
        } else {
            lines.append(loanStayingLine(advice.staying, rules: points))
            if let reason = advice.stayReason {
                lines.append(loanStayReason(reason, established: advice.established, rules: points))
            }
        }
        if let unlisted = advice.establishedUnlisted { lines.append(loanLeagueUnlisted(unlisted)) }
        if advice.renewFirst { lines.append(loanRenewFirst(monthsOrFewer: monthsOrFewer)) }
        return lines
    }

    public static let loansFoot =
        "These thresholds come from the FM24 code as FM-Arena decoded it, carried over and not yet measured in FM27."

    /// "100 to 124" for band 4; "150 or more" for the top band.
    private static func bandRange(_ band: Int, rules: MatchPointsRules) -> String {
        let floors = rules.bandFloors
        guard band >= 0, band < floors.count else { return "under \(floors.first ?? 0)" }
        return band + 1 < floors.count ? "\(floors[band]) to \(floors[band + 1] - 1)" : "\(floors[band]) or more"
    }

    private static func oneDecimal(_ value: Double) -> String {
        String(format: "%.1f", (value * 10).rounded() / 10)
    }
}
