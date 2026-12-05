import Foundation

/// What the owner has entered, or the app has recorded, for one player of his own.
public struct LoanOutEntry: Equatable, Codable, Sendable {
    /// Competitive full games a season at the club, youth and first team; nil for the measured default.
    public var fullGames: Double?
    /// The league he is established at (11 or more league games in a season); nil: youth football only.
    public var establishedLeague: String?
    /// The club the app first saw him on loan at, and the day.
    public var loanClub: String?
    public var loanSeen: Day?
    /// The league of his loan club, as the owner set it.
    public var loanLeague: String?

    public init(fullGames: Double? = nil, establishedLeague: String? = nil, loanClub: String? = nil, loanSeen: Day? = nil,
                loanLeague: String? = nil) {
        self.fullGames = fullGames
        self.establishedLeague = establishedLeague
        self.loanClub = loanClub
        self.loanSeen = loanSeen
        self.loanLeague = loanLeague
    }
}

/// What the Loans advice is handed beyond the squads.
public struct LoanOutInputs: Sendable {
    public var entries: [PlayerID: LoanOutEntry]
    public var leagues: LoanLeagueCatalog
    /// The club's own league as Settings names it (FMRTE's league tab); nil when not set.
    public var clubLeague: String?

    public init(entries: [PlayerID: LoanOutEntry], leagues: LoanLeagueCatalog, clubLeague: String?) {
        self.entries = entries
        self.leagues = leagues
        self.clubLeague = clubLeague
    }

    /// No entries, the bundled leagues (none if they cannot be read), no club league.
    public static var none: LoanOutInputs {
        LoanOutInputs(entries: [:], leagues: (try? LoanLeagueCatalog.bundled()) ?? .empty, clubLeague: nil)
    }
}

extension LoanLeagueCatalog {
    /// No leagues: every tier but the one below the National League then fails.
    public static let empty = try! LoanLeagueCatalog(leagues: [])
}

/// What the advice knows of a player's prospects at the club, from his outlook.
public struct LoanOutProspect: Equatable, Sendable {
    public let worthDeveloping: Bool
    /// The slot where his reach could pass the first choice; nil when it could not anywhere.
    public let couldPassFirstAt: SlotID?

    public init(worthDeveloping: Bool, couldPassFirstAt: SlotID?) {
        self.worthDeveloping = worthDeveloping
        self.couldPassFirstAt = couldPassFirstAt
    }

    /// From his outlook (`Development.outlooks`); with none, not worth developing.
    public init(outlook: Outlook?) {
        guard let outlook else {
            self.init(worthDeveloping: false, couldPassFirstAt: nil)
            return
        }
        self.init(worthDeveloping: Removal.isWorthDeveloping(outlook),
                  couldPassFirstAt: outlook.level == .couldPassFirst ? outlook.best?.slot : nil)
    }
}

public enum LoanOutPurpose: String, Sendable { case develop, raiseValue }

public enum HomeGrownReading: Equatable, Sendable {
    case yes
    case no(yearsBefore21: Int)
    /// His join date is missing or does not read.
    case unknown
}

/// One league of a tier, for him: a full match's points, the starts a month needed (a fraction: the points needed over
/// a match's), a regular starter's starts and the month's points they give.
public struct LeagueOption: Equatable, Sendable {
    public let league: LoanLeague
    public let perMatch: Int
    public let startsNeeded: Double
    public let expectedStarts: Double
    public let monthly: Int
}

/// A tier and its leagues that pass for him, England's first, then the file's order.
public struct TierOption: Equatable, Sendable {
    public let tier: Int
    public let options: [LeagueOption]
}

/// A month's points if he stays.
public struct Staying: Equatable, Sendable {
    /// The band he is credited on the youth path; nil above it.
    public let floorBand: Int?
    /// His Professionalism, on the youth path.
    public let professionalism: Int?
    public let fullGames: Double
    public let fromOwner: Bool
    public let monthly: Int
    /// The higher of the floor band and his games' band.
    public let band: Int
}

