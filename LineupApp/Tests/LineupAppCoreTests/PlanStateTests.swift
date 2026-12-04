import Foundation
import Testing
@testable import LineupEngine
@testable import LineupAppCore

/// Every replan runs the planner on the main actor, about 0.1 seconds a fixture in a debug build, so most tests plan two
/// or three fixtures of their own and only those that need the sample's five fixtures or its history use it.
@MainActor @Suite struct PlanStateTests {
    private func sample() throws -> AppModel { try SampleData.model(repositoryRoot: Captures.repositoryRoot) }

    /// Both captured squads, the club named, `count` medium fixtures three days apart from tomorrow, and the starter
    /// tactic, added last so the fixtures are planned once.
    private func squad(fixtures count: Int, _ t: TestModel) throws -> AppModel {
        try t.importFirstTeam()
        try t.importU21()
        var settings = t.model.settings
        settings.clubName = "Oxford City"
        t.model.update(settings)
        for n in 0..<count {
            t.model.addFixture(date: TestModel.today.adding(days: 1 + 3 * n), opponent: "Opponent \(n + 1)", importance: .medium)
        }
        t.model.addTactic(named: "4-2-3-1")
        return t.model
    }

    private func plans(_ model: AppModel, sourceLocation: SourceLocation = #_sourceLocation) -> [FixturePlan] {
        guard case .ready(let plans) = model.planState else {
            Issue.record("expected a ready plan, got \(model.planState)", sourceLocation: sourceLocation)
            return []
        }
        return plans
    }

    private func plan(_ model: AppModel, _ id: FixtureID, sourceLocation: SourceLocation = #_sourceLocation) -> FixturePlan? {
        plans(model, sourceLocation: sourceLocation).first { $0.id == id }
    }

    private func lineup(_ plan: FixturePlan?, sourceLocation: SourceLocation = #_sourceLocation) -> Lineup? {
        guard case .planned(let lineup, _)? = plan?.body else {
            Issue.record("expected a planned lineup, got \(String(describing: plan?.body))", sourceLocation: sourceLocation)
            return nil
        }
        return lineup
    }

    private func record(_ plan: FixturePlan?, sourceLocation: SourceLocation = #_sourceLocation) -> ConfirmedRecord? {
        guard case .confirmed(let record)? = plan?.body else {
            Issue.record("expected a confirmed lineup, got \(String(describing: plan?.body))", sourceLocation: sourceLocation)
            return nil
        }
        return record
    }

    private func fitness(_ plan: FixturePlan?, sourceLocation: SourceLocation = #_sourceLocation) -> [PlayerID: ProjectedFitness] {
        guard case .planned(_, let fitness)? = plan?.body else {
            Issue.record("expected a planned lineup, got \(String(describing: plan?.body))", sourceLocation: sourceLocation)
            return [:]
        }
        return fitness
    }

    private func pick(at slot: SlotID, _ plan: FixturePlan?) -> Pick? {
        lineup(plan)?.picks.first { $0.slot == slot }
    }

    private func isBelowTheFloor(_ omission: Omission) -> Bool {
        if case .excluded(.belowConditionFloor) = omission.cause { true } else { false }
    }

    /// For each player whose pick or omission names his run of starts, the run.
    private func runs(_ lineup: Lineup?) -> [PlayerID: Int] {
        let marker = "Has started the last "
        func run(_ reason: String) -> Int? {
            guard let range = reason.range(of: marker) else { return nil }
            return Int(reason[range.upperBound...].prefix { $0.isNumber })
        }
        var found: [PlayerID: Int] = [:]
        for pick in lineup?.picks ?? [] {
            if let n = pick.reasons.compactMap(run).first { found[pick.player] = n }
        }
        for omission in lineup?.omissions ?? [] {
            if let n = run(omission.reason) { found[omission.player] = n }
        }
        return found
    }

    // MARK: What is missing (Review Focus 4)

    @Test func noSquadNeedsASquad() throws {
        let t = try TestModel()
        #expect(t.model.planState == .needsSquad)
        t.model.addTactic(named: "4-2-3-1")
        t.model.addFixture(date: TestModel.today, opponent: "Banbury United", importance: .medium)
        #expect(t.model.planState == .needsSquad)
    }

    @Test func noTacticNeedsATactic() throws {
        let t = try TestModel()
        try t.importFirstTeam()
        #expect(t.model.planState == .needsTactic([]))
        t.model.addFixture(date: TestModel.today, opponent: "Banbury United", importance: .medium)
        #expect(t.model.planState == .needsTactic([]))

        let model = try SampleData.modelWithTacticProblem(repositoryRoot: Captures.repositoryRoot)
        guard let primary = model.primaryTactic else { Issue.record("no primary tactic"); return }
        let problems = model.problems(of: primary.tactic)
        #expect(!problems.isEmpty)
        #expect(model.planState == .needsTactic(["Sample 4-2-3-1 cannot be used: \(problems.joined(separator: "; "))."]))
    }

