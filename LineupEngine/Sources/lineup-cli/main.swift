import Foundation
import LineupEngine

// Reads the files named on the command line, runs the engine, prints the explained lineup or plan.
// Formatting lives in Report.swift; the engine does no file access.

let usage = """
usage: lineup-cli select --grids <fmrte config or grids snapshot> --tactic <tactic.json>
                         [--first-team <paste.tsv>] [--u21 <paste.tsv>] [--u18 <paste.tsv>]
                         [--importance high|medium|low|sharpness] [--own-club <name>]
                         [--profile fm27|four-tactic|carried-over|both]
       lineup-cli plan   --grids <fmrte config or grids snapshot> --tactic <tactic.json>
                         --fixtures <fixtures.json> --as-of <YYYY-MM-DD>
                         [--first-team <paste.tsv>] [--u21 <paste.tsv>] [--u18 <paste.tsv>] [--own-club <name>]
                         [--history <confirmed.json>] [--training <5 choices>] [--stability <0...1>]
                         [--saving <0...10>] [--horizon <n>] [--development <0...1>] [--profile fm27|four-tactic|carried-over]
                         [--fitness-readings <readings.json>]
       lineup-cli advise --grids <fmrte config or grids snapshot> --tactic <tactic.json> --as-of <YYYY-MM-DD>
                         [--first-team <paste.tsv>] [--u21 <paste.tsv>] [--u18 <paste.tsv>] [--own-club <name>]
                         [--history <confirmed.json>] [--fixtures <fixtures.json>] [--training <5 choices>]
                         [--profile fm27|four-tactic|carried-over] [--standings <standings.json>]
                         [--fitness-readings <readings.json>]
                         [--league-situation title-race|in-contention|mid-table|nothing-to-play-for]
                         [--league-table <paste.tsv> --league-format <promoted>,<play-offs>,<relegated>]
                         [--club-league <name>]
       lineup-cli scout  everything advise takes, and --candidates <paste.tsv>, which is required: a paste of players
                         from FMRTE's search grid, read with --grids as a first-team paste
       At least one of --first-team, --u21, --u18 is required.
       --profile picks the rating profile: fm27 (the standard: FM27 four-tactic tests; four-tactic names the same one),
       carried-over (carried over from FM26), or, for select only, both, which prints the standard lineup, then the
       carried-over one, compares them and adds "Ratings that move most".
       "Ratings that move most" is, for each of the club's own outfield players (not goalkeepers, not those on
       loan), his best full-fitness rating at a slot of the tactic he can play under each profile (from the first
       named to the second), the fifteen largest changes.

       select chooses the lineup for the next fixture.
       plan chooses the lineups for the next fixtures in date order, every one with the --tactic tactic, projecting
       fitness from the day the squads were exported (--as-of) and printing a table of who starts where. A player
       Player Removal advises to release, sell or terminate (as advise works it out) is given no development favour.
       advise prints the advisors' reports for the --tactic tactic as of --as-of: the first and second elevens, depth
       at each slot, who needs rest, who could retrain to cover thin slots, which focus and roles to set for each player
       in individual training, who to sell, loan out or release, and the
       loan review; with --fixtures, a suggested importance beside each fixture's own; then, for each squad given,
       the mentoring groups suggested and the players left without one.
       advise also prints a Scouting part after Depth: the needs of the squad that stays, with players on loan to the club
       and those Player Removal advises to move on counted as gone. The command line takes no marks to sell or loan out.
       advise also prints a Loans part after Player Removal: whom to loan out, to which tier of league and with what
       playing time, the loans running, and who is not considered. --club-league names the club's own league as FMRTE's
       league tab does (for example "Sky Bet League One"); the command line keeps no loan entries.
       scout prints only the heading advise prints (tactic, day, squads read and their warnings) and advise's Scouting
       part, then the players read from --candidates (those the owner already holds are left out) in groups: those
       who answer a need today, those who could answer one later, those who would start where there is no need, those
       who could pass a first choice where there is no need, and the rest, each with how he would stand today, his
       reach, cautions and other slots. With every pasted player
       already held it says so and exits with a failure. Wages and asking prices are in the candidates' paste's own currency and period.
       --standings is a JSON object from a player's key to {"standing": "teamLeader|highlyInfluential|influential|others",
       "socialGroup"?: "core|others|secondary:<name>"}: the hierarchy as the game's Dynamics screen shows it. Without it
       nobody stands above Others and no group is suggested. The command line takes no arrow readings: every arrow it
       shows is this tool's guess from the levels, and says so.
       --league-situation says where the club stands in the league, which sets how much each league match in --fixtures
       is worth to the suggested importance: title-race (title race or relegation fight), in-contention,
       mid-table or nothing-to-play-for. It is the choice by hand and wins over the table; without it, a league match
       the table speaks for takes the table's situation, and any other is in contention. It changes nothing else.
       --league-table is a paste of the league's standings from FMRTE, read with --grids (which must then carry the
       standings layout); --league-format says how many places are promoted, in the play-offs and relegated, for
       example 1,6,4. Give both or neither. With them advise prints a League part (where the club stands, in
       sentences) before the importances, and the table sets the situation of the next league fixtures it has matches
       left for, --as-of being the day it was pasted; a league match against a side the club is battling is worth more.
       --fixtures is a JSON array of {"id", "date", "opponent", "importance", "overrides"?: {"<slot>": "<player key>"},
       "rejected"?: ["<player key>"], "competition"?: "league|cup|minorCup|friendly",
       "opponentStrength"?: "muchStronger|stronger|similar|weaker|muchWeaker",
       "venue"?: "home|away"}. plan ignores competition, opponentStrength and venue; no command prints the game-plan
       advice, so venue is read only into the fixture. --history is a JSON array of confirmed lineups:
       {"fixture", "date", "starters": {"<slot>": "<player key>"}}. Dates are YYYY-MM-DD. A player's key is "fmrte:<Id>"
       when the paste has FMRTE's Id column, otherwise his name in lower case.
       --fitness-readings is a JSON object from a player's key to an array of his readings, each {"day", "jadedness",
       "condition", "sharpness", "isInjured", "includes": [<fixture id>], "currentAbility", "potentialAbility"} (includes is
       required, [] for none; the two abilities are optional and read as not known when left out). With it, plan
       and advise measure each player's jadedness trend from the readings and --history's lineups, as of --as-of, and use
       it; advise prints the trend in its Rest part. Without it the fixed figures are used and no trend is printed.
       --training gives what each condition band trains at, very poor to excellent, as none, half, normal or double with
       commas between (none,none,none,normal,double is the owner's table and the standard).
       Unless given, training is the owner's table, stability 0.5, saving players 1 (0 turns it off), horizon 5 and
       development 1 (how much of the favour to young players in lesser fixtures applies; 0 turns it off).
"""