public enum StayReason: Equatable, Sendable {
    /// On the youth path, credited this band, and no league where he would start gives more.
    case floorAtLeast(band: Int)
    /// No league where he would start gives a regular starter the target.
    case noTierReaches
    /// Every league where he would start is below his established level.
    case belowEstablished
}

public struct LoanOutAdvice: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let age: Int
    public let ability: Int
    public let positionsText: String
    public let loanHimOut: Bool
    public let purpose: LoanOutPurpose
    public let optimal: TierOption?
    public let minimum: TierOption?
    public let stretchTier: Int?
    public let englandOnly: Bool
    public let projectedFirstAt: SlotID?
    public let homeGrown: HomeGrownReading
    public let staying: Staying
    public let established: LoanLeague?
    /// An entry naming a league the table no longer holds.
    public let establishedUnlisted: String?
    public let renewFirst: Bool
    public let stayReason: StayReason?
    public let basis: Evidence
}

public enum NotConsideredReason: Equatable, Sendable {
    case tooOld, youthContract, firstChoice(SlotID), neededAsCover(SlotID), gettingMatches
    /// Player Removal advises moving him on.
    case advisedToLeave
}

public enum LoanOutPlacement: Equatable, Sendable {
    case notConsidered(NotConsideredReason)
    case advice(LoanOutAdvice)
}

public enum LoanCheckState: Equatable, Sendable { case onCourse, behind, tooSoon, noStats }

/// A loan running: his starts at the loan club this season against what he needed by now.
public struct LoanCheck: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let age: Int
    public let club: String
    public let league: LoanLeague?
    public let leagueUnlisted: String?
    /// No league set (or one no longer listed): measured against the lowest English level (Tier 7).
    public let leagueAssumed: Bool
    /// The loan club's league is below the level he is established at: a match there is costed at the ratio's floor.
    public let belowEstablished: Bool
    public let starts: Int?
    /// Starts a month: the target over a match's points there.
    public let needed: Double
    public let began: Day
    /// The loan was running at the first import that showed it: counted from the season's start.
    public let beganAssumed: Bool
    /// Months of the season counted.
    public let seasonMonths: Int
    public let state: LoanCheckState

    public var neededByNow: Int { Int((needed * Double(seasonMonths)).rounded(.up)) }
}

public struct NotConsidered: Equatable, Sendable {
    public let player: PlayerID
    public let name: String
    public let reason: NotConsideredReason
}

/// The Loans advice for the squad.
public struct LoanOutReport: Equatable, Sendable {
    public let loanOut: [LoanOutAdvice]
    public let betterStaying: [LoanOutAdvice]
    public let outOnLoan: [LoanCheck]
    public let notConsidered: [NotConsidered]
    /// The club's own league, when Settings names one the table holds.
    public let clubLeague: LoanLeague?
    /// As Settings gives it, for the line when the table does not hold it.
    public let clubLeagueName: String?

    public init(loanOut: [LoanOutAdvice], betterStaying: [LoanOutAdvice], outOnLoan: [LoanCheck],
                notConsidered: [NotConsidered], clubLeague: LoanLeague?, clubLeagueName: String?) {
        self.loanOut = loanOut
        self.betterStaying = betterStaying
        self.outOnLoan = outOnLoan
        self.notConsidered = notConsidered
        self.clubLeague = clubLeague
        self.clubLeagueName = clubLeagueName
    }

    public static let empty = LoanOutReport(loanOut: [], betterStaying: [], outOnLoan: [], notConsidered: [],
                                            clubLeague: nil, clubLeagueName: nil)
}

