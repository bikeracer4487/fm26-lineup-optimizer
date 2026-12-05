import Foundation

/// The words a young player's outlook and advice use, written once here: the band names, Player Removal's reach line,
/// the working behind a reach, where he stands at his best slot and whether he gets matches here.
extension AdvisorText {
    public static func name(_ band: ReachBand) -> String {
        switch band {
        case .close: "Close"
        case .onCourse: "On course"
        case .possible: "Possible"
        case .notExpected: "Not expected"
        }
    }

    /// Player Removal's one line from his reach, for his level: "Could pass Smith at left back", naming his best slot
    /// through `names`; with no best slot, against the first team's average: "Could reach the level of the first team".
    /// nil for an outlook with no level.
    public static func reachLine(_ outlook: Outlook, names: (SlotID) -> String) -> String? {
        guard let level = outlook.level else { return nil }
        if let best = outlook.best {
            let position = names(best.slot)
            switch level {
            case .couldPassFirst:
                // `best` always has a first choice who is not him; without one the sentences below apply.
                if let first = best.firstChoice { return "Could pass \(first.name) at \(position)" }
            case .couldMakeSecond: return "Could make the second eleven at \(position)"
            case .couldBeCover: return "Could become cover at \(position), no more"
            case .markedlyLower: return "Not expected to reach the level of the squad at any position"
            }
        }
        // Compared with the first team's average: there is no first choice to pass.
        switch level {
        case .couldPassFirst, .couldMakeSecond: return "Could reach the level of the first team"
        case .couldBeCover: return "Could come close to the level of the first team, no more"
        case .markedlyLower: return "Not expected to reach the level of the first team"
        }
    }

    /// The reason on the planner's development floor: "Young player with room to grow: favoured for minutes (×1.07)",
    /// the factor to two decimals as the other reasons show theirs.
    public static func developmentFloor(_ factor: Double) -> String {
        "Young player with room to grow: favoured for minutes (×\(Display.twoDecimals(factor)))"
    }

    /// The reason on the planner's successor favour, at a slot where he is expected to pass the first choice: "On course
    /// to pass Smith at left back: favoured for matches there (×1.05)", or "Close to passing Smith at left back: …" when
    /// he is close. `position` is the slot in words; the factor is to two decimals, as the floor's is.
    public static func successor(isClose: Bool, passing rival: String, at position: String, factor: Double) -> String {
        let passing = isClose ? "Close to passing" : "On course to pass"
        return "\(passing) \(rival) at \(position): favoured for matches there (×\(Display.twoDecimals(factor)))"
    }

    /// Said where a player on a youth contract would be marked to loan out, or have loan terms worked out: he can be
    /// sold or released and cannot be loaned out (the owner's correction of 22 November 2026; FM27 observation).
    public static let youthContractNotLoaned = "A player on a youth contract cannot be loaned out; he can be sold or released."

    /// How his reach was worked out, as a reach figure is never shown without it: "Ability 55, potential 140. At 16 with
    /// Professionalism 15 this tool expects about 13 points a season now, fewer later: could reach his potential."
    /// "now, fewer later" is said only when his estimate's growth falls in a later season (`growthFallsLater`). An
    /// Ambition or Determination that slows his growth is named after the Professionalism, and a Professionalism that
    /// holds him back is said to, as the estimate's flags say. Figures are whole numbers. For a player with a score it
    /// goes on to where his ceiling comes from: "Players with his personality most often stop at 85% or 95% of their
    /// potential (85 or 95)." (left out when no cap has a chance), "This tool takes his ceiling as about 88 (its own
    /// estimate; the score is carried over from FM24).", and when no facilities are typed, "Training facilities are not
    /// set in Settings, so 10 of 20 is used." A player whose growth has stopped gets only his ability and potential and
    /// `stallLine`.
    public static func reachWorking(_ estimate: ReachEstimate) -> String {
        let figures = "Ability \(estimate.current), potential \(estimate.potential)."
        // His growth has stopped: no growth is expected and no cap is likely, so the working says only what stopped it.
        if let stall = estimate.stall { return "\(figures) \(stallLine(stall))" }
        return ([growthWorking(estimate)] + ceilingSentences(estimate)).joined(separator: " ")
    }