enum Command: String { case select, plan, advise, scout }

/// The rating profiles `--profile` can name, by the ids `RatingProfile` gives them, in the order they print.
let profileChoices: [String: [String]] = [
    "fm27": ["fm27-four-tactic-tests"],
    "four-tactic": ["fm27-four-tactic-tests"],
    "carried-over": ["carried-over"],
    "both": ["fm27-four-tactic-tests", "carried-over"],
]

struct Options {
    var command: Command
    var grids: String?
    var tactic: String?
    var pastes: [(squad: Squad, path: String)] = []
    var importance = Importance.high
    var ownClub: String?
    var profileIDs = profileChoices["fm27"]!
    var fixtures: String?
    var history: String?
    var standings: String?
    var fitnessReadings: String?
    var candidates: String?
    var leagueSituation: LeagueSituation?
    var leagueTable: String?
    /// The club's own league as FMRTE's league tab names it, for the Loans part.
    var clubLeague: String?
    var leagueFormat: LeagueFormat?
    var asOf: Day?
    var settings = PlanSettings.standard
}

struct UsageError: Error { let reason: String }

func parse(_ arguments: [String]) throws -> Options {
    var args = arguments[...]
    let command: Command
    switch args.popFirst() {
    case "select": command = .select
    case "plan": command = .plan
    case "advise": command = .advise
    case "scout": command = .scout
    default: throw UsageError(reason: "the commands are 'select', 'plan', 'advise' and 'scout'")
    }
    var options = Options(command: command)
    let squads: [String: Squad] = ["--first-team": .firstTeam, "--u21": .u21, "--u18": .u18]
    let shared = ["--grids", "--tactic", "--own-club", "--profile"]
    let allowed = switch command {
    case .select: shared + ["--importance"]
    case .plan: shared + ["--fixtures", "--history", "--as-of", "--training", "--stability", "--saving", "--horizon", "--development", "--fitness-readings"]
    case .advise: shared + ["--fixtures", "--history", "--as-of", "--training", "--standings", "--league-situation", "--league-table", "--league-format", "--fitness-readings", "--club-league"]
    case .scout: shared + ["--fixtures", "--history", "--as-of", "--training", "--standings", "--league-situation", "--candidates"]
    }
    let name = command.rawValue
    while let flag = args.popFirst() {
        guard allowed.contains(flag) || squads[flag] != nil else { throw UsageError(reason: "unknown option \(flag) for \(name)") }
        guard let value = args.popFirst() else { throw UsageError(reason: "\(flag) needs a value") }
        func number(_ text: String) throws -> Double {
            guard let x = Double(text) else { throw UsageError(reason: "\(flag) needs a number, not '\(text)'") }
            return x
        }
        switch flag {
        case "--grids": options.grids = value
        case "--tactic": options.tactic = value
        case "--own-club": options.ownClub = value
        case "--importance":
            guard let importance = Importance(rawValue: value) else {
                throw UsageError(reason: "unknown importance '\(value)' (use high, medium, low or sharpness)")
            }
            options.importance = importance
        case "--profile":
            guard let ids = profileChoices[value], command == .select || ids.count == 1 else {
                throw UsageError(reason: "unknown profile '\(value)' (use fm27, four-tactic\(command == .select ? ", carried-over or both" : " or carried-over"))")
            }
            options.profileIDs = ids
        case "--fixtures": options.fixtures = value
        case "--history": options.history = value
        case "--standings": options.standings = value
        case "--fitness-readings": options.fitnessReadings = value
        case "--candidates": options.candidates = value
        case "--league-situation":
            switch value {
            case "title-race": options.leagueSituation = .titleRaceOrRelegationFight
            case "in-contention": options.leagueSituation = .inContention
            case "mid-table": options.leagueSituation = .midTable
            case "nothing-to-play-for": options.leagueSituation = .nothingToPlayFor
            default: throw UsageError(reason: "--league-situation is title-race, in-contention, mid-table or nothing-to-play-for, not '\(value)'")
            }
        case "--league-table": options.leagueTable = value
        case "--club-league": options.clubLeague = value
        case "--league-format":
            let numbers = value.split(separator: ",", omittingEmptySubsequences: false).map { Int($0) }
            guard numbers.count == 3, numbers.allSatisfy({ $0 != nil }) else {
                throw UsageError(reason: "--league-format needs three whole numbers, <promoted>,<play-offs>,<relegated>, not '\(value)'")
            }
            options.leagueFormat = LeagueFormat(promoted: numbers[0]!, playOffs: numbers[1]!, relegated: numbers[2]!)
        case "--as-of":
            guard let day = Day(iso: value) else { throw UsageError(reason: "--as-of needs a date in the form YYYY-MM-DD, not '\(value)'") }
            options.asOf = day
        case "--training":
            let choices = value.split(separator: ",").map { TrainingChoice(rawValue: String($0)) }
            guard choices.count == ConditionBand.allCases.count, choices.allSatisfy({ $0 != nil }) else {
                throw UsageError(reason: "--training needs five choices, very poor to excellent, each none, half, normal or "
                    + "double, with commas between, not '\(value)'")
            }
            options.settings.training = TrainingTable(Dictionary(uniqueKeysWithValues: zip(ConditionBand.allCases, choices.map { $0! })))
        case "--stability": options.settings.stability = try number(value)
        case "--saving": options.settings.savingPlayers = try number(value)
        case "--development": options.settings.development = try number(value)
        case "--horizon":
            guard let horizon = Int(value) else { throw UsageError(reason: "--horizon needs a whole number, not '\(value)'") }
            options.settings.horizon = horizon
        default: options.pastes.append((squads[flag]!, value))
        }
    }
    guard options.grids != nil else { throw UsageError(reason: "--grids is required") }
    guard options.tactic != nil else { throw UsageError(reason: "--tactic is required") }
    guard !options.pastes.isEmpty else { throw UsageError(reason: "give at least one of --first-team, --u21, --u18") }
    switch command {
    case .select: break
    case .plan:
        guard options.fixtures != nil else { throw UsageError(reason: "--fixtures is required") }
        guard options.asOf != nil else { throw UsageError(reason: "--as-of is required") }
    case .advise:
        guard options.asOf != nil else { throw UsageError(reason: "--as-of is required") }
        guard (options.leagueTable == nil) == (options.leagueFormat == nil) else {
            throw UsageError(reason: "--league-table and --league-format go together: give both or neither")
        }
    case .scout:
        guard options.asOf != nil else { throw UsageError(reason: "--as-of is required") }
        guard options.candidates != nil else { throw UsageError(reason: "--candidates is required") }
    }
    return options
}

