import Foundation
import Synchronization
import LineupEngine

/// An environment whose clipboard, FMRTE settings file and clock are set by code, for the sample data and the tests;
/// or, for the sample data in a window the owner clicks in, the Mac's own monotonic clock.
final class ScriptedInput: Sendable {
    enum Config: Sendable {
        case data(Data)
        /// Reads the file at the path the model asks for, or at `otherwise` when it asks for the usual place.
        case readFile(otherwise: String)
        case failure(any Error)
    }

    private struct State {
        var clipboard: String?
        var config: Config
        var uptime: TimeInterval = 0
        var tick: TimeInterval = 1
        var readings: [TimeInterval] = []
        var wallClock: Date?
    }

    let today: Day
    /// Whether the clock is the Mac's monotonic clock rather than `uptime`.
    let usesRealClock: Bool
    /// The scripted FMRTE the environment passes on; nil gives `NoFMRTE`.
    let fmrte: ScriptedFMRTE?
    private let state: Mutex<State>

    init(today: Day, clipboard: String? = nil, config: Config = .data(Data()), usesRealClock: Bool = false,
         fmrte: ScriptedFMRTE? = nil) {
        self.today = today
        self.usesRealClock = usesRealClock
        self.fmrte = fmrte
        self.state = Mutex(State(clipboard: clipboard, config: config))
    }

    var clipboard: String? {
        get { state.withLock { $0.clipboard } }
        set { state.withLock { $0.clipboard = newValue } }
    }

    var config: Config {
        get { state.withLock { $0.config } }
        set { state.withLock { $0.config = newValue } }
    }

    /// What the clock reads next.
    var uptime: TimeInterval {
        get { state.withLock { $0.uptime } }
        set { state.withLock { $0.uptime = newValue } }
    }

    /// How far the clock moves on after each reading: a second by default, so actions made one after another are
    /// never taken for a double-click; 0 to hold it where a test sets it.
    var tick: TimeInterval {
        get { state.withLock { $0.tick } }
        set { state.withLock { $0.tick = newValue } }
    }

    /// The clock's next readings, in order, taken before it reads `uptime` again: so a test can have an action start at
    /// one time and finish at a later one.
    var readings: [TimeInterval] {
        get { state.withLock { $0.readings } }
        set { state.withLock { $0.readings = newValue } }
    }

    /// The date and time a snapshot of an import is stamped with; nil for the Mac's own.
    var wallClock: Date? {
        get { state.withLock { $0.wallClock } }
        set { state.withLock { $0.wallClock = newValue } }
    }

    var environment: AppEnvironment {
        AppEnvironment(
            today: { [today] in today },
            clipboard: { self.clipboard },
            fmrteConfig: { path in
                switch self.config {
                case .data(let data): return data
                case .readFile(let otherwise): return try Data(contentsOf: URL(fileURLWithPath: path ?? otherwise))
                case .failure(let error): throw error
                }
            },
            fmrte: fmrte ?? NoFMRTE(),
            now: {
                if self.usesRealClock { return ProcessInfo.processInfo.systemUptime }
                return self.state.withLock { state in
                    if !state.readings.isEmpty { return state.readings.removeFirst() }
                    defer { state.uptime += state.tick }
                    return state.uptime
                }
            },
            clock: { self.wallClock ?? Date() })
    }
}

/// Why the sample data could not be built, in plain words.
public struct SampleDataError: Error, Equatable, CustomStringConvertible {
    public let description: String
}

public enum SampleData {
    /// The date the sample squads were exported, used as today and as the import date.
    static let date = Day(year: 2026, month: 11, day: 13)!
    /// The captures come from a team grid with no club column, so the club is named.
    static let clubName = "Oxford City"

    private struct SampleFixture: Decodable {
        let date: Day
        let opponent: String
        let importance: Importance
        let competition: Competition?
        let opponentStrength: OpponentStrength?
    }

    /// A model on a temporary directory, filled from the engine's captures under `repositoryRoot`: both squads, the
    /// sample 4-2-3-1 as the primary tactic, the five sample fixtures with their competitions and opponents' strengths,
    /// the sample history, and the first retraining the advisors recommend, accepted.
    @MainActor public static func model(repositoryRoot: URL) throws -> AppModel {
        try build(repositoryRoot: repositoryRoot).model
    }