/// Which young players to loan out, to which tier of league, and how the loans running are going
/// (docs/superpowers/specs/2026-12-04-fm27-loans-tab-design.md, section 6).
public enum LoanOut {
    /// Where a player of the club's own, here and not on loan, stands. Throws `RatingError.missingAttribute` for a
    /// considered player without Professionalism.
    public static func placement(for player: Player, prospect: LoanOutProspect, gettingMatches: Bool,
                                 firstChoiceAt: SlotID?, neededAt: SlotID?, onYouthContract: Bool,
                                 inputs: LoanOutInputs, asOf: Day, rules: LoanOutRules,
                                 renewAtMonthsOrFewer: Int) throws -> LoanOutPlacement {
        if player.age > rules.considerToAge.value { return .notConsidered(.tooOld) }
        if onYouthContract { return .notConsidered(.youthContract) }
        if let firstChoiceAt { return .notConsidered(.firstChoice(firstChoiceAt)) }
        if let neededAt { return .notConsidered(.neededAsCover(neededAt)) }
        if gettingMatches { return .notConsidered(.gettingMatches) }
        guard let professionalism = player.attributes[.professionalism] else {
            throw RatingError.missingAttribute(player: player.name, attribute: .professionalism)
        }

        let entry = inputs.entries[player.id] ?? LoanOutEntry()
        let staying = stayingFor(player, professionalism: professionalism, entry: entry, rules: rules)
        var established: LoanLeague?
        var establishedUnlisted: String?
        if let name = entry.establishedLeague {
            established = inputs.leagues.league(named: name)
            if established == nil { establishedUnlisted = name }
        }
        let homeGrown = homeGrown(joined: player.extras["JoinedClubDate"], age: player.age, asOf: asOf,
                                  rule: rules.homeGrown.value)
        let projected = prospect.couldPassFirstAt
        let englandOnly = projected != nil && homeGrown != .yes

        let tiers = rules.tiers.value
        let comfortable = MatchPoints.comfortableTier(ability: player.currentAbility, rules: tiers)
        let last = tiers.tierMinimumLevel.count
        let candidates = [comfortable, min(last, comfortable + 1)]
        func leagues(in tier: Int) -> [LoanLeague] {
            let all = tier == last ? [tiers.belowNationalLeague]
                : inputs.leagues.leagues.filter { MatchPoints.tier(ofLevel: $0.level, rules: tiers) == tier }
            let allowed = englandOnly ? all.filter { $0.nation == "England" } : all
            return allowed.filter { $0.nation == "England" } + allowed.filter { $0.nation != "England" }
        }
        func option(_ tier: Int) -> TierOption? {
            let passing = leagues(in: tier).compactMap {
                leagueOption($0, tier: tier, established: established?.level, staying: staying, rules: rules)
            }
            return passing.isEmpty ? nil : TierOption(tier: tier, options: passing)
        }
        let optimal = option(candidates[0])
        var minimum = candidates[1] == candidates[0] ? optimal : option(candidates[1])
        if minimum == nil && optimal != nil { minimum = optimal }
        let loanHimOut = optimal != nil || minimum != nil

        var stayReason: StayReason?
        if !loanHimOut {
            let candidateLeagues = candidates.flatMap(leagues(in:))
            if staying.floorBand != nil {
                stayReason = .floorAtLeast(band: staying.band)
            } else if let level = established?.level, candidateLeagues.allSatisfy({ $0.level < level }) {
                stayReason = .belowEstablished
            } else {
                stayReason = .noTierReaches
            }
        }

        let advice = LoanOutAdvice(
            player: player.id, name: player.name, age: player.age, ability: player.currentAbility,
            positionsText: player.positionsText, loanHimOut: loanHimOut,
            purpose: prospect.worthDeveloping ? .develop : .raiseValue,
            optimal: optimal, minimum: minimum, stretchTier: comfortable > 1 ? comfortable - 1 : nil,
            englandOnly: englandOnly, projectedFirstAt: englandOnly ? projected : nil, homeGrown: homeGrown,
            staying: staying, established: established, establishedUnlisted: establishedUnlisted,
            renewFirst: loanHimOut && (player.monthsLeft.map { $0 <= renewAtMonthsOrFewer } ?? true),
            stayReason: stayReason,
            basis: Evidence.weakest(rules.all.map(\.evidence))!)
        return .advice(advice)
    }

