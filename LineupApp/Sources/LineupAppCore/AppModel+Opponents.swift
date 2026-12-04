import Foundation
import LineupEngine

/// What a fetch of the next opponents works out at the press: each fixture to come, in date order, with the club its
/// copy is keyed by and, for a fixture open in the editor, why it is left out; and the clubs to copy, each once.
struct OpponentsRequest: Equatable {
    struct Entry: Equatable {
        let fixture: FixtureID
        /// The key of the club's copy: the spelling of its first fixture fetched.
        let club: String
        /// The sentence for a fixture left out at the press; nil for one fetched.
        let skip: String?
    }

    let entries: [Entry]
    let clubs: [OpponentToFetch]
}

extension AppModel {
    /// "Fetch next 5 opponents" and "Fetch next 10 opponents": copies the squad of each opponent among the next `count`
    /// fixtures to come from its tab open in FMRTE and reads it onto those fixtures, as a paste into the fixture's editor
    /// and "Save changes" would, then replans once. A club met twice is copied once. An importance the owner chose stays;
    /// one that was the suggestion takes the new one. The owner's squads, the league table and the save study's snapshots
    /// are left alone: the owner's side grows stronger through the season, so readings taken weeks ago undersell it, and
    /// this brings them up to date (the owner's request of 4 December 2026). `editing` says which fixture the editor has
    /// open, asked at the press and again when the copies are applied. Nothing happens while a run is going.
    public func fetchNextOpponents(_ count: Int, editing: @escaping @MainActor () -> FixtureID?) async {
        guard !isRefreshing else { return }
        refreshRun &+= 1
        let run = refreshRun
        let request = opponentsRequest(count, editing: editing())
        // At once, before the first wait, so the buttons are disabled before anything else can be pressed.
        opponentsProgress = RefreshProgress(part: .opponent, index: 1, count: max(request.clubs.count, 1),
                                            opponent: request.clubs.first?.club)

        guard ownClub != nil else { return finishRefresh(opponentsStopped(RefreshText.clubUnknown)) }
        guard !request.entries.isEmpty else { return finishRefresh(opponentsStopped(RefreshText.noFixture)) }
        let config: Data
        do {
            config = try environment.fmrteConfig(settings.fmrteConfigPath)
        } catch {
            return finishRefresh(opponentsStopped(describeConfigFailure(error)))
        }
        let window = environment.fmrte
        let clubs = request.clubs
        let fetch = await Task.detached {
            RefreshFetcher.fetchOpponents(clubs, from: window) { index, club in
                Task { @MainActor in self.showOpponentsProgress(index: index, count: clubs.count, club: club, run: run) }
            }
        }.value
        switch fetch {
        case .stopped(let readiness):
            let sentence = RefreshText.stop(for: readiness) ?? RefreshText.windowNotReadable
            finishRefresh(opponentsStopped(sentence, needsPermission: readiness == .noPermission))
        case .fetched(let copies):
            // `editing` asked again: a fixture opened during the run is not written to under the owner.
            finishRefresh(applyOpponents(copies, request: request, config: config, editing: editing()))
        }
    }

    /// The fixtures a fetch of the next `count` opponents reads onto, and the clubs it copies.
    func opponentsRequest(_ count: Int, editing: FixtureID?) -> OpponentsRequest {
        var entries: [OpponentsRequest.Entry] = []
        var clubs: [OpponentToFetch] = []
        var keys: [String: String] = [:]
        for fixture in fixturesToCome(count) {
            guard fixture.id != editing else {
                entries.append(.init(fixture: fixture.id, club: fixture.opponent,
                                     skip: RefreshText.opponentOpenForEditing(fixture.opponent)))
                continue
            }
            let name = PlayerID.normalise(fixture.opponent)
            let key: String
            if let known = keys[name] {
                key = known
            } else {
                key = fixture.opponent
                keys[name] = key
                clubs.append(OpponentToFetch(club: key, date: fixture.date))
            }
            entries.append(.init(fixture: fixture.id, club: key, skip: nil))
        }
        return OpponentsRequest(entries: entries, clubs: clubs)
    }

    /// Reads each copy onto its fixtures in date order, with the refresh's checks (a fixture gone, confirmed, given
    /// another opponent or open in the editor is left alone), then moves the importances and replans once if any was
    /// written. A club not copied is said once. Returns the report; the caller shows it.
    ///
    /// The importance rule (the owner's, 4 December 2026): a fixture read whose importance was its suggestion before
    /// the fetch takes its suggestion after it; one he chose stays. A suggestion depends on the next match's strength
    /// too (a bigger match following cuts it), so every "before" is worked out before anything is written and every
    /// "after" once all the new strengths are in place (the final review's finding of 4 December 2026).
    func applyOpponents(_ copies: OpponentCopies, request: OpponentsRequest, config: Data,
                        editing: FixtureID?) -> RefreshReport {
        var fetched: [String] = []
        var notFetched: [String] = []
        var written: [FixtureID] = []
        func addNotFetched(_ sentence: String) {
            if !notFetched.contains(sentence) { notFetched.append(sentence) }
        }
        var suggestedBefore: [FixtureID: Importance] = [:]
        for entry in request.entries where entry.skip == nil && copies.texts[entry.club] != nil {
            if let fixture = fixtures.first(where: { $0.id == entry.fixture }),
               let importance = suggestion(for: fixtureDraft(for: fixture))?.importance {
                suggestedBefore[entry.fixture] = importance
            }
        }
        for entry in request.entries {
            if let skip = entry.skip {
                addNotFetched(skip)
                continue
            }
            guard let text = copies.texts[entry.club] else {
                if let failure = copies.failures[entry.club] { addNotFetched(failure) }
                continue
            }
            switch readRefreshedOpponent(text, onto: entry.fixture, club: entry.club, config: config, editing: editing,
                                         keepingImportance: true, replanning: false) {
            case .success(let line):
                fetched.append(line)
                written.append(entry.fixture)
            case .failure(let failure):
                addNotFetched(failure.reason)
            }
        }
        // A suggestion does not read the other fixtures' importances, so the order of this pass does not matter.
        for id in written {
            guard var fixture = fixtures.first(where: { $0.id == id }), fixture.importance == suggestedBefore[id],
                  let after = suggestion(for: fixtureDraft(for: fixture))?.importance, after != fixture.importance
            else { continue }
            fixture.importance = after
            update(fixture, replanning: false)
        }
        if !written.isEmpty { replan() }
        return RefreshReport(
            heading: fetched.isEmpty ? RefreshText.opponentsNotFetchedHeading
                : RefreshText.opponentsFetchedHeading(settings.currentDate),
            fetched: fetched, notFetched: notFetched,
            notes: copies.clipboardLeftAlone ? [RefreshText.clipboardLeftAlone] : [], warnings: [],
            needsPermission: false)
    }

    /// Shows the club a fetch has reached, while that fetch is still going.
    func showOpponentsProgress(index: Int, count: Int, club: String, run: Int) {
        guard run == refreshRun, opponentsProgress != nil else { return }
        opponentsProgress = RefreshProgress(part: .opponent, index: index, count: count, opponent: club)
    }

    /// A fetch of opponents stopped before any club, with the one sentence that says why.
    private func opponentsStopped(_ sentence: String, needsPermission: Bool = false) -> RefreshReport {
        RefreshReport(heading: RefreshText.opponentsNotFetchedHeading, fetched: [], notFetched: [sentence], notes: [],
                      warnings: [], needsPermission: needsPermission)
    }
}