    /// The working before the ceiling's: his ability and potential, the growth this tool expects and where it leads.
    private static func growthWorking(_ estimate: ReachEstimate) -> String {
        let figures = "Ability \(estimate.current), potential \(estimate.potential)."
        // Past the last growth step there are no seasons ahead.
        guard estimate.bySeason.count > 1 else { return "\(figures) At \(estimate.age) this tool expects no more growth." }
        var traits = ["Professionalism \(estimate.professionalism)"]
        if estimate.ambitionSlows { traits.append("Ambition \(estimate.ambition)") }
        if estimate.determinationSlows { traits.append("Determination \(estimate.determination)") }
        let named = traits.count == 1 ? traits[0] : traits.dropLast().joined(separator: ", ") + " and " + traits.last!
        let rate = "about \(points(estimate.seasonGrowth)) a season"
        let later = estimate.growthFallsLater ? " now, fewer later" : ""
        let expects = "\(figures) At \(estimate.age) with \(named) this tool expects \(rate)\(later)"
        // Only a ceiling at his potential makes his potential the limit; below it, the figure of his reach is.
        if Double(estimate.potential - estimate.current) < estimate.seasonGrowth, estimate.ceiling >= Double(estimate.potential) {
            return "\(expects). His potential is the limit."
        }
        if estimate.reachesCeiling, estimate.reach >= Double(estimate.potential) { return "\(expects): could reach his potential." }
        let reach = "\(expects): could reach about \(whole(estimate.reach))."
        guard estimate.professionalismHoldsBack else { return reach }
        return "\(reach) At his Professionalism this tool expects \(rate); mentoring could change that."
    }

    /// Where the ceiling came from, for a player with a score: the caps players with his personality most often stop
    /// at (none when none has a chance), the ceiling this tool takes, and, when the facilities were not typed, the level
    /// used instead. Empty for a player with no score.
    private static func ceilingSentences(_ estimate: ReachEstimate) -> [String] {
        guard estimate.score != nil else { return [] }
        var sentences: [String] = []
        let caps = estimate.likelyCaps
        if !caps.isEmpty {
            let shares = caps.map { "\(whole($0.share * 100))%" }.joined(separator: " or ")
            let abilities = caps.map { "\(whole($0.ability))" }.joined(separator: " or ")
            sentences.append("Players with his personality most often stop at \(shares) of their potential (\(abilities)).")
        }
        sentences.append("This tool takes his ceiling as about \(whole(estimate.ceiling)) (its own estimate; the score is carried over "
                         + "from FM24).")
        if let level = estimate.assumedFacilities {
            sentences.append("Training facilities are not set in Settings, so \(level) of 20 is used.")
        }
        return sentences
    }

    /// His growth has stopped, as his kept readings show: "His growth seems to have stopped at 85% of his potential: no
    /// growth in his readings since 7 May 2026 (this tool's estimate; the caps are FM27, read from save files)." at a
    /// cap, and between caps "His growth seems to have stopped: he is above the 75% cap and has not grown in his
    /// readings since 7 May 2026 (this tool's estimate; the caps are FM27, read from save files)."
    public static func stallLine(_ stall: GrowthStall) -> String {
        let cap = "\(whole(stall.capShare * 100))%", since = fullDay(stall.since)
        if stall.isAtCap {
            return "His growth seems to have stopped at \(cap) of his potential: no growth in his readings since \(since) "
                + "(this tool's estimate; the caps are FM27, read from save files)."
        }
        return "His growth seems to have stopped: he is above the \(cap) cap and has not grown in his readings since "
            + "\(since) (this tool's estimate; the caps are FM27, read from save files)."
    }

    /// Said beside the Training facilities field in Settings: where to read it.
    public static var trainingFacilitiesHelp: String {
        "Read it in FMRTE's club view, from 1 to 20. It sets how far young players' ability is likely to grow, which "
            + "this tool estimates; until it is typed, \(EngineParameters.fm27.growthRules.value.neutralFacilities) is used."
    }

