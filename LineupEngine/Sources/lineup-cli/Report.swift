import Foundation
import LineupEngine

/// Plain-words text for the command-line tool.
enum Report {
    /// What every command prints first: the import summary.
    struct Header {
        let imports: [(squad: Squad, result: ImportResult)]
        let moves: [(name: String, from: Squad, to: Squad)]
        let book: SquadBook
        let ownClub: String?
        let override: String?
        let tactic: Tactic
        let pointScale: PointScale
    }

    /// The import summary, then each profile's lineup under its name, then a comparison when there are two.
    static func render(_ header: Header, importance: Importance, results: [(profile: RatingProfile, lineup: Lineup)],
                       movers: [String]? = nil, parameters: EngineParameters) -> String {
        var out = ["Tactic: \(header.tactic.name)   Importance: \(importance.rawValue)", ""] + summary(header)
        for (profile, lineup) in results {
            out.append("")
            out.append("=== Rating profile: \(profile.name) ===")
            out += render(lineup, book: header.book, tactic: header.tactic, parameters: parameters, projected: false)
        }
        if results.count == 2 {
            out.append("")
            out += comparison(results[0], results[1], tactic: header.tactic)
        }
        if let movers {
            out.append("")
            out += movers
        }
        return out.joined(separator: "\n") + "\n"
    }

    /// The import summary and the plan's settings, then each planned fixture's lineup under a heading,
    /// then a table of who starts where.
    static func render(_ header: Header, plan: Plan, fixtures: [Fixture], history: [ConfirmedLineup], asOf: Day,
                       profile: RatingProfile, parameters: EngineParameters, settings: PlanSettings) -> String {
        var out = ["Tactic: \(header.tactic.name)   Plan as of \(asOf.iso): \(plan.fixtures.count) of \(fixtures.count) fixtures", ""]
        out += summary(header)
        out.append("Rating profile: \(profile.name)")
        out.append("Training \(tableText(settings.training)), stability \(number(settings.stability)), "
                   + "saving players \(number(settings.savingPlayers)), development \(number(settings.development)), "
                   + "horizon \(settings.horizon)")
        out += confirmed(history, book: header.book)
        let names = Dictionary(header.book.allPlayers.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })

        let byID = Dictionary(fixtures.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let planned = plan.fixtures.map { (fixture: byID[$0.fixture]!, lineup: $0.lineup, projected: $0.fitnessIsProjected) }
        for (fixture, lineup, projected) in planned {
            out.append("")
            out.append("=== \(fixture.date.iso)  v \(fixture.opponent)  (\(fixture.importance.rawValue)) ===")
            out += render(lineup, book: header.book, tactic: fixture.tactic, parameters: parameters, projected: projected)
            for slot in SlotID.allCases {
                guard let problem = lineup.ignoredOverrides[slot] else { continue }
                let who = fixture.overrides[slot].map { names[$0] ?? $0.key } ?? "?"
                out.append("Override ignored: \(who) at \(slot.rawValue), "
                           + ErrorDescriptions.describe(problem, parameters: parameters, projected: projected))
            }
        }
        out.append("")
        out += table(planned.map { ($0.fixture, $0.lineup) }, names: names)
        return out.joined(separator: "\n") + "\n"
    }

    /// The confirmed lineups in date order, then a warning for each starter the imported squads do not have.
    private static func confirmed(_ history: [ConfirmedLineup], book: SquadBook) -> [String] {
        let played = history.sorted { ($0.date, $0.fixture.raw) < ($1.date, $1.fixture.raw) }
        var out = ["Confirmed lineups: " + (played.isEmpty ? "none" : played.map { "\($0.fixture.raw) (\($0.date.iso))" }.joined(separator: ", "))]
        let known = Set(book.allPlayers.map(\.id))
        for lineup in played {
            for slot in SlotID.allCases {
                guard let id = lineup.starters[slot], !known.contains(id) else { continue }
                out.append("Warning: the confirmed lineup \(lineup.fixture.raw) has '\(id.key)' at \(slot.rawValue), "
                           + "who is not in the imported squads; his starts count for nobody here")
            }
        }
        return out
    }

    // MARK: Advice