    /// The month's points if he stays: the floor on the youth path, else his full games.
    private static func stayingFor(_ player: Player, professionalism: Int, entry: LoanOutEntry,
                                   rules: LoanOutRules) -> Staying {
        let floor = MatchPoints.youthFloorBand(age: player.age, professionalism: professionalism,
                                               potential: player.potentialAbility, rules: rules)
        let fullGames = entry.fullGames ?? rules.stayingFullGames.value
        let monthly = MatchPoints.stayingMonthly(fullGames: fullGames, rules: rules)
        let band = MatchPoints.band(of: monthly, rules: rules.matchPoints.value)
        return Staying(floorBand: floor, professionalism: floor == nil ? nil : professionalism, fullGames: fullGames,
                       fromOwner: entry.fullGames != nil, monthly: monthly, band: max(band, floor ?? band))
    }

    /// The league for him, when a regular starter there reaches the target and a band above staying; nil otherwise,
    /// and when it is below his established level.
    private static func leagueOption(_ league: LoanLeague, tier: Int, established: Int?, staying: Staying,
                                     rules: LoanOutRules) -> LeagueOption? {
        guard let perMatch = MatchPoints.perFullMatch(level: league.level, tier: tier, established: established,
                                                      leagueGames: league.gamesPerSeason, rules: rules) else { return nil }
        let points = rules.matchPoints.value
        let expected = MatchPoints.expectedStarts(league: league, rules: rules)
        let monthly = Int((expected * Double(perMatch)).rounded(.down))
        let needed = MatchPoints.pointsNeeded(stayingBand: staying.band, rules: points)
        guard monthly >= needed else { return nil }
        return LeagueOption(league: league, perMatch: perMatch,
                            startsNeeded: MatchPoints.startsNeeded(perMatch: perMatch, points: needed),
                            expectedStarts: expected, monthly: monthly)
    }

    /// How a loan running is going.
    public static func check(for player: Player, inputs: LoanOutInputs, asOf: Day, rules: LoanOutRules) -> LoanCheck {
        let club = player.loanedTo ?? ""
        let entry = inputs.entries[player.id] ?? LoanOutEntry()
        var league: LoanLeague?
        var unlisted: String?
        if let name = entry.loanLeague {
            league = inputs.leagues.league(named: name)
            if league == nil { unlisted = name }
        }
        // With no league set, the lowest English level: the strictest bar, until the owner sets the league.
        let measured = league ?? rules.tiers.value.belowNationalLeague
        let tier = MatchPoints.tier(ofLevel: measured.level, rules: rules.tiers.value)
        let established = entry.establishedLeague.flatMap { inputs.leagues.league(named: $0) }?.level
        let perMatch = MatchPoints.perFullMatch(level: measured.level, tier: tier, established: established,
                                                leagueGames: measured.gamesPerSeason, rules: rules,
                                                belowLevelAtFloor: true) ?? 0
        let needed = MatchPoints.startsNeeded(perMatch: perMatch, points: rules.matchPoints.value.targetPoints)
        let belowEstablished = league != nil && established.map { measured.level < $0 } == true
        let seasonStart = seasonStart(of: asOf)
        let seen = entry.loanClub == club ? entry.loanSeen : nil
        let began = max(seen ?? seasonStart, seasonStart)
        var months = 0
        while months < rules.seasonMonths.value, began.adding(months: months + 1) <= asOf { months += 1 }
        let startsText = player.extras["StatsContainer.OverallClub.Starts"]?.trimmingCharacters(in: .whitespaces) ?? ""
        let starts = Int(startsText)
        let byNow = Int((needed * Double(months)).rounded(.up))
        let state: LoanCheckState = months < 1 ? .tooSoon
            : starts == nil ? .noStats
            : starts! >= byNow ? .onCourse : .behind
        return LoanCheck(player: player.id, name: player.name, age: player.age, club: club, league: league,
                         leagueUnlisted: unlisted, leagueAssumed: league == nil, belowEstablished: belowEstablished,
                         starts: starts, needed: needed, began: began, beganAssumed: seen == nil, seasonMonths: months,
                         state: state)
    }

