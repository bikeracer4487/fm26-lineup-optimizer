import Foundation
import LineupEngine

extension AppModel {
    /// Which focus and roles to set for each player the club can train, for the primary tactic, from the advice's
    /// elevens and the retrainings handed to the planner. Worked out when first read after a replan, and kept until the
    /// next.
    public var individualTraining: IndividualTrainingState {
        let state = adviceState
        guard case .ready(let report) = state else { return .notReady(state) }
        _ = training.individualFocusesMovedOn   // observed: a focus moved on from changes the advice
        if let kept = adviceCache?.individualTraining { return kept }
        let advice = workedOutIndividualTraining(elevens: report.elevens)
        adviceCache?.individualTraining = advice
        return advice
    }

    /// The retrainings open to the squad for the primary tactic: every player's rating at each slot if he were natural
    /// there, and the retrainings that would raise the two elevens most, from the advice's elevens, the retrainings
    /// handed to the planner, those turned down and, as not to be suggested, the players Player Removal advises moving on. Worked out when first read after a replan, and kept until the next.
    public var retrainingOptions: RetrainingOptionsState {
        let state = adviceState
        guard case .ready(let report) = state else { return .notReady(state) }
        if let kept = adviceCache?.retrainingOptions { return kept }
        timesRetrainingOptionsWorkedOut += 1
        let options: RetrainingOptionsState
        if let primary = primaryTactic {
            do {
                options = .ready(try RetrainingOptions.report(
                    tactic: primary.tactic, players: squad.book.allPlayers, ownClub: ownClub, elevens: report.elevens,
                    accepted: retrainingForPlan, rejected: training.rejected, leaving: report.removal.advisedToLeave,
                    catalog: catalog, profile: profile, parameters: planParameters))
            } catch {
                options = .failed([ErrorDescriptions.describe(error)])
            }
        } else {
            options = .failed([Self.noPrimaryTactic])   // the advice is ready only with a primary tactic, so never seen
        }
        adviceCache?.retrainingOptions = options
        return options
    }

    /// Chooses, for the player, the position the figure in `column` of the retraining table stands for: he starts
    /// learning it, as accepting a recommendation does. With a retraining under way, the figure of a slot that uses the
    /// position he is learning stops it, and any other figure only says he must stop first. Nothing for a figure
    /// that cannot be chosen (he is natural there, or the game would not let him train there), for a player not in the
    /// table, or within `trainingActionInterval` of the last training action.
    public func chooseRetraining(_ player: PlayerID, column: Int) {
        guard case .ready(let options) = retrainingOptions,
              let row = options.rows.first(where: { $0.player == player }), row.cells.indices.contains(column),
              let cell = row.cells[column] else { return }
        if let learning = row.learning {
            // The filled figure stops it, whichever of the slot's two positions he is learning. Another figure does
            // not replace it, which would forget what has been read of it: he is told to stop first.
            if cell.isBeingLearnt {
                stopRetraining(RetrainingChoice(player: player, position: learning))
            } else {
                trainingAction { tellTraining(AdvisorText.alreadyLearning(name: row.name, position: learning)) }
            }
            return
        }
        guard let position = cell.learns else { return }
        accept(RetrainingChoice(player: player, position: position))
    }

    /// Records that the player's individual training is set in the game as the advice has it now, which hides him on
    /// the Individual tab until the advice for him changes, he moves squad or an import finds him out on loan. With it
    /// go the game's date, his name and his attributes as his squad's last import had them, from which his growth
    /// under the setting is measured; an earlier setting of his ends and is kept as past. Does not plan again: the
    /// plan does not use it. Nothing happens for a player with no advice, or within `trainingActionInterval` of the
    /// last training action: his row goes at once, so the next row's button moves under the pointer.
    public func markIndividualTrainingSet(_ player: PlayerID) {
        trainingAction {
            guard case .ready(let report) = individualTraining,
                  let advice = report.advice.first(where: { $0.player == player }),
                  let held = squad.book.allPlayers.first(where: { $0.id == player }) else { return }
            let today = settings.currentDate
            let readOn = squad.importedOn[held.squad] ?? today
            changeTraining(replanning: false) { state in
                state.endIndividualTraining(of: player, on: today, player: held, readOn: readOn)
                state.individualSet[player] = IndividualTrainingMark(
                    setting: advice.setting, squad: advice.squad, setOn: today, name: held.name,
                    readings: [AttributeReading(held, on: readOn)])
            }
        }
    }

    /// Says the game reports that the focus set for the player is making no difference: it is not advised for him
    /// again, so the advice moves to the next best focus, or to none, and he is listed again to be set. Kept with the
    /// game's date. Nothing happens for a player who is not set or is set to no focus, for a focus already moved on
    /// from, or within `trainingActionInterval` of the last training action.
    public func changeIndividualFocus(_ player: PlayerID) {
        trainingAction {
            guard let focus = training.individualSet[player]?.setting.focus, focus != TrainingCatalog.noFocus,
                  training.individualFocusesMovedOn[player]?.contains(where: { $0.focus == focus }) != true else { return }
            let today = settings.currentDate
            changeTraining(replanning: false) {
                $0.individualFocusesMovedOn[player, default: []].append(SpentFocus(focus: focus, on: today))
            }
            adviceCache?.individualTraining = nil
        }
    }