    /// Everything the advisors said, for one tactic as of one day.
    struct Advice {
        let asOf: Day
        let profile: RatingProfile
        let trainingTable: TrainingTable
        let history: [ConfirmedLineup]
        let elevens: ElevensReport
        let depth: DepthReport
        let rest: [RestAdvice]
        /// The trends measured from saved readings; nil when none were given, so no trend is printed.
        let trends: FitnessTrends?
        let training: TrainingReport
        let individual: IndividualTrainingReport
        let removal: RemovalReport
        let scouting: ScoutingNeeds
        /// The League part's lines; empty when no table was given.
        let league: [String]
        /// In date order; nil when no fixtures were given.
        let suggestions: [(fixture: Fixture, suggestion: ImportanceSuggestion)]?
        /// One entry for each squad given, in the order given.
        let mentoring: [(squad: Squad, result: Result<MentoringReport, Error>)]
    }

    /// The lines at the top of the advice and the scouting report: tactic, day, the import summary and its warnings, the
    /// rating profile, the training table and the confirmed lineups.
    /// The training table, very poor to excellent: "none,none,none,normal,double".
    private static func tableText(_ training: TrainingTable) -> String {
        ConditionBand.allCases.map { training[$0].rawValue }.joined(separator: ",")
    }

    private static func heading(_ header: Header, asOf: Day, profile: RatingProfile, training: TrainingTable,
                                history: [ConfirmedLineup]) -> [String] {
        var out = ["Tactic: \(header.tactic.name)   Advice as of \(asOf.iso)", ""]
        out += summary(header)
        out.append("Rating profile: \(profile.name)")
        out.append("Training \(tableText(training)) (for rest estimates)")
        out += confirmed(history, book: header.book)
        return out
    }

    /// What `scout` prints before the candidates: the heading and the Scouting part, as `advise` prints them.
    static func render(_ header: Header, scouting needs: ScoutingNeeds, asOf: Day, profile: RatingProfile,
                       training: TrainingTable, history: [ConfirmedLineup], parameters: EngineParameters) -> String {
        let out = heading(header, asOf: asOf, profile: profile, training: training, history: history)
            + scouting(needs, parameters: parameters)
        return out.joined(separator: "\n") + "\n"
    }

    /// The import summary, then each advisor's report under its heading.
    static func render(_ header: Header, advice: Advice, parameters: EngineParameters) -> String {
        var out = heading(header, asOf: advice.asOf, profile: advice.profile, training: advice.trainingTable, history: advice.history)
        let squadOf = Dictionary(header.book.allPlayers.map { ($0.id, $0.squad) }, uniquingKeysWith: { first, _ in first })

        out += eleven("First XI", advice.elevens.first, average: advice.elevens.firstAverage,
                      unfilled: advice.elevens.unfilledFirst, squadOf: squadOf)
        out += eleven("Second XI", advice.elevens.second, average: advice.elevens.secondAverage,
                      unfilled: advice.elevens.unfilledSecond, squadOf: squadOf)
        out += depth(advice.depth, parameters: parameters)
        out += scouting(advice.scouting, parameters: parameters)
        out += rest(advice.rest, trends: advice.trends, parameters: parameters)
        out += training(advice.training)
        out += individualTraining(advice.individual)
        out += removal(advice.removal)
        out += loans(advice.removal.loanOut, parameters: parameters)
        if !advice.league.isEmpty { out += ["", "=== League ==="] + advice.league.map { "  " + $0 } }
        if let suggestions = advice.suggestions { out += importance(suggestions) }
        out += mentoring(advice.mentoring)
        return out.joined(separator: "\n") + "\n"
    }

    private static func eleven(_ title: String, _ places: [ElevenPlace], average: Double?, unfilled: [SlotID],
                               squadOf: [PlayerID: Squad]) -> [String] {
        var out = ["", "=== \(title) ==="]
        for place in places {
            let squad = squadOf[place.player].map(squadName) ?? "?"
            let rating = place.rating
            out.append(("  \(pad(place.slot.rawValue, 6)) \(pad(place.name, 22)) \(pad(squad, 10)) rating \(fixed(rating.value, 1))"
                        + "  familiarity \(rating.inPossession.familiarity) in possession, \(rating.outOfPossession.familiarity) out"
                        + (place.isInjured ? "  INJURED" : "")).trimmingTrailingSpaces)
        }
        out.append("Average rating: " + (average.map { fixed($0, 1) } ?? "none"))
        out.append("Unfilled slots: " + (unfilled.isEmpty ? "none" : unfilled.map(\.rawValue).joined(separator: ", ")))
        return out
    }

