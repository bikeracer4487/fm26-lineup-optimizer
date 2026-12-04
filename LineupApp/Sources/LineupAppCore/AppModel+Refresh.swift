import Foundation
import LineupEngine

extension AppModel {
    /// True while a Refresh from FMRTE or a fetch of the next opponents is going: the Refresh button, the fetch buttons
    /// and the paste buttons do nothing until it ends.
    public var isRefreshing: Bool { refreshProgress != nil || opponentsProgress != nil }

    /// Clears what the last refresh said.
    public func dismissRefresh() {
        lastRefresh = nil
    }

    /// The Refresh button. On a date no squad was imported with, it runs the refresh. On a date already used it fetches
    /// nothing and asks (`refreshDateQuestion`): a refresh dated a day too early writes the next day's figures over that
    /// day's reading, and the only right second refresh of a date is the one at full time. The owner forgot to move the
    /// date three times in the first ten days of daily refreshing (3 December 2026).
    public func pressRefresh(editing: @escaping @MainActor () -> FixtureID?) async {
        guard !isRefreshing, refreshDateQuestion == nil else { return }
        let today = settings.currentDate
        guard squad.importedOn.values.contains(today) else { return await refreshFromFMRTE(editing: editing) }
        refreshDateQuestion = RefreshDateQuestion(
            question: RefreshText.dateUsedQuestion(today),
            moveOnTitle: RefreshText.moveOnAndRefresh(to: today.adding(days: 1)),
            sameDayTitle: RefreshText.refreshSameDay(today))
    }

    /// The owner's answer to `refreshDateQuestion`: move today on a day and refresh, refresh under the same date, or
    /// leave it. Nothing happens when nothing was asked.
    public func answerRefreshDate(_ answer: RefreshDateAnswer, editing: @escaping @MainActor () -> FixtureID?) async {
        guard refreshDateQuestion != nil else { return }
        refreshDateQuestion = nil
        switch answer {
        case .moveOn:
            moveToday(by: 1)
            await refreshFromFMRTE(editing: editing)
        case .sameDay:
            await refreshFromFMRTE(editing: editing)
        case .cancel:
            break
        }
    }

    /// Copies the three squads, the league table and the next fixture's opponent from FMRTE's open tabs, then applies
    /// the copies together through the paste's own code and reports each part (design, sections 6.1 to 6.6). Everything
    /// but the copying runs on the main actor; the copying runs off it, since FMRTE's window blocks. `editing` says which
    /// fixture the editor has open, whose opponent is not fetched: it is asked at the press, and again when the copies
    /// are applied, since the owner may open the editor during the run. Nothing happens while a run is going.
    public func refreshFromFMRTE(editing: @escaping @MainActor () -> FixtureID?) async {
        guard !isRefreshing else { return }
        refreshRun &+= 1
        let run = refreshRun
        let next = nextFixtureToCome
        // At once, before the first wait, so the buttons are disabled before anything else can be pressed.
        refreshProgress = RefreshProgress(part: .firstTeam, opponent: next?.opponent)

        guard let club = ownClub else { return finishRefresh(.stopped(RefreshText.clubUnknown)) }
        // Read once, for every part.
        let config: Data
        do {
            config = try environment.fmrteConfig(settings.fmrteConfigPath)
        } catch {
            return finishRefresh(.stopped(describeConfigFailure(error)))
        }
        let request = refreshRequest(club: club, next: next, editing: editing(), config: config)
        let window = environment.fmrte
        let opponentName = next?.opponent
        let fetch = await Task.detached {
            RefreshFetcher.fetch(request, from: window) { part in
                Task { @MainActor in self.showProgress(part, opponent: opponentName, run: run) }
            }
        }.value
        // `editing` asked again: a fixture opened during the run is not written to under the owner.
        finishRefresh(refreshReport(of: fetch, request: request, config: config, editing: editing()))
    }

    /// What a run fetches for `club`: the league's tab as set, and `next`'s opponent unless the editor has it open. The
    /// league search reads each copy as a paste of the table would be read, with FMRTE's settings file `config`.
    func refreshRequest(club: String, next: StoredFixture?, editing: FixtureID?, config: Data) -> RefreshRequest {
        let opponent: OpponentTarget
        if let next {
            opponent = next.id == editing
                ? .skip(reason: RefreshText.opponentOpenForEditing(next.opponent))
                : .fetch(fixture: next.id, club: next.opponent, date: next.date)
        } else {
            opponent = .skip(reason: RefreshText.noFixture)
        }
        return RefreshRequest(club: club, leagueTab: settings.fmrteLeagueTab, opponent: opponent,
                              leagueTeams: RefreshRequest.leagueTeams(config: config, club: club, parameters: planParameters))
    }

    /// The report on a fetch: the stop's one sentence, or the copies applied.
    func refreshReport(of fetch: RefreshFetch, request: RefreshRequest, config: Data, editing: FixtureID?) -> RefreshReport {
        switch fetch {
        case .stopped(let readiness):
            // `stop(for:)` is nil only for `.ready`, which never stops a run.
            let sentence = RefreshText.stop(for: readiness) ?? RefreshText.windowNotReadable
            return .stopped(sentence, needsPermission: readiness == .noPermission)
        case .fetched(let copies):
            return applyRefresh(copies, request: request, config: config, editing: editing)
        }
    }

    /// Shows the part a run has reached, while that run is still going: a part reported after the run ended, or by an
    /// earlier run, is ignored.
    func showProgress(_ part: RefreshPart, opponent: String?, run: Int) {
        guard run == refreshRun, isRefreshing else { return }
        refreshProgress = RefreshProgress(part: part, opponent: opponent)
    }

    /// Ends a run: its report takes the place of the last import's note.
    func finishRefresh(_ report: RefreshReport) {
        lastRefresh = report
        lastImport = nil
        refreshProgress = nil
        opponentsProgress = nil
    }

