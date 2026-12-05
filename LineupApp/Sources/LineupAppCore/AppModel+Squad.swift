import Foundation
import LineupEngine

extension AppModel {
    /// Every player in every squad, by name (then by key, for players who share one).
    public var players: [Player] {
        squad.book.allPlayers.sorted { ($0.name, $0.id.key) < ($1.name, $1.id.key) }
    }

    /// The club named in Settings, or else the one the squads show most.
    public var ownClub: String? {
        squad.book.ownClub(override: settings.clubOverride)
    }

    public var squadWarnings: [String] {
        squad.book.warnings(override: settings.clubOverride).map(ErrorDescriptions.describe)
    }

    /// Imports the rows on the clipboard as `squad`. On success the book takes them and `lastImport` summarises
    /// them; on any failure nothing changes and `lastImport` says why. Its note takes the place of the last refresh's.
    /// Nothing happens while a refresh is going: its copies are applied together at its end.
    public func importSquad(_ squad: Squad) {
        guard !isRefreshing else { return }
        lastImport = attemptImport(squad)
        lastRefresh = nil
    }

    private func attemptImport(_ target: Squad) -> ImportOutcome {
        switch readClipboardAndConfig() {
        case .success(let read): importSquad(text: read.text, config: read.config, as: target, replanning: true)
        case .failure(let failure): .failed(target, reason: failure.reason)
        }
    }

    /// Keeps the squad as the book now holds it as a snapshot file of its own under `snapshots` beside the app's files,
    /// with the fixtures of the confirmed lineups still awaiting this squad's import, as the fitness reading has them;
    /// its order among the snapshots of that date and squad. The app never reads a snapshot: they are for measuring
    /// later what the days between matches do. One that cannot be written gives a notice, once while it shows, and nil;
    /// the import goes on.
    private func keepSnapshot(of target: Squad, on date: Day) -> Int? {
        let fixtures = history.filter { $0.awaitingImport.contains(target) }.map(\.lineup.fixture)
        let archive = SnapshotArchive(directory: store.directory.appendingPathComponent("snapshots"))
        do {
            return try archive.keep(squad: target, day: date, includes: fixtures,
                                    players: squad.book.current[target] ?? [], takenAt: environment.clock())
        } catch {
            let text = SnapshotArchive.notKept((error as? SnapshotArchive.Failure)?.description ?? SnapshotArchive.Failure.file.description)
            if !notices.contains(where: { $0.text == text }) { notice(text) }
            return nil
        }
    }

    /// Everything an import does once the rows and FMRTE's layouts are in hand. A caller that imports several squads
    /// passes `replanning: false` and plans once after the last.
    func importSquad(text: String, config: Data, as target: Squad, replanning: Bool) -> ImportOutcome {
        let result: ImportResult
        do {
            result = try Importer.importPlayers(clipboard: text, fmrteConfig: config, squad: target)
        } catch {
            return .failed(target, reason: ErrorDescriptions.describe(error))
        }

        var state = squad
        // Who was held before, so a loan already running is not dated from this import.
        let heldBefore = state.book.allPlayers
        let squadWasHeld = state.book.current[target] != nil
        let change = state.book.apply(result, to: target)
        let date = settings.currentDate
        state.importedOn[target] = date
        squad = state
        save(.squad)
        // Both before the marks below are cleared: each includes the confirmed matches still awaiting this squad.
        let snapshotOrder = keepSnapshot(of: target, on: date)
        recordFitness(after: target, on: date)
        // The new figures include every match played before the import, for this squad's players.
        if history.contains(where: { $0.awaitingImport.contains(target) }) {
            for index in history.indices { history[index].awaitingImport.remove(target) }
            save(.history)
        }
        recordFamiliarity(after: target, on: date)
        recordPersonality(after: target, on: date)
        dropSpentMarks(imported: target)
        recordIndividualReadings(after: target, on: date)
        dropSpentIndividualTrainingMarks()
        dropSpentContractEntries(imported: target)
        recordLoans(of: target, on: date, previous: heldBefore, squadWasHeld: squadWasHeld)
        if replanning { replan() }

        let onLoan = (state.book.current[target] ?? []).filter { player in
            switch state.book.loanStatus(of: player, override: settings.clubOverride) {
            case .loanedOut: true
            case .own, .loanedIn: false
            }
        }.map(\.name)
        return .imported(ImportSummary(
            squad: target, date: date, grid: result.grid, playerCount: result.players.count, money: result.money,
            onLoan: onLoan,
            warnings: result.warnings.map(ErrorDescriptions.describe) + unconfirmedBeforeToday, change: change,
            snapshotOrder: snapshotOrder))
    }

    /// A sentence for each fixture before the game's current date with no confirmed lineup, in date order. One from
    /// before the days Match Selection shows (`earlierMatchesBefore`) is left out: it is not there to be confirmed,
    /// and its starts would no longer count.
    private var unconfirmedBeforeToday: [String] {
        let confirmed = Set(history.map(\.lineup.fixture))
        let shownFrom = earlierMatchesBefore
        return fixtures.filter {
            $0.date < settings.currentDate && $0.date >= shownFrom && !confirmed.contains($0.id)
        }.map { fixture in
            "The match against \(fixture.opponent) on \(DayText.short(fixture.date)) has no confirmed lineup. "
                + "Confirm it in Match Selection so its starts count."
        }
    }

    /// A reason the clipboard rows and FMRTE's settings file could not be read, in plain words.
    struct ReadFailure: Error { let reason: String }

    static let emptyClipboardSentence = "The clipboard is empty. Copy the rows in FMRTE first."

    /// The rows on the clipboard and FMRTE's settings file, or why either could not be read. Shared by the squad
    /// import and the opponent's paste.
    func readClipboardAndConfig() -> Result<(text: String, config: Data), ReadFailure> {
        guard let text = environment.clipboard(), !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .failure(ReadFailure(reason: Self.emptyClipboardSentence))
        }
        do {
            return .success((text, try environment.fmrteConfig(settings.fmrteConfigPath)))
        } catch {
            return .failure(ReadFailure(reason: describeConfigFailure(error)))
        }
    }

    /// A file that is not there names the path looked at; any other failure is the engine's sentence for an
    /// unreadable configuration.
    func describeConfigFailure(_ error: any Error) -> String {
        if let cocoa = error as? CocoaError, cocoa.code == .fileReadNoSuchFile || cocoa.code == .fileNoSuchFile {
            let path = cocoa.filePath ?? cocoa.url?.path ?? settings.fmrteConfigPath
            let place = path.map { "at \($0)" } ?? "in its usual place"
            return "FMRTE's settings file was not found \(place). Open FMRTE once, or set its location in Settings."
        }
        return ErrorDescriptions.describe(ImportError.configUnreadable(reason: error.localizedDescription))
    }
}