    private static func depth(_ report: DepthReport, parameters: EngineParameters) -> [String] {
        var out = ["", "=== Depth ===\(mark(report.basis))"]
        out.append(AdvisorText.whatCoverCounts(parameters) + " Those who count are marked cover.")
        for slot in report.slots {
            let drop = slot.dropToNextBest.map { "drop to next best \(fixed($0, 1))" } ?? "no next best"
            let options = slot.options.isEmpty ? "nobody" : slot.options.map { option(slot.slot, $0, parameters: parameters) }
                .joined(separator: ", ")
            let loans = slot.onLoan.isEmpty ? "" : "; out on loan: "
                + slot.onLoan.map { "\($0.name) \(fixed($0.rating, 1))" }.joined(separator: ", ")
            out.append("  \(pad(slot.slot.rawValue, 6)) cover \(slot.cover), \(drop)\(slot.isThin ? ", THIN" : ""): \(options)\(loans)")
        }
        out.append(AdvisorText.thinCover(report) ?? "Thin cover: none")
        return out
    }

    /// The squad that stays measured for what it lacks: who is counted as going, then each need with its slot in words.
    private static func scouting(_ needs: ScoutingNeeds, parameters: EngineParameters) -> [String] {
        var out = ["", "=== Scouting ===\(mark(needs.basis))"]
        if let going = AdvisorText.countedAsGoing(needs.going) { out.append(going) }
        func part(_ heading: String, _ items: [(slot: SlotID, kind: String?, lines: [String])]) {
            out.append(heading)
            if items.isEmpty { out.append("  none") }
            for item in items {
                out.append("  \(PositionText.plain(item.slot))" + (item.kind.map { " (\($0))" } ?? ""))
                for line in item.lines { out.append("    \(line)") }
            }
        }
        part(AdvisorText.betterPlayersHeading, needs.betterPlayers.map {
            ($0.slot, AdvisorText.name($0.kind), AdvisorText.betterPlayerLines($0)) })
        part(AdvisorText.moreDepthHeading, needs.moreDepth.map {
            ($0.depth.slot, nil, AdvisorText.depthNeedLines($0, parameters: parameters)) })
        out.append("Fine: " + (needs.fine.isEmpty ? "none" : needs.fine.map { PositionText.plain($0) }.joined(separator: ", ")))
        return out
    }

    /// The pasted candidates under a heading carrying the weakest evidence among them: how many were read, who was left
    /// out as already the owner's, then each group under its part's name and heading with each candidate's details, his
    /// lines for today and for later, his cautions and his other slots, each with its lines. Wages and asking prices are
    /// written in the candidates' own paste's style.
    static func candidates(_ report: CandidatesReport, read count: Int, money: MoneyStyle) -> [String] {
        var out = ["", "=== Candidates ===\(report.basis.map(mark) ?? "")", AdvisorText.playersRead(count)]
        if let left = AdvisorText.leftOutAlreadyYours(report.leftOut) { out.append(left) }
        for group in report.groups(orderedBy: .today) {
            var heading = AdvisorText.name(group.part)
            if let slot = group.slot {
                heading += " - " + (group.answer.map { AdvisorText.groupHeading(slot: slot, answer: $0) }
                                    ?? AdvisorText.groupHeading(slot: slot))
            }
            out += ["", heading]
            for candidate in group.candidates {
                let player = candidate.player
                var details = ["\(player.name), \(player.age)"]
                if !player.positionsText.isEmpty { details.append(player.positionsText) }
                if let club = AdvisorText.club(of: player) { details.append(club) }
                if let loanedTo = player.loanedTo { details.append(AdvisorText.onLoan(at: loanedTo)) }
                if let price = player.askingPrice { details.append(AdvisorText.askingPrice(price, money)) }
                details.append(Display.wage(perWeek: player.wagePerWeek, money))
                out.append("  " + details.joined(separator: ", "))
                if let headline = candidate.slots.first(where: { $0.slot == candidate.headline }) {
                    for line in AdvisorText.todayLines(headline) + AdvisorText.laterLines(candidate) { out.append("    \(line)") }
                } else {
                    out.append("    \(AdvisorText.playsNoSlot)")
                }
                for caution in candidate.cautions { out.append("    \(AdvisorText.caution(caution))") }
                for slot in candidate.slots where slot.slot != candidate.headline {
                    out.append("    Also at \(PositionText.plain(slot.slot)):")
                    for line in AdvisorText.otherSlotLines(slot) { out.append("      \(line)") }
                }
            }
        }
        return out
    }