    @Test func aTacticWithProblemsStopsThePlanOnlyWhenAFixtureWithinTheHorizonUsesIt() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 3, t)
        let spare = model.addTactic(named: "Spare")
        var broken = model.tactics.first { $0.id == spare }!
        broken.tactic.inPossession[.ST_C] = nil
        model.update(broken)
        #expect(plans(model).count == 3)
        let sentence = "Spare cannot be used: \(model.problems(of: broken.tactic).joined(separator: "; "))."

        for index in [1, 2] {
            var fixture = model.fixtures[index]
            fixture.tacticID = spare
            model.update(fixture)
        }
        #expect(model.planState == .needsTactic([sentence]))   // one sentence for the tactic, not one per fixture

        var settings = model.settings
        settings.plan.horizon = 1
        model.update(settings)
        #expect(plans(model).map(\.id) == [model.fixtures[0].id])

        // Once the first is confirmed, the second is within the horizon.
        model.confirm(model.fixtures[0].id)
        #expect(model.planState == .needsTactic([sentence]))
    }

    @Test func noFixturesNeedsFixtures() throws {
        let t = try TestModel()
        try t.importFirstTeam()
        t.model.addTactic(named: "4-2-3-1")
        #expect(t.model.planState == .needsFixtures)
        t.model.addFixture(date: TestModel.today, opponent: "Banbury United", importance: .medium)
        #expect(plans(t.model).count == 1)
    }

    // MARK: The plan

    @Test func theSampleDataPlansFiveFixtures() throws {
        let model = try sample()
        let plans = plans(model)
        // The two confirmed matches in the sample's history have no saved fixture: they are history, not plans.
        #expect(model.history.count == 2)
        #expect(plans.count == 5)
        #expect(plans.map(\.id) == model.fixtures.map(\.id))
        #expect(plans.map(\.fixture.date) == plans.map(\.fixture.date).sorted())
        for plan in plans {
            #expect(lineup(plan)?.picks.count == 11)
            #expect(plan.tacticName == model.primaryTactic?.tactic.name)
            #expect(!plan.usesPrimaryBecauseItsTacticWasDeleted)
            #expect(plan.ignoredOverrides.isEmpty)
        }
    }

    @Test func theModelOpenedAgainHasTheSamePlan() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        #expect(plans(model).count == 2)
        #expect(t.reopened().planState == model.planState)
    }

    @Test func onlyTheHorizonIsPlanned() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 3, t)
        var settings = model.settings
        settings.plan.horizon = 2
        model.update(settings)
        #expect(plans(model).map(\.id) == model.fixtures.prefix(2).map(\.id))
    }

    // MARK: Override and reject

    @Test func anOverridePutsThePlayerInTheSlotAndIsSaved() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let id = model.fixtures[0].id
        guard let first = lineup(plan(model, id)) else { return }
        let benched = model.candidates(for: .ST_C, in: id).first { c in
            c.unavailable == nil && !first.picks.contains { $0.player == c.player }
        }
        guard let benched else { Issue.record("no available player outside the eleven"); return }

        model.setOverride(benched.player, at: .ST_C, in: id)
        #expect(model.fixtures[0].overrides == [.ST_C: benched.player])
        #expect(t.reopened().fixtures[0].overrides == [.ST_C: benched.player])
        let chosen = pick(at: .ST_C, plan(model, id))
        #expect(chosen?.player == benched.player && chosen?.isOverride == true)
        #expect(lineup(plan(model, model.fixtures[1].id))?.picks.contains { $0.isOverride } == false)

        // Setting another replaces him.
        let next = model.candidates(for: .ST_C, in: id).first { $0.unavailable == nil && $0.player != benched.player }!
        model.setOverride(next.player, at: .ST_C, in: id)
        #expect(model.fixtures[0].overrides == [.ST_C: next.player])
        #expect(pick(at: .ST_C, plan(model, id))?.player == next.player)
    }

    @Test func clearingAnOverrideRestoresThePick() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let id = model.fixtures[0].id
        let before = model.planState
        guard let original = pick(at: .ST_C, plan(model, id)) else { return }
        let other = model.candidates(for: .ST_C, in: id).first { $0.unavailable == nil && $0.player != original.player }!
        model.setOverride(other.player, at: .ST_C, in: id)
        #expect(model.planState != before)
        model.setOverride(nil, at: .ST_C, in: id)
        #expect(model.fixtures[0].overrides.isEmpty)
        #expect(model.planState == before)
    }

    @Test func aRejectedPlayerDoesNotStartThatFixtureOnly() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        // A player who holds one slot in both matches, so one left out of the first is seen in the second. (It was the
        // goalkeeper until 28 November 2026; the sample's one goalkeeper is injured and the outfield player who stands
        // in goal now changes between the two matches.)
        let first = lineup(plan(model, ids[0]))?.picks ?? []
        let held = try #require(first.first { $0.slot != .GK && pick(at: $0.slot, plan(model, ids[1]))?.player == $0.player })
        let player = held.player

        model.reject(player, in: ids[0])
        #expect(model.fixtures[0].rejected == [player])
        #expect(t.reopened().fixtures[0].rejected == [player])
        #expect(lineup(plan(model, ids[0]))?.picks.contains { $0.player == player } == false)
        // The second match is not one he is rejected for. (He started it until 3 December 2026. Since a match's sharpness
        // gain was taken from the owner's save, rested from the first match he is left out of the second for the
        // sharpness the others gained in it, not for the rejection.)
        let second = lineup(plan(model, ids[1]))
        let reason = second?.omissions.first { $0.player == player }?.reason
        #expect(second?.picks.contains { $0.player == player } == true || reason?.contains("sharpness") == true)
        #expect(reason?.contains("rejected") != true)
        #expect(model.fixtures[1].rejected.isEmpty)
    }

    @Test func allowingHimAgainRestoresThePick() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let id = model.fixtures[0].id
        let before = model.planState
        guard let keeper = pick(at: .GK, plan(model, id))?.player else { return }
        model.reject(keeper, in: id)
        #expect(model.planState != before)
        model.allow(keeper, in: id)
        #expect(model.fixtures[0].rejected.isEmpty)
        #expect(model.planState == before)
    }

    @Test func aRejectedPlayerWhoHasLeftIsKeptWithoutFailing() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 1, t)
        let id = model.fixtures[0].id
        let gone = PlayerID(key: "nobody of that name")
        model.reject(gone, in: id)
        #expect(model.fixtures[0].rejected == [gone])
        #expect(lineup(plan(model, id))?.picks.count == 11)
    }

    @Test func anOverrideNamingAPlayerWhoHasLeftIsReportedAsIgnored() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 1, t)
        let id = model.fixtures[0].id
        let before = pick(at: .D_L, plan(model, id))
        let gone = PlayerID(key: "nobody of that name")
        model.setOverride(gone, at: .D_L, in: id)
        #expect(model.fixtures[0].overrides[.D_L] == gone)
        #expect(plan(model, id)?.ignoredOverrides
            == [IgnoredOverride(slot: .D_L, sentence: "The player chosen for left back is no longer in the squads.")])
        #expect(pick(at: .D_L, plan(model, id)) == before)
    }

    @Test func anIgnoredOverrideNamesThePlayerTheSlotAndTheEnginesReason() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 1, t)
        let id = model.fixtures[0].id
        // A player out on loan is the one choice the engine never uses: he is at another club.
        let away = model.players.compactMap { player -> (Player, String)? in
            if case .loanedOut(let club) = model.squad.book.loanStatus(of: player, override: model.settings.clubOverride) {
                (player, club)
            } else {
                nil
            }
        }.first
        guard let (loaned, club) = away, let striker = model.players.first(where: { $0.name == "Tyrone Marsh" }) else {
            Issue.record("the capture's player out on loan or its striker is missing"); return
        }
        model.setOverride(loaned.id, at: .GK, in: id)
        model.setOverride(striker.id, at: .AM_C, in: id)
        model.setOverride(striker.id, at: .ST_C, in: id)
        model.setOverride(PlayerID(key: "nobody of that name"), at: .D_L, in: id)
        #expect(plan(model, id)?.ignoredOverrides == [
            IgnoredOverride(slot: .GK,
                            sentence: "\(loaned.name) at goalkeeper: on loan at \(club), which cannot be overruled."),
            IgnoredOverride(slot: .D_L, sentence: "The player chosen for left back is no longer in the squads."),
            IgnoredOverride(slot: .AM_C,
                            sentence: "Tyrone Marsh at central attacking midfield: because he is fixed in another slot too."),
            IgnoredOverride(slot: .ST_C, sentence: "Tyrone Marsh at striker: because he is fixed in another slot too."),
        ])
    }

    // MARK: Confirm and unlock

    @Test func confirmingLocksTheLineupAndTakesItOutOfReplanning() throws {
        let model = try sample()
        let ids = model.fixtures.map(\.id)
        guard let planned = lineup(plan(model, ids[0])) else { return }

        model.confirm(ids[0])
        guard let record = record(plan(model, ids[0])) else { return }
        #expect(model.history.last == record)
        #expect(record.lineup.fixture == ids[0] && record.lineup.date == model.fixtures[0].date)
        #expect(record.lineup.starters.count == 11)
        #expect(record.lineup.starters == Dictionary(uniqueKeysWithValues: planned.picks.map { ($0.slot, $0.player) }))
        #expect(record.names.count == 11)
        #expect(record.names == Dictionary(uniqueKeysWithValues: planned.picks.map { ($0.player, $0.name) }))
        #expect(record.tacticName == model.primaryTactic?.tactic.name)
        #expect(plans(model).count == 5)
        #expect(plans(model).dropFirst().allSatisfy { lineup($0) != nil })

        var settings = model.settings
        settings.conditionFloor = 0.99
        model.update(settings)
        #expect(self.record(plan(model, ids[0])) == record)
        // At 99% the confirmed match's starters, tired by it, would be left out of the next fixture below the floor.
        settings.conditionFloor = nil
        model.update(settings)

        // The next fixture counts the confirmed match: its starters come to it less fresh than with that match gone.
        // (Until 2 December 2026 this read the run of starts on a pick's reasons; with a place out of position costing
        // little, none of the confirmed starters is picked again on a run in the sample.)
        let without = try sample()
        without.deleteFixture(ids[0])
        func fitness(_ plan: FixturePlan?) -> [PlayerID: ProjectedFitness] {
            guard case .planned(_, let fitness)? = plan?.body else { return [:] }
            return fitness
        }
        let counted = fitness(plan(model, ids[1])), uncounted = fitness(plan(without, ids[1]))
        #expect(!counted.isEmpty && !uncounted.isEmpty)
        #expect(record.lineup.starters.values.contains { player in
            guard let with = counted[player], let gone = uncounted[player] else { return false }
            return with.condition < gone.condition && with.daysSinceMatch != nil
        })
    }

    @Test func confirmingWritesTheHistoryAndOnlyAPlannedLineupCanBeConfirmed() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 3, t)
        let ids = model.fixtures.map(\.id)
        model.confirm(ids[0])
        #expect(model.history.count == 1)
        #expect(t.reopened().history == model.history)

        let history = model.history
        model.confirm(ids[0])   // already confirmed
        #expect(model.history == history)
        var settings = model.settings
        settings.plan.horizon = 1
        model.update(settings)
        model.confirm(ids[2])   // beyond the horizon
        #expect(model.history == history)
        model.confirm(FixtureID("no such fixture"))
        #expect(model.history == history)
        settings.plan.horizon = 0
        model.update(settings)
        model.confirm(ids[1])   // the plan failed
        #expect(model.history == history)
    }

    @Test func onlyTheEarliestPlannedFixtureCanBeConfirmed() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 3, t)
        let ids = model.fixtures.map(\.id)
        #expect(model.canConfirm(ids[0]) && model.whyNotConfirm(ids[0]) == nil)
        #expect(!model.canConfirm(ids[1]))
        #expect(model.whyNotConfirm(ids[1]) == "Confirm the earlier match against Opponent 1 first.")
        model.confirm(ids[1])
        #expect(model.history.isEmpty)

        model.confirm(ids[0])
        #expect(!model.canConfirm(ids[0]) && model.whyNotConfirm(ids[0]) == nil)   // confirmed, not planned
        #expect(model.canConfirm(ids[1]) && model.whyNotConfirm(ids[1]) == nil)
        #expect(model.whyNotConfirm(ids[2]) == "Confirm the earlier match against Opponent 2 first.")
        #expect(!model.canConfirm(FixtureID("no such fixture")) && model.whyNotConfirm(FixtureID("no such fixture")) == nil)
    }

    @Test func unlockingPlansItAgainWithItsChoices() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let id = model.fixtures[0].id
        guard let keeper = pick(at: .GK, plan(model, id))?.player else { return }
        model.reject(keeper, in: id)
        let before = model.planState
        model.confirm(id)
        #expect(model.planState != before)
        #expect(model.fixtures[0].rejected == [keeper])

        model.unlock(id)
        #expect(model.history.isEmpty)
        #expect(t.reopened().history.isEmpty)
        #expect(model.planState == before)
        #expect(lineup(plan(model, id))?.picks.contains { $0.player == keeper } == false)
    }

    @Test func aConfirmedLineupKeepsItsNamesAfterThePlayersLeave() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let id = model.fixtures[0].id
        model.confirm(id)
        guard let record = record(plan(model, id)) else { return }

        // The U21 squad imported as the first team: the first team's players are no longer in the squads.
        t.importSquad(.firstTeam, paste: try Captures.u21, grids: try Captures.u21Grids)
        let present = Set(model.players.map(\.id))
        #expect(record.lineup.starters.values.contains { !present.contains($0) })
        // Only what the import says about the squads changes: the first team is no longer awaited.
        var kept = record
        kept.awaitingImport = [.u21]
        #expect(self.record(plan(model, id)) == kept)
    }

    // MARK: Things that point at something gone, and failures

    @Test func aFixtureWhoseTacticWasDeletedUsesThePrimaryAndSaysSo() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        guard let primary = model.primaryTactic, let copy = model.duplicateTactic(primary.id) else { return }
        var own = model.fixtures[0]
        own.tacticID = copy
        model.update(own)
        var gone = model.fixtures[1]
        gone.tacticID = UUID()
        model.update(gone)

        let plans = plans(model)
        #expect(plans[0].tacticName == "\(primary.tactic.name) copy" && !plans[0].usesPrimaryBecauseItsTacticWasDeleted)
        #expect(plans[1].tacticName == primary.tactic.name && plans[1].usesPrimaryBecauseItsTacticWasDeleted)
        #expect(lineup(plans[1])?.picks.count == 11)
    }

    @Test func anUnconfirmedFixtureBeforeTheImportIsMissedAndThePlanGoesOn() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        model.moveToday(by: 2)
        #expect(plans(model).allSatisfy { lineup($0) != nil })   // the plan starts from the import, not the game's date
        try t.importFirstTeam()

        let plans = plans(model)
        #expect(plans.map(\.id) == ids)
        // It was planned before the import, so its eleven is remembered.
        #expect(model.fixtures[0].lastPlanned != nil)
        #expect(plans[0].body == .missed(model.fixtures[0].lastPlanned))
        #expect(plans[0].tacticName == model.primaryTactic?.tactic.name)
        #expect(plans[0].missedNote?.hasPrefix("This match is before the squad was last imported and its lineup was never confirmed.") == true)
        #expect(lineup(plans[1])?.picks.count == 11)
        #expect(plans[1].missedNote == nil)

        // The missed match is not planned, so it offers no one to choose by rating; its eleven can be confirmed, and so
        // can the next to play.
        #expect(model.canConfirm(ids[0]) && model.whyNotConfirm(ids[0]) == nil)
        #expect(model.candidates(for: .GK, in: ids[0]).isEmpty)
        #expect(model.canConfirm(ids[1]))

        // Moving its date back on makes it a fixture to plan again.
        var fixture = model.fixtures[0]
        fixture.date = TestModel.today.adding(days: 3)
        model.update(fixture)
        #expect(self.plans(model).allSatisfy { lineup($0) != nil })
    }

    @Test func twoFixturesToPlanOnOneDayStopThePlanInTheOwnersWords() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 3, t)
        // A confirmed match is history, so a fixture to plan on its day is no clash.
        model.confirm(model.fixtures[0].id)
        model.addFixture(date: model.fixtures[0].date, opponent: "Opponent E", importance: .low)
        #expect(plans(model).count == 4)

        model.addFixture(date: TestModel.today.adding(days: 7), opponent: "Opponent F", importance: .low)
        let clash = model.addFixture(date: TestModel.today.adding(days: 4), opponent: "Opponent B", importance: .low)
        // The earliest such day, Tue 17 Nov, before Fri 20 Nov; its opponents in alphabetical order.
        #expect(model.planState == .failed(["Two matches are on Tue 17 Nov: against Opponent 2 and against Opponent B. "
            + "A club plays one match a day: change one of the dates on the Fixtures screen."], fix: .fixtures))
        model.deleteFixture(clash)
        #expect(model.planState == .failed(["Two matches are on Fri 20 Nov: against Opponent 3 and against Opponent F. "
            + "A club plays one match a day: change one of the dates on the Fixtures screen."], fix: .fixtures))
    }

    @Test func aConfirmedFixtureBeforeTheImportDoesNotStopThePlan() throws {
        let model = try SampleData.modelWithPastFixtures(repositoryRoot: Captures.repositoryRoot)
        let plans = plans(model)
        #expect(record(plans.first) != nil)
        #expect(plans.dropFirst().allSatisfy { lineup($0) != nil })
    }

    @Test func aSettingOutOfRangeStopsThePlanWithTheEnginesSentence() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 1, t)
        var settings = model.settings
        settings.plan.horizon = 0
        model.update(settings)
        #expect(model.planState == .failed([ErrorDescriptions.describe(
            PlanError.badSettings(["Horizon must be at least 1 fixture, but is 0"]))], fix: .settings))
        settings.plan.horizon = 5
        model.update(settings)
        #expect(plans(model).count == 1)
    }

    @Test func aPlanFailingForAMissingPlayerValuePointsToTheSquadNotSettings() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 1, t)
        #expect(plans(model).count == 1)
        // Planning reads Professionalism for every player of the club's own aged 23 or under.
        var players = try #require(model.squad.book.current[.firstTeam])
        let index = try #require(players.firstIndex { $0.age <= EngineParameters.fm27.developingUpToAge.value })
        let name = players[index].name
        players[index].attributes[.professionalism] = nil
        _ = model.squad.book.apply(ImportResult(grid: "test", players: players, warnings: [], money: .weeklyPounds),
                                   to: .firstTeam)
        model.replan()
        #expect(model.planState == .failed(
            [ErrorDescriptions.describe(RatingError.missingAttribute(player: name, attribute: .professionalism))],
            fix: .squad))
        #expect(MatchPresentation.notReady(model.planState)?.screen == .squad)
    }

    @Test func eachPlanFailureOffersTheFixThatPutsItRight() {
        func fix(_ error: any Error) -> Screen?? {
            guard case .failed(let sentences, let fix) = AppModel.failedPlan(error) else { return nil }
            #expect(sentences == [ErrorDescriptions.describe(error)])
            return .some(fix)
        }
        // A player's data: put right by importing his squad again.
        #expect(fix(RatingError.missingAttribute(player: "Alice Smith", attribute: .ambition)) == .squad)
        #expect(fix(RatingError.missingFamiliarity(player: "Alice Smith", position: .goalkeeper)) == .squad)
        #expect(fix(DuplicatePlayerError(id: .fmrte(7), names: ["Alice Smith", "Bob Jones"])) == .squad)
        // The fixtures: put right on the Fixtures screen.
        let day = Day(year: 2026, month: 11, day: 17)!
        #expect(fix(PlanError.fixtureBeforeSnapshot(FixtureID("a"), date: day, asOf: day.adding(days: 1))) == .fixtures)
        #expect(fix(PlanError.fixturesOnTheSameDay(FixtureID("a"), FixtureID("b"), day)) == .fixtures)
        // No screen changes a fixture's id: no fix is offered.
        #expect(fix(PlanError.duplicateFixtureID(FixtureID("a"))) == .some(nil))
        // The settings, and the engine's parameters, which only the condition floor in Settings changes.
        #expect(fix(PlanError.badSettings(["Development must be between 0 and 1, but is 2.0"])) == .settings)
        #expect(fix(PlanError.badParameters(["conditionCost is empty"])) == .settings)
    }

    @Test func aPlayersDataPointsToTheSameScreenForThePlanAndTheAdvice() {
        let errors: [any Error] = [RatingError.missingAttribute(player: "Alice Smith", attribute: .ambition),
                                   RatingError.missingFamiliarity(player: "Alice Smith", position: .goalkeeper),
                                   DuplicatePlayerError(id: .fmrte(7), names: ["Alice Smith", "Bob Jones"])]
        for error in errors {
            #expect(AppModel.failedPlan(error) == .failed([ErrorDescriptions.describe(error)], fix: .squad))
            #expect(AppModel.failedAdvice(error) == .failed([ErrorDescriptions.describe(error)], fix: .squad))
        }
    }

    @Test func aPlanFailureWithNoFixOffersNoButton() throws {
        let notReady = try #require(MatchPresentation.notReady(.failed(["Bad."], fix: nil)))
        #expect(notReady == NotReady(message: "The plan could not be worked out.", problems: ["Bad."], isFailure: true,
                                     action: nil, screen: nil))
        #expect(MatchPresentation.notReady(.failed(["Bad."], fix: .fixtures))?.action == "Go to Fixtures")
    }

    @Test func theConditionFloorSettingChangesWhoIsLeftOut() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        // At the second fixture the first one's starters are below full condition.
        let id = model.fixtures[1].id
        guard let before = lineup(plan(model, id)) else { return }
        #expect(!before.omissions.contains(where: isBelowTheFloor))

        var settings = model.settings
        settings.conditionFloor = 0.99
        model.update(settings)
        guard let after = lineup(plan(model, id)) else { return }
        let floored = after.omissions.filter(isBelowTheFloor)
        #expect(!floored.isEmpty)
        #expect(floored.allSatisfy { $0.reason.hasSuffix("is below the 99% floor") })
        #expect(!after.picks.contains { pick in floored.contains { $0.player == pick.player } })

        settings.conditionFloor = nil
        model.update(settings)
        #expect(lineup(plan(model, id)) == before)
    }

    // MARK: Candidates

    @Test func candidatesWhoCanPlayComeFirstBestFirstThenThoseWhoCannotBestFirst() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let id = model.fixtures[0].id
        let candidates = model.candidates(for: .GK, in: id)
        let ratings = candidates.compactMap(\.rating)
        #expect(ratings.count == candidates.count)
        let canPlay = candidates.prefix { $0.unavailable == nil }
        let cannot = candidates.dropFirst(canPlay.count)
        #expect(!canPlay.isEmpty && !cannot.isEmpty)
        #expect(cannot.allSatisfy { $0.unavailable != nil })
        #expect(candidates.allSatisfy { $0.value != nil })
        #expect(canPlay.map { $0.rating ?? 0 } == canPlay.map { $0.rating ?? 0 }.sorted(by: >))
        #expect(cannot.map { $0.rating ?? 0 } == cannot.map { $0.rating ?? 0 }.sorted(by: >))
        // The injured keeper is the best rated in goal, yet comes after everyone who can play.
        #expect(ratings.max() == cannot.first?.rating)
        #expect(Set(candidates.map(\.player)).count == candidates.count)

        let onLoan = model.players.filter {
            if case .loanedOut = model.squad.book.loanStatus(of: $0, override: model.settings.clubOverride) { true } else { false }
        }
        #expect(!onLoan.isEmpty)
        #expect(candidates.count == model.players.count - onLoan.count)
        #expect(!candidates.contains { c in onLoan.contains { $0.id == c.player } })

        guard let injured = model.players.first(where: \.isInjured) else { Issue.record("no injured player"); return }
        let his = candidates.first { $0.player == injured.id }
        #expect(his?.unavailable == "injured")
        #expect(his?.canBeChosen == true)
        #expect(his?.name == injured.name && his?.squad == injured.squad)
        #expect((his?.rating ?? 0) > 0)

        let picked = pick(at: .GK, plan(model, id))
        let pickedCandidate = candidates.first { $0.player == picked?.player }
        #expect(pickedCandidate?.unavailable == nil)
        #expect(pickedCandidate?.canBeChosen == true)
        #expect(pickedCandidate?.rating == picked?.rating.value)
        #expect(pickedCandidate?.value == picked?.value)
        #expect(pickedCandidate?.working == picked.map { Array($0.reasons.dropFirst()) })
    }

    @Test func aCandidateIsWorthWhatHisTokenShowsOnceHeIsChosen() throws {
        // The owner's report of 26 November 2026: the picker showed a player at 117.2, his rating at full fitness, and
        // the pitch showed 110.8 once he was chosen. The picker's current rating is the figure the pitch will show.
        let t = try TestModel()
        let model = try squad(fixtures: 3, t)
        // The second fixture: its fitness is projected and the first one's starters carry a start into it.
        let id = model.fixtures[1].id
        let before = try #require(lineup(plan(model, id)))
        let starters = Set(before.picks.map(\.player))
        for slot in [SlotID.ST_C, .D_CL, .DM_L] {
            let candidates = model.candidates(for: slot, in: id)
            // Every starter is listed at the value his own token shows where he holds the slot.
            let holder = try #require(before.picks.first { $0.slot == slot })
            #expect(candidates.first { $0.player == holder.player }?.value == holder.value)

            // Someone outside the eleven whose value is not his rating: chosen, his token shows the picker's figure.
            let outside = candidates.first { c in
                c.unavailable == nil && !starters.contains(c.player) && c.value != c.rating
            }
            let benched = try #require(outside, "nobody outside the eleven at \(slot) has a value that differs from his rating")
            #expect(!benched.working.isEmpty)
            _ = model.choose(benched.player, at: slot, in: id)
            let chosen = try #require(pick(at: slot, plan(model, id)))
            #expect(chosen.player == benched.player && chosen.isOverride)
            #expect(chosen.value == benched.value)
            #expect(chosen.rating.value == benched.rating)
            #expect(Array(chosen.reasons.dropFirst()) == benched.working + ["Chosen by you"])
            // Choosing him changes nobody's figure in the picker.
            #expect(model.candidates(for: slot, in: id).map(\.value) == candidates.map(\.value))
            _ = model.clearChoice(at: slot, in: id)
        }
    }

    @Test func aPlayerARuleLeavesOutIsListedAtWhatHeWouldShowIfChosen() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let id = model.fixtures[0].id
        guard let injured = model.players.first(where: \.isInjured) else { Issue.record("no injured player"); return }
        let his = model.candidates(for: .GK, in: id).first { $0.player == injured.id }
        let listed = try #require(his)
        #expect(listed.unavailable == "injured")
        _ = model.choose(injured.id, at: .GK, in: id)
        #expect(pick(at: .GK, plan(model, id))?.value == listed.value)
    }

    @Test func anInjuredPlayerTheOwnerChoosesStartsInThatMatchOnly() throws {
        // The game can pass an injured player fit to play, and FMRTE only says that he is injured.
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        guard let injured = model.players.first(where: \.isInjured) else { Issue.record("no injured player"); return }
        #expect(pick(at: .GK, plan(model, ids[0]))?.player != injured.id)

        let selection = model.choose(injured.id, at: .GK, in: ids[0])
        #expect(selection != nil)
        let chosen = try #require(pick(at: .GK, plan(model, ids[0])))
        #expect(chosen.player == injured.id)
        #expect(chosen.isOverride)
        #expect(chosen.reasons.last == "Chosen by you, overriding: injured")
        #expect(plan(model, ids[0])?.ignoredOverrides.isEmpty == true)
        // He is still shown as injured in the picker, and is not picked where the owner has not chosen him.
        #expect(model.candidates(for: .GK, in: ids[0]).first { $0.player == injured.id }?.unavailable == "injured")
        #expect(pick(at: .GK, plan(model, ids[1]))?.player != injured.id)
    }

    @Test func aCandidateARuleLeavesOutCanBeChosen() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        guard let keeper = pick(at: .GK, plan(model, ids[0]))?.player else { return }
        model.reject(keeper, in: ids[0])
        let rejected = model.candidates(for: .GK, in: ids[0]).first { $0.player == keeper }
        #expect(rejected?.unavailable == "rejected for this fixture")
        #expect(rejected?.canBeChosen == true)
    }

    @Test func aCandidateWhoCannotPlaySaysSoAsHisLeftOutLineWould() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        guard let keeper = pick(at: .GK, plan(model, ids[0]))?.player else { return }
        model.reject(keeper, in: ids[0])
        #expect(model.candidates(for: .GK, in: ids[0]).first { $0.player == keeper }?.unavailable == "rejected for this fixture")
        #expect(model.candidates(for: .GK, in: ids[1]).first { $0.player == keeper }?.unavailable == nil)

        var settings = model.settings
        settings.conditionFloor = 0.99
        model.update(settings)
        // The second fixture's fitness is projected, so a floor reason says so, as the selector's does.
        guard let second = lineup(plan(model, ids[1])),
              let floored = second.omissions.first(where: isBelowTheFloor) else {
            Issue.record("nobody below the floor at the second fixture"); return
        }
        let candidate = model.candidates(for: floored.slot, in: ids[1]).first { $0.player == floored.player }
        #expect(candidate?.unavailable.map { "Left out: " + $0 } == floored.reason)
        #expect(candidate?.unavailable?.hasPrefix("projected condition") == true)
    }

    @Test func aPlayerWhoCannotBeRatedStaysLastWithTheEnginesSentence() throws {
        let t = try TestModel()
        try t.importFirstTeam()
        let players = Array(t.model.players.prefix(4))
        let unrated = players[1].name
        let candidates = AppModel.ranked(players, worth: { player in
            if player.name == unrated { throw RatingError.missingAttribute(player: player.name, attribute: .pace) }
            return CandidateWorth(rating: Double(player.name.count), value: Double(player.name.count), working: [])
        }, ruledOut: { _ in nil })
        #expect(candidates.count == 4)
        #expect(candidates.last?.name == unrated)
        #expect(candidates.last?.rating == nil && candidates.last?.value == nil)
        #expect(candidates.last?.canBeChosen == false)
        #expect(candidates.last?.unavailable
            == ErrorDescriptions.describe(RatingError.missingAttribute(player: unrated, attribute: .pace)))
        #expect(candidates.dropLast().allSatisfy { $0.rating != nil && $0.unavailable == nil })
    }

    @Test func aPlayerWhoCannotPlayComesAfterThoseWhoCanAndBeforeThoseWhoCannotBeRated() throws {
        let t = try TestModel()
        try t.importFirstTeam()
        let players = Array(t.model.players.prefix(4))
        let candidates = AppModel.ranked(players, worth: { player in
            if player.id == players[3].id { throw RatingError.missingAttribute(player: player.name, attribute: .pace) }
            let value = [players[0].id: 50.0, players[1].id: 90, players[2].id: 70][player.id]!
            return CandidateWorth(rating: value, value: value, working: [])
        }, ruledOut: { $0.id == players[1].id ? (reason: "injured", canBeOverruled: true) : nil })
        #expect(candidates.map(\.player) == [players[2].id, players[0].id, players[1].id, players[3].id])
        #expect(candidates.map(\.canBeChosen) == [true, true, true, false])
    }

    @Test func candidatesAreRankedByFullFitnessRatingAndCarryTheirCurrentOne() throws {
        // The better player at full fitness is tired and has started twice running: he stays first, and his current
        // rating beside it shows he is worth less on the day (the owner's choice of 26 November 2026: both columns).
        let t = try TestModel()
        try t.importFirstTeam()
        let players = Array(t.model.players.prefix(3))
        let worths = [players[0].id: CandidateWorth(rating: 117.2, value: 99.4, working: ["Condition 93% (×0.96)"]),
                      players[1].id: CandidateWorth(rating: 114.9, value: 114.9, working: []),
                      players[2].id: CandidateWorth(rating: 105.0, value: 104.0, working: ["Sharpness 94% (×0.98)"])]
        let candidates = AppModel.ranked(players, worth: { worths[$0.id]! }, ruledOut: { _ in nil })
        #expect(candidates.map(\.player) == [players[0].id, players[1].id, players[2].id])
        #expect(candidates.map(\.rating) == [117.2, 114.9, 105.0])
        #expect(candidates.map(\.value) == [99.4, 114.9, 104.0])
        #expect(candidates.map(\.working) == [["Condition 93% (×0.96)"], [], ["Sharpness 94% (×0.98)"]])
    }

    @Test func aFixtureWithNoPlannedLineupHasNoCandidates() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 3, t)
        let ids = model.fixtures.map(\.id)
        model.confirm(ids[0])
        #expect(model.candidates(for: .GK, in: ids[0]).isEmpty)   // confirmed
        #expect(model.candidates(for: .M_C, in: ids[1]).isEmpty)  // not a slot of the tactic
        #expect(model.candidates(for: .GK, in: FixtureID("no such fixture")).isEmpty)
        var settings = model.settings
        settings.plan.horizon = 1
        model.update(settings)
        #expect(!model.candidates(for: .GK, in: ids[1]).isEmpty)
        #expect(model.candidates(for: .GK, in: ids[2]).isEmpty)   // beyond the horizon
    }

    // MARK: Following every change

    @Test func thePlanFollowsEveryChange() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 3, t)
        var state = model.planState
        #expect(plans(model).count == 3)

        func changed(_ what: String, sourceLocation: SourceLocation = #_sourceLocation) {
            #expect(model.planState != state, "\(what) did not change the plan", sourceLocation: sourceLocation)
            state = model.planState
        }

        // The game's date alone does not move the plan's starting day; an import on the new date does.
        let planned = model.timesPlanned
        model.moveToday(by: 1)
        #expect(model.planState == state && model.timesPlanned == planned)
        try t.importFirstTeam()
        changed("An import")

        guard var tactic = model.primaryTactic else { Issue.record("no primary tactic"); return }
        tactic.tactic.inPossession[.AM_L] = "Winger"
        model.update(tactic)
        changed("A tactic edit")

        var fixture = model.fixtures[1]
        fixture.importance = .high
        model.update(fixture)
        changed("A fixture edit")

        var settings = model.settings
        settings.plan.horizon = 2
        model.update(settings)
        changed("A settings change")

        model.deleteFixture(model.fixtures[0].id)
        changed("Deleting a fixture")
        model.addFixture(date: TestModel.today.adding(days: 2), opponent: "Thame United", importance: .low)
        changed("Adding a fixture")
        var draft = FixtureDraft(date: TestModel.today.adding(days: 3))
        draft.opponent = "Kidlington"
        model.save(draft)
        changed("Saving a new fixture")

        let copy = model.duplicateTactic(tactic.id)!
        fixture = model.fixtures[0]
        fixture.tacticID = copy
        model.update(fixture)
        changed("A fixture moved to another tactic")
        model.deleteTactic(copy)
        changed("Deleting the tactic a fixture used")

        let other = model.addTactic(named: "Starter")
        model.makePrimary(other)
        changed("Another tactic made primary")
        #expect(plans(model).allSatisfy { $0.tacticName == "Starter" })
    }

    @Test func onlySettingsThePlanReadsReplan() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 1, t)
        let state = model.planState
        var count = model.timesPlanned

        model.moveToday(by: 1)
        var settings = model.settings
        settings.fmrteConfigPath = "/somewhere/else/config.json"
        settings.clubName = "  Oxford City "   // the same club once trimmed
        model.update(settings)
        #expect(model.timesPlanned == count)
        #expect(model.planState == state)

        for change in [{ (s: inout AppSettings) in s.plan.stability = 0.9 },
                       { $0.conditionFloor = 0.9 },
                       { $0.clubName = "Banbury United" },
                       { $0.primaryTacticID = UUID() }] {
            settings = model.settings
            change(&settings)
            model.update(settings)
            #expect(model.timesPlanned == count + 1)
            count = model.timesPlanned
        }
        #expect(model.planState == .needsTactic(["No tactic is the primary one. Make one primary on the Tactics screen."]))
    }

    @Test func anUnsavedTacticChangeDoesNotChangeThePlan() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 1, t)
        let before = model.planState
        guard let id = model.primaryTactic?.id, var draft = model.draft(for: id) else { return }
        draft.setRole("Winger", at: .AM_L, in: .inPossession)
        model.setDraft(draft, for: id)
        #expect(model.hasUnsavedChanges(id))
        #expect(model.planState == before)
        model.saveDraft(id)
        #expect(model.planState != before)
    }

    // MARK: A confirmed match before the next import

    @Test func confirmingAMatchKeepsItsLoadInLaterFixtures() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        guard let first = lineup(plan(model, ids[0])) else { return }
        let before = fitness(plan(model, ids[1]))

        model.confirm(ids[0])
        #expect(model.history.first?.awaitingImport == [.firstTeam, .u21])
        let after = fitness(plan(model, ids[1]))
        #expect(first.picks.count == 11)
        for pick in first.picks {
            guard let was = before[pick.player], let now = after[pick.player] else {
                Issue.record("no fitness for \(pick.name)"); continue
            }
            #expect(abs(now.condition - was.condition) < 1e-9, "\(pick.name)")
            #expect(abs(now.sharpness - was.sharpness) < 1e-9, "\(pick.name)")
            #expect(abs(now.jadedness - was.jadedness) < 1e-9, "\(pick.name)")
            #expect(now.daysSinceMatch == was.daysSinceMatch, "\(pick.name)")
        }
    }

    @Test func importingASquadAgainStopsCountingTheMatchForThatSquadOnly() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        // A U21 player fixed in the first match, so it has a starter from each squad.
        guard let youngster = model.candidates(for: .ST_C, in: ids[0]).first(where: { $0.squad == .u21 && $0.unavailable == nil }) else {
            Issue.record("no available U21 striker"); return
        }
        model.setOverride(youngster.player, at: .ST_C, in: ids[0])
        guard let first = lineup(plan(model, ids[0])),
              let senior = first.picks.first(where: { pick in model.players.first { $0.id == pick.player }?.squad == .firstTeam }) else {
            Issue.record("no first-team starter"); return
        }
        #expect(first.picks.contains { $0.player == youngster.player })
        model.confirm(ids[0])

        // Confirming moved the game's date up to the match's, so the import after it is dated that day.
        #expect(model.settings.currentDate == model.fixtures[0].date)
        func rested(_ id: PlayerID, from day: Day, justPlayed: Bool = false) throws -> ProjectedFitness {
            let player = try #require(model.players.first { $0.id == id })
            return try FitnessProjection.afterDays(
                day.days(to: model.fixtures[1].date), ProjectedFitness(player, justPlayed: justPlayed), player: player,
                training: model.settings.plan.training, parameters: model.planParameters)
        }
        #expect(try #require(fitness(plan(model, ids[1]))[senior.player]).condition
            < rested(senior.player, from: TestModel.today).condition)
        let restedSenior = try rested(senior.player, from: model.fixtures[0].date)
        let restedYoungster = try rested(youngster.player, from: model.fixtures[0].date)

        try t.importFirstTeam()
        #expect(model.history.first?.awaitingImport == [.u21])
        #expect(t.reopened().history.first?.awaitingImport == [.u21])
        let afterFirstTeam = fitness(plan(model, ids[1]))
        #expect(afterFirstTeam[senior.player] == restedSenior)
        #expect(try #require(afterFirstTeam[youngster.player]).condition < restedYoungster.condition)
        #expect(model.fitnessNote != nil)

        try t.importU21()
        #expect(model.history.first?.awaitingImport == [])
        // Both squads now hold the match: its starters start the plan as having just played, the night after it first.
        #expect(fitness(plan(model, ids[1]))[youngster.player]
            == (try rested(youngster.player, from: model.fixtures[0].date, justPlayed: true)))
        #expect(model.fitnessNote == nil)
    }

    @Test func unlockingRemovesTheLoadWithTheRecord() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        let before = model.planState
        model.confirm(ids[0])
        #expect(model.fitnessNote != nil)
        model.unlock(ids[0])
        #expect(model.planState == before)
        #expect(model.fitnessNote == nil)
        // Confirmed again, the load comes back; deleting the fixture removes it with the record.
        model.confirm(ids[0])
        model.deleteFixture(ids[0])
        #expect(model.fitnessNote == nil)
        guard let second = plans(model).first else { return }
        #expect(fitness(second).values.allSatisfy { $0.daysSinceMatch == nil })
    }

    /// Leaves out of the fixture every non-first-team player the plan starts in it, until it starts none.
    private func firstTeamOnly(_ model: AppModel, _ id: FixtureID) throws {
        for _ in 0..<20 {
            let young = (lineup(plan(model, id))?.picks ?? []).filter { pick in
                model.players.first { $0.id == pick.player }?.squad != .firstTeam
            }
            if young.isEmpty { return }
            for pick in young { model.reject(pick.player, in: id) }
        }
        Issue.record("the fixture still starts players from outside the first team")
    }

    @Test func theNoteNamesTheMatchesAndTheSquadToImport() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 3, t)
        let ids = model.fixtures.map(\.id)
        #expect(model.fitnessNote == nil)
        try firstTeamOnly(model, ids[0])
        model.confirm(ids[0])
        try firstTeamOnly(model, ids[1])
        model.confirm(ids[1])
        #expect(model.fitnessNote == "The matches against Opponent 1 and Opponent 2 were confirmed after the first team "
            + "was last imported. Their starters from that squad are counted as having played 90 minutes; import the first "
            + "team again for their real fitness.")
        model.unlock(ids[1])
        #expect(model.fitnessNote == "The match against Opponent 1 was confirmed after the first team was last imported. "
            + "Its starters from that squad are counted as having played 90 minutes; import the first team again for their "
            + "real fitness.")
    }

    @Test func theNoteIsNilOnceEveryCountedStartersSquadIsImported() throws {
        // All the starters are first team: importing the first team again leaves nothing counted, though the record
        // still awaits the U21 squad.
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        try firstTeamOnly(model, model.fixtures[0].id)
        model.confirm(model.fixtures[0].id)
        #expect(model.history.first?.awaitingImport == [.firstTeam, .u21])
        #expect(model.fitnessNote != nil)
        try t.importFirstTeam()
        #expect(model.history.first?.awaitingImport == [.u21])
        #expect(model.fitnessNote == nil)
    }

    @Test func theNoteNamesEverySquadWithACountedStarter() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        guard let youngster = model.candidates(for: .ST_C, in: ids[0]).first(where: { $0.squad == .u21 && $0.unavailable == nil }) else {
            Issue.record("no available U21 striker"); return
        }
        model.setOverride(youngster.player, at: .ST_C, in: ids[0])
        let squads = Set((lineup(plan(model, ids[0]))?.picks ?? []).compactMap { pick in
            model.players.first { $0.id == pick.player }?.squad
        })
        try #require(squads == [.firstTeam, .u21])
        model.confirm(ids[0])
        #expect(model.fitnessNote == "The match against Opponent 1 was confirmed after the first team and the U21s were "
            + "last imported. Its starters from those squads are counted as having played 90 minutes; import them again for "
            + "their real fitness.")
        try t.importFirstTeam()
        #expect(model.fitnessNote == "The match against Opponent 1 was confirmed after the U21s were last imported. Its "
            + "starters from that squad are counted as having played 90 minutes; import the U21s again for their real fitness.")
        try t.importU21()
        #expect(model.fitnessNote == nil)
    }

    @Test func theNoteIsNilWithNothingAwaited() throws {
        // The sample's history was saved without anything awaited, as a file from before the field would be.
        let model = try sample()
        #expect(!model.history.isEmpty)
        #expect(model.history.allSatisfy { $0.awaitingImport.isEmpty })
        #expect(model.fitnessNote == nil)
    }

    @Test func awaitingImportSurvivesAReload() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        model.confirm(model.fixtures[0].id)
        let reopened = t.reopened()
        #expect(reopened.history == model.history)
        #expect(reopened.history.first?.awaitingImport == [.firstTeam, .u21])
        #expect(reopened.planState == model.planState)
        #expect(reopened.fitnessNote == model.fitnessNote)
    }

    @Test func aFixtureOnTheImportDayAfterAConfirmedMatchThereHasProjectedFitness() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 0, t)
        let played = model.addFixture(date: TestModel.today, opponent: "Opponent A", importance: .medium)
        model.confirm(played)
        let replay = model.addFixture(date: TestModel.today, opponent: "Opponent B", importance: .medium)
        var settings = model.settings
        settings.conditionFloor = 0.99
        model.update(settings)
        guard let floored = lineup(plan(model, replay))?.omissions.first(where: isBelowTheFloor) else {
            Issue.record("nobody below the floor after the confirmed match"); return
        }
        #expect(model.history.first?.lineup.starters.values.contains(floored.player) == true)
        let candidate = model.candidates(for: floored.slot, in: replay).first { $0.player == floored.player }
        #expect(candidate?.unavailable.map { "Left out: " + $0 } == floored.reason)
        #expect(candidate?.unavailable?.hasPrefix("projected condition") == true)
    }

    // MARK: The weekly routine: remembered elevens

    private func eleven(_ plan: FixturePlan?) -> PlannedEleven? {
        guard let plan, let lineup = lineup(plan) else { return nil }
        return PlannedEleven(starters: Dictionary(uniqueKeysWithValues: lineup.picks.map { ($0.slot, $0.player) }),
                             names: Dictionary(uniqueKeysWithValues: lineup.picks.map { ($0.player, $0.name) }),
                             tacticName: plan.tacticName)
    }

    /// Three fixtures planned from today; then the game moved on two days and both squads imported, so the first
    /// fixture, on 14 November, is before the plan's starting day with its eleven remembered.
    private func missedWithEleven(_ t: TestModel) throws -> (model: AppModel, ids: [FixtureID], remembered: PlannedEleven) {
        let model = try squad(fixtures: 3, t)
        let ids = model.fixtures.map(\.id)
        let remembered = try #require(eleven(plan(model, ids[0])))
        model.moveToday(by: 2)
        try t.importFirstTeam()
        try t.importU21()
        return (model, ids, remembered)
    }

    @Test func eachPlannedFixtureRemembersTheElevenLastPlannedForIt() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        for plan in plans(model) {
            let stored = try #require(model.fixtures.first { $0.id == plan.id })
            #expect(stored.lastPlanned != nil)
            #expect(stored.lastPlanned == eleven(plan))
            // The plan carries the fixture as it is saved now.
            #expect(plan.fixture == stored)
        }

        // It follows the plan, and writing it down does not plan again.
        let id = model.fixtures[0].id
        let keeper = try #require(pick(at: .GK, plan(model, id))?.player)
        let planned = model.timesPlanned
        model.reject(keeper, in: id)
        #expect(model.timesPlanned == planned + 1)
        #expect(model.fixtures[0].lastPlanned == eleven(plan(model, id)))
        #expect(model.fixtures[0].lastPlanned?.starters.values.contains(keeper) == false)

        // It survives a reload, and confirming keeps it.
        #expect(t.reopened().fixtures == model.fixtures)
        let remembered = model.fixtures[0].lastPlanned
        model.confirm(id)
        #expect(model.fixtures[0].lastPlanned == remembered)
        #expect(t.reopened().fixtures[0].lastPlanned == remembered)
    }

    @Test func aMissedFixtureWithARememberedElevenCanBeConfirmedAndItsStartsThenCount() throws {
        let t = try TestModel()
        let (model, ids, remembered) = try missedWithEleven(t)
        let missed = plan(model, ids[0])
        #expect(missed?.body == .missed(remembered))
        #expect(missed?.tacticName == remembered.tacticName)
        #expect(missed?.missedNote == "This match is before the squad was last imported and its lineup was never "
            + "confirmed. This is the eleven last planned for it. Change anyone who did not start, then confirm it as played.")
        #expect(model.canConfirm(ids[0]) && model.whyNotConfirm(ids[0]) == nil)
        // Its tokens are the remembered eleven's surnames, without values.
        let tokens = try model.tokens(for: #require(missed))
        #expect(tokens.map(\.slot) == SlotID.allCases.filter { remembered.starters[$0] != nil })
        #expect(tokens.allSatisfy { $0.value == nil && $0.marks.isEmpty })
        #expect(tokens.map(\.name) == tokens.map { remembered.names[$0.player] ?? "" })

        /// The players picked in the next fixture for having held their slot in their last start.
        func heldTheirSlot() -> Set<PlayerID> {
            Set((lineup(plan(model, ids[1]))?.picks ?? []).filter { pick in
                pick.reasons.contains { $0.hasPrefix("Held this slot in his last start") }
            }.map(\.player))
        }
        #expect(heldTheirSlot().isEmpty)
        model.confirmMissed(ids[0])
        guard let record = record(plan(model, ids[0])) else { return }
        #expect(record.lineup.starters == remembered.starters)
        #expect(record.lineup.date == model.fixtures[0].date)
        #expect(record.names == remembered.names)
        #expect(record.tacticName == remembered.tacticName)
        // Both squads were imported after the match, so their figures already hold its load.
        #expect(record.awaitingImport.isEmpty)
        #expect(model.fitnessNote == nil)
        #expect(t.reopened().history == model.history)

        // The next fixture now counts the match: starters who keep their slot are marked as having held it.
        let held = heldTheirSlot()
        #expect(!held.isEmpty)
        #expect(held.isSubset(of: Set(remembered.starters.values)))
    }

    @Test func aSquadImportedBeforeTheMissedMatchStillAwaitsAnImport() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        model.moveToday(by: 2)
        try t.importFirstTeam()   // the U21s were last imported on 13 November, the day before the match
        model.confirmMissed(ids[0])
        #expect(record(plan(model, ids[0]))?.awaitingImport == [.u21])
    }

    /// Confirming a planned match counts every squad imported so far as imported before kick-off, so a squad imported
    /// on a missed match's day is counted the same way.
    @Test func aSquadImportedOnTheMissedMatchDayStillAwaitsAnImport() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        model.moveToday(by: 1)
        try t.importFirstTeam()   // on 14 November, the match day
        model.moveToday(by: 1)
        try t.importU21()         // on 15 November, after the match
        #expect(model.canConfirm(ids[0]))
        model.confirmMissed(ids[0])
        #expect(record(plan(model, ids[0]))?.awaitingImport == [.firstTeam])
    }

    @Test func aRememberedElevenIsShownAndConfirmedWhileThePlanIsStopped() throws {
        let t = try TestModel()
        let (model, ids, remembered) = try missedWithEleven(t)
        #expect(model.shownPlans == plans(model))
        // A second match on the next fixture's day stops the plan; the missed fixture needs no planner.
        model.addFixture(date: model.fixtures[1].date, opponent: "Rivals", importance: .low)
        guard case .failed = model.planState else {
            Issue.record("expected the plan to stop, got \(model.planState)")
            return
        }
        #expect(model.shownPlans.map(\.id) == [ids[0]])
        #expect(model.shownPlans.first?.body == .missed(remembered))
        #expect(model.canConfirm(ids[0]))
        let keeper = try #require(remembered.starters[.GK])
        let leftBack = try #require(remembered.starters[.D_L])
        model.setRemembered(leftBack, at: .GK, in: ids[0])
        #expect(model.shownPlans.first?.body == .missed(model.fixtures[0].lastPlanned))
        #expect(model.fixtures[0].lastPlanned?.starters[.D_L] == keeper)
        model.confirm(ids[0])
        let confirmed = try #require(model.history.first { $0.lineup.fixture == ids[0] })
        #expect(confirmed.lineup.starters[.GK] == leftBack)
        #expect(model.shownPlans.isEmpty)
    }

    @Test func nothingIsShownWithoutASquad() throws {
        let t = try TestModel()
        #expect(t.model.shownPlans.isEmpty)
    }

    @Test func aPlayerPutInTheRememberedElevenSwapsWithHisOldSlot() throws {
        let t = try TestModel()
        let (model, ids, remembered) = try missedWithEleven(t)
        let keeper = try #require(remembered.starters[.GK])
        let leftBack = try #require(remembered.starters[.D_L])

        model.setRemembered(leftBack, at: .GK, in: ids[0])
        #expect(model.fixtures[0].lastPlanned?.starters[.GK] == leftBack)
        #expect(model.fixtures[0].lastPlanned?.starters[.D_L] == keeper)
        #expect(model.fixtures[0].lastPlanned?.starters.count == remembered.starters.count)
        #expect(plan(model, ids[0])?.body == .missed(model.fixtures[0].lastPlanned))

        // Someone from outside the eleven takes the slot, and the one he replaces leaves it.
        let striker = try #require(remembered.starters[.ST_C])
        let candidates = model.rememberedCandidates(for: .ST_C, in: ids[0])
        let outsider = try #require(candidates.first)
        #expect(!remembered.starters.values.contains(outsider.player))
        model.setRemembered(outsider.player, at: .ST_C, in: ids[0])
        let changed = try #require(model.fixtures[0].lastPlanned)
        #expect(changed.starters[.ST_C] == outsider.player)
        #expect(changed.names[outsider.player] == outsider.name)
        #expect(changed.names[striker] == nil)
        #expect(t.reopened().fixtures[0].lastPlanned == changed)

        // Nobody outside the squads, and nobody out on loan, can be put in it; nor in a fixture that is not missed.
        let loaned = model.players.filter {
            if case .loanedOut = LoanStatus.of($0, ownClub: model.ownClub) { true } else { false }
        }
        #expect(!loaned.isEmpty)
        model.setRemembered(PlayerID(key: "nobody"), at: .GK, in: ids[0])
        model.setRemembered(loaned[0].id, at: .GK, in: ids[0])
        #expect(model.fixtures[0].lastPlanned == changed)
        let next = model.fixtures[1].lastPlanned
        model.setRemembered(keeper, at: .ST_C, in: ids[1])
        #expect(model.fixtures[1].lastPlanned == next)
        #expect(model.rememberedCandidates(for: .GK, in: ids[1]).isEmpty)
    }

    @Test func theCandidatesForARememberedSlotAreTheSquadWithTheElevenLast() throws {
        let t = try TestModel()
        let (model, ids, remembered) = try missedWithEleven(t)
        let candidates = model.rememberedCandidates(for: .GK, in: ids[0])
        let available = model.players.filter {
            if case .loanedOut = LoanStatus.of($0, ownClub: model.ownClub) { false } else { true }
        }
        #expect(Set(candidates.map(\.player)) == Set(available.map(\.id)))
        let inEleven = Set(remembered.starters.values)
        let outside = candidates.prefix { !inEleven.contains($0.player) }
        let inside = candidates.dropFirst(outside.count)
        #expect(inside.count == inEleven.count)
        #expect(inside.allSatisfy { inEleven.contains($0.player) })
        #expect(outside.map(\.name) == outside.map(\.name).sorted())
        #expect(inside.map(\.name) == inside.map(\.name).sorted())
        #expect(candidates.allSatisfy { $0.rating == nil && $0.unavailable == nil })
        // As rows: the one in the slot now is marked, and those elsewhere in the eleven say where.
        let rows = model.rememberedCandidateRows(for: .GK, in: ids[0])
        #expect(rows.map(\.player) == candidates.map(\.player))
        #expect(rows.filter(\.isCurrent).map(\.player) == [remembered.starters[.GK]])
        #expect(rows.allSatisfy { $0.ratingText == nil && $0.valueText == nil && $0.workingText == nil })
        let leftBack = try #require(rows.first { $0.player == remembered.starters[.D_L] })
        #expect(leftBack.note == "At left back in this eleven")
    }

    @Test func aMissedFixtureWithNothingRememberedCannotBeConfirmed() throws {
        let t = try TestModel()
        let (model, _, _) = try missedWithEleven(t)
        let bare = model.addFixture(date: TestModel.today, opponent: "Opponent Z", importance: .low)
        let missed = plan(model, bare)
        #expect(missed?.body == .missed(nil))
        #expect(missed?.missedNote == "This match is before the squad was last imported and no lineup was ever planned "
            + "for it, so there is nothing to confirm. Delete it, or correct its date, on the Fixtures screen.")
        #expect(!model.canConfirm(bare) && model.whyNotConfirm(bare) == nil)
        let history = model.history
        model.confirmMissed(bare)
        model.confirm(bare)
        #expect(model.history == history)
        #expect(try model.tokens(for: #require(missed)).isEmpty)
        #expect(model.rememberedCandidates(for: .GK, in: bare).isEmpty)
    }

    @Test func unlockingALaterMatchKeepsItsElevenAndPlansItAgain() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let id = model.fixtures[0].id
        #expect(model.unlockNote(for: id) == "Unlock this lineup? The match will be planned again.")
        model.confirm(id)
        guard let record = record(plan(model, id)) else { return }
        #expect(model.unlockNote(for: id) == "Unlock this lineup? The match will be planned again.")
        model.unlock(id)
        #expect(model.history.isEmpty)
        #expect(lineup(plan(model, id)) != nil)
        #expect(model.fixtures[0].lastPlanned == eleven(plan(model, id)))
        #expect(model.fixtures[0].lastPlanned?.starters == record.lineup.starters)
    }

    @Test func unlockingAMatchBeforeTheLastImportLeavesItMissedWithItsEleven() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 3, t)
        let ids = model.fixtures.map(\.id)
        model.confirm(ids[0])
        guard let record = record(plan(model, ids[0])) else { return }
        model.moveToday(by: 2)
        try t.importFirstTeam()
        try t.importU21()
        #expect(model.unlockNote(for: ids[0]) == "Unlock this lineup? The squad has been imported since this match, so it "
            + "cannot be planned again. You can change who started and confirm it again.")

        model.unlock(ids[0])
        let kept = PlannedEleven(starters: record.lineup.starters, names: record.names, tacticName: record.tacticName)
        #expect(model.fixtures[0].lastPlanned == kept)
        #expect(plan(model, ids[0])?.body == .missed(kept))
        #expect(t.reopened().fixtures[0].lastPlanned == kept)
        #expect(model.canConfirm(ids[0]))

        model.confirmMissed(ids[0])
        #expect(self.record(plan(model, ids[0]))?.lineup.starters == record.lineup.starters)
    }

    @Test func confirmingAMatchMovesTodayUpToItsDate() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 2, t)
        let ids = model.fixtures.map(\.id)
        #expect(model.settings.currentDate == TestModel.today)
        model.confirm(ids[0])
        #expect(model.settings.currentDate == model.fixtures[0].date)
        #expect(t.reopened().settings.currentDate == model.fixtures[0].date)

        // A later current date is left alone.
        model.moveToday(by: 10)
        let later = model.settings.currentDate
        model.confirm(ids[1])
        #expect(model.history.count == 2)
        #expect(model.settings.currentDate == later)
    }

    @Test func confirmingAMissedMatchLeavesALaterCurrentDateAlone() throws {
        let t = try TestModel()
        let (model, ids, _) = try missedWithEleven(t)
        let today = model.settings.currentDate
        model.confirmMissed(ids[0])
        #expect(model.settings.currentDate == today)
    }

    // MARK: The selection follows the owner's choice

    @Test func choosingSomeoneElseSelectsHimInThatSlot() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 1, t)
        let id = model.fixtures[0].id
        let candidate = try #require(model.candidates(for: .D_L, in: id).first {
            $0.unavailable == nil && $0.player != pick(at: .D_L, plan(model, id))?.player
        })
        let chosen = model.choose(candidate.player, at: .D_L, in: id)
        #expect(chosen == PickSelection(fixture: id, slot: .D_L, player: candidate.player))
        #expect(pick(at: .D_L, plan(model, id))?.player == candidate.player)
        #expect(try MatchPresentation.selectedSlot(chosen, in: #require(plan(model, id))) == .D_L)

        let cleared = model.clearChoice(at: .D_L, in: id)
        let now = try #require(pick(at: .D_L, plan(model, id))?.player)
        #expect(model.fixtures[0].overrides[.D_L] == nil)
        #expect(cleared == PickSelection(fixture: id, slot: .D_L, player: now))
        #expect(try MatchPresentation.selectedSlot(cleared, in: #require(plan(model, id))) == .D_L)
    }

    // MARK: What the advisors keep

    @Test func anAcceptedRetrainingIsHandedToThePlannerAndItsReasonShowsInThePlan() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 1, t)
        var fixture = model.fixtures[0]
        fixture.importance = .low
        model.update(fixture)
        let id = fixture.id
        let tactic = try #require(model.primaryTactic).tactic
        let parameters = EngineParameters.fm27
        let range = parameters.retrainingFromFamiliarity.value..<parameters.retrainingUntilFamiliarity.value
        // A player who can play, fixed in a slot whose in-possession position he knows well enough to be favoured there.
        var found: (slot: SlotID, player: PlayerID, position: Position)?
        search: for assignment in try tactic.assignments(catalog: model.catalog) {
            for candidate in model.candidates(for: assignment.slot, in: id) where candidate.unavailable == nil {
                let player = try #require(model.squad.book.allPlayers.first { $0.id == candidate.player })
                if let familiarity = player.familiarity[assignment.ipPosition], range.contains(familiarity) {
                    found = (assignment.slot, candidate.player, assignment.ipPosition)
                    break search
                }
            }
        }
        let (slot, player, position) = try #require(found)
        model.setOverride(player, at: slot, in: id)
        func reasons() -> [String] { pick(at: slot, plan(model, id))?.reasons ?? [] }
        #expect(pick(at: slot, plan(model, id))?.player == player)
        #expect(!reasons().contains { $0.hasPrefix("Retraining at") })

        model.accept(RetrainingChoice(player: player, position: position))
        #expect(model.retrainingForPlan == model.training.accepted)
        #expect(reasons().contains { $0.hasPrefix("Retraining at \(PositionText.plain(position))") })

        model.stopRetraining(RetrainingChoice(player: player, position: position))
        #expect(model.retrainingForPlan.isEmpty)
        #expect(!reasons().contains { $0.hasPrefix("Retraining at") })
    }

    @Test func thePlannerIsHandedEachFixturesCompetitionAndOpponentStrength() throws {
        let t = try TestModel()
        let model = try squad(fixtures: 1, t)
        #expect(try #require(model.fixtureForPlanner(model.fixtures[0])).competition == nil)
        var fixture = model.fixtures[0]
        fixture.competition = .cup
        fixture.opponentStrength = .weaker
        model.update(fixture)
        let handed = try #require(model.fixtureForPlanner(model.fixtures[0]))
        #expect(handed.competition == .cup)
        #expect(handed.opponentStrength == .weaker)
    }

    // MARK: - The owner's floor is the floor for everyone

    @Test func withNoFloorSetThePlanUsesTheEnginesTwoFloors() throws {
        let model = try sample()
        #expect(model.settings.conditionFloor == nil)
        #expect(model.planParameters.conditionFloor.value == 0.70)
        #expect(model.planParameters.injuryProneFloor.value == InjuryProneFloorRule(fromInjuryProneness: 15, floor: 0.75))
    }

    @Test func theOwnersFloorIsHandedToTheEngineAsBothFloors() throws {
        let model = try sample()
        var settings = model.settings
        settings.conditionFloor = 0.80
        model.update(settings)
        let parameters = model.planParameters
        #expect(parameters.conditionFloor.value == 0.80)
        #expect(parameters.injuryProneFloor.value == InjuryProneFloorRule(fromInjuryProneness: 15, floor: 0.80))
        #expect(parameters.conditionFloor.source == "the owner's setting in the app")
        #expect(parameters.injuryProneFloor.source == "the owner's setting in the app")
        #expect(FitnessModel.problems(in: parameters).isEmpty)
    }

    /// A floor saved before 3 December 2026, when turning "Use the engine's 85%" off stored 0.85: nobody's floor moves,
    /// the injury-prone have no floor of their own, and no sentence carries their clause.
    @Test func aFloorTheOwnerSetIsEveryonesFloor() throws {
        let model = try sample()
        func man(_ condition: Double, _ proneness: Int) throws -> Player {
            var player = try #require(model.players.first)
            player.condition = condition
            player.jadedness = 0
            player.isInjured = false
            player.isBanned = false
            player.attributes[.injuryProneness] = proneness
            return player
        }
        func exclusion(_ condition: Double, _ proneness: Int) throws -> Exclusion? {
            try RiskRules.exclusion(for: man(condition, proneness), loan: .own, importance: .medium, isNextFixture: true,
                                    parameters: model.planParameters)
        }
        var settings = model.settings
        settings.conditionFloor = 0.85
        model.update(settings)
        for proneness in [14, 15, 20] {
            let out = try #require(try exclusion(0.80, proneness), "\(proneness)")
            #expect(out == .belowConditionFloor(condition: 0.80, floor: 0.85, injuryProne: false), "\(proneness)")
            #expect(ErrorDescriptions.describe(out, parameters: model.planParameters) == "condition 80% is below the 85% floor")
            #expect(try exclusion(0.86, proneness) == nil, "\(proneness)")
        }
        // A floor of his own below the engine's is the floor for the injury-prone too.
        settings.conditionFloor = 0.60
        model.update(settings)
        #expect(try exclusion(0.65, 20) == nil)
        #expect(try exclusion(0.59, 20) == .belowConditionFloor(condition: 0.59, floor: 0.60, injuryProne: false))
        // Back on the engine's floor, the injury-prone have theirs again.
        settings.conditionFloor = nil
        model.update(settings)
        #expect(try exclusion(0.72, 15) == .belowConditionFloor(condition: 0.72, floor: 0.75, injuryProne: true))
        #expect(try exclusion(0.72, 14) == nil)
        #expect(try exclusion(0.69, 14) == .belowConditionFloor(condition: 0.69, floor: 0.70, injuryProne: false))
    }

    /// The sample with a first choice prone to injury and short of his own floor: the next match leaves him out with
    /// the engine's sentence, which Match Selection shows as written.
    @Test func theSampleLeavesAnInjuryProneFirstChoiceOutBelowHisOwnFloor() throws {
        let model = try SampleData.modelWithInjuryProneFirstChoiceTired(repositoryRoot: Captures.repositoryRoot)
        defer { try? FileManager.default.removeItem(at: model.store.directory) }
        guard case .planned(let lineup, _)? = model.nextToPlay?.body else {
            Issue.record("expected a planned lineup"); return
        }
        let omission = try #require(lineup.omissions.first { $0.name == SampleData.injuryProneFirstChoiceName })
        guard case .excluded(.belowConditionFloor(_, let floor, let injuryProne)) = omission.cause else {
            Issue.record("left out for another reason: \(omission.reason)"); return
        }
        #expect(floor == 0.75 && injuryProne)
        #expect(omission.reason.hasPrefix("Left out: "))
        #expect(omission.reason.hasSuffix("is below the 75% floor for Injury Proneness 15 or over"))
        #expect(!lineup.picks.contains { $0.name == SampleData.injuryProneFirstChoiceName })
        // With the owner's own floor the same player is judged against it, with no clause.
        var settings = model.settings
        settings.conditionFloor = 0.85
        model.update(settings)
        guard case .planned(let own, _)? = model.nextToPlay?.body else { Issue.record("expected a planned lineup"); return }
        let ownReason = try #require(own.omissions.first { $0.name == SampleData.injuryProneFirstChoiceName }).reason
        #expect(ownReason.hasSuffix("is below the 85% floor"))
    }
}