func fail(_ message: String, showUsage: Bool = false) -> Never {
    FileHandle.standardError.write(Data((message + "\n" + (showUsage ? usage + "\n" : "")).utf8))
    exit(1)
}

func read(_ path: String) -> Data {
    guard let data = FileManager.default.contents(atPath: path) else { fail("cannot read \(path)", showUsage: true) }
    return data
}

func readText(_ path: String) -> String {
    guard let text = String(data: read(path), encoding: .utf8) else { fail("\(path) is not UTF-8 text", showUsage: true) }
    return text
}

/// Decodes a JSON file the user wrote; a bad file is a usage error that names the file and the field.
func decode<T: Decodable>(_ type: T.Type, _ data: Data, file path: String, what: String) -> T {
    do { return try JSONDecoder().decode(type, from: data) } catch {
        fail("The \(what) file \(path) is not valid: \(ErrorDescriptions.describe(error))", showUsage: true)
    }
}

/// One entry of the fixtures file. Every fixture is played with the `--tactic` tactic.
struct FixtureEntry: Decodable {
    let id: FixtureID
    let date: Day
    let opponent: String
    let importance: Importance
    let overrides: [SlotID: PlayerID]?
    let rejected: [PlayerID]?
    let competition: Competition?
    let opponentStrength: OpponentStrength?
    /// Read as text so a value that is not a venue can be reported with the fixture it is in.
    let venue: String?
}