    /// One option with his rating and, in brackets, whether he counts as cover, what stops him or what else he is.
    private static func option(_ slot: SlotID, _ option: DepthOption, parameters: EngineParameters) -> String {
        var marks: [String] = []
        if option.countsAsCover { marks.append("cover") }
        if option.isBelowCoverShare { marks.append(AdvisorText.belowCoverShare(parameters).lowercased()) }
        if option.squad != .firstTeam { marks.append(squadName(option.squad)) }
        if let unavailable = option.unavailable { marks.append(ErrorDescriptions.describe(unavailable, parameters: parameters)) }
        if !option.isSolid { marks.append("familiarity \(option.ipFamiliarity)/\(option.oopFamiliarity)") }
        switch option.tier {
        case .first(let other)?: marks.append(other == slot ? "first choice" : "first choice at \(other.rawValue)")
        case .second(let other)?: marks.append(other == slot ? "second choice" : "second choice at \(other.rawValue)")
        case .backup?, nil: break
        }
        return "\(option.name) \(fixed(option.rating, 1))" + (marks.isEmpty ? "" : " (\(marks.joined(separator: "; ")))")
    }

    private static func rest(_ advice: [RestAdvice], trends: FitnessTrends?, parameters: EngineParameters) -> [String] {
        var out = ["", "=== Rest ==="]
        if let trends {
            for line in AdvisorText.squadTrendLines(trends, parameters: parameters) {
                out.append("  \(line.text)")
                if let caution = line.caution { out.append("    ! \(caution)") }
            }
            if let line = AdvisorText.clubGainLine(trends) { out.append("  \(line)") }
            if let line = AdvisorText.trendMeasuredFrom(trends) { out.append("  \(line)") }
        }
        if advice.isEmpty { out.append("  nobody") }
        for one in advice {
            let limit = "limit \(one.limit)" + (one.limitNotes.isEmpty ? "" : " (\(one.limitNotes.joined(separator: ", ")))")
            let days = AdvisorText.clear(in: one).map { ", " + $0.lowercasedFirst } ?? ""
            out.append("  \(pad(AdvisorText.name(one.level).uppercased(), 8)) \(pad(one.name, 22)) jadedness \(one.jadedness), \(limit), "
                       + "condition \(Display.percent(one.condition)), \(one.consecutiveStarts) in a row\(days)\(mark(one.basis))")
            for reason in one.reasons { out.append("        - \(reason)") }
            if trends != nil {
                for line in AdvisorText.trendLines(of: one, parameters: parameters) { out.append("        - \(line)") }
            }
        }
        out.append("")
        out.append(AdvisorText.gameMessagesHeading)
        for line in AdvisorText.gameMessages(parameters: parameters) { out.append("  \(line)") }
        return out
    }

    /// One line a player, by squad: his name and age, the slot he is judged at, then the focus and the two roles to set,
    /// with the attributes worth most to him and why the slot, when it needs saying, under it.
    private static func individualTraining(_ report: IndividualTrainingReport) -> [String] {
        var out = ["", "=== Individual training ==="] + AdvisorText.individualTrainingLines
        var squad: Squad?
        for advice in report.advice {
            if advice.squad != squad {
                squad = advice.squad
                out += ["", squadName(advice.squad)]
            }
            out.append("  \(advice.name) (\(advice.age))  \(advice.slot.rawValue)  \(advice.focus.name) | "
                       + "\(AdvisorText.ipRole(advice)) | \(AdvisorText.oopRole(advice))")
            for line in [AdvisorText.worthMost(advice), AdvisorText.judgedAt(advice)].compactMap({ $0 }) {
                out.append("      " + line)
            }
        }
        if let line = AdvisorText.noSlotToJudge(report.withoutSlot) { out += ["", line] }
        return out
    }