    /// Lets every focus be advised for the player again; nothing within `trainingActionInterval` of the last training
    /// action.
    public func offerFocusesAgain(_ player: PlayerID) {
        trainingAction {
            changeTraining(replanning: false) { $0.individualFocusesMovedOn[player] = nil }
            adviceCache?.individualTraining = nil
        }
    }

    /// Says the player is not set in the game after all, so he is listed again; his setting is kept as past. Nothing
    /// within `trainingActionInterval` of the last training action.
    public func unsetIndividualTraining(_ player: PlayerID) {
        trainingAction {
            endIndividualTraining { id, _, _ in id == player }
        }
    }

    /// Forgets every player set in the game, so the Individual tab lists everyone again, and keeps each setting as
    /// past; nothing within `trainingActionInterval` of the last training action.
    public func showAllIndividualTraining() {
        trainingAction {
            endIndividualTraining { _, _, _ in true }
        }
    }

    /// Ends the settings of which it can no longer be said that the game holds them: of a player in another squad than
    /// when he was set, of one out on loan (so he is listed the day he comes back, if an import has seen him away),
    /// and of one in no squad. Called after a squad is imported and when the club's name changes, which decides who is
    /// on loan.
    func dropSpentIndividualTrainingMarks() {
        let club = ownClub
        endIndividualTraining { _, mark, player in
            guard let player, player.squad == mark.squad else { return true }
            if case .loanedOut = LoanStatus.of(player, ownClub: club) { return true }
            return false
        }
        // The focuses moved on from are a player's own, and go once he is in no squad.
        let held = Set(squad.book.allPlayers.map(\.id))
        if training.individualFocusesMovedOn.keys.contains(where: { !held.contains($0) }) {
            changeTraining(replanning: false) { state in
                state.individualFocusesMovedOn = state.individualFocusesMovedOn.filter { held.contains($0.key) }
            }
            adviceCache?.individualTraining = nil
        }
    }