/// The entries of the fixtures file at `path` as fixtures with `tactic`. A key the squads do not have is a mistake in
/// the file, not a player to leave out quietly.
func resolveFixtures(_ entries: [FixtureEntry], file path: String, tactic: Tactic, book: SquadBook) -> [Fixture] {
    let known = Set(book.allPlayers.map(\.id))
    for (index, entry) in entries.enumerated() {
        let named = (entry.overrides ?? [:]).sorted { $0.key.rawValue < $1.key.rawValue }
            .map { (field: "overrides.\($0.key.rawValue)", id: $0.value) }
            + (entry.rejected ?? []).map { (field: "rejected", id: $0) }
        if let unknown = named.first(where: { !known.contains($0.id) }) {
            fail("The fixtures file \(path) is not valid: fixture \(index + 1) (\(entry.id.raw)), field "
                 + "'\(unknown.field)', names '\(unknown.id.key)', who is not in the imported squads", showUsage: true)
        }
    }
    return entries.enumerated().map { index, entry in
        var venue: Venue?
        if let text = entry.venue {
            guard let known = Venue(rawValue: text) else {
                fail("The fixtures file \(path) is not valid: fixture \(index + 1) (\(entry.id.raw)), field 'venue', is "
                     + "'\(text)', which is not home or away", showUsage: true)
            }
            venue = known
        }
        return Fixture(id: entry.id, date: entry.date, opponent: entry.opponent, importance: entry.importance, tactic: tactic,
                       overrides: entry.overrides ?? [:], rejected: Set(entry.rejected ?? []),
                       competition: entry.competition, opponentStrength: entry.opponentStrength, venue: venue)
    }
}