    private static func training(_ report: TrainingReport) -> [String] {
        var out = ["", "=== Training ==="]
        out.append("Recommendations")
        if report.recommendations.isEmpty { out.append("  none") }
        for one in report.recommendations {
            let slots = one.needs.map { "\($0.slot.rawValue) in \($0.tactic)" }.joined(separator: ", ")
            out.append("  \(one.name) (\(one.age)): learn \(one.choice.position.rawValue), familiarity \(one.currentFamiliarity) now, "
                       + "for \(slots); learnability \(fixed(one.learnability, 2))\(mark(one.basis))")
            for reason in one.reasons { out.append("        - \(reason)") }
            for caution in one.cautions { out.append("        ! \(caution)") }
        }
        func needs(_ list: [RetrainingNeed]) -> String {
            list.isEmpty ? "none" : list.map { need in
                "\(need.slot.rawValue) in \(need.tactic)"
                    + (need.going.isEmpty ? "" : " (not counting \(need.going.joined(separator: ", ")), advised to leave)")
            }.joined(separator: ", ")
        }
        out.append("Already being retrained for: \(needs(report.needsBeingRetrained))")
        out.append("Needs nobody suits (recruit): \(needs(report.needsWithoutCandidates))")
        if !report.retrainingsNotNeeded.isEmpty {
            out.append("Retrainings no thin slot needs: "
                       + report.retrainingsNotNeeded.map { "\($0.player.key) at \($0.position.rawValue)" }.joined(separator: ", "))
        }
        return out
    }

    private static func removal(_ report: RemovalReport) -> [String] {
        var out = ["", "=== Player Removal ==="]
        out.append("Squad average ability: " + (report.squadAverageAbility.map { fixed($0, 1) } ?? "none")
                   + "   Wages of the critical and high players: \(Display.wage(perWeek: report.weeklyWagesAtStake, report.money))")
        var medium = 0, keep = 0
        for one in report.advice {
            switch one.level {
            case .critical, .high: break
            case .medium: medium += 1; continue
            case .keep: keep += 1; continue
            }
            let cost = AdvisorText.costs(of: one, money: report.money).lowercasedFirst
            out.append("  \(pad(AdvisorText.name(one.level).uppercased(), 8)) \(pad(AdvisorText.name(one.action).lowercased(), 9)) \(pad(one.name, 22)) "
                       + "score \(one.score); \(cost)\(mark(one.basis))")
            for reason in one.reasons { out.append("        \(points(reason.points)) \(reason.text)") }
            if let need = one.replaceBeforeGoing { out.append("        ! \(AdvisorText.replaceFirst(need))") }
        }
        out.append("Medium: \(count(medium))   Keep: \(count(keep))")
        out.append("Young players")
        let young = report.advice.filter { $0.outlook != nil }
        if young.isEmpty { out.append("  none") }
        for one in young {
            guard let outlook = one.outlook else { continue }
            out.append("  \(pad(one.name, 22)) \(outlook.estimate.age)  \(AdvisorText.name(one.action).lowercased())"
                       + "  score \(one.score)\(mark(one.basis))")
            for line in AdvisorText.youngLines(one, names: { PositionText.plain($0.position) }) {
                out.append("        \(line)")
            }
        }
        out.append("Loan review")
        if report.loans.isEmpty { out.append("  nobody on loan here") }
        for loan in report.loans {
            out.append("  \(pad(AdvisorText.name(loan.verdict).lowercased(), 16)) \(pad(loan.name, 22)) score \(loan.score)\(mark(loan.basis))")
            for reason in loan.reasons { out.append("        \(points(reason.points)) \(reason.text)") }
            if let need = loan.replaceBeforeGoing { out.append("        ! \(AdvisorText.replaceFirst(need))") }
        }
        return out
    }

    private static func loans(_ report: LoanOutReport, parameters: EngineParameters) -> [String] {
        var out = ["", "=== Loans ==="]
        if report.clubLeague == nil { out.append("  " + AdvisorText.loanClubLeagueNotFound(report.clubLeagueName)) }
        let rules = parameters.loanOutRules.value, months = parameters.loanForMatchesMonthsAbove.value
        for (heading, advice) in [("Loan him out", report.loanOut), ("Better staying", report.betterStaying)] {
            out.append("\(heading) (\(advice.count))")
            for one in advice {
                out.append("  \(pad(one.name, 22)) \(one.age)  CA \(one.ability)\(mark(one.basis))")
                for line in AdvisorText.loanLines(one, rules: rules, monthsOrFewer: months) { out.append("        \(line)") }
            }
        }
        out.append("Out on loan (\(report.outOnLoan.count))")
        for check in report.outOnLoan {
            out.append("  \(pad(check.name, 22)) \(check.age)  at \(check.club)")
            out.append("        " + AdvisorText.loanCheckLine(check))
            if check.beganAssumed { out.append("        " + AdvisorText.loanBeganAssumed) }
            if let unlisted = check.leagueUnlisted { out.append("        " + AdvisorText.loanLeagueUnlisted(unlisted)) }
        }
        out.append("Not considered (\(report.notConsidered.count))")
        for one in report.notConsidered {
            out.append("  \(pad(one.name, 22)) \(AdvisorText.loanNotConsidered(one.reason))")
        }
        out.append("  " + AdvisorText.loansFoot)
        return out
    }