    /// Ends each setting `isOver` says is over, given its player as the squads hold him now (nil when they do not),
    /// in the order of the players' keys, each kept as past with a last reading of him.
    private func endIndividualTraining(where isOver: (PlayerID, IndividualTrainingMark, Player?) -> Bool) {
        guard !training.individualSet.isEmpty else { return }
        let players = Dictionary(squad.book.allPlayers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let today = settings.currentDate
        let imported = squad.importedOn
        changeTraining(replanning: false) { state in
            for (id, mark) in state.individualSet.sorted(by: { $0.key.key < $1.key.key }) where isOver(id, mark, players[id]) {
                let player = players[id]
                state.endIndividualTraining(of: id, on: today, player: player, readOn: player.flatMap { imported[$0.squad] })
            }
        }
    }

    /// Takes a reading of each set player of the squad just imported, on the import's day.
    func recordIndividualReadings(after squad: Squad, on day: Day) {
        guard !training.individualSet.isEmpty else { return }
        let imported = self.squad.book.current[squad] ?? []
        changeTraining(replanning: false) { $0.recordIndividualReadings(imported, on: day) }
    }

    /// For marks saved by the first build with the Set button, which kept no date: each is dated today by the game's
    /// date and given a first reading of its player as the squads hold him, so it can be measured from here on.
    func dateUndatedIndividualTrainingMarks() {
        guard training.individualSet.contains(where: { $0.value.setOn == nil }) else { return }
        let players = Dictionary(squad.book.allPlayers.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let today = settings.currentDate
        let imported = squad.importedOn
        changeTraining(replanning: false) { state in
            for (id, mark) in state.individualSet where mark.setOn == nil {
                guard let player = players[id] else { continue }
                state.individualSet[id]?.setOn = today
                state.individualSet[id]?.name = player.name
                if mark.readings.isEmpty {
                    state.individualSet[id]?.readings = [AttributeReading(player, on: imported[player.squad] ?? today)]
                }
            }
        }
    }

    private func workedOutIndividualTraining(elevens: ElevensReport) -> IndividualTrainingState {
        timesIndividualTrainingWorkedOut += 1
        guard let primary = primaryTactic else {
            return .failed([Self.noPrimaryTactic])   // the advice is ready only with a primary tactic, so never seen
        }
        do {
            return .ready(try IndividualTraining.report(
                tactic: primary.tactic, players: squad.book.allPlayers, ownClub: ownClub, elevens: elevens,
                accepted: retrainingForPlan,
                movedOnFrom: training.individualFocusesMovedOn.mapValues { Set($0.map(\.focus)) },
                catalog: catalog, training: trainingCatalog, profile: profile, parameters: planParameters))
        } catch {
            return .failed([ErrorDescriptions.describe(error)])
        }
    }

    /// How soon after one training action has finished another is ignored. Accepting or turning down a recommendation
    /// removes its card at once and the model replans before the click is over, so the next card's buttons move up under
    /// the pointer: without this, the second click of a double-click would accept or turn down the next player. The
    /// interval runs from the end of the last action, after its replan, so a click that waited while a slow replan ran
    /// is ignored too.
    public static let trainingActionInterval: TimeInterval = 0.5

    /// Accepts the retraining, dated with the game's current date, with the player's familiarity at the position in the
    /// squads now as its first observation. A player learns one position at a time, so an earlier acceptance of his is
    /// replaced and its observations forgotten. A rejection of the same pair is cleared. Accepting a pair already
    /// accepted keeps its date and observations and only clears a rejection. A notice says what was accepted. Nothing
    /// happens for a player in no squad, or within `trainingActionInterval` of the last training action.
    public func accept(_ choice: RetrainingChoice) {
        trainingAction {
            guard let player = squad.book.allPlayers.first(where: { $0.id == choice.player }) else { return }
            tellTraining(AdvisorText.nowLearning(name: player.name, position: choice.position))
            guard !training.accepted.contains(where: { TrainingState.choice($0) == choice }) else {
                changeTraining { $0.rejected.remove(choice) }
                return
            }
            let today = settings.currentDate
            changeTraining { state in
                for replaced in state.accepted where replaced.player == choice.player {
                    state.observations[TrainingState.choice(replaced)] = nil
                }
                state.accepted.removeAll { $0.player == choice.player }
                state.accepted.append(Retraining(player: choice.player, position: choice.position, acceptedOn: today))
                state.rejected.remove(choice)
                state.names[choice.player] = player.name
                if let familiarity = player.familiarity[choice.position] {
                    state.record(familiarity, for: choice, on: today)
                }
            }
        }
    }

    /// Turns the retraining down, leaving any acceptance of it alone. A notice says what was turned down. Nothing
    /// happens for a player in no squad, or within `trainingActionInterval` of the last training action.
    public func reject(_ choice: RetrainingChoice) {
        trainingAction {
            guard let player = squad.book.allPlayers.first(where: { $0.id == choice.player }) else { return }
            tellTraining(AdvisorText.notOfferedAgain(name: player.name, position: choice.position))
            changeTraining { state in
                state.rejected.insert(choice)
                state.names[choice.player] = player.name
            }
        }
    }

    /// Forgets the acceptance and its observations, and takes away the notice an accepting or turning down showed, which
    /// may no longer hold; nothing within `trainingActionInterval` of the last training action.
    public func stopRetraining(_ choice: RetrainingChoice) {
        trainingAction {
            clearTrainingNotice()
            changeTraining { state in
                state.accepted.removeAll { TrainingState.choice($0) == choice }
                state.observations[choice] = nil
            }
        }
    }

    /// Undoes `reject`, and takes away the notice an accepting or turning down showed, which may no longer hold; nothing
    /// within `trainingActionInterval` of the last training action.
    public func allowAgain(_ choice: RetrainingChoice) {
        trainingAction {
            clearTrainingNotice()
            changeTraining { $0.rejected.remove(choice) }
        }
    }

    /// Runs `action` unless it arrives within `trainingActionInterval` of the end of the last training action that ran:
    /// the first always runs. Once it has finished, replan and notices included, the advice is worked out again (it is
    /// otherwise worked out when the screen next reads it), then the clock is read again and that time recorded as the
    /// last action's end, so the interval covers the whole recalculation.
    func trainingAction(_ action: () -> Void) {
        let start = environment.now()
        if let last = lastTrainingAction, start - last < Self.trainingActionInterval { return }
        action()
        _ = adviceState
        lastTrainingAction = environment.now()
    }

    /// Shows `text` as a notice in place of the last one an accepting or turning down showed.
    func tellTraining(_ text: String) {
        clearTrainingNotice()
        let notice = Notice(text: text)
        notices.append(notice)
        trainingNotice = notice.id
    }

    /// Takes away the notice the last accepting or turning down showed, if it is still showing.
    private func clearTrainingNotice() {
        if let showing = trainingNotice { notices.removeAll { $0.id == showing } }
        trainingNotice = nil
    }

    /// The accepted retrainings of players still in any squad, in the training state's order, as the planner is handed
    /// them. A retraining of a player who has left is kept, so it can be shown and stopped, but not handed on.
    var retrainingForPlan: [Retraining] {
        let inSquads = Set(squad.book.allPlayers.map(\.id))
        return training.accepted.filter { inSquads.contains($0.player) }
    }

    /// Records, for each accepted retraining of a player in the imported squad, his familiarity at the position on the
    /// import's day. Saves without replanning: the import replans after.
    func recordFamiliarity(after squad: Squad, on day: Day) {
        let imported = Dictionary((self.squad.book.current[squad] ?? []).map { ($0.id, $0) },
                                  uniquingKeysWith: { first, _ in first })
        changeTraining(replanning: false) { state in
            for retraining in state.accepted {
                guard let familiarity = imported[retraining.player]?.familiarity[retraining.position] else { continue }
                state.record(familiarity, for: TrainingState.choice(retraining), on: day)
            }
        }
    }
}