let options: Options
do { options = try parse(Array(CommandLine.arguments.dropFirst())) } catch let error as UsageError {
    fail(error.reason, showUsage: true)
}

let grids = read(options.grids!)
let tacticData = read(options.tactic!)
let pastes = options.pastes.map { (squad: $0.squad, path: $0.path, text: readText($0.path)) }
let fixtureEntries = options.fixtures.map { path in decode([FixtureEntry].self, read(path), file: path, what: "fixtures") }
let history = options.history.map { path in decode([ConfirmedLineup].self, read(path), file: path, what: "history") } ?? []

let standings = options.standings.map { path in
    decode([String: PlayerDynamics].self, read(path), file: path, what: "standings")
}

let fitnessReadings = options.fitnessReadings.map { path in
    decode([String: [FitnessReading]].self, read(path), file: path, what: "fitness readings")
}

/// The trend the readings show as of `--as-of`, each player's squad being the one he is in now; nothing measured with no
/// readings, or when the fitness parameters are not valid (the plan or the advice reports those itself).
func measuredTrends(_ players: [Player], parameters: EngineParameters) -> FitnessTrends {
    guard let fitnessReadings, FitnessModel.problems(in: parameters).isEmpty else { return .none }
    return FitnessTrend.rates(
        readings: Dictionary(fitnessReadings.map { (PlayerID(key: $0.key), $0.value) }, uniquingKeysWith: { first, _ in first }),
        confirmed: history, squads: Dictionary(players.map { ($0.id, $0.squad) }, uniquingKeysWith: { first, _ in first }),
        asOf: options.asOf!, measureFrom: nil, parameters: parameters)
}