    private static func importance(_ suggestions: [(fixture: Fixture, suggestion: ImportanceSuggestion)]) -> [String] {
        var out = ["", "=== Importance ==="]
        if suggestions.isEmpty { out.append("  no fixtures") }
        if suggestions.contains(where: { $0.fixture.importance != $0.suggestion.importance }) {
            out.append("  * differs from the importance set")
        }
        for (fixture, suggestion) in suggestions {
            let about = [fixture.competition.map { AdvisorText.name($0).lowercased() }, fixture.opponentStrength.map { AdvisorText.name($0).lowercased() }].compactMap { $0 }
            out.append("  \(fixture.date.iso)  v \(fixture.opponent)" + (about.isEmpty ? "" : " (\(about.joined(separator: ", ")))")
                       + ": set \(fixture.importance.rawValue), suggested \(suggestion.importance.rawValue)"
                       + (fixture.importance == suggestion.importance ? "" : "  *") + mark(suggestion.basis))
            for reason in suggestion.reasons { out.append("        - \(reason)") }
        }
        return out
    }

    private static func mentoring(_ squads: [(squad: Squad, result: Result<MentoringReport, Error>)]) -> [String] {
        var out: [String] = []
        for (squad, result) in squads {
            out += ["", "=== Mentoring: \(squadName(squad)) ==="]
            let report: MentoringReport
            switch result {
            case .failure(let error):
                out.append("  " + ErrorDescriptions.describe(error))
                continue
            case .success(let value): report = value
            }
            out.append("  " + AdvisorText.mentoringNote)
            if report.needsHierarchy { out.append("  " + AdvisorText.mentoringNeedsHierarchy) }
            if report.suggestions.isEmpty { out.append("  " + AdvisorText.noGroupToSuggest) }
            for group in report.suggestions {
                out.append("  " + group.members.map(\.name).joined(separator: ", ") + mark(group.basis))
                // The command line passes no readings, so every arrow is the guess.
                for arrow in group.arrows {
                    let pulls = arrow.pulls.isEmpty
                        ? AdvisorText.nothingToGain : arrow.pulls.map(AdvisorText.pull).joined(separator: " · ")
                    out.append("    " + AdvisorText.arrowTitle(arrow) + "   " + AdvisorText.name(arrow.arrow.strength)
                               + " · " + AdvisorText.expectedNotRead + "   " + pulls)
                }
                if !group.isRead { out.append("    " + AdvisorText.setAndRecordArrows) }
                let names = Dictionary(uniqueKeysWithValues: group.members.map { ($0.player, $0.name) })
                for caution in group.cautions { out.append("    ! " + AdvisorText.caution(caution, names: names)) }
            }
            if !report.notPlaced.isEmpty {
                out += ["", "  Not placed"]
                for player in report.notPlaced { out.append("    " + AdvisorText.notPlaced(player)) }
            }
        }
        return out
    }

    /// How well backed a piece of advice is, as a note after it; nothing for FM27 evidence.
    private static func mark(_ basis: Evidence) -> String {
        AdvisorText.note(for: basis).map { " (\($0))" } ?? ""
    }

    private static func count(_ n: Int) -> String { n == 1 ? "1 player" : "\(n) players" }
    private static func points(_ n: Int) -> String { n > 0 ? "+\(n)" : "\(n)" }