    /// The entries after an import on `today` of `players` (the squad imported), against `previous` (every player held
    /// before it) and whether this squad had been imported before: a player out on loan at a club his entry does not
    /// name is at that club from now (its league cleared), seen today when the loan is new, and with no day (counted from
    /// the season's start) when it was already running: shown so in `previous`, or in a squad imported for the first
    /// time; one no longer on loan has his loan cleared; a player of the
    /// club's own here with `establishedAppearances` appearances or more this season (FMRTE's
    /// `StatsContainer.OverallClub.Appearances`, cup games included) is established at the club's league when that is
    /// above his entry's level, and never lowered. Nothing is set from appearances when the club's league is not in
    /// `leagues`. Entries of players in no squad are kept; an entry left empty is dropped.
    public static func updatedEntries(_ entries: [PlayerID: LoanOutEntry], players: [Player], previous: [Player],
                                      squadWasHeld: Bool, ownClub: String?, clubLeague: String?,
                                      leagues: LoanLeagueCatalog, today: Day,
                                      parameters: EngineParameters) -> [PlayerID: LoanOutEntry] {
        var updated = entries
        let before = Dictionary(previous.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let club = clubLeague.flatMap { leagues.league(named: $0) }
        let needed = parameters.loanOutRules.value.matchPoints.value.establishedAppearances
        for player in players {
            var entry = updated[player.id] ?? LoanOutEntry()
            switch LoanStatus.of(player, ownClub: ownClub) {
            case .loanedOut:
                if entry.loanClub != player.loanedTo {
                    let running = before[player.id].map { $0.loanedTo == player.loanedTo } ?? !squadWasHeld
                    entry.loanClub = player.loanedTo
                    entry.loanSeen = running ? nil : today
                    entry.loanLeague = nil
                }
            case .own:
                entry.loanClub = nil
                entry.loanSeen = nil
                entry.loanLeague = nil
                let appearances = Int(player.extras["StatsContainer.OverallClub.Appearances"]?
                    .trimmingCharacters(in: .whitespaces) ?? "") ?? 0
                if let club, appearances >= needed {
                    let current = entry.establishedLeague.flatMap { leagues.league(named: $0) }?.level ?? 0
                    if club.level > current { entry.establishedLeague = club.name }
                }
            case .loanedIn:
                continue
            }
            updated[player.id] = entry == LoanOutEntry() ? nil : entry
        }
        return updated
    }

    /// 1 August of the season `day` is in: this year's from July, last year's before.
    static func seasonStart(of day: Day) -> Day {
        let (year, month, _) = parts(day)
        return Day(year: month >= 7 ? year : year - 1, month: 8, day: 1)!
    }

    private static func parts(_ day: Day) -> (Int, Int, Int) {
        let numbers = day.iso.split(separator: "-").compactMap { Int($0) }
        return (numbers[0], numbers[1], numbers[2])
    }

    /// Whether he is home-grown at the club: `rule.seasons` whole years there before `rule.beforeAge`, from FMRTE's
    /// join date (month/day/year) and his age today; unknown when the date is missing or does not read.
    public static func homeGrown(joined: String?, age: Int, asOf: Day, rule: HomeGrownRule) -> HomeGrownReading {
        let fields = (joined ?? "").trimmingCharacters(in: .whitespaces).split(separator: "/").map { Int($0) }
        guard fields.count == 3, let month = fields[0], let day = fields[1], let year = fields[2],
              let date = Day(year: year, month: month, day: day), date <= asOf else { return .unknown }
        var years = 0
        while date.adding(months: 12 * (years + 1)) <= asOf { years += 1 }
        let before = max(0, years - max(0, age - rule.beforeAge))
        return before >= rule.seasons ? .yes : .no(yearsBefore21: before)
    }
}