    /// Said when what was typed in the Training facilities field is not a whole number from 1 to 20.
    public static func trainingFacilitiesRefused(_ typed: String) -> String {
        "Training facilities must be a whole number from 1 to 20, not \(typed)."
    }

    /// Where he stands at his best slot: "Needs about 14 more ability points to match Smith at left back; this tool
    /// expects about 12 a season. On course.", with " Smith is 31." for a first choice the engine names with his age
    /// (`Rival.isAgeNamed`) and " Smith is 20 and
    /// still growing." for one compared at his own reach. It then says why he cannot pass the first choice when his
    /// ability decides it (`fallsShortLine`: " His potential, 72, is below Matthew Lusty's ability, 83."), or else, when
    /// he would pass the first choice but a second choice who overtakes them both stays ahead of him, " Billie Tourle is
    /// 17 and expected to pass Matthew Lusty there first." Begins "First choice at striker." at a slot he is first choice
    /// at; when that slot's words are his best slot's (two defensive midfield slots), that is all it says. nil when he
    /// is first choice nowhere and has no slot with a first choice to pass. A stalled player's sentence leaves out "this tool
    /// expects about N a season"; where the band is Possible but his ceiling (or, stalled, his ability) is below the first
    /// choice's ability it says "Possible only if his growth is not capped: his likely ceiling, about 82, is below Smith's
    /// ability, 83." ("Possible only if he grows again: his ability, 75, is below Smith's ability, 83." when stalled), in
    /// place of "Possible." and of both the fall-short and the second-choice sentences.
    public static func standing(_ outlook: Outlook, names: (SlotID) -> String) -> String? {
        var parts: [String] = []
        let home = outlook.slots.first(where: \.isFirstChoice).map { names($0.slot) }
        if let home { parts.append("First choice at \(home).") }
        if let best = outlook.best, names(best.slot) != home, let first = best.firstChoice,
           let needed = best.pointsNeeded, let band = best.band {
            let need = needed == 0 ? "Needs no more ability points"
                : "Needs about \(needed) more ability \(needed == 1 ? "point" : "points")"
            // A stalled player is not expected to grow, so the sentence does not say how much.
            let growth = outlook.estimate.stall == nil
                ? "; this tool expects about \(whole(outlook.estimate.seasonGrowth)) a season" : ""
            var sentence = "\(need) to match \(first.name) at \(names(best.slot))\(growth). "
                + "\(bandSentence(band, outlook.estimate, of: first))"
            if first.compared > first.rating {
                sentence += " \(first.name) is \(first.age) and still growing."
            } else if first.isAgeNamed {
                sentence += " \(first.name) is \(first.age)."
            }
            // The sentence for a Possible that his ceiling or his stall limits already says his figure is below the first
            // choice's ability, and no second choice "expected to pass him first" belongs after it.
            let limited = isLimitedPossible(band, outlook.estimate, of: first)
            if !limited, let short = fallsShortLine(outlook.estimate, of: first) {
                sentence += " " + short
            } else if !limited, let second = best.secondChoice, Development.overtakes(second, first),
                      best.reachRating >= first.compared, best.level != .couldPassFirst {
                // He would pass the first choice, but the second choice gets there first and stays ahead of him.
                sentence += " \(second.name) is \(second.age) and expected to pass \(first.name) there first."
            }
            parts.append(sentence)
        }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    /// The band as a sentence: its name, or for Possible where his ceiling is below the first choice's ability, that it
    /// is possible only if his growth is not capped (`Development.band` counts his potential, not his ceiling), or, for a
    /// player whose growth has stopped, only if he grows again.
    private static func bandSentence(_ band: ReachBand, _ estimate: ReachEstimate, of rival: Rival) -> String {
        guard isLimitedPossible(band, estimate, of: rival) else { return "\(name(band))." }
        // His ability today is his ceiling when he has stalled; the stall line above says why.
        if estimate.stall != nil {
            return "Possible only if he grows again: his ability, \(estimate.current), is below \(rivalAbility(rival))."
        }
        return "Possible only if his growth is not capped: his likely ceiling, about \(whole(estimate.ceiling)), is below "
            + "\(rivalAbility(rival))."
    }

    private static func isLimitedPossible(_ band: ReachBand, _ estimate: ReachEstimate, of rival: Rival) -> Bool {
        band == .possible && Development.fallsShort(estimate.ceiling, of: rival)
    }

    /// "Smith's ability, 83", or for a rival who is developing too "the ability Smith could reach, about 95".
    private static func rivalAbility(_ rival: Rival) -> String {
        rival.comparedAbility > Double(rival.ability)
            ? "the ability \(rival.name) could reach, about \(whole(rival.comparedAbility))"
            : "\(rival.name)'s ability, \(rival.ability)"
    }

    /// Why his reach cannot pass `rival` whatever the ratings say, when it cannot (`Development.fallsShort`): "His
    /// potential, 72, is below Matthew Lusty's ability, 83.", with "His reach, about 68," when his reach stops short of
    /// his potential, "His ability, 25," for a player whose growth has stopped, and "below the ability Smith could reach,
    /// about 95" for a rival who is developing too.
    static func fallsShortLine(_ estimate: ReachEstimate, of rival: Rival) -> String? {
        guard Development.fallsShort(estimate.reach, of: rival) else { return nil }
        // A stalled player's reach is his ability today, which is what is said.
        let his = estimate.stall != nil ? "His ability, \(estimate.current),"
            : Double(estimate.potential) <= estimate.reach
            ? "His potential, \(estimate.potential),"
            : "His reach, about \(whole(estimate.reach)),"
        return "\(his) is below \(rivalAbility(rival))."
    }

    /// "He has started 1 of the last 9 matches here."; when they are not counted, or none is confirmed, that too few are.
    public static func matchesHere(_ matches: MatchesHere) -> String {
        guard matches.isCounted, matches.matches > 0 else { return tooFewToCount }
        return "He has started \(matches.starts) of the last \(matches.matches) "
            + "\(matches.matches == 1 ? "match" : "matches") here."
    }

    /// The lines that show a young player's outlook and advice, in order: how his reach was worked out, where he stands
    /// at his best slot when he has a standing, whether he gets matches here when that line adds something, and why the
    /// action, each ending with a full stop. The matches line is shown for a player kept to play, loaned for matches or
    /// kept to develop, except where the why already says his starts were not counted (a second choice kept to play, or
    /// too few matches confirmed) or where matches do not come into it (kept to develop at his age). Positions are named
    /// through `names`. Empty for a player without an outlook.
    public static func youngLines(_ advice: RemovalAdvice, names: (SlotID) -> String) -> [String] {
        guard let outlook = advice.outlook else { return [] }
        var lines = [reachWorking(outlook.estimate)]
        if let standing = standing(outlook, names: names) { lines.append(standing) }
        let basis = advice.matchesHere?.basis
        let showsMatches: Bool
        switch advice.action {
        case .play: showsMatches = basis != .solidSecondChoice
        case .loanForMatches: showsMatches = basis != .tooFewConfirmed
        case .develop: showsMatches = basis != .tooFewConfirmed
        case .release, .terminate, .sell, .monitor, .keep: showsMatches = false
        }
        if showsMatches, let matches = advice.matchesHere { lines.append(matchesHere(matches)) }
        // Every line here is a sentence; a why written for the table without a full stop gains one.
        let reason = why(advice.action, for: advice)
        lines.append(reason.hasSuffix(".") ? reason : reason + ".")
        if advice.loanForValue { lines.append(loanForValueLine) }
        return lines
    }

    /// Why a young player is kept to develop, for `why(_:for:)`. When his starts were not counted (`basis` is too few
    /// confirmed), it says he has no solid place in the elevens, not that he is not getting matches.
    static func whyDevelop(_ reason: KeepReason?, _ basis: MatchesHereBasis?) -> String {
        let uncounted = startsNotCounted(basis)
        switch reason {
        case .stayingBetter?: return "Staying is better for his growth: see Loans."
        case .youthContract?:
            return uncounted
                ? "He has no solid place in the first or second eleven, and a loan needs a full-time contract. "
                    + tooFewToCount
                : "He is not getting matches here, and a loan needs a full-time contract."
        case .shortContract?:
            return uncounted
                ? "He has no solid place in the first or second eleven: renew his contract before a loan. " + tooFewToCount
                : "He is not getting matches here: renew his contract before a loan."
        // Player Removal gives every advice to develop a reason; one built without is said plainly.
        case nil: return "He is worth developing here."
        }
    }

    /// Why a young player is loaned for matches, read from `basis` as `whyDevelop` reads it, pointing to the Loans tab
    /// for where and on what terms.
    static func whyLoanForMatches(_ basis: MatchesHereBasis?) -> String {
        let reason = startsNotCounted(basis)
            ? "He is worth developing and has no solid place in the first or second eleven: a loan gives him matches. "
                + tooFewToCount
            : "He is worth developing and is not getting matches here: a loan gives him matches."
        return reason + " See Loans for where and on what terms."
    }

    /// For a player not worth developing whom the Loans advice would loan out.
    public static let loanForValueLine = "A loan could raise his value: see Loans."

    private static let tooFewToCount = "Too few matches are confirmed to count his starts."

    /// His starts were not counted: too few matches confirmed, and no solid place to decide it for him.
    private static func startsNotCounted(_ basis: MatchesHereBasis?) -> Bool {
        switch basis {
        case .tooFewConfirmed?: true
        case .firstChoice?, .startedEnough?, .startedTooFew?, .solidSecondChoice?, nil: false
        }
    }

    /// Why a young player is kept to play, from what decided that he gets his matches here; one not worth developing
    /// (`isWorthDeveloping` false) is also told that he keeps the place until the squad has someone better.
    static func whyPlay(_ basis: MatchesHereBasis?, isWorthDeveloping: Bool) -> String {
        let reason: String
        switch basis {
        case .firstChoice?: reason = "He is first choice here."
        case .startedEnough?: reason = "He is getting his matches here."
        case .solidSecondChoice?:
            reason = "He is second choice here, and too few matches are confirmed to count his starts."
        // Player Removal keeps a player to play only on the three above; an advice built otherwise is said plainly.
        case .startedTooFew?, .tooFewConfirmed?, nil: return "Nothing here says he should go"
        }
        return isWorthDeveloping ? reason : reason + " He keeps the place until the squad has someone better there."
    }

    /// Why a player is watched; a player without an outlook keeps the general sentence. One not worth developing
    /// (`isWorthDeveloping` false) is told how far his reach goes, from `level`, his outlook's level; needed for cover, he
    /// is told he stays until the squad has someone better, since he is never considered for a loan.
    static func whyWatch(_ reason: WatchReason?, level: ReachLevel?, isWorthDeveloping: Bool) -> String {
        let general = "Not enough against him to act: watch how he does"
        switch reason {
        case .neededForCover?:
            return isWorthDeveloping
                ? "He is needed as cover here, so a loan would leave the squad short."
                : "He is needed as cover here: he stays until the squad has someone better there."
        case .notWorthDeveloping?:
            switch level {
            case .couldBeCover?: return "This tool expects him to become cover at best: watch how he does."
            case .markedlyLower?: return "This tool does not expect him to reach the level of the squad: watch how he does."
            // Player Removal watches a player for this reason only at the two levels above; one built otherwise is said
            // plainly.
            case .couldPassFirst?, .couldMakeSecond?, nil: return general
            }
        case nil: return general
        }
    }

    /// A figure rounded to the nearest whole number.
    private static func whole(_ x: Double) -> Int { Int(x.rounded()) }

    /// "13 points", "1 point".
    private static func points(_ x: Double) -> String {
        let n = whole(x)
        return n == 1 ? "1 point" : "\(n) points"
    }
}