    /// One row per player who starts at least once, in the order of his first start (slot order within a fixture),
    /// with his slot or "-" for each fixture.
    private static func table(_ planned: [(fixture: Fixture, lineup: Lineup)], names: [PlayerID: String]) -> [String] {
        var rows: [PlayerID] = []
        for (_, lineup) in planned {
            for pick in lineup.picks where !rows.contains(pick.player) { rows.append(pick.player) }
        }
        let width = 12
        var out = ["Who starts where"]
        out.append("  \(pad("", 26))" + planned.map { pad($0.fixture.date.iso, width) }.joined().trimmingTrailingSpaces)
        out.append("  \(pad("", 26))" + planned.map { pad($0.fixture.importance.rawValue, width) }.joined().trimmingTrailingSpaces)
        for id in rows {
            let cells = planned.map { item in
                pad(item.lineup.picks.first { $0.player == id }?.slot.rawValue ?? "-", width)
            }
            out.append(("  \(pad(names[id] ?? id.key, 26))" + cells.joined()).trimmingTrailingSpaces)
        }
        return out
    }

    private static func summary(_ header: Header) -> [String] {
        var out: [String] = []
        let book = header.book, override = header.override
        let players = book.allPlayers

        for (squad, result) in header.imports {
            out.append("\(squadName(squad)): grid \(result.grid), \(result.players.count) players")
        }
        for (squad, result) in header.imports {
            for warning in result.warnings { out.append("Warning (\(squadName(squad))): \(describe(warning))") }
        }
        for move in header.moves { out.append("\(move.name) moved from \(squadName(move.from)) to \(squadName(move.to))") }
        for warning in book.warnings(override: override) { out.append("Warning: \(describe(warning))") }
        out.append("Own club: \(header.ownClub ?? "unknown")")
        let loans = players.compactMap { player -> String? in
            if case .loanedOut(let club) = book.loanStatus(of: player, override: override) { "\(player.name) (at \(club))" } else { nil }
        }
        out.append("Out on loan: \(loans.isEmpty ? "none" : loans.joined(separator: ", "))")
        out.append(AdvisorText.pointScale(header.pointScale))
        return out
    }

    private static func render(_ lineup: Lineup, book: SquadBook, tactic: Tactic, parameters: EngineParameters,
                               projected: Bool) -> [String] {
        var out: [String] = []
        let squadOf = Dictionary(book.allPlayers.map { ($0.id, $0.squad) }, uniquingKeysWith: { first, _ in first })
        out.append("")
        out.append("Lineup")
        for pick in lineup.picks {
            let ip = tactic.inPossession[pick.slot] ?? "?"
            let oop = tactic.mapping[pick.slot].flatMap { tactic.outOfPossession[$0] } ?? "?"
            let squad = squadOf[pick.player].map(squadName) ?? "?"
            let f = pick.fitness
            out.append("  \(pad(pick.slot.rawValue, 5)) \(pad("\(ip) / \(oop)", 52)) \(pad(pick.name, 22)) \(pad(squad, 10))"
                + " rating \(fixed(pick.rating.value, 1))  fitness cond \(fixed(f.condition, 2)) sharp \(fixed(f.sharpness, 2))"
                + "  value \(fixed(pick.value, 1))")
            for warning in pick.warnings {
                out.append("        ! " + ErrorDescriptions.describe(warning, parameters: parameters, projected: projected))
            }
            for reason in pick.reasons { out.append("        - \(reason)") }
        }

        out.append("")
        if lineup.unfilled.isEmpty {
            out.append("Unfilled slots: none")
        } else {
            out.append("Unfilled slots: " + lineup.unfilled.map(\.rawValue).joined(separator: ", "))
        }

        out.append("")
        out.append("Left out")
        if lineup.omissions.isEmpty { out.append("  none") }
        for omission in lineup.omissions {
            out.append("  \(pad(omission.name, 22)) (expected at \(omission.slot.rawValue)) \(omission.reason)")
        }
        return out
    }