var output = ""
do {
    var book = SquadBook()
    var imports: [(squad: Squad, result: ImportResult)] = []
    var moves: [(name: String, from: Squad, to: Squad)] = []
    for paste in pastes {
        let result = try Importer.importPlayers(clipboard: paste.text, fmrteConfig: grids, squad: paste.squad)
        let squadBefore = Dictionary(book.allPlayers.map { ($0.id, $0.squad) }, uniquingKeysWith: { first, _ in first })
        let change = book.apply(result, to: paste.squad)
        for id in change.movedIn {
            let name = book.current[paste.squad]?.first { $0.id == id }?.name ?? id.key
            if let from = squadBefore[id] { moves.append((name, from, paste.squad)) }
        }
        imports.append((paste.squad, result))
    }
    let tactic: Tactic
    do { tactic = try JSONDecoder().decode(Tactic.self, from: tacticData) } catch {
        fail("The tactic file \(options.tactic!) is not valid: \(ErrorDescriptions.describe(error))")
    }
    let ownClub = book.ownClub(override: options.ownClub)
    let catalog = try RoleCatalog.fm27()
    let available = try RatingProfile.all()
    let profiles = options.profileIDs.map { id in
        guard let profile = available.first(where: { $0.id == id }) else { fail("no rating profile has the id \(id)") }
        return profile
    }
    let pointScale = try LineupSelector(catalog: catalog, profile: profiles[0], parameters: .fm27)
        .pointScale(tactic: tactic, players: book.allPlayers, ownClub: ownClub, depth: FitnessModel.scaleDepth(for: .fm27))
    let header = Report.Header(imports: imports, moves: moves, book: book, ownClub: ownClub, override: options.ownClub, tactic: tactic,
                               pointScale: pointScale)

    switch options.command {
    case .select:
        let request = SelectionRequest(tactic: tactic, players: book.allPlayers, ownClub: ownClub, importance: options.importance,
                                       isNextFixture: true, overrides: [:], rejected: [])
        let results = try profiles.map { profile in
            (profile: profile, lineup: try LineupSelector(catalog: catalog, profile: profile, parameters: .fm27).select(request))
        }
        let movers = results.count == 2
            ? try Report.ratingsThatMoveMost(from: results[0].profile, to: results[1].profile, tactic: tactic, players: book.allPlayers,
                                             ownClub: ownClub, catalog: catalog, parameters: .fm27)
            : nil
        output = Report.render(header, importance: options.importance, results: results, movers: movers, parameters: .fm27)

    case .plan:
        let fixtures = resolveFixtures(fixtureEntries ?? [], file: options.fixtures!, tactic: tactic, book: book)
        let profile = profiles[0]
        let parameters = EngineParameters.fm27
        // Whom Player Removal advises to move on, from the inputs `advise` uses, so neither development favour goes to
        // them. With Development at 0 no favour is given, so it is not worked out. Advice that cannot be worked out
        // leaves nobody out, and says why; the plan is made all the same.
        var leaving: Set<PlayerID> = []
        if options.settings.development > 0 {
            do {
                leaving = try Removal.report(
                    tactic: tactic, players: book.allPlayers, ownClub: ownClub, money: book.moneyStyle,
                    history: StartHistory(history), asOf: options.asOf!, retraining: [], catalog: catalog,
                    profile: profile, parameters: parameters).advisedToLeave
            } catch {
                FileHandle.standardError.write(Data(("Player Removal could not be worked out, so nobody is left out of the "
                    + "development favours: \(ErrorDescriptions.describe(error))\n").utf8))
            }
        }
        let trends = measuredTrends(book.allPlayers, parameters: parameters)
        let plan = try Planner(catalog: catalog, profile: profile, parameters: parameters).plan(PlanRequest(
            fixtures: fixtures, players: book.allPlayers, ownClub: ownClub, asOf: options.asOf!, confirmed: history,
            retraining: [], advisedToLeave: leaving, rates: trends.pairs, settings: options.settings))
        output = Report.render(header, plan: plan, fixtures: fixtures, history: history, asOf: options.asOf!,
                               profile: profile, parameters: parameters, settings: options.settings)

    case .advise, .scout:
        let fixtures = fixtureEntries.map { resolveFixtures($0, file: options.fixtures!, tactic: tactic, book: book) }
        let profile = profiles[0]
        let parameters = EngineParameters.fm27
        let players = book.allPlayers
        let advisors = try Advisors.report(AdvisorsRequest(
            primary: tactic, tactics: [tactic], players: players, ownClub: ownClub, history: StartHistory(history),
            asOf: options.asOf!, training: options.settings.training, accepted: [], rejected: [],
            trends: measuredTrends(players, parameters: parameters),
            loans: LoanOutInputs(entries: [:], leagues: try LoanLeagueCatalog.bundled(), clubLeague: options.clubLeague)),
            // Money is shown as the squads given wrote it; of several, the last one given decides the period.
            money: book.moneyStyle, catalog: catalog, profile: profile, parameters: parameters)
        // The squad that stays: the command line takes no marks, so only loans in and Player Removal's advice count.
        let going = Scouting.going(players: players, ownClub: ownClub, marks: [:],
                                   advisedToLeave: advisors.removal.advisedToLeave)
        let scouting = try Scouting.needs(tactic: tactic, players: players, ownClub: ownClub, going: going, retraining: [],
                                          catalog: catalog, profile: profile, parameters: parameters)
        if options.command == .advise {
            // The table, read with --grids, and what it makes of where the club stands.
            var league: LeagueContext?
            var leagueLines: [String] = []
            if let path = options.leagueTable, let format = options.leagueFormat {
                let table = try LeagueTableImporter.read(clipboard: readText(path), fmrteConfig: grids, ownClub: ownClub,
                                                         parameters: parameters)
                guard let ownClub else { throw LeagueTableError.noClubKnown }
                let reading = try League.read(table: table, format: format, club: ownClub, parameters: parameters)
                let leagueFixtures = (fixtures ?? []).filter { $0.competition == .league }.map { fixture in
                    (id: fixture.id, date: fixture.date, isConfirmed: history.contains { $0.fixture == fixture.id })
                }
                league = LeagueContext(reading: reading, speaksFor: League.spokenFor(
                    matchesLeft: reading.matchesLeft, pastedOn: options.asOf!, leagueFixtures: leagueFixtures))
                leagueLines = AdvisorText.standingLines(reading)
                if let bye = AdvisorText.byeLine(format) { leagueLines.insert(bye, at: 0) }
                if table.orderWorkedOut { leagueLines.append(AdvisorText.orderWorkedOutLine) }
                leagueLines += table.warnings.map { ErrorDescriptions.describe($0) }
                leagueLines.append(AdvisorText.leagueEvidenceNote(reading, rules: parameters.leagueStandingRules.value))
            }
            var suggestions: [(fixture: Fixture, suggestion: ImportanceSuggestion)]?
            if let fixtures {
                // The planner's tiers: injured players left out, as they cannot play.
                let tiers = try SquadTiers.compute(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                                                   profile: profile, parameters: parameters)
                suggestions = try fixtures.sorted { ($0.date, $0.id.raw) < ($1.date, $1.id.raw) }.map { fixture in
                    (fixture, try ImportanceAdvisor.suggest(for: fixture, among: fixtures, confirmed: history, players: players,
                                                            tiers: tiers, situation: options.leagueSituation,
                                                            league: league,
                                                            parameters: parameters))
                }
            }
            let dynamics = Dictionary(uniqueKeysWithValues: (standings ?? [:]).map { (PlayerID(key: $0.key), $0.value) })
            let names = Dictionary(players.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
            // A mentoring error for one squad stops that squad's advice only.
            let mentoring = imports.map { imported in
                let request = MentoringRequest(
                    squad: imported.squad, players: players, ownClub: ownClub, dynamics: dynamics, dynamicsUpdatedOn: nil,
                    groups: [], readings: [:], arrows: [], names: names, leaving: advisors.removal.advisedToLeave,
                    asOf: options.asOf!)
                return (squad: imported.squad, result: Result { try Mentoring.report(request, parameters: parameters) })
            }
            let individual = try IndividualTraining.report(
                tactic: tactic, players: players, ownClub: ownClub, elevens: advisors.elevens, accepted: [],
                catalog: catalog, training: try TrainingCatalog.fm27(), profile: profile, parameters: parameters)
            output = Report.render(header, advice: Report.Advice(
                asOf: options.asOf!, profile: profile, trainingTable: options.settings.training, history: history,
                elevens: advisors.elevens, depth: advisors.depth, rest: advisors.rest,
                trends: fitnessReadings == nil ? nil : advisors.trends, training: advisors.training,
                individual: individual, removal: advisors.removal, scouting: scouting, league: leagueLines, suggestions: suggestions, mentoring: mentoring),
                parameters: parameters)
        } else {
            // The paste is read as a first-team paste with the same grids; its players are judged, not added to the book.
            let paste = try Importer.importPlayers(clipboard: readText(options.candidates!), fmrteConfig: grids, squad: .firstTeam)
            let report = try Scouting.candidates(pasted: paste.players, held: players, ownClub: ownClub, tactic: tactic,
                                                 needs: scouting, catalog: catalog, profile: profile, parameters: parameters)
            output = Report.render(header, scouting: scouting, asOf: options.asOf!, profile: profile,
                                   training: options.settings.training, history: history, parameters: parameters)
            if report.candidates.isEmpty && !report.leftOut.isEmpty {
                // Nobody to judge: say so after the needs, each on its own line, and fail.
                print(output + ["", "=== Candidates ===", AdvisorText.playersRead(paste.players.count),
                                AdvisorText.everyPastedPlayerIsYours].joined(separator: "\n"))
                exit(1)
            }
            output += Report.candidates(report, read: paste.players.count, money: paste.money.byYear).joined(separator: "\n") + "\n"
        }
    }
} catch {
    // The library describes FMRTE's configuration without knowing where it was read from.
    let isConfigError = switch error as? ImportError {
    case .configUnreadable?, .noPlayerGrids?, .unknownWagePeriod?: true
    case .emptyClipboard?, .notAnFMRTEGrid?, .raggedRows?, .noGridFits?, .ambiguousGrid?, .missingColumns?,
         .invalidValue?, .unexpectedScale?, .duplicateID?, .mixedCurrency?, nil: false
    }
    fail(ErrorDescriptions.describe(error) + (isConfigError ? " (read from \(options.grids!))" : ""))
}
print(output, terminator: "")