    /// The sample model for a window the owner clicks in: as `model`, but on the Mac's monotonic clock, so a second
    /// click within the training actions' interval is ignored as in the real app. The pictures and the tests keep the
    /// scripted clock, which moves a second at each reading. It holds the sample candidates, so the Scouting screen has
    /// players to show before anything is pasted. Its FMRTE is the sample's scripted one, with FMRTE's settings file the
    /// sample's one file for every grid, so Refresh from FMRTE can be tried in the window without the real FMRTE or the
    /// real clipboard (design, section 6.7); it has a tab for each sample opponent but the fourth's, for the fetch of the
    /// next opponents.
    @MainActor public static func interactiveModel(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot, usesRealClock: true,
                              config: .data(try ScriptedFMRTE.sampleConfig(repositoryRoot: repositoryRoot)),
                              fmrte: ScriptedFMRTE(tabs: try ScriptedFMRTE.sampleTabsWithOpponents(repositoryRoot: repositoryRoot),
                                                   selected: 0)).model
        model.hold(try sampleCandidates(repositoryRoot: repositoryRoot))
        return model
    }

    /// The sample model after an import of text that is not FMRTE rows: the squads are unchanged and
    /// `lastImport` says why the import failed.
    @MainActor public static func modelWithFailedImport(repositoryRoot: URL) throws -> AppModel {
        let (model, input) = try build(repositoryRoot: repositoryRoot)
        input.clipboard = "Oxford City 2 Banbury United 1"
        model.importSquad(.firstTeam)
        return model
    }

    /// The sample model after the first team is imported again from the capture of the same squad taken with
    /// FMRTE's `Id` column, so `lastImport` reports a second import: each player now keyed by his FMRTE id.
    @MainActor public static func modelAfterImport(repositoryRoot: URL) throws -> AppModel {
        let (model, input) = try build(repositoryRoot: repositoryRoot)
        input.clipboard = String(decoding: try fixture("captures/first-team-with-id.tsv", under: repositoryRoot), as: UTF8.self)
        input.config = .data(try fixture("captures/first-team-with-id.grids.json", under: repositoryRoot))
        model.importSquad(.firstTeam)
        if case .failed(_, let reason)? = model.lastImport {
            throw SampleDataError(description: "The sample first-team-with-id.tsv could not be imported: \(reason)")
        }
        return model
    }

    /// The sample model while a Refresh from FMRTE is fetching the U21s: the button disabled and the progress line shown.
    @MainActor public static func modelDuringRefresh(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        model.refreshProgress = RefreshProgress(part: .u21, opponent: model.nextFixtureToCome?.opponent)
        return model
    }

    /// The sample model after a Refresh from FMRTE on the sample's FMRTE with no U18 squad on the club's tab and the
    /// next opponent's tabs closed: the first team, the U21s and the league table came in, the U18s and the opponent did
    /// not, and the league was found by searching.
    @MainActor public static func modelAfterRefreshWithFailures(repositoryRoot: URL) throws -> AppModel {
        var tabs = try ScriptedFMRTE.sampleTabs(repositoryRoot: repositoryRoot)
        for index in tabs.indices where tabs[index].name == clubName {
            tabs[index].squads.removeAll { $0.title == "\(clubName) U18" }
        }
        // Every club's tab but the owner's is the opponent's.
        tabs.removeAll { $0.name != clubName && $0.standings == nil }
        return try modelAfterRefresh(from: ScriptedFMRTE(tabs: tabs, selected: 0), repositoryRoot: repositoryRoot)
    }

    /// The sample model while a fetch of the next five opponents copies the second of them.
    @MainActor public static func modelDuringOpponentsFetch(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        let clubs = model.opponentsRequest(5, editing: nil).clubs
        guard clubs.count > 1 else {
            throw SampleDataError(description: "The sample has fewer than two opponents to come.")
        }
        model.opponentsProgress = RefreshProgress(part: .opponent, index: 2, count: clubs.count, opponent: clubs[1].club)
        return model
    }

    /// The sample model after a fetch of the next five opponents on the sample's FMRTE with a tab for each but the
    /// fourth's: four read, one not fetched. Fetched and applied as `fetchNextOpponents` does but with no await, so the
    /// pictures can draw it.
    @MainActor public static func modelAfterOpponentsFetch(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        let fmrte = ScriptedFMRTE(tabs: try ScriptedFMRTE.sampleTabsWithOpponents(repositoryRoot: repositoryRoot),
                                  selected: 0)
        let config = try ScriptedFMRTE.sampleConfig(repositoryRoot: repositoryRoot)
        let request = model.opponentsRequest(5, editing: nil)
        guard case .fetched(let copies) = RefreshFetcher.fetchOpponents(request.clubs, from: fmrte, progress: { _, _ in })
        else { throw SampleDataError(description: "The sample's FMRTE stopped the fetch of opponents.") }
        model.finishRefresh(model.applyOpponents(copies, request: request, config: config, editing: nil))
        return model
    }

    /// The sample model after a Refresh from FMRTE stopped for want of the Accessibility permission.
    @MainActor public static func modelWithoutAccessibility(repositoryRoot: URL) throws -> AppModel {
        let fmrte = ScriptedFMRTE(tabs: try ScriptedFMRTE.sampleTabs(repositoryRoot: repositoryRoot), selected: 0,
                                  readiness: .noPermission)
        return try modelAfterRefresh(from: fmrte, repositoryRoot: repositoryRoot)
    }

    /// The sample model after a run on `fmrte`, fetched and applied as `refreshFromFMRTE` does but with no await, so the
    /// pictures can draw it (no fixture open in the editor, FMRTE's settings file the sample's).
    @MainActor private static func modelAfterRefresh(from fmrte: ScriptedFMRTE, repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard let club = model.ownClub else {
            throw SampleDataError(description: "The sample's club is not known, so no refresh can be run.")
        }
        let config = try ScriptedFMRTE.sampleConfig(repositoryRoot: repositoryRoot)
        let request = model.refreshRequest(club: club, next: model.nextFixtureToCome, editing: nil, config: config)
        let fetch = RefreshFetcher.fetch(request, from: fmrte) { _ in }
        model.finishRefresh(model.refreshReport(of: fetch, request: request, config: config, editing: nil))
        return model
    }

    /// The sample model with its tactic saved without the in-possession striker, so the tactic has a problem:
    /// ten in-possession slots, and an out-of-possession striker nothing turns into.
    @MainActor public static func modelWithTacticProblem(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard var stored = model.tactics.first else {
            throw SampleDataError(description: "The sample model has no tactic.")
        }
        var draft = TacticDraft(stored.tactic)
        draft.toggle(.ST_C, in: .inPossession, catalog: model.catalog)
        stored.tactic = draft.tactic
        model.update(stored)
        return model
    }

    /// The sample model with an unsaved change to its tactic: the inside forward on the left made a winger.
    @MainActor public static func modelWithUnsavedTacticChange(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard let id = model.tactics.first?.id, var draft = model.draft(for: id) else {
            throw SampleDataError(description: "The sample model has no tactic.")
        }
        draft.setRole("Winger", at: .AM_L, in: .inPossession)
        model.setDraft(draft, for: id)
        return model
    }

    /// The sample model five days on, on 18 November, with a lineup confirmed for the first fixture (the starters of
    /// the last sample lineup) and none for the second, so one fixture before today is confirmed and one is not.
    @MainActor public static func modelWithPastFixtures(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard model.fixtures.count >= 2, let first = model.fixtures.first, var record = model.history.last else {
            throw SampleDataError(description: "The sample model has too few fixtures or no confirmed lineup.")
        }
        // The record holds the last sample lineup's starters, not the planned ones, so it is added to the history directly.
        record.lineup.fixture = first.id
        record.lineup.date = first.date
        model.history.append(record)
        model.save(.history)
        model.replan()
        var settings = model.settings
        settings.currentDate = Day(year: 2026, month: 11, day: 18)!
        model.update(settings)
        return model
    }

    /// The sample model with a lineup confirmed for the first fixture, as Match Selection's "Confirm this lineup"
    /// records it.
    @MainActor public static func modelAfterConfirmingFirst(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard let first = model.fixtures.first, model.canConfirm(first.id) else {
            throw SampleDataError(description: "The sample model's first fixture cannot be confirmed.")
        }
        model.confirm(first.id)
        return model
    }

    /// The sample model later in a season: seven more fixtures a week apart after the sample's five, and the first six
    /// confirmed in turn, so Match Selection's notes do not fit the window and the next match to play is the seventh.
    @MainActor public static func modelMidSeason(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard let last = model.fixtures.last else {
            throw SampleDataError(description: "The sample model has no fixtures.")
        }
        for (week, letter) in ["F", "G", "H", "I", "J", "K", "L"].enumerated() {
            model.addFixture(date: last.date.adding(days: 7 * (week + 1)), opponent: "Opponent \(letter)", importance: .medium)
        }
        for _ in 0..<6 {
            guard let next = model.fixtures.first(where: { model.canConfirm($0.id) }) else {
                throw SampleDataError(description: "The mid-season sample has no fixture that can be confirmed.")
            }
            model.confirm(next.id)
        }
        return model
    }

    /// The sample model with a season behind it: eight more fixtures, all confirmed, a week apart on either side of the
    /// first day Fixtures and Match Selection show (`earlierMatchesBefore`). Six are before it, so they are earlier
    /// matches and left off both screens, and two are inside the window. Each is confirmed with the starters of the
    /// last sample lineup, added to the history directly, since a match before the squad's import cannot be planned.
    @MainActor public static func modelWithEarlierSeason(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard let played = model.history.last else {
            throw SampleDataError(description: "The sample model has no confirmed lineup.")
        }
        let first = model.earlierMatchesBefore
        let days = [-42, -35, -28, -21, -14, -7, 7, 14]
        for (letter, offset) in zip(["M", "N", "O", "P", "Q", "R", "S", "T"], days) {
            let date = first.adding(days: offset)
            var record = played
            record.lineup.fixture = model.addFixture(date: date, opponent: "Opponent \(letter)", importance: .medium)
            record.lineup.date = date
            model.history.append(record)
        }
        model.save(.history)
        model.replan()
        return model
    }

    /// `modelWithEarlierSeason` in the summer: the fixtures still to play deleted, and today moved on 60 days to
    /// 12 January 2027, so the window starts on 14 November 2026 and every match saved is an earlier one.
    @MainActor public static func modelInTheSummer(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithEarlierSeason(repositoryRoot: repositoryRoot)
        let confirmed = Set(model.history.map(\.lineup.fixture))
        for fixture in model.fixtures where !confirmed.contains(fixture.id) {
            model.deleteFixture(fixture.id)
        }
        model.moveToday(by: 60)
        return model
    }

    /// The names of the three first-team players banned in `modelWithBans`.
    public static let bannedNames = ["Darnell Johnson", "Dejan Tetek", "Tyrone Marsh"]

    /// The sample model with Alfie Potter, 37, at jadedness 900, more than 200 over his limit, so the Squad screen's
    /// holiday note names him and his row carries the tag.
    @MainActor public static func modelWithAHoliday(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        edit(model) { player in
            if player.name == "Alfie Potter" { player.jadedness = 900 }
        }
        guard model.holidayNote != nil else {
            throw SampleDataError(description: "The sample model has no player the holiday note names.")
        }
        return model
    }

    /// The sample model with three of its first eleven banned, as after a match in which each took the booking that
    /// brings a ban. With `notForTheFirstMatch`, the owner has said the bans are not for the first fixture.
    @MainActor public static func modelWithBans(repositoryRoot: URL, notForTheFirstMatch: Bool = false) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        edit(model) { player in
            if bannedNames.contains(player.name) { player.isBanned = true }
        }
        guard model.players.filter(\.isBanned).count == bannedNames.count, let first = model.fixtures.first else {
            throw SampleDataError(description: "The sample model lacks a fixture or one of the players to ban.")
        }
        if notForTheFirstMatch { model.setBansApply(false, in: first.id) }
        return model
    }

    /// The sample model with the owner's choices in the first fixture: the best available U21 player fixed at AM C,
    /// the injured goalkeeper fixed in goal (the owner's choice over the injury), a player out on loan fixed at left
    /// back (an override the engine cannot use) and the striker left out.
    @MainActor public static func modelWithChoices(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        let away = model.players.first { player in
            if case .loanedOut = model.squad.book.loanStatus(of: player, override: model.settings.clubOverride) { true } else { false }
        }
        guard let first = model.fixtures.first,
              let youth = model.candidates(for: .AM_C, in: first.id).first(where: { $0.squad == .u21 && $0.unavailable == nil }),
              let injured = model.players.first(where: { $0.name == "Jonny Maxted" && $0.isInjured }),
              let away,
              let striker = model.players.first(where: { $0.name == "Tyrone Marsh" }) else {
            throw SampleDataError(description: "The sample model lacks a fixture, a U21 player, its injured goalkeeper, "
                                  + "a player out on loan or its striker.")
        }
        model.setOverride(youth.player, at: .AM_C, in: first.id)
        model.setOverride(injured.id, at: .GK, in: first.id)
        model.setOverride(away.id, at: .D_L, in: first.id)
        model.reject(striker.id, in: first.id)
        return model
    }

    /// The sample model with an unconfirmed fixture on 12 November, the day before the squads were imported: a
    /// missed fixture.
    @MainActor public static func modelWithMissedFixture(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        model.addFixture(date: Day(year: 2026, month: 11, day: 12)!, opponent: "Opponent Z", importance: .medium)
        return model
    }

    /// The sample model two days on, on 15 November, with both squads imported again that day and the first fixture,
    /// on 14 November, never confirmed: a missed fixture with the eleven last planned for it remembered.
    @MainActor public static func modelWithMissedEleven(repositoryRoot: URL) throws -> AppModel {
        let (model, input) = try build(repositoryRoot: repositoryRoot)
        model.moveToday(by: 2)
        for (squad, paste, grids) in samplePastes {
            input.clipboard = String(decoding: try fixture("captures/\(paste)", under: repositoryRoot), as: UTF8.self)
            input.config = .data(try fixture("captures/\(grids)", under: repositoryRoot))
            model.importSquad(squad)
            if case .failed(_, let reason)? = model.lastImport {
                throw SampleDataError(description: "The sample \(paste) could not be imported: \(reason)")
            }
        }
        model.dismissImport()
        return model
    }

    /// The missed-eleven model with a second fixture on 17 November, so the plan stops while the missed fixture's eleven
    /// can still be confirmed.
    @MainActor public static func modelWithMissedElevenWhileThePlanIsStopped(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithMissedEleven(repositoryRoot: repositoryRoot)
        model.addFixture(date: Day(year: 2026, month: 11, day: 17)!, opponent: "Opponent F", importance: .low)
        return model
    }

    /// The sample model with a second fixture on 17 November, so the plan stops: a club plays one match a day.
    @MainActor public static func modelWithTwoMatchesOnOneDay(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        model.addFixture(date: Day(year: 2026, month: 11, day: 17)!, opponent: "Opponent F", importance: .low)
        return model
    }

    /// The sample model with its second fixture, a league match against a weaker side, made high importance, so the
    /// medium importance the advice suggests for it differs from the owner's choice. In the sample as it is, every
    /// fixture's suggestion agrees with its importance.
    @MainActor public static func modelWithDifferingSuggestion(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard model.fixtures.count >= 2 else {
            throw SampleDataError(description: "The sample model has too few fixtures.")
        }
        var second = model.fixtures[1]
        second.importance = .high
        model.update(second)
        return model
    }

    /// The sample model and a draft of its second fixture, a league match, after its opponent's squad was pasted: the
    /// capture of the same first team taken with FMRTE's `Id` column, which the sample, keyed by name, does not take for
    /// its own players. The draft has a reading, the strength it set and the importance suggested with that strength.
    /// With `importance`, the draft is set to it before the paste.
    @MainActor public static func draftWithOpponentReading(repositoryRoot: URL, importance: Importance? = nil) throws
        -> (model: AppModel, draft: FixtureDraft) {
        let (model, draft) = try draftAfterPaste(repositoryRoot: repositoryRoot, paste: "first-team-with-id.tsv",
                                                 grids: "first-team-with-id.grids.json", importance: importance)
        guard draft.opponentReading != nil else {
            throw SampleDataError(description: "The sample opponent squad was not read: \(draft.pasteProblem ?? "no reason given")")
        }
        return (model, draft)
    }

    /// The sample model with its second fixture saved with a squad reading, and a new league fixture's draft against the
    /// same club, which carries that reading with the owner's side measured again.
    @MainActor public static func draftWithCarriedReading(repositoryRoot: URL) throws -> (model: AppModel, draft: FixtureDraft) {
        let (model, pasted) = try draftWithOpponentReading(repositoryRoot: repositoryRoot)
        guard model.save(pasted) != nil else {
            throw SampleDataError(description: "The sample fixture with a squad reading could not be saved.")
        }
        var draft = model.newFixtureDraft()
        draft.competition = .league
        model.carryEarlierReading(into: &draft)
        draft.opponent = pasted.opponent
        model.carryEarlierReading(into: &draft)
        guard draft.opponentReading?.ownDay != nil else {
            throw SampleDataError(description: "The sample reading was not carried: \(draft.pasteProblem ?? "no reason given")")
        }
        return (model, draft)
    }

    /// The sample model and a draft of its second fixture after the owner's own first team was pasted as the opponent's,
    /// which is refused: the draft says why and has no reading. With `importance`, the draft is set to it before the paste.
    @MainActor public static func draftWithRefusedPaste(repositoryRoot: URL, importance: Importance? = nil) throws
        -> (model: AppModel, draft: FixtureDraft) {
        let (model, draft) = try draftAfterPaste(repositoryRoot: repositoryRoot, paste: "first-team.tsv",
                                                 grids: "first-team.grids.json", importance: importance)
        guard draft.pasteProblem != nil else {
            throw SampleDataError(description: "Pasting the sample's own first team as the opponent's was not refused.")
        }
        return (model, draft)
    }

    /// The sample model and a draft of its second fixture after `paste`, with its grid layouts `grids`, was pasted as the
    /// opponent's squad, the draft set to `importance` first when one is given.
    @MainActor private static func draftAfterPaste(repositoryRoot: URL, paste: String, grids: String,
                                                   importance: Importance?) throws
        -> (model: AppModel, draft: FixtureDraft) {
        let (model, input) = try build(repositoryRoot: repositoryRoot)
        guard model.fixtures.count >= 2 else {
            throw SampleDataError(description: "The sample model has too few fixtures.")
        }
        input.clipboard = String(decoding: try fixture("captures/\(paste)", under: repositoryRoot), as: UTF8.self)
        input.config = .data(try fixture("captures/\(grids)", under: repositoryRoot))
        var draft = model.fixtureDraft(for: model.fixtures[1])
        if let importance { draft.importance = importance }
        model.pasteOpponentSquad(into: &draft)
        return (model, draft)
    }

    // MARK: League

    /// The sample model with the league table pasted, read through a scripted clipboard from the owner's capture of 24
    /// teams, and (with `format`) the format entered: 1 promoted, 6 in the play-offs, 4 relegated. Three league fixtures
    /// after today, against Buxton, Chester and "Buxton FC", the last of which is not a team in the table.
    @MainActor public static func modelWithLeague(repositoryRoot: URL, format: Bool = true) throws -> AppModel {
        let model = try buildWithLeague(repositoryRoot: repositoryRoot, format: format).model
        guard case .read = model.leagueReading else {
            if !format { return model }
            throw SampleDataError(description: "The sample league table was not read: \(model.leagueReading)")
        }
        return model
    }

    /// The league sample after a squad was pasted as the table and refused: the table held stays, and the screen says
    /// why the paste was refused.
    @MainActor public static func modelWithRefusedLeaguePaste(repositoryRoot: URL) throws -> AppModel {
        let (model, input) = try buildWithLeague(repositoryRoot: repositoryRoot)
        input.clipboard = String(decoding: try fixture("captures/first-team.tsv", under: repositoryRoot), as: UTF8.self)
        input.config = .data(try fixture("captures/first-team.grids.json", under: repositoryRoot))
        model.pasteLeagueTable()
        guard model.leaguePasteProblem != nil else {
            throw SampleDataError(description: "Pasting the sample's first team as the league table was not refused.")
        }
        return model
    }

    /// The league sample with its first two fixtures confirmed, the second a league match dated after the table was
    /// pasted, and five more league fixtures after them, so the table is out of date and does not reach every match.
    @MainActor public static func modelWithStaleLeague(repositoryRoot: URL) throws -> AppModel {
        let (model, _) = try buildWithLeague(repositoryRoot: repositoryRoot)
        for _ in 0..<2 {
            guard let next = model.fixtures.first(where: { model.canConfirm($0.id) }) else {
                throw SampleDataError(description: "The league sample has no fixture that can be confirmed.")
            }
            model.confirm(next.id)
        }
        guard let last = model.fixtures.last else {
            throw SampleDataError(description: "The league sample has no fixtures.")
        }
        for (week, letter) in ["Q", "R", "S", "T", "U"].enumerated() {
            let id = model.addFixture(date: last.date.adding(days: 7 * (week + 1)), opponent: "Opponent \(letter)",
                                      importance: .medium)
            guard var stored = model.fixtures.first(where: { $0.id == id }) else {
                throw SampleDataError(description: "The sample fixture against Opponent \(letter) was not saved.")
            }
            stored.competition = .league
            model.update(stored)
        }
        return model
    }

    /// The league sample with where the club stands chosen by hand as "Nothing to play for", which differs from the
    /// table's reading.
    @MainActor public static func modelWithLeagueChosenByHand(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithLeague(repositoryRoot: repositoryRoot)
        model.setLeagueSituation(.nothingToPlayFor)
        return model
    }

    /// The league sample and a draft of its league fixture against `opponent`: "Chester"; "Buxton FC", which is not a
    /// team in the table; or "Buxton", a side within the margin in a fixture the table speaks for.
    @MainActor public static func draftWithLeagueOpponent(repositoryRoot: URL, opponent wanted: String) throws
        -> (model: AppModel, draft: FixtureDraft) {
        let model = try modelWithLeague(repositoryRoot: repositoryRoot)
        guard let stored = model.fixtures.first(where: { $0.opponent == wanted }) else {
            throw SampleDataError(description: "The league sample has no fixture against \(wanted).")
        }
        return (model, model.fixtureDraft(for: stored))
    }

    /// `modelWithLeague` with its scripted input, so a variant can paste again.
    @MainActor private static func buildWithLeague(repositoryRoot: URL, format: Bool = true) throws -> (model: AppModel, input: ScriptedInput) {
        let (model, input) = try build(repositoryRoot: repositoryRoot)
        guard let last = model.fixtures.last else {
            throw SampleDataError(description: "The sample model has no fixtures.")
        }
        for (week, opponent) in ["Buxton", "Chester", "Buxton FC"].enumerated() {
            let id = model.addFixture(date: last.date.adding(days: 7 * (week + 1)), opponent: opponent, importance: .medium)
            guard var stored = model.fixtures.first(where: { $0.id == id }) else {
                throw SampleDataError(description: "The sample fixture against \(opponent) was not saved.")
            }
            stored.competition = .league
            model.update(stored)
        }
        input.clipboard = String(decoding: try fixture("captures/league-table.tsv", under: repositoryRoot), as: UTF8.self)
        input.config = .data(try fixture("captures/league-table.grids.json", under: repositoryRoot))
        model.pasteLeagueTable()
        if let problem = model.leaguePasteProblem {
            throw SampleDataError(description: "The sample league table could not be read: \(problem)")
        }
        if format { model.setLeagueFormatDraft(LeagueFormatDraft(promoted: 1, playOffs: 6, relegated: 4)) }
        return (model, input)
    }

    // MARK: Scouting

    /// The club the sample candidates are pasted from.
    public static let candidateClub = "Banbury United"

    /// The names the sample candidates are given in place of the U21s'. The sample holds the U21s, and a pasted player
    /// with a held player's name, age and potential ability is taken for him and left out.
    static let candidateNames = [
        "Brayden Daniel": "Kofi Mensah", "Max Treml": "Owen Pryce", "Tyrae Njogu": "Jaden Okafor",
        "Aydin Ulas": "Emre Kaya", "Kauan Bitencourt de Oliveira": "Lucas Ferreira da Silva",
    ]
    /// The sample candidate made good enough to start at once where the sample needs a better player.
    static let candidateWhoStartsName = "Kofi Mensah"
    /// The sample candidate given hidden attributes on the wrong side of their lines.
    static let candidateWithCautionsName = "Lucas Ferreira da Silva"
    /// The sample's own U21 pasted as he is, so the paste shows who was left out as already the club's.
    static let candidateAlreadyHeldName = "Caleb Moir"
    /// A second starter where the sample needs a better player: the first one's row at 27 and one point higher, so
    /// he rates higher today and has no reach, and the Today and Later orders put the two the other way round.
    static let candidateOlderStarterName = "Dan Whitfield"
    /// The sample candidate paid above anything his tier is paid in the sample squad, whose highest wage is £800 a
    /// week, so his closed row carries the wage caution.
    static let candidatePaidAboveTierName = "Owen Pryce"
    /// What he is paid a week.
    static let candidatePaidAboveTierWage = 1_500.0

    /// The sample model holding the sample candidates: the U21 capture's rows at another club, all but one under other
    /// names, read through the importer, with two edited so that one answers a better-player need today (every
    /// attribute but the hidden ones and his personality raised by two) and one has cautions (Injury Proneness 17 and
    /// Controversy 18), and a seventh, an older copy of the first, beside him. The one left under his own name is the
    /// sample's own U21 and is left out as already the club's. One, `candidatePaidAboveTierName`, is paid above
    /// anything his tier is paid, so his closed row alone carries the wage caution. The clipboard keeps what the
    /// sample's last import left on it.
    @MainActor public static func modelWithCandidates(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        model.hold(try sampleCandidates(repositoryRoot: repositoryRoot))
        guard case .ready(let report) = model.candidates(for: nil),
              let sheet = model.candidatesSheet(report, order: .today),
              sheet.groups.flatMap({ $0.rows + $0.moreRows }).filter({ $0.wageCaution != nil }).map(\.name)
                == [candidatePaidAboveTierName] else {
            throw SampleDataError(description: "The sample candidates do not have \(candidatePaidAboveTierName) alone "
                                  + "with a caution on his wage.")
        }
        return model
    }

    /// The sample model holding the sample candidates after the sample's own U21s were pasted, which is refused: every
    /// pasted player is already the club's. The candidates are still held.
    @MainActor public static func modelWithRefusedCandidates(repositoryRoot: URL) throws -> AppModel {
        let (model, input) = try build(repositoryRoot: repositoryRoot)
        model.hold(try sampleCandidates(repositoryRoot: repositoryRoot))
        input.clipboard = String(decoding: try fixture("captures/u21.tsv", under: repositoryRoot), as: UTF8.self)
        input.config = .data(try fixture("captures/u21.grids.json", under: repositoryRoot))
        model.pasteCandidates()
        guard model.scoutingPasteProblem != nil else {
            throw SampleDataError(description: "Pasting the sample's own U21s as candidates was not refused.")
        }
        return model
    }

    /// The sample model holding one crowded group: of the owner's captured search of 109 players, read with its own
    /// layouts and FMRTE set to wages by the month as it was that day, only the players of the largest group outside
    /// the rest for the primary tactic in the Today order (the earliest on a tie). So the Candidates tab shows a group's
    /// best five and the line the others are behind. It fails when that group has fewer than seven players, since the
    /// line is then not "more players".
    @MainActor public static func modelWithCrowdedGroup(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        let result: ImportResult
        do {
            guard var layouts = try JSONSerialization.jsonObject(
                with: try fixture("captures/scouting-search.grids.json", under: repositoryRoot)) as? [String: Any] else {
                throw SampleDataError(description: "The captured search's layouts are not a JSON object.")
            }
            layouts["Wages"] = "Monthly"
            let text = String(decoding: try fixture("captures/scouting-search.tsv", under: repositoryRoot), as: UTF8.self)
            result = try Importer.importPlayers(clipboard: text, fmrteConfig: try JSONSerialization.data(withJSONObject: layouts),
                                                squad: .firstTeam)
        } catch let error as SampleDataError {
            throw error
        } catch {
            throw SampleDataError(description: "The captured search could not be read: \(ErrorDescriptions.describe(error))")
        }
        model.hold(ScoutingPaste(players: result.players, money: result.money))
        guard case .ready(let report) = model.candidates(for: nil) else {
            throw SampleDataError(description: "The captured search could not be judged on the sample squad.")
        }
        var largest: CandidateGroup?
        for group in report.groups(orderedBy: .today) where group.part != .rest {
            if group.candidates.count > (largest?.candidates.count ?? 0) { largest = group }
        }
        guard let largest, largest.candidates.count >= 7 else {
            throw SampleDataError(description: "The captured search has no group of seven players or more on the sample squad.")
        }
        model.hold(ScoutingPaste(players: largest.candidates.map(\.player), money: result.money))
        return model
    }

    /// The sample model holding the sample candidates with two of them hidden: the first two as pasted who are not one
    /// of the two starters, whose group the Today and Later pictures turn round. So the Candidates tab shows the line
    /// the hidden players are behind, and the list when it is opened.
    @MainActor public static func modelWithHiddenCandidates(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithCandidates(repositoryRoot: repositoryRoot)
        guard case .ready(let report) = model.candidates(for: nil) else {
            throw SampleDataError(description: "The sample candidates could not be judged.")
        }
        let starters = [candidateWhoStartsName, candidateOlderStarterName]
        // The scripted clock moves a second at each reading, so neither is taken for a double click.
        for candidate in report.candidates.filter({ !starters.contains($0.player.name) }).prefix(2) {
            model.hideCandidate(candidate.id, for: nil)
        }
        guard model.scouting.hidden.count == 2 else {
            throw SampleDataError(description: "Two sample candidates were not hidden.")
        }
        return model
    }

    // MARK: Offers

    /// The first-team player the offers sample marks to sell with a value, an ask and a deal with Barnet.
    public static let offerSellerName = "Josh Ashby"
    /// The first-team player of 23 the offers sample marks to loan out, so his loan is for his development.
    public static let offerLoaneeName = "Ewan Clark"
    /// The first-team player the offers sample marks to sell with no value.
    public static let offerNoValueName = "Canice Carroll"
    /// The first-team player the measured sample records ten sale deals for, then takes his mark off.
    static let offerMeasuredName = "Dillon De Silva"
    /// The club of the sample's open deal.
    public static let offerDealClub = "Barnet"

    /// The sample model with three first-team players marked, as the owner marks them, and offers recorded through the
    /// model's own actions: Josh Ashby to sell, his value £40,000, the terms the screen suggests asked of clubs in general
    /// with no bid yet, and a deal with Barnet in which his proposal of £40,000 was refused and Barnet then bid £8,000
    /// now; Ewan Clark to loan out, his value £30,000; and Canice Carroll to sell, with no value. The scripted clock
    /// moves a second at each reading, so no recording is taken for a double click.
    @MainActor public static func modelWithOffers(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        try recordSampleOffers(in: model)
        return model
    }

    /// The offers sample with Canice Carroll, marked to sell with no value, out on loan at Wallingford Town, as an import
    /// of the changed squad would have him, so only sale terms can be worked out for him.
    @MainActor public static func modelWithOfferOutOnLoan(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithOffers(repositoryRoot: repositoryRoot)
        edit(model) { player in
            if player.name == offerNoValueName { player.loanedTo = "Wallingford Town" }
        }
        let id = try player(named: offerNoValueName, in: model)
        guard model.loanRefusal(for: id) == AdvisorText.outOnLoanAlready, model.marks[id] == .toSell else {
            throw SampleDataError(description: "The sample's \(offerNoValueName) is not out on loan and marked to sell.")
        }
        return model
    }

    /// The offers sample with ten sale deals recorded for Dillon De Silva, his value £10,000, before his mark was taken
    /// off: in five a club bid £2,200 now, and in five his proposal of £8,000 now was refused, each with a club of its
    /// own and ended. They stand under "Earlier offers" and give a line of 51% of value, which every sale's terms then
    /// use.
    @MainActor public static func modelWithMeasuredOffers(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        let measured = try player(named: offerMeasuredName, in: model)
        model.setMark(.toSell, for: measured)
        model.setOfferValue(text: "10000", for: measured)
        let clubs = ["Hendon", "Wealdstone", "Slough Town", "Hungerford Town", "Chesham United", "Bath City",
                     "Chippenham Town", "Dorking Wanderers", "Farnborough", "Hampton & Richmond Borough"]
        for (index, club) in clubs.enumerated() {
            let paid = index < 5
            let refusal = model.recordRound(for: measured, club: club, by: paid ? .club : .owner,
                                            terms: .sale(SaleTerms(now: paid ? 2_200 : 8_000, later: 0, nextFeePercent: 0)))
            guard refusal == nil, let deal = model.openDeal(for: measured, club: club) else {
                throw SampleDataError(description: "The sample deal with \(club) was not recorded: \(refusal ?? "ignored").")
            }
            if !paid { model.answer(.refused, deal: deal.id) }
            model.endDeal(deal.id)
        }
        model.setMark(nil, for: measured)
        guard model.offers.deals.count == clubs.count, model.offerMeasures.sale.line != nil else {
            throw SampleDataError(description: "The sample's ten sale deals give no line.")
        }
        try recordSampleOffers(in: model)
        return model
    }

    /// Marks the offers sample's three players and records what `modelWithOffers` says.
    @MainActor private static func recordSampleOffers(in model: AppModel) throws {
        let seller = try player(named: offerSellerName, in: model)
        let loanee = try player(named: offerLoaneeName, in: model)
        let noValue = try player(named: offerNoValueName, in: model)
        model.setMark(.toSell, for: seller)
        model.setMark(.toLoanOut, for: loanee)
        model.setMark(.toSell, for: noValue)
        model.setOfferValue(text: "40000", for: seller)
        model.setOfferValue(text: "30000", for: loanee)
        guard let general = model.offersSheet(clubs: [:]).toSell.first(where: { $0.id == seller })?.general?.terms else {
            throw SampleDataError(description: "The sample gives \(offerSellerName) no terms to ask.")
        }
        let asked = model.recordAsk(for: seller, terms: general)
        let proposed = model.recordRound(for: seller, club: offerDealClub, by: .owner,
                                         terms: .sale(SaleTerms(now: 40_000, later: 0, nextFeePercent: 20)))
        if let deal = model.openDeal(for: seller, club: offerDealClub) { model.answer(.refused, deal: deal.id) }
        let bid = model.recordRound(for: seller, club: offerDealClub, by: .club,
                                    terms: .sale(SaleTerms(now: 8_000, later: 0, nextFeePercent: 0)))
        guard asked == nil, proposed == nil, bid == nil, model.offers.asks.filter({ $0.player == seller }).count == 1,
              model.openDeal(for: seller, club: offerDealClub)?.rounds.map(\.by) == [.owner, .club] else {
            throw SampleDataError(description: "The sample's ask and deal for \(offerSellerName) were not recorded.")
        }
    }

    // MARK: Contracts

    /// Today in the game in the contracts sample: the last day of the 2027–28 season, so the contracts that end that
    /// day are in their last six months and those that end on 30 June 2029 in their last year.
    static let contractsDate = Day(year: 2028, month: 6, day: 30)!

    /// The player the contracts sample makes out of contract (second choice at right back, but for 2 December 2026, when he was first choice).
    public static let contractsOutOfContractName = "Iestyn Hughes"
    /// The player the contracts sample is not renewing, one the tool recommends (Sammy Henia-Kamau until a young player's reach stopped at a ceiling, Zack Clarke
    /// until the four-tactic profile became the standard rating, which stopped recommending him, Sammy Henia-Kamau again after it, and Laolu
    /// Omobolaji since a position rating costs what the lab measured, 2 December 2026, which stopped recommending Henia-Kamau). He is young, so
    /// his row carries the lines about his tier.
    public static let contractsDismissedName = "Laolu Omobolaji"
    /// The player the tool does not recommend renewing whom the contracts sample keeps with "Renew anyway" (Dejan Tetek
    /// until the role score's share fell to 0.05 and the lab's cells were set, 3 December 2026, since when the tool
    /// recommends him itself; Sammy Henia-Kamau since, who counts as cover and so carries the line about replacing him).
    public static let contractsWantedName = "Sammy Henia-Kamau"
    /// The first choice the contracts sample does not recommend renewing, for the decline his age is expected to bring:
    /// the first choice at central attacking midfield, 31 as captured, whom the tool stopped setting aside when the
    /// role score's share fell to 0.05 (3 December 2026: two seasons on he would rate 2.3% under the first eleven's
    /// average, inside the line). The sample makes him `contractsDecliningAge`, so the row that says to sign a
    /// replacement for a first choice before he goes still shows.
    public static let contractsDecliningName = "Ciaran O'Connor"
    static let contractsDecliningAge = 34
    /// The player out on loan whom the contracts sample keeps a recommended row for, as the capture had him until the
    /// four-tactic profile became the standard rating: his `contractsLoanedRaised` attributes are raised by `contractsLoanedRaise`
    /// (Pace alone until 2 December 2026, when the first eleven's average rose and Acceleration was added).
    public static let contractsLoanedName = "Darnell Johnson"
    static let contractsLoanedRaised: [Attribute] = [.pace, .acceleration]
    static let contractsLoanedRaise = 2
    /// The player the contracts sample types an agent's figure for, one the tool recommends.
    public static let contractsFigureName = "Evan Humphries"

    /// The contracts sample: the first team as the owner pasted it on 23 November 2026, with FMRTE's expiry-date column
    /// and FMRTE set to dollars a month, alone in a new model with the sample 4-2-3-1, imported with today in the game
    /// `contractsDate` (the paste's months left are as FMRTE wrote them some four months earlier; the list reads the
    /// end days). One player of the second eleven, `contractsOutOfContractName`, is made out of contract, as an
    /// import would have him; `contractsDismissedName` is not being renewed; `contractsWantedName`, whom the tool does
    /// not recommend, is renewed anyway; the club's three figures are typed
    /// (a wage budget of $1,560,000, wages spent of $1,416,000 and a highest wage of $108,000, each a year, which is
    /// $130,000, $118,000 and $9,000 a month); and an agent's figure of $114,000 a year, above the highest wage, is
    /// typed for `contractsFigureName`. The scripted clock moves a
    /// second at each reading, so no action is taken for a double click.
    @MainActor public static func modelWithContracts(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithContractsNoFigures(repositoryRoot: repositoryRoot)
        model.setWageLimit(.wageBudget, text: "1560000")
        model.setWageLimit(.wagesSpent, text: "1416000")
        model.setWageLimit(.highestWage, text: "108000")
        let figure = try player(named: contractsFigureName, in: model)
        model.setAgentFigure(text: "114000", for: figure)
        guard case .ready(let sheet) = model.contractsSheet,
              let row = sheet.rows.first(where: { $0.id == figure }), !row.verdictLines.isEmpty else {
            throw SampleDataError(description: "The contracts sample does not list \(contractsFigureName) with a verdict.")
        }
        return model
    }

    /// The contracts sample with nothing typed: no club figure and no agent's figure. One player is still out of
    /// contract, one still not being renewed and one still renewed anyway. Fails unless the list holds the player made
    /// out of contract, the player renewed anyway as wanted and the player for the agent's figure, the player set aside
    /// is the only one not being renewed, and someone is not recommended.
    @MainActor public static func modelWithContractsNoFigures(repositoryRoot: URL) throws -> AppModel {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("lineup-contracts-\(UUID().uuidString)")
        let input = ScriptedInput(today: contractsDate)
        let model = AppModel(store: Store(directory: directory), environment: input.environment)
        guard var layouts = try JSONSerialization.jsonObject(
            with: try fixture("captures/first-team-with-expiry.grids.json", under: repositoryRoot)) as? [String: Any] else {
            throw SampleDataError(description: "The first team's layouts with the expiry-date column are not a JSON object.")
        }
        layouts["Wages"] = "Monthly"
        input.clipboard = String(decoding: try fixture("captures/first-team-with-expiry.tsv", under: repositoryRoot),
                                 as: UTF8.self)
        input.config = .data(try JSONSerialization.data(withJSONObject: layouts))
        model.importSquad(.firstTeam)
        if case .failed(_, let reason)? = model.lastImport {
            throw SampleDataError(description: "The sample first-team-with-expiry.tsv could not be imported: \(reason)")
        }
        if model.ownClub == nil {
            var settings = model.settings
            settings.clubName = clubName
            model.update(settings)
        }
        let tactic: Tactic
        do {
            tactic = try JSONDecoder().decode(Tactic.self, from: try fixture("tactics/sample-4231.json", under: repositoryRoot))
        } catch let error as DecodingError {
            throw SampleDataError(description: "The sample tactic is not valid: \(ErrorDescriptions.describe(error))")
        }
        let tacticID = model.addTactic(named: tactic.name)
        model.update(StoredTactic(id: tacticID, tactic: tactic))

        edit(model) { player in
            if player.name == contractsLoanedName {
                for attribute in contractsLoanedRaised {
                    player.attributes[attribute] = min(20, (player.attributes[attribute] ?? 0) + contractsLoanedRaise)
                }
            }
            if player.name == contractsDecliningName { player.age = contractsDecliningAge }
            guard player.name == contractsOutOfContractName else { return }
            player.contractType = .outOfContract
            player.monthsLeft = nil
            player.contractEnds = nil
            player.wagePerWeek = 0
        }
        try addContractsGrowthReadings(to: model)
        model.dismissContract(try player(named: contractsDismissedName, in: model))
        model.renewAnyway(try player(named: contractsWantedName, in: model))

        guard case .ready(let sheet) = model.contractsSheet else {
            throw SampleDataError(description: "The contracts sample gives no list: \(model.contractsSheet)")
        }
        let listed = Dictionary(sheet.rows.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let outOfContract = try player(named: contractsOutOfContractName, in: model)
        let wanted = try player(named: contractsWantedName, in: model)
        let figure = try player(named: contractsFigureName, in: model)
        let dismissed = try player(named: contractsDismissedName, in: model)
        guard listed[outOfContract] != nil, listed[figure] != nil, listed[wanted]?.wantedLine != nil,
              sheet.dismissed.map(\.id) == [dismissed], !sheet.notRecommended.isEmpty else {
            throw SampleDataError(description: "The contracts sample's names no longer fit its list: listed "
                                  + "\(sheet.rows.map(\.name)), not recommended \(sheet.notRecommended.map(\.name)), "
                                  + "not being renewed \(sheet.dismissed.map(\.name))")
        }
        return model
    }

    /// The young player the contracts sample shows with a stalled growth: an earlier reading, 190 days before the
    /// import, holds the ability and potential he has now (he is within 2 points of the 85% cap). Samuel Onyekachukwu
    /// until the role score's share fell to 0.05 (3 December 2026), when the tool stopped recommending him and his row
    /// went behind the closed line; Josh Lewis, the first choice at left back, since.
    public static let contractsStalledName = "Josh Lewis"
    /// The young player the contracts sample shows growing: the same earlier reading holds an ability 4 points lower.
    public static let contractsGrowingName = "Jack Thompson"
    static let contractsGrowingBy = 4

    /// Adds to the contracts sample an earlier reading of `contractsStalledName` and `contractsGrowingName`, so the
    /// first reads as stalled and the second as growing; every other young player has the import's reading alone and
    /// reads as unknown. Fails unless both read so.
    @MainActor private static func addContractsGrowthReadings(to model: AppModel) throws {
        let today = model.settings.currentDate
        var readings = model.fitness.readings
        for (name, lower) in [(contractsStalledName, 0), (contractsGrowingName, contractsGrowingBy)] {
            guard let player = model.players.first(where: { $0.name == name }),
                  let last = readings[player.id]?.last, last.day == today else {
                throw SampleDataError(description: "The contracts sample has no reading of \(name) from its import.")
            }
            let earlier = FitnessReading(
                day: today.adding(days: -190), jadedness: last.jadedness, condition: last.condition,
                sharpness: last.sharpness, isInjured: last.isInjured, includes: [],
                currentAbility: player.currentAbility - lower, potentialAbility: player.potentialAbility)
            readings[player.id] = [earlier] + (readings[player.id] ?? [])
        }
        model.fitness.readings = readings
        model.save(.fitness)
        guard let stalled = model.players.first(where: { $0.name == contractsStalledName })?.id,
              let growing = model.players.first(where: { $0.name == contractsGrowingName })?.id,
              case .stalled? = model.growthContext.trends[stalled],
              case .growing? = model.growthContext.trends[growing] else {
            throw SampleDataError(description: "The contracts sample's readings do not show \(contractsStalledName) "
                                  + "stalled and \(contractsGrowingName) growing.")
        }
    }

    /// The key of the first-team player of this name in the sample.
    @MainActor private static func player(named name: String, in model: AppModel) throws -> PlayerID {
        guard let player = model.squad.book.current[.firstTeam]?.first(where: { $0.name == name }) else {
            throw SampleDataError(description: "The sample's first team has no \(name).")
        }
        return player.id
    }

    /// The attributes a sample's edit to a player's ability leaves as they are: the personality and hidden ones.
    private static let personalityAttributes: Set<Attribute> = [
        .consistency, .importantMatches, .injuryProneness, .controversy, .temperament, .professionalism, .ambition,
        .determination, .dirtiness, .versatility, .eccentricity, .adaptability, .loyalty, .pressure, .sportsmanship]

    /// The sample candidates, as a paste of them is held.
    static func sampleCandidates(repositoryRoot: URL) throws -> ScoutingPaste {
        var text = String(decoding: try fixture("captures/u21.tsv", under: repositoryRoot), as: UTF8.self)
            .replacingOccurrences(of: clubName, with: candidateClub)
        for (name, given) in candidateNames.sorted(by: { $0.key < $1.key }) {
            text = text.replacingOccurrences(of: "\"\(name)\"", with: "\"\(given)\"")
        }
        let result: ImportResult
        do {
            result = try Importer.importPlayers(clipboard: text, fmrteConfig: try fixture("captures/u21.grids.json", under: repositoryRoot),
                                                squad: .firstTeam)
        } catch {
            throw SampleDataError(description: "The sample candidates could not be read: \(ErrorDescriptions.describe(error))")
        }
        guard Set(result.players.map(\.name)) == Set(candidateNames.values).union([candidateAlreadyHeldName]) else {
            throw SampleDataError(description: "The sample candidates are not the U21s renamed.")
        }
        let untouched = personalityAttributes
        var players = result.players.map { player -> Player in
            var player = player
            switch player.name {
            case candidateWhoStartsName:
                for (attribute, value) in player.attributes where !untouched.contains(attribute) {
                    player.attributes[attribute] = min(20, value + 2)
                }
                // Room to grow: a young player's reach stops at a ceiling below his potential, and the sample's order
                // of the two starters needs his reach to be the higher.
                player.potentialAbility = max(player.potentialAbility, 160)
                // Where the sample needs a better player: at central attacking midfield, whose first choice is ageing,
                // where he is natural. (Right defensive midfield was the one weak slot from the four-tactic profile
                // until the role score's share fell to 0.05 on 3 December 2026; the sample has no weak slot since.)
                player.familiarity[.attackingMidCentral] = 20
            case candidateWithCautionsName:
                player.attributes[.injuryProneness] = 17
                player.attributes[.controversy] = 18
            case candidatePaidAboveTierName:
                player.wagePerWeek = candidatePaidAboveTierWage
            default: break
            }
            return player
        }
        guard let starter = players.first(where: { $0.name == candidateWhoStartsName }) else {
            throw SampleDataError(description: "The sample candidates have no \(candidateWhoStartsName).")
        }
        var older = starter
        older.name = candidateOlderStarterName
        older.id = PlayerID(key: PlayerID.normalise(candidateOlderStarterName))
        older.age = 27
        for (attribute, value) in older.attributes where !untouched.contains(attribute) {
            older.attributes[attribute] = min(20, value + 1)
        }
        players.append(older)
        return ScoutingPaste(players: players, money: result.money)
    }

    /// The first choice `modelWithInjuryProneFirstChoiceTired` makes prone to injury and tired.
    public static let injuryProneFirstChoiceName = "Tyrone Marsh"

    /// The sample model with its first-choice striker given Injury Proneness 15 and a condition of 55%, as an import
    /// would bring him: a day later, at the next match, he is still under the 75% floor of a player prone to injury,
    /// so the plan leaves him out with the engine's longest sentence about the floor, for Match Selection and Fixtures
    /// to show. Fails unless the next match leaves him out for that floor.
    @MainActor public static func modelWithInjuryProneFirstChoiceTired(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        edit(model) { player in
            guard player.name == injuryProneFirstChoiceName else { return }
            player.condition = 0.55
            player.attributes[.injuryProneness] = 15
        }
        guard case .planned(let lineup, _)? = model.nextToPlay?.body,
              let omission = lineup.omissions.first(where: { $0.name == injuryProneFirstChoiceName }),
              case .excluded(.belowConditionFloor(_, _, true)) = omission.cause else {
            throw SampleDataError(description: "The plan does not leave \(injuryProneFirstChoiceName) out of its next match "
                                  + "below the floor of a player prone to injury.")
        }
        return model
    }

    /// The U21 player `modelWithJadedPlayers` makes prone to injury and leaves short of his own, higher condition floor.
    public static let injuryProneTiredName = "Tyrae Njogu"

    /// The sample model with two first-team players' jadedness raised in its copy of the squads, so the rest advice has
    /// every level: Alfie Potter, whose limit is lowered for his age and Stamina, far enough over it for a holiday, and
    /// Ludwig Francillette over the standard limit for rest. Since the condition floor became 70% (3 December 2026)
    /// nobody in the captured squads is below it, so the U21 players, captured at 76 to 82%, are made 15 points more
    /// tired, and `injuryProneTiredName` is given Injury Proneness 15 at 72%: below the floor of a player prone to injury
    /// and above everyone else's.
    @MainActor public static func modelWithJadedPlayers(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        let raised = ["Alfie Potter": 520, "Ludwig Francillette": 460]
        guard Set(model.players.map(\.name)).isSuperset(of: Set(raised.keys).union([injuryProneTiredName])) else {
            throw SampleDataError(description: "The sample model lacks \(raised.keys.sorted().joined(separator: " or ")) or "
                                  + "\(injuryProneTiredName).")
        }
        edit(model) { player in
            if let jadedness = raised[player.name] { player.jadedness = jadedness }
            if player.name == injuryProneTiredName {
                player.condition = 0.72
                player.attributes[.injuryProneness] = 15
            } else if player.squad == .u21 {
                player.condition -= 0.15
            }
        }
        return model
    }

    /// The sample model with every player fresh and fully fit and no confirmed lineups, so nobody needs rest.
    @MainActor public static func modelWithNobodyNeedingRest(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        model.history = []
        model.save(.history)
        edit(model) { player in
            player.jadedness = 0
            player.condition = 1
        }
        return model
    }

    // MARK: Jadedness trends

    /// The sample model with six weeks of the engine's sample readings for the first team (the command line's,
    /// `plans/sample-fitness-readings.json`) and the confirmed lineups they go with, so the first team's drift, the
    /// club's gain and each regular's trend are measured: non-starters fall, and Dejan Tetek rises fast enough to be
    /// watched. The U21s keep the one reading their import took. Each player's latest reading is the paste.
    @MainActor public static func modelWithFallingTrends(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithSampleReadings(repositoryRoot: repositoryRoot)
        guard case .ready(let report) = model.adviceState else {
            throw SampleDataError(description: "The sample with readings has no advice: \(model.adviceState)")
        }
        guard let drift = report.trends.squadDrift[.firstTeam], drift.value < 0, report.trends.clubGain != nil,
              report.rest.contains(where: { $0.trend.seen != nil }) else {
            throw SampleDataError(description: "The sample readings measure no falling drift, club's gain or player's trend.")
        }
        return model
    }

    /// The falling sample with every first-team reading before the last lowered by 3 for each day before it, so a
    /// player who does not start rises and the Rest screen cautions that leaving him out cannot bring it down; and with
    /// Ludwig Francillette's jadedness raised to 460, his readings with it, so a player over the line is told that only
    /// lighter training will. Each player's latest reading is still the jadedness the squad holds for him.
    @MainActor public static func modelWithRisingTrends(repositoryRoot: URL) throws -> AppModel {
        let raisedName = "Ludwig Francillette", raisedTo = 460, risePerDay = 3
        let model = try modelWithSampleReadings(repositoryRoot: repositoryRoot) { readings in
            guard let last = readings.last else { return readings }
            return readings.map { reading in
                var reading = reading
                reading.jadedness -= risePerDay * reading.day.days(to: last.day)
                return reading
            }
        } edit: { player in
            if player.name == raisedName { player.jadedness = raisedTo }
        }
        guard case .ready(let report) = model.adviceState else {
            throw SampleDataError(description: "The rising sample has no advice: \(model.adviceState)")
        }
        guard let drift = report.trends.squadDrift[.firstTeam], drift.value * 7 > model.planParameters.jadednessTrendRules.value.steadyPerWeek,
              report.rest.contains(where: { $0.name == raisedName && $0.trend.restWillNotClear }) else {
            throw SampleDataError(description: "The rising sample measures no rising drift, or \(raisedName) is not told "
                                  + "that rest from matches will not bring him down.")
        }
        return model
    }

    /// The sample model with two readings of every player, five days apart, the later the one each import took: each
    /// listed player's trend is not measured yet, and no squad's drift or the club's gain is.
    @MainActor public static func modelBeforeTrends(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        // Players for Rest to list: the U21, captured at 76 to 82% condition, 15 points more tired and so below the
        // floor of 70% (they were below the old one of 85% as captured).
        edit(model) { player in
            if player.squad == .u21 { player.condition -= 0.15 }
        }
        let earlier = date.adding(days: -5)
        var fitness = model.fitness
        for player in model.squad.book.allPlayers {
            guard let last = fitness.readings[player.id]?.last, last.day == date else {
                throw SampleDataError(description: "The sample has no reading of \(player.name) from its import.")
            }
            // Ten higher five days before: still above the floor for anyone the import read above it.
            fitness.readings[player.id] = [
                FitnessReading(day: earlier, jadedness: last.jadedness + 10, condition: last.condition,
                               sharpness: last.sharpness, isInjured: last.isInjured, includes: []),
                last,
            ]
        }
        model.fitness = fitness
        model.save(.fitness)
        model.replan()
        guard case .ready(let report) = model.adviceState, !report.rest.isEmpty,
              report.trends.squadDrift.isEmpty, report.trends.clubGain == nil,
              report.rest.allSatisfy({ $0.trend.seen == nil && $0.trend.imports == 2 }) else {
            throw SampleDataError(description: "The sample before trends does not list players with two imports each and "
                                  + "nothing measured: \(model.adviceState)")
        }
        return model
    }

    /// The name of the player `modelWithPlayerRestedBeforeLine` rests before he passes the jaded line.
    public static let restedBeforeLineName = "Dejan Tetek"

    /// The falling sample with Dejan Tetek's jadedness raised to 100, his readings with it: at the start a match adds
    /// that his readings measure, starting the first fixture, a Low one, and the three after it would take him past 400
    /// for the fifth, a Medium fixture, which outweighs the first, and a match off in the first would not, so the plan
    /// rests him from the first with the planner's reason. Starting the first alone leaves him under 400 at every later
    /// fixture, so the saving rule breaks no risk rule and its cost does not take the place of this one.
    @MainActor public static func modelWithPlayerRestedBeforeLine(repositoryRoot: URL) throws -> AppModel {
        let raisedTo = 100
        let model = try modelWithSampleReadings(repositoryRoot: repositoryRoot, edit: { player in
            if player.name == restedBeforeLineName { player.jadedness = raisedTo }
        })
        guard case .planned(let lineup, _)? = model.nextToPlay?.body,
              let rested = lineup.omissions.first(where: { $0.name == restedBeforeLineName }),
              rested.reason.contains("Rested before he passes \(model.planParameters.jadedThreshold.value)") else {
            throw SampleDataError(description: "The plan does not rest \(restedBeforeLineName) from its next match before "
                                  + "he passes the line.")
        }
        return model
    }

    /// The sample model with the engine's sample readings of the first team and the confirmed lineups they were taken
    /// around (`plans/sample-history-with-readings.json`), each player's readings changed by `readings`, and each
    /// player changed by `edit` first, as an import of the changed squads would. A player whose jadedness `edit`
    /// changed has all his readings moved by the same amount, so his latest is still the jadedness the squad holds for
    /// him and his rates are unchanged. Throws when a latest reading is not from the sample's import day.
    @MainActor private static func modelWithSampleReadings(
        repositoryRoot: URL, readings change: ([FitnessReading]) -> [FitnessReading] = { $0 },
        edit changePlayer: ((inout Player) -> Void)? = nil
    ) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        let decoder = JSONDecoder()
        let sample: [String: [FitnessReading]]
        let lineups: [ConfirmedLineup]
        do {
            sample = try decoder.decode([String: [FitnessReading]].self,
                                        from: fixture("plans/sample-fitness-readings.json", under: repositoryRoot))
            lineups = try decoder.decode([ConfirmedLineup].self,
                                         from: fixture("plans/sample-history-with-readings.json", under: repositoryRoot))
        } catch let error as DecodingError {
            throw SampleDataError(description: "The sample readings are not valid: \(ErrorDescriptions.describe(error))")
        }
        guard let tacticName = model.history.first?.tacticName else {
            throw SampleDataError(description: "The sample model has no confirmed lineup.")
        }
        if let changePlayer { edit(model, changePlayer) }

        let names = Dictionary(model.players.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        model.history = lineups.map { lineup in
            ConfirmedRecord(lineup: lineup, names: names.filter { id, _ in lineup.starters.values.contains(id) },
                            tacticName: tacticName)
        }
        model.save(.history)

        var fitness = model.fitness
        let firstTeam = model.squad.book.current[.firstTeam] ?? []
        for player in firstTeam {
            guard let own = sample[player.id.key] else {
                throw SampleDataError(description: "The sample readings have none of \(player.name).")
            }
            let changed = change(own)
            guard let last = changed.last, last.day == date else {
                throw SampleDataError(description: "\(player.name)'s latest sample reading is not from the sample's import.")
            }
            let moved = player.jadedness - last.jadedness
            fitness.readings[player.id] = changed.map { reading in
                var reading = reading
                reading.jadedness += moved
                return reading
            }
        }
        model.fitness = fitness
        model.save(.fitness)
        model.replan()
        return model
    }

    /// The sample model before any retraining is accepted, so its recommendations show: the sample's accepted
    /// retraining fills the thin slot it was recommended for, which then gets no more recommendations.
    @MainActor public static func modelBeforeRetraining(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        for retraining in model.training.accepted {
            model.stopRetraining(TrainingState.choice(retraining))
        }
        return model
    }

    /// The sample with the individual training of its first three players set in the game as advised, so they are
    /// hidden on the Individual tab, and its fourth set with another focus that he has since moved on from, so his row
    /// says what has changed and he is listed under the focuses moved on from.
    @MainActor public static func modelWithIndividualTrainingSet(repositoryRoot: URL) throws -> AppModel {
        let model = try model(repositoryRoot: repositoryRoot)
        guard case .ready(let report) = model.individualTraining, report.advice.count > 4 else {
            throw SampleDataError(description: "The sample has no individual training advice to set.")
        }
        model.changeTraining(replanning: false) { state in
            for advice in report.advice.prefix(3) {
                state.individualSet[advice.player] = IndividualTrainingMark(
                    setting: advice.setting, squad: advice.squad, setOn: model.settings.currentDate, name: advice.name)
            }
            let changed = report.advice[3]
            var was = changed.setting
            was.focus = "Endurance"
            state.individualSet[changed.player] = IndividualTrainingMark(setting: was, squad: changed.squad)
            // The game said Endurance was making no difference to him, and the owner said so.
            state.individualFocusesMovedOn[changed.player] = [SpentFocus(focus: "Endurance", on: model.settings.currentDate)]
        }
        return model
    }

    /// The sample model with its accepted retraining six weeks under way, accepted on 2 October and read at an import
    /// every two weeks since, his familiarity rising a point each time (short of solid) and the squad's copy showing the
    /// latest; the second recommendation made before it was accepted, turned down; and a second retraining, of the
    /// player with the longest name, accepted, and another position of his turned down, before he left the squads.
    @MainActor public static func modelWithRetrainingUnderWay(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard let accepted = model.training.accepted.first,
              let start = model.training.observations[TrainingState.choice(accepted)]?.first?.familiarity else {
            throw SampleDataError(description: "The sample model has no accepted retraining with a first observation.")
        }
        let choice = TrainingState.choice(accepted)
        model.stopRetraining(choice)
        guard case .ready(let open) = model.adviceState, open.training.recommendations.count >= 2,
              open.training.recommendations[0].choice == choice else {
            throw SampleDataError(description: "The sample's advice does not recommend its retraining and another.")
        }
        model.reject(open.training.recommendations[1].choice)
        model.accept(choice)

        let leastFamiliarFirst = { (player: Player) in
            Position.allCases.sorted { (player.familiarity[$0] ?? 0, Position.allCases.firstIndex(of: $0) ?? 0)
                < (player.familiarity[$1] ?? 0, Position.allCases.firstIndex(of: $1) ?? 0) }
        }
        guard let leaver = model.players.filter({ $0.id != accepted.player }).max(by: { $0.name.count < $1.name.count }) else {
            throw SampleDataError(description: "The sample model has no second player to retrain.")
        }
        let positions = leastFamiliarFirst(leaver)
        model.accept(RetrainingChoice(player: leaver.id, position: positions[0]))
        model.reject(RetrainingChoice(player: leaver.id, position: positions[1]))

        let solid = model.planParameters.depthSolidFamiliarity.value
        let readings = (0..<4).map { step in
            FamiliarityObservation(day: date.adding(days: 14 * step - 42), familiarity: min(start + step, solid - 1))
        }
        model.changeTraining(replanning: false) { state in
            state.accepted = state.accepted.map { retraining in
                retraining.player == accepted.player
                    ? Retraining(player: retraining.player, position: retraining.position, acceptedOn: date.adding(days: -42))
                    : retraining
            }
            state.observations[choice] = readings
        }
        for squad in Squad.allCases {
            guard var players = model.squad.book.current[squad] else { continue }
            players.removeAll { $0.id == leaver.id }
            for index in players.indices where players[index].id == accepted.player {
                players[index].familiarity[accepted.position] = readings.last?.familiarity
            }
            _ = model.squad.book.apply(ImportResult(grid: "sample", players: players, warnings: [],
                                                    money: model.squad.book.money ?? .weeklyPounds), to: squad)
        }
        model.save(.squad)
        model.replan()
        return model
    }

    /// The sample model with its accepted retraining twenty-one weeks under way and two points gained, well behind its
    /// estimate, with the squad's copy showing the latest; and a second player learning right back, where cover is
    /// not thin, so no slot needs him to.
    @MainActor public static func modelWithRetrainingBehind(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard let accepted = model.training.accepted.first,
              let start = model.training.observations[TrainingState.choice(accepted)]?.first?.familiarity else {
            throw SampleDataError(description: "The sample model has no accepted retraining with a first observation.")
        }
        guard let spare = model.players.first(where: {
            $0.squad == .firstTeam && $0.id != accepted.player && ($0.familiarity[.defenderRight] ?? 20) < 10
                && LoanStatus.of($0, ownClub: model.ownClub) == .own
        }) else {
            throw SampleDataError(description: "The sample model has no second player to learn right back.")
        }
        model.accept(RetrainingChoice(player: spare.id, position: .defenderRight))

        let readings = [(-147, 0), (-98, 1), (-49, 1), (0, 2)].map { days, gained in
            FamiliarityObservation(day: date.adding(days: days), familiarity: start + gained)
        }
        model.changeTraining(replanning: false) { state in
            state.accepted = state.accepted.map { retraining in
                retraining.player == accepted.player
                    ? Retraining(player: retraining.player, position: retraining.position, acceptedOn: date.adding(days: -147))
                    : retraining
            }
            state.observations[TrainingState.choice(accepted)] = readings
        }
        for squad in Squad.allCases {
            guard var players = model.squad.book.current[squad] else { continue }
            for index in players.indices where players[index].id == accepted.player {
                players[index].familiarity[accepted.position] = readings.last?.familiarity
            }
            _ = model.squad.book.apply(ImportResult(grid: "sample", players: players, warnings: [],
                                                    money: model.squad.book.money ?? .weeklyPounds), to: squad)
        }
        model.save(.squad)
        model.replan()
        return model
    }

    /// The sample model with nothing for the Training screen to list: its retraining stopped, and every player natural
    /// in every position, so no slot is thin.
    @MainActor public static func modelWithNothingToRetrain(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        for retraining in model.training.accepted {
            model.stopRetraining(TrainingState.choice(retraining))
        }
        edit(model) { player in
            for position in Position.allCases { player.familiarity[position] = 20 }
        }
        return model
    }

    /// The player `modelWithLoanee` puts on loan here: the longest name in the sample.
    public static let loaneeName = "Kauan Bitencourt de Oliveira"

    /// The sample model with one U21 player given a parent club in its copy of the squads, so the engine reads him as on
    /// loan to the club and the Player Removal screen reviews his loan.
    @MainActor public static func modelWithLoanee(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        guard model.players.contains(where: { $0.name == loaneeName }) else {
            throw SampleDataError(description: "The sample model lacks \(loaneeName).")
        }
        edit(model) { player in
            if player.name == loaneeName { player.club = "Banbury United" }
        }
        return model
    }

    /// The U21 player `modelWithYoungPlayers` makes a 16-year-old on a youth contract worth developing.
    static let youngToDevelopName = "Brayden Daniel"
    /// The U21 player `modelWithYoungPlayers` makes a 16-year-old on a youth contract nearly up, markedly below the
    /// squad.
    static let youngToReleaseName = "Kauan Bitencourt de Oliveira"
    /// The U21 player of 19 `modelWithYoungPlayers` gives two years left on his contract and a potential worth
    /// developing.
    static let youngToLoanName = "Tyrae Njogu"

    /// The sample model with three U21 players changed in its copy of the squads, as an import of the changed squads
    /// would change them, and four more matches confirmed before the import, so each young player's starts are counted:
    /// a 16-year-old on a youth contract worth developing (his potential raised from 70 to 80), kept to develop; a 16-year-old on a youth contract with 8
    /// months left and no asking price, markedly below the squad (ability 20, potential 30, and every attribute but his
    /// personality halved), released, where a full-time contract would be terminated; and a
    /// 19-year-old with two years left who has not started, loaned for matches: his potential is raised from 48 to 95 (it was 85 before a young player's reach stopped at a ceiling below his potential),
    /// so his reach could pass the first choice at his best slot, since a player whose reach is markedly lower than the
    /// squad's is not worth developing. The first team's first choices are kept to play.
    @MainActor public static func modelWithYoungPlayers(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        let changed = [youngToDevelopName, youngToReleaseName, youngToLoanName]
        guard Set(model.players.map(\.name)).isSuperset(of: changed), model.history.count == 2 else {
            throw SampleDataError(description: "The sample model lacks \(changed.joined(separator: ", ")) or its two "
                                  + "confirmed lineups.")
        }
        // The sample's two lineups again, alternately, three and four days apart before them: six confirmed in all.
        let earlier = [Day(year: 2026, month: 10, day: 24)!, Day(year: 2026, month: 10, day: 27)!,
                       Day(year: 2026, month: 10, day: 31)!, Day(year: 2026, month: 11, day: 3)!]
        let copies = earlier.enumerated().map { index, day in
            var record = model.history[index % 2]
            record.lineup.fixture = FixtureID("\(day.iso)-played")
            record.lineup.date = day
            return record
        }
        model.history = copies + model.history
        model.save(.history)
        let today = model.settings.currentDate
        edit(model) { player in
            switch player.name {
            case youngToDevelopName:
                player.age = 16
                player.contractType = .youth
                player.monthsLeft = 24
                // 70 as captured, which made him worth developing until a rating was fitted to ability again on
                // 3 December 2026 (`ratingAbilityOffset` 90): his reach then fell a quarter of a point short of the
                // first choice's rating, and he was watched as cover at best.
                player.potentialAbility = 80
            case youngToReleaseName:
                player.age = 16
                player.contractType = .youth
                player.monthsLeft = 8
                player.askingPrice = nil
                player.currentAbility = 20
                player.potentialAbility = 30
                for attribute in Attribute.allCases where ![.professionalism, .ambition, .determination].contains(attribute) {
                    if let value = player.attributes[attribute] { player.attributes[attribute] = max(1, value / 2) }
                }
            case youngToLoanName:
                player.monthsLeft = 24
                player.potentialAbility = 95
            case youngStalledName:
                player.potentialAbility = 36
            default: break
            }
            // The first team as pasted with FMRTE's expiry-date column, each contract ending half a month past his
            // months left; the U21s as pasted without it, so Player Removal shows a day for some and months for others.
            if player.squad == .firstTeam, let months = player.monthsLeft {
                player.contractEnds = today.adding(days: months * 30 + 15)
            }
        }
        // One more young player whose growth has stopped, as his readings show: Caleb Moir (19, ability 25, potential
        // lowered from 41 to 36) sits within 2 points of 70% of his potential, and a reading from six months and a week
        // before the import shows the same. And the club's training facilities typed, so the others' ceilings are read
        // at 14.
        guard let id = model.players.first(where: { $0.name == youngStalledName })?.id else {
            throw SampleDataError(description: "The sample has no \(youngStalledName).")
        }
        guard let current = model.players.first(where: { $0.id == id }),
              var readings = model.fitness.readings[id], let last = readings.last, last.day == today else {
            throw SampleDataError(description: "The sample has no reading of \(youngStalledName) from its import.")
        }
        // The import's reading holds the potential he had; both now hold the one he has.
        let reading = { (day: Day) in
            FitnessReading(day: day, jadedness: last.jadedness, condition: last.condition, sharpness: last.sharpness,
                           isInjured: last.isInjured, includes: [], currentAbility: current.currentAbility,
                           potentialAbility: current.potentialAbility)
        }
        readings = [reading(today.adding(days: -190)), reading(today)]
        model.fitness.readings[id] = readings
        model.save(.fitness)
        model.setTrainingFacilities(String(youngTrainingFacilities))
        guard case .stalled? = model.growthContext.trends[id] else {
            throw SampleDataError(description: "The sample's readings do not show \(youngStalledName) stalled.")
        }
        return model
    }

    /// The sample young player whose readings show his growth stopped (`modelWithYoungPlayers`).
    static let youngStalledName = "Caleb Moir"
    /// The training facilities typed in that sample.
    static let youngTrainingFacilities = 14

    /// The sample model with the first team's hierarchy entered, as the owner enters it: the three oldest first-team
    /// players of the club's own raised, the oldest to Team Leader, the next to Highly Influential and the third to
    /// Influential, all three in the core social group, and the two youngest in secondary group A; nobody else has an
    /// entry. The U21s have none, so their advice asks for their hierarchy.
    @MainActor public static func modelWithHierarchy(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        try enterHierarchy(in: model)
        return model
    }

    /// The hierarchy sample with the hierarchy entered five weeks before the game's current date, so it is stale.
    @MainActor public static func modelWithStaleHierarchy(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        model.moveToday(by: -35)
        try enterHierarchy(in: model)
        model.moveToday(by: 35)
        return model
    }

    /// Enters the first team's hierarchy as `modelWithHierarchy` describes, dated the game's current date.
    @MainActor private static func enterHierarchy(in model: AppModel) throws {
        let own = (model.squad.book.current[.firstTeam] ?? []).filter { LoanStatus.of($0, ownClub: model.ownClub) == .own }
        let oldest = own.sorted { ($1.age, $0.name) < ($0.age, $1.name) }
        let youngest = own.sorted { ($0.age, $0.name) < ($1.age, $1.name) }
        guard own.count >= 5 else {
            throw SampleDataError(description: "The sample first team has too few players of the club's own.")
        }
        var entries: [PlayerID: PlayerDynamics] = [:]
        for (player, standing) in zip(oldest, [Standing.teamLeader, .highlyInfluential, .influential]) {
            entries[player.id] = PlayerDynamics(standing: standing, socialGroup: .core)
        }
        for player in youngest.prefix(2) {
            entries[player.id] = PlayerDynamics(standing: .others, socialGroup: .secondary("A"))
        }
        model.setDynamics(entries, for: .firstTeam)
    }

    /// The hierarchy sample with the advice's first suggested first-team group recorded five weeks before the game's
    /// current date, and an import today in which the player its first arrow points to has risen one in
    /// Professionalism.
    @MainActor public static func modelWithMentoringGroup(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithHierarchy(repositoryRoot: repositoryRoot)
        try recordGroupWithARise(in: model)
        return model
    }

    /// As `modelWithMentoringGroup`, with the group's Team Leader given, before the group was recorded, an Ambition one
    /// below that of the first junior his arrow points to (counting no higher than where Ambition stops counting), so
    /// his guessed arrow into that junior is harmful. His Ambition is the same at both readings, so the group is not
    /// doing harm.
    @MainActor public static func modelWithMentoringWarning(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithHierarchy(repositoryRoot: repositoryRoot)
        let group = try firstSuggestion(model)
        let ceiling = model.planParameters.mentoringCeilings.value[.ambition] ?? 20
        let players = model.squad.book.current[.firstTeam] ?? []
        let levels = model.mentoring.dynamics(for: .firstTeam)
        guard let arrow = group.arrows.first(where: { levels[$0.arrow.from]?.standing == .teamLeader })?.arrow,
              let junior = players.first(where: { $0.id == arrow.to })?.attributes[.ambition].map({ min($0, ceiling) }),
              junior > 1 else {
            throw SampleDataError(description: "The sample's first suggested group has no arrow from its Team Leader into "
                                  + "a junior with an Ambition above 1.")
        }
        edit(model) { player in
            if player.id == arrow.from { player.attributes[.ambition] = junior - 1 }
        }
        try recordGroupWithARise(in: model, group: group)
        return model
    }

    /// The hierarchy sample with the advice's first suggested first-team group recorded fourteen weeks before the game's
    /// current date, its members' readings then and today the same, so it has stopped working.
    @MainActor public static func modelWithStoppedGroup(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithHierarchy(repositoryRoot: repositoryRoot)
        record(try firstSuggestion(model), in: model, weeksAgo: 14)
        return model
    }

    /// The hierarchy sample with the advice's first suggested first-team group recorded five weeks before the game's
    /// current date, an import today in which the player its first arrow points to has fallen one in Professionalism,
    /// and the group ended today, as End group does. It was doing harm when it ended, so the same three are not
    /// suggested again, and the suggestion that puts him with another of them says what fell.
    @MainActor public static func modelWithEndedGroup(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithHierarchy(repositoryRoot: repositoryRoot)
        let group = try firstSuggestion(model)
        let ceiling = model.planParameters.mentoringCeilings.value[.professionalism] ?? 20
        guard let mentee = group.arrows.first?.arrow.to,
              let value = (model.squad.book.current[.firstTeam] ?? []).first(where: { $0.id == mentee })?
                .attributes[.professionalism], value > 1, value <= ceiling else {
            throw SampleDataError(description: "The sample's first suggested group has no member who can fall in Professionalism.")
        }
        record(group, in: model, weeksAgo: 5)
        edit(model) { if $0.id == mentee { $0.attributes[.professionalism] = value - 1 } }
        model.recordPersonality(after: .firstTeam, on: model.settings.currentDate)
        let today = model.settings.currentDate
        model.changeMentoring { state in
            for index in state.groups.indices where state.groups[index].isLive { state.groups[index].endedOn = today }
        }
        let fell = { (caution: MemberCaution) in if case .fell(mentee, _, _) = caution { true } else { false } }
        guard case .ready(let report) = model.mentoringAdvice(for: .firstTeam),
              !report.suggestions.contains(where: { $0.id == group.id }),
              report.suggestions.contains(where: { $0.cautions.contains(where: fell) }) else {
            throw SampleDataError(description: "The sample's ended group is suggested again, or no suggestion says who fell in it.")
        }
        return model
    }

    /// The hierarchy sample with the six arrows of the advice's first suggested first-team group read today, each at
    /// the strength the tool guessed, as the owner records them in the arrows sheet, so that group rests on readings;
    /// the other suggestions still rest on guesses.
    @MainActor public static func modelWithArrowsRead(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithHierarchy(repositoryRoot: repositoryRoot)
        let group = try firstSuggestion(model)
        var draft = model.arrowsDraft(for: .firstTeam, members: group.members.map(\.player))
        for pair in draft.pairs {
            draft.strengths[pair] = group.arrows.first { $0.arrow.from == pair.from && $0.arrow.to == pair.to }?
                .arrow.strength ?? ArrowStrength.none
        }
        try saveArrows(draft, in: model)
        return model
    }

    /// The warning sample with its Team Leader's harmful arrow, in Ambition, read today as Significant in the arrows
    /// sheet; the group's other arrows are still guesses. His Ambition is the same at both readings, so the group is
    /// not doing harm.
    @MainActor public static func modelWithHarmfulArrow(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithMentoringWarning(repositoryRoot: repositoryRoot)
        guard case .ready(let report) = model.mentoringAdvice(for: .firstTeam), let review = report.groups.first,
              let (from, to) = review.warnings.lazy.compactMap({ warning -> (PlayerID, PlayerID)? in
                  guard case .harmfulArrow(let from, let to, _, _, .ambition, _, _) = warning else { return nil }
                  return (from, to)
              }).first else {
            throw SampleDataError(description: "The warning sample's group has no harmful arrow in Ambition.")
        }
        var draft = model.arrowsDraft(for: .firstTeam, members: review.group.current.map(\.player))
        draft.strengths[ArrowsDraft.Pair(from: from, to: to)] = .significant
        try saveArrows(draft, in: model)
        return model
    }

    /// The group sample with its group's six arrows read today as None in the arrows sheet, so it shows no influence.
    @MainActor public static func modelWithNoInfluence(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithMentoringGroup(repositoryRoot: repositoryRoot)
        guard let group = model.mentoring.groups.first(where: \.isLive) else {
            throw SampleDataError(description: "The group sample has no group.")
        }
        var draft = model.arrowsDraft(for: .firstTeam, members: group.current.map(\.player))
        for pair in draft.pairs { draft.strengths[pair] = ArrowStrength.none }
        try saveArrows(draft, in: model)
        return model
    }

    /// The hierarchy sample with its three seniors recorded by hand as a group today. Nobody is expected to influence a
    /// player of their age, so the group is expected to give nobody anything; and the juniors, left with no senior
    /// free, would gain from one, so the advice has a regrouping.
    @MainActor public static func modelWithRegrouping(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithHierarchy(repositoryRoot: repositoryRoot)
        try recordSeniors(in: model)
        return model
    }

    /// As `modelWithRegrouping`, with the other two seniors given the Team Leader's values where they count before
    /// the group was recorded, and its six arrows read today in the arrows sheet: Light from the Team Leader into each
    /// of the other two and None for the rest. The arrows are the game's, and give nobody anything.
    @MainActor public static func modelWithSpentGroup(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithHierarchy(repositoryRoot: repositoryRoot)
        let levels = model.mentoring.dynamics(for: .firstTeam)
        let players = model.squad.book.current[.firstTeam] ?? []
        guard let leader = players.first(where: { levels[$0.id]?.standing == .teamLeader }) else {
            throw SampleDataError(description: "The hierarchy sample has no Team Leader.")
        }
        let counted = Mentoring.counted(model.planParameters)
        edit(model) { player in
            guard let standing = levels[player.id]?.standing, standing > .others, player.id != leader.id else { return }
            for attribute in counted { player.attributes[attribute] = leader.attributes[attribute] }
        }
        let members = try recordSeniors(in: model)
        var draft = model.arrowsDraft(for: .firstTeam, members: members)
        for pair in draft.pairs { draft.strengths[pair] = pair.from == leader.id ? .light : ArrowStrength.none }
        try saveArrows(draft, in: model)
        return model
    }

    /// Records the first team's players with a level above Others as a group, as the group editor's Save does, and
    /// returns them; or says why the sample could not, or that the advice then has no regrouping.
    @MainActor @discardableResult private static func recordSeniors(in model: AppModel) throws -> [PlayerID] {
        let levels = model.mentoring.dynamics(for: .firstTeam)
        let seniors = (model.squad.book.current[.firstTeam] ?? []).map(\.id).filter {
            (levels[$0]?.standing ?? .others) > .others
        }
        let draft = MentoringGroupDraft(squad: .firstTeam, members: seniors)
        if let problem = model.mentoringProblem(of: draft) {
            throw SampleDataError(description: "The sample's seniors could not be recorded as a group: \(problem)")
        }
        model.saveGroup(draft)
        guard case .ready(let report) = model.mentoringAdvice(for: .firstTeam), report.regrouping != nil else {
            throw SampleDataError(description: "The sample's mentoring advice has no regrouping for its seniors' group.")
        }
        return seniors
    }

    /// Saves the arrows as the sheet's Save does, or says why the sample could not.
    @MainActor private static func saveArrows(_ draft: ArrowsDraft, in model: AppModel) throws {
        if let problem = model.arrowsProblem(of: draft) {
            throw SampleDataError(description: "The sample's arrows could not be saved: \(problem)")
        }
        model.saveArrows(draft)
    }

    /// The group sample with the first first-team player of the club's own given no Pressure value in its copy of the
    /// squads, so the first team's mentoring advice stops; the U21s' does not. Pressure is a rated attribute under the
    /// standard profile, so the planner's advice stops on the same missing value.
    @MainActor public static func modelWithMentoringFailure(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithMentoringGroup(repositoryRoot: repositoryRoot)
        guard let player = (model.squad.book.current[.firstTeam] ?? [])
            .first(where: { LoanStatus.of($0, ownClub: model.ownClub) == .own }) else {
            throw SampleDataError(description: "The sample first team has no player of the club's own.")
        }
        edit(model) { if $0.id == player.id { $0.attributes[.pressure] = nil } }
        return model
    }

    /// The first group the mentoring advice suggests for the first team.
    @MainActor private static func firstSuggestion(_ model: AppModel) throws -> SuggestedGroup {
        guard case .ready(let report) = model.mentoringAdvice(for: .firstTeam), let group = report.suggestions.first else {
            throw SampleDataError(description: "The sample's mentoring advice suggests no first-team group.")
        }
        return group
    }

    /// Records `group` (the first suggested, if not given) five weeks back, then takes today's reading again with the
    /// player its first arrow points to one higher in Professionalism.
    @MainActor private static func recordGroupWithARise(in model: AppModel, group given: SuggestedGroup? = nil) throws {
        let group = try given ?? firstSuggestion(model)
        let ceiling = model.planParameters.mentoringCeilings.value[.professionalism] ?? 20
        guard let mentee = group.arrows.first?.arrow.to,
              let value = (model.squad.book.current[.firstTeam] ?? []).first(where: { $0.id == mentee })?
                .attributes[.professionalism], value < ceiling else {
            throw SampleDataError(description: "The sample's first suggested group has no member who can rise in Professionalism.")
        }
        record(group, in: model, weeksAgo: 5)
        edit(model) { if $0.id == mentee { $0.attributes[.professionalism] = value + 1 } }
        model.recordPersonality(after: .firstTeam, on: model.settings.currentDate)
    }

    /// Records the suggested first-team group as the owner would have `weeks` weeks before the game's current date: the
    /// date moved back, the first team read as an import that day reads it, the group recorded and its notice dismissed,
    /// and the date moved on again.
    @MainActor private static func record(_ group: SuggestedGroup, in model: AppModel, weeksAgo weeks: Int) {
        model.moveToday(by: -7 * weeks)
        model.recordPersonality(after: .firstTeam, on: model.settings.currentDate)
        model.recordGroup(group, in: .firstTeam)
        for notice in model.notices where notice.id == model.trainingNotice { model.dismiss(notice) }
        model.moveToday(by: 7 * weeks)
    }

    /// Changes every player in the model's copy of the squads as `change` says, as an import of the changed squads
    /// would, saves the squads and works the plan and advice out again.
    @MainActor private static func edit(_ model: AppModel, _ change: (inout Player) -> Void) {
        for squad in Squad.allCases {
            guard var players = model.squad.book.current[squad] else { continue }
            for index in players.indices { change(&players[index]) }
            _ = model.squad.book.apply(ImportResult(grid: "sample", players: players, warnings: [],
                                                    money: model.squad.book.money ?? .weeklyPounds), to: squad)
        }
        model.save(.squad)
        model.replan()
    }

    /// The sample squads' pastes and grid layouts, in the order they are imported.
    private static let samplePastes = [(Squad.firstTeam, "first-team.tsv", "first-team.grids.json"),
                                       (Squad.u21, "u21.tsv", "u21.grids.json")]

    /// A model with nothing in it, on a new temporary directory, whose clipboard is empty.
    @MainActor public static func emptyModel() -> AppModel {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("lineup-empty-\(UUID().uuidString)")
        return AppModel(store: Store(directory: directory), environment: ScriptedInput(today: date).environment)
    }

    /// The engine's test fixture at `path` under `repositoryRoot`.
    private static func fixture(_ path: String, under repositoryRoot: URL) throws -> Data {
        let url = repositoryRoot.appendingPathComponent("LineupEngine/Tests/LineupEngineTests/Fixtures").appendingPathComponent(path)
        guard let data = FileManager.default.contents(atPath: url.path) else {
            throw SampleDataError(description: "The sample file \(url.path) could not be read.")
        }
        return data
    }

    /// A sample built and saved, with what the clipboard and FMRTE's settings file held at the end.
    private struct Built {
        let directory: URL
        let clipboard: String?
        let config: ScriptedInput.Config
    }

    /// The sample built from each repository root. Building plans the fixtures after every step, so it is done once
    /// and its files are copied for each model asked for.
    @MainActor private static var built: [URL: Built] = [:]

    /// A model on a new temporary directory holding a copy of the sample's files, with the clipboard and FMRTE's
    /// settings file as the sample's last import left them, unless `config` is given; `fmrte` is the FMRTE the
    /// environment passes on, `NoFMRTE` when nil.
    @MainActor private static func build(repositoryRoot: URL, usesRealClock: Bool = false,
                                         config: ScriptedInput.Config? = nil, fmrte: ScriptedFMRTE? = nil) throws
        -> (model: AppModel, input: ScriptedInput) {
        let sample = try built[repositoryRoot] ?? buildOnce(repositoryRoot: repositoryRoot)
        built[repositoryRoot] = sample
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("lineup-sample-\(UUID().uuidString)")
        do {
            try FileManager.default.copyItem(at: sample.directory, to: directory)
        } catch {
            throw SampleDataError(description: "The sample data could not be copied to \(directory.path): \(error.localizedDescription)")
        }
        let input = ScriptedInput(today: date, clipboard: sample.clipboard, config: config ?? sample.config,
                                  usesRealClock: usesRealClock, fmrte: fmrte)
        return (AppModel(store: Store(directory: directory), environment: input.environment), input)
    }

    /// Builds the sample on a temporary directory of its own, which `build` copies.
    @MainActor private static func buildOnce(repositoryRoot: URL) throws -> Built {
        func data(_ path: String) throws -> Data { try fixture(path, under: repositoryRoot) }
        func decode<T: Decodable>(_ type: T.Type, _ path: String) throws -> T {
            do {
                return try JSONDecoder().decode(type, from: data(path))
            } catch let error as DecodingError {
                throw SampleDataError(description: "The sample file \(path) is not valid: \(ErrorDescriptions.describe(error))")
            }
        }

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("lineup-sample-\(UUID().uuidString)")
        let store = Store(directory: directory)
        let input = ScriptedInput(today: date)
        let model = AppModel(store: store, environment: input.environment)

        for (squad, paste, grids) in samplePastes {
            input.clipboard = String(decoding: try data("captures/\(paste)"), as: UTF8.self)
            input.config = .data(try data("captures/\(grids)"))
            model.importSquad(squad)
            if case .failed(_, let reason)? = model.lastImport {
                throw SampleDataError(description: "The sample \(paste) could not be imported: \(reason)")
            }
        }
        if model.ownClub == nil {
            var settings = model.settings
            settings.clubName = clubName
            model.update(settings)
        }

        // The fixtures come before the tactic, so the fixtures are planned only once there is a tactic to plan them with.
        for fixture in try decode([SampleFixture].self, "plans/sample-fixtures-with-competitions.json") {
            let id = model.addFixture(date: fixture.date, opponent: fixture.opponent, importance: fixture.importance)
            guard var stored = model.fixtures.first(where: { $0.id == id }) else {
                throw SampleDataError(description: "The sample fixture against \(fixture.opponent) was not saved.")
            }
            stored.competition = fixture.competition
            stored.opponentStrength = fixture.opponentStrength
            model.update(stored)
        }
        let tactic = try decode(Tactic.self, "tactics/sample-4231.json")
        let tacticID = model.addTactic(named: tactic.name)
        model.update(StoredTactic(id: tacticID, tactic: tactic))

        // One retraining accepted, so the Training screen has one under way.
        guard case .ready(let advice) = model.adviceState, let recommended = advice.training.recommendations.first else {
            throw SampleDataError(description: "The sample's advice recommends no retraining to accept: \(model.adviceState)")
        }
        model.accept(recommended.choice)
        // The notice saying what was accepted is not a problem with the sample; notices are not saved in any case.
        for notice in model.notices where notice.id == model.trainingNotice { model.dismiss(notice) }

        // Loan entries, so the Loans tab shows every section: a player's full games, one established at League One
        // (better staying), and the league of the loan running. The league tab is left as the sample has it, unset.
        func sampleID(_ name: String) throws -> PlayerID {
            guard let id = model.players.first(where: { $0.name == name })?.id else {
                throw SampleDataError(description: "The sample has no player called \(name) for the loan entries.")
            }
            return id
        }
        model.setFullGames(text: "5", for: try sampleID("Brayden Daniel"))
        model.setEstablishedLeague("Sky Bet League One", for: try sampleID("Ewan Clark"))
        model.setLoanLeague("Sky Bet League Two", for: try sampleID("Max Treml"))

        // These matches have no saved fixture, so they cannot be confirmed: the history is saved directly, and the
        // models made from these files load it.
        let names = Dictionary(model.players.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let history = try decode([ConfirmedLineup].self, "plans/sample-history.json").map { lineup in
            ConfirmedRecord(
                lineup: lineup,
                names: names.filter { id, _ in lineup.starters.values.contains(id) },
                tacticName: tactic.name)
        }
        try store.save(history, to: .history)
        if let notice = model.notices.first {
            throw SampleDataError(description: "The sample data could not be built: \(notice.text)")
        }
        return Built(directory: directory, clipboard: input.clipboard, config: input.config)
    }
}