    /// "Ratings that move most": for each of the club's own outfield players (on the squad's own books, not on loan, not
    /// goalkeepers), his best full-fitness rating at a slot of `tactic` Depth lists him at (since
    /// 2 December 2026 every outfield slot) under each profile; the fifteen largest absolute changes, largest
    /// first, ties by name then key. A goalkeeper is a player Depth lists at the tactic's goalkeeper slot.
    static func ratingsThatMoveMost(from old: RatingProfile, to new: RatingProfile, tactic: Tactic, players: [Player],
                                    ownClub: String?, catalog: RoleCatalog, parameters: EngineParameters) throws -> [String] {
        func bests(_ profile: RatingProfile) throws -> [PlayerID: (slot: SlotID, rating: Double)] {
            let depth = try Depth.report(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                                         profile: profile, parameters: parameters)
            let goalkeepers = Set(depth.slots.filter { $0.ipPosition == .goalkeeper }.flatMap { $0.options.map(\.player) })
            var best: [PlayerID: (slot: SlotID, rating: Double)] = [:]
            for slot in depth.slots where slot.ipPosition != .goalkeeper {
                for option in slot.options where !goalkeepers.contains(option.player) {
                    // The first slot in the tactic's order wins a tie.
                    if let seen = best[option.player], seen.rating >= option.rating { continue }
                    best[option.player] = (slot.slot, option.rating)
                }
            }
            return best
        }
        let before = try bests(old), after = try bests(new)
        let own = players.filter { LoanStatus.of($0, ownClub: ownClub) == .own }
        var rows: [(name: String, key: String, from: (slot: SlotID, rating: Double), to: (slot: SlotID, rating: Double))] = []
        for player in own {
            if let a = before[player.id], let b = after[player.id] { rows.append((player.name, player.id.key, a, b)) }
        }
        rows.sort { x, y in
            let dx = abs(x.to.rating - x.from.rating), dy = abs(y.to.rating - y.from.rating)
            if dx != dy { return dx > dy }
            return x.name != y.name ? x.name < y.name : x.key < y.key
        }
        var out = ["Ratings that move most (\(old.name) → \(new.name))"]
        let width = rows.prefix(15).map { $0.name.count }.max() ?? 0
        for row in rows.prefix(15) {
            let slot = row.from.slot == row.to.slot ? row.from.slot.rawValue : "\(row.from.slot.rawValue) → \(row.to.slot.rawValue)"
            let change = row.to.rating - row.from.rating
            out.append("  \(pad(row.name, width))  \(slot)  \(fixed(row.from.rating, 1)) → \(fixed(row.to.rating, 1))  (\(change >= 0 ? "+" : "")\(fixed(change, 1)))")
        }
        return out
    }

    /// One line per slot with the player each profile picks, `*` where they differ, then the count.
    private static func comparison(_ a: (profile: RatingProfile, lineup: Lineup), _ b: (profile: RatingProfile, lineup: Lineup),
                                   tactic: Tactic) -> [String] {
        func picked(_ lineup: Lineup, _ slot: SlotID) -> (id: PlayerID?, name: String) {
            let pick = lineup.picks.first { $0.slot == slot }
            return (pick?.player, pick?.name ?? "(unfilled)")
        }
        var out = ["Comparison", "  \(pad("Slot", 6)) \(pad(a.profile.name, 26)) \(b.profile.name)"]
        var differ = 0
        let slots = SlotID.allCases.filter { tactic.inPossession[$0] != nil }
        for slot in slots {
            let x = picked(a.lineup, slot), y = picked(b.lineup, slot)
            let marker = x.id == y.id ? "" : "  *"
            if x.id != y.id { differ += 1 }
            out.append("  \(pad(slot.rawValue, 6)) \(pad(x.name, 26)) \(pad(y.name, 22))\(marker)".trimmingTrailingSpaces)
        }
        out.append("\(differ) of \(slots.count) slots differ" + (differ > 0 ? " (marked *)" : ""))
        return out
    }

    static func squadName(_ squad: Squad) -> String {
        switch squad { case .firstTeam: "First team"; case .u21: "U21"; case .u18: "U18" }
    }

    static func describe(_ warning: ImportWarning) -> String { ErrorDescriptions.describe(warning) }

    /// The engine's sentence; for an unknown club, followed by the option that sets it here.
    static func describe(_ warning: SquadWarning) -> String {
        switch warning {
        case .ownClubUnknown: ErrorDescriptions.describe(warning) + " Pass --own-club <name>."
        case .sharedName, .mixedCurrencies: ErrorDescriptions.describe(warning)
        }
    }

    /// A setting as typed: no decimals when it is whole.
    private static func number(_ x: Double) -> String { x == x.rounded() ? String(format: "%.0f", x) : String(x) }

    private static func pad(_ s: String, _ n: Int) -> String { s.count >= n ? s : s + String(repeating: " ", count: n - s.count) }
    private static func fixed(_ x: Double, _ digits: Int) -> String { String(format: "%.\(digits)f", x) }
}

private extension String {
    var trimmingTrailingSpaces: String {
        var s = self
        while s.hasSuffix(" ") { s.removeLast() }
        return s
    }
}

private extension String {
    /// The sentence continued after a comma: its first letter lower case.
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