    /// Applies a run's copies, in order: the three squads, the league table, one replan when either changed, then the
    /// opponent's squad onto its fixture, looked up again since the app may have changed during the run. A fixture
    /// deleted, confirmed, given another opponent or opened in the editor (`editing`) since is left alone. Saves the
    /// league's tab when the run found it and its table was read. A sentence given for more than one part, the window's
    /// when it went, is shown once. Returns the report; the caller shows it.
    func applyRefresh(_ copies: RefreshCopies, request: RefreshRequest, config: Data, editing: FixtureID?) -> RefreshReport {
        var fetched: [String] = []
        var notFetched: [String] = []
        var warnings: [String] = []
        var changed = false
        /// The highest order among the snapshots this run's imports kept: above 1 when the date was used before.
        var refreshOfDate = 1
        func addNotFetched(_ sentence: String) {
            if !notFetched.contains(sentence) { notFetched.append(sentence) }
        }
        /// The fetcher's sentence for a part not copied. The U21s and U18s have none when the club's tab was missing or
        /// showed no Squads section: the first team's one sentence covers the three.
        func notCopied(_ part: RefreshPart) {
            if let sentence = copies.failures[part] { addNotFetched(sentence) }
        }

        for (part, squad) in RefreshPart.allCases.compactMap({ part in part.squad.map { (part, $0) } }) {
            guard let text = copies.texts[part] else {
                notCopied(part)
                continue
            }
            switch importSquad(text: text, config: config, as: squad, replanning: false) {
            case .imported(let summary):
                changed = true
                refreshOfDate = max(refreshOfDate, summary.snapshotOrder ?? 1)
                fetched.append(RefreshText.fetchedSquad(part, players: summary.playerCount, onLoan: summary.onLoan.count))
                for warning in summary.warnings where !warnings.contains(warning) { warnings.append(warning) }
            case .failed(_, let reason):
                addNotFetched(RefreshText.notReadable(part, reason: reason))
            }
        }

        var leagueRead = false
        if let text = copies.texts[.leagueTable] {
            if let reason = readLeagueTable(text: text, config: config) {
                addNotFetched(RefreshText.notReadable(.leagueTable, reason: reason))
            } else if let table = league.table {
                leagueRead = true
                changed = true
                fetched.append(RefreshText.fetchedLeague(teams: table.teams.count))
            }
        } else {
            notCopied(.leagueTable)
        }

        // Once for the squads and the table together, so the opponent's suggested importance rests on fresh advice.
        if changed { replan() }

        if case .fetch(let id, let club, _) = request.opponent, let text = copies.texts[.opponent] {
            switch readRefreshedOpponent(text, onto: id, club: club, config: config, editing: editing) {
            case .success(let line): fetched.append(line)
            case .failure(let failure): addNotFetched(failure.reason)
            }
        } else {
            notCopied(.opponent)
        }

        var notes: [String] = []
        // A tab whose copy the table's importer refused is not kept, so the next run searches again.
        if let tab = copies.foundLeagueTab, leagueRead {
            notes.append(RefreshText.foundLeague(tab))
            if settings.fmrteLeagueTab != tab {
                var changedSettings = settings
                changedSettings.fmrteLeagueTab = tab
                update(changedSettings)
            }
        }
        if copies.clipboardLeftAlone { notes.append(RefreshText.clipboardLeftAlone) }
        if refreshOfDate > 1 { notes.append(RefreshText.repeatedDate) }

        return RefreshReport(
            heading: fetched.isEmpty ? RefreshText.notRefreshedHeading
                : RefreshText.refreshedHeading(settings.currentDate, refreshOfDate: refreshOfDate),
            fetched: fetched, notFetched: notFetched, notes: notes, warnings: warnings, needsPermission: false)
    }

    /// Reads the opponent's copied squad onto the fixture and saves it, as a paste into its editor and "Save changes"
    /// would; the fetched line, or why the fixture was left alone. A fetch of the next opponents keeps a hand-set
    /// importance and saves without replanning, to replan once when every fixture is read.
    func readRefreshedOpponent(_ text: String, onto id: FixtureID, club: String, config: Data, editing: FixtureID?,
                               keepingHandSetImportance: Bool = false,
                               replanning: Bool = true) -> Result<String, ReadFailure> {
        guard let fixture = fixtures.first(where: { $0.id == id }) else {
            return .failure(ReadFailure(reason: RefreshText.opponentGone(club)))
        }
        if history.contains(where: { $0.lineup.fixture == id }) {
            return .failure(ReadFailure(reason: RefreshText.opponentConfirmed(club)))
        }
        if id == editing {
            return .failure(ReadFailure(reason: RefreshText.opponentOpenForEditing(club)))
        }
        // The copy is of the club the fixture was against when the run started.
        if PlayerID.normalise(fixture.opponent) != PlayerID.normalise(club) {
            return .failure(ReadFailure(reason: RefreshText.opponentChanged(club)))
        }
        var draft = fixtureDraft(for: fixture)
        readOpponentSquad(text: text, config: config, into: &draft, keepingHandSetImportance: keepingHandSetImportance)
        if let problem = draft.pasteProblem {
            return .failure(ReadFailure(reason: RefreshText.notReadable(.opponent, reason: problem, opponent: club)))
        }
        guard save(draft, replanning: replanning) != nil else {
            // The fixture is still saved (looked up above), so the draft's own problem is why.
            let reason = draft.problem ?? RefreshText.opponentGone(club)
            return .failure(ReadFailure(reason: RefreshText.notReadable(.opponent, reason: reason, opponent: club)))
        }
        return .success(RefreshText.fetchedOpponent(club, on: draft.date))
    }
}
