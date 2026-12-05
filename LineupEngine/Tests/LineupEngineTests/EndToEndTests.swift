import Foundation
import Testing
@testable import LineupEngine

@Suite struct EndToEndTests {
    /// The first-team and U21 captures taken without the Id column.
    private func realBook() throws -> SquadBook {
        var book = SquadBook()
        let grids = try Fixtures.data("captures/first-team.grids.json")
        book.apply(try Importer.importPlayers(clipboard: Fixtures.text("captures/first-team.tsv"), fmrteConfig: grids, squad: .firstTeam), to: .firstTeam)
        book.apply(try Importer.importPlayers(clipboard: Fixtures.text("captures/u21.tsv"),
                                              fmrteConfig: Fixtures.data("captures/u21.grids.json"), squad: .u21), to: .u21)
        return book
    }

    /// The first-team capture is from the team grid, which has no club column, so the club is named.
    private let ownClubName = "Oxford City"

    /// The real squads selected for the sample tactic under `profile`.
    private func realLineup(_ profile: RatingProfile) throws -> (lineup: Lineup, book: SquadBook) {
        let book = try realBook()
        let ownClub = book.ownClub(override: ownClubName)
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let selector = LineupSelector(catalog: try .fm27(), profile: profile, parameters: .fm27)
        let lineup = try selector.select(.init(tactic: tactic, players: book.allPlayers, ownClub: ownClub,
                                               importance: .high, isNextFixture: true, overrides: [:], rejected: []))
        return (lineup, book)
    }

    private func expectSound(_ lineup: Lineup, _ book: SquadBook, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(lineup.picks.count + lineup.unfilled.count == 11, sourceLocation: sourceLocation)
        #expect(Set(lineup.picks.map(\.player)).count == lineup.picks.count, sourceLocation: sourceLocation)
        let names = Set(lineup.picks.map(\.name))
        #expect(!names.contains("Max Treml"), sourceLocation: sourceLocation)                // out on loan
        for p in book.allPlayers {
            if case .loanedOut = book.loanStatus(of: p, override: ownClubName) { #expect(!names.contains(p.name), sourceLocation: sourceLocation) }
        }
        for p in book.allPlayers where p.isInjured { #expect(!names.contains(p.name), sourceLocation: sourceLocation) }
        #expect(lineup.picks.allSatisfy { !$0.reasons.isEmpty }, sourceLocation: sourceLocation)
        // Both goalkeepers are unavailable (Maxted injured, Treml on loan), so an outfield player stands in.
        let keeper = lineup.picks.first { $0.slot == .GK }
        #expect(keeper?.warnings.contains { if case .outOfPosition(.inPossession, _) = $0 { true } else { false } } == true,
                sourceLocation: sourceLocation)
    }

    @Test func realSquadsProduceAFullExplainedLineupUnderTheCarriedOverProfile() throws {
        let (lineup, book) = try realLineup(try RatingProfile.carriedOver())
        expectSound(lineup, book)
        // Three picks pinned from the real data, without role thresholds. With them, Taylor (Acceleration and Pace 8)
        // fell to the 0.80 floor as a Channel Forward, Marsh led the line and Taylor went in goal. Without them Taylor
        // rates 90.7 up front to Marsh's 89.7, so he leads the line. The stand-in goalkeeper is a near tie between
        // outfielders, so it is not pinned; `expectSound` checks that he is flagged out of position.
        let bySlot = Dictionary(uniqueKeysWithValues: lineup.picks.map { ($0.slot, $0.name) })
        #expect(bySlot[.AM_C] == "Zac McEachran")
        #expect(bySlot[.D_L] == "Evan Humphries")
        #expect(bySlot[.ST_C] == "Matty Taylor")
    }

    @Test func realSquadsProduceAFullExplainedLineupUnderTheFM27Profile() throws {
        let (lineup, book) = try realLineup(try RatingProfile.standard())
        expectSound(lineup, book)
        // Three picks pinned from the real data, each with a clear margin under the FM26 positional emphasis.
        // Pace and Acceleration weigh heavily here, so the quicker Marsh (12 and 12) leads the line over Taylor
        // (8 and 8): match-day value 92.8 to 84.7. McEachran keeps AM_C: moving Marsh there and Taylor up front
        // would total 5.7 less. Humphries, the natural left back, leads D_L clearly (84.7 to Nelson's 71.7).
        // The stand-in goalkeeper is a near tie, so it is not pinned.
        let bySlot = Dictionary(uniqueKeysWithValues: lineup.picks.map { ($0.slot, $0.name) })
        #expect(bySlot[.AM_C] == "Zac McEachran")
        #expect(bySlot[.ST_C] == "Tyrone Marsh")
        #expect(bySlot[.D_L] == "Evan Humphries")
    }

    /// One entry of a fixtures file, in the shape the command-line tool reads.
    private struct FixtureEntry: Decodable {
        let id: FixtureID
        let date: Day
        let opponent: String
        let importance: Importance
        let overrides: [SlotID: PlayerID]?
        let rejected: [PlayerID]?
        let competition: Competition?
        let opponentStrength: OpponentStrength?
    }

    /// The sample fixtures, each with the sample tactic, and the sample history, planned for the real squads as of
    /// 2026-11-13 under the FM27 profile.
    private func realPlan(savingPlayers: Double) throws -> (plan: Plan, fixtures: [Fixture], book: SquadBook) {
        let book = try realBook()
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let entries = try JSONDecoder().decode([FixtureEntry].self, from: Fixtures.data("plans/sample-fixtures.json"))
        let fixtures = entries.map {
            Fixture(id: $0.id, date: $0.date, opponent: $0.opponent, importance: $0.importance, tactic: tactic,
                    overrides: $0.overrides ?? [:], rejected: Set($0.rejected ?? []))
        }
        let history = try JSONDecoder().decode([ConfirmedLineup].self, from: Fixtures.data("plans/sample-history.json"))
        let planner = Planner(catalog: try .fm27(), profile: try RatingProfile.standard(), parameters: .fm27)
        let plan = try planner.plan(PlanRequest(
            fixtures: fixtures, players: book.allPlayers, ownClub: book.ownClub(override: ownClubName),
            asOf: try #require(Day(iso: "2026-11-13")), confirmed: history, retraining: [],
            settings: PlanSettings(savingPlayers: savingPlayers)))
        return (plan, fixtures, book)
    }

    @Test func theRealSquadPlansFiveFixtures() throws {
        let (plan, fixtures, book) = try realPlan(savingPlayers: 1)
        let ordered = fixtures.sorted { $0.date < $1.date }
        #expect(ordered.count == 5)
        #expect(plan.fixtures.map(\.fixture) == ordered.map(\.id))
        for planned in plan.fixtures { expectSound(planned.lineup, book) }

        // The history names real players of the first-team capture.
        let history = try JSONDecoder().decode([ConfirmedLineup].self, from: Fixtures.data("plans/sample-history.json"))
        let firstTeam = Set(book.allPlayers.filter { $0.squad == .firstTeam }.map(\.id))
        for lineup in history { #expect(lineup.starters.count == 11 && Set(lineup.starters.values).isSubset(of: firstTeam)) }

        let high = try #require(ordered.firstIndex { $0.importance == .high })
        let strength = plan.fixtures.map { $0.lineup.picks.reduce(0.0) { $0 + $1.rating.value } }
        // The total is of full-fitness ratings, a rough measure: the planner maximises match-day value, not this sum.
        // Since a match's sharpness gain was taken from the owner's save (3 December 2026), Ewan Clark, at 57% sharpness
        // in the high fixture before, is sharp enough to start it at left attacking midfield, with De Silva at right and
        // Brayden Daniel in goal (the club's goalkeepers are injured and on loan). The high fixture's eleven is the
        // strongest of every fixture, 3.2 above the first's.
        for (index, total) in strength.enumerated() where index > 0 {
            #expect(strength[high] >= total, "\(ordered[index].id.raw) totals \(total), more than the high fixture's \(strength[high])")
        }
        #expect(strength[high] > strength[0])
        #expect(abs(strength[0] - 1095.599) < 0.001 && abs(strength[high] - 1098.755) < 0.001, "\(strength[0]) and \(strength[high])")
        #expect(high > 0 && plan.fixtures[0].lineup.picks.contains { $0.slot == .AM_L && $0.name == "Ewan Clark" }
                    && plan.fixtures[high].lineup.picks.contains { $0.slot == .AM_L && $0.name == "Ewan Clark" })
        #expect(plan.fixtures[high].lineup.picks.first { $0.slot == .GK }?.name == "Brayden Daniel")
        #expect(plan.fixtures[high].lineup.picks.first { $0.slot == .AM_R }?.name == "Dillon De Silva")

        // Saving players changes no pick before the high fixture on this squad (below: why). There must be a fixture
        // before it, or the loops below check nothing.
        #expect(high > 0)
        let unsaved = try realPlan(savingPlayers: 0).plan
        func picks(_ plan: Plan, _ index: Int) -> [SlotID: String] {
            Dictionary(uniqueKeysWithValues: plan.fixtures[index].lineup.picks.map { ($0.slot, $0.name) })
        }
        /// The slots whose pick differs, each with the pick saving players and the pick without.
        func moved(_ index: Int) -> [SlotID: [String]] {
            let saved = picks(plan, index), not = picks(unsaved, index)
            return Dictionary(uniqueKeysWithValues: Set(saved.keys).union(not.keys).compactMap { slot in
                saved[slot] == not[slot] ? nil : (slot, [saved[slot] ?? "nobody", not[slot] ?? "nobody"])
            })
        }
        #expect(moved(0) == [:])
        #expect(moved(1) == [:])

        // Why: the first team is at 49 to 59% sharpness, the U21 players at 69 to 73%. Since the owner's save (3 December
        // 2026) a start from there gains about 19 points of sharpness, so a start leaves nearly every player fitter for a
        // later fixture than a rest would. Only Brayden Daniel is fitter rested, three days after a start (the low
        // fixture to the medium one), at every outfield slot but centre back and striker, the slots that load a player
        // most; four days after a start nobody is. The saving rule puts a cost on exactly the starts that leave a
        // first-eleven player less fit for a heavier fixture, and on nobody else: here, none of the picks change.
        let parameters = EngineParameters.fm27
        let catalog = try RoleCatalog.fm27()
        let training = PlanSettings.standard.training
        let tiers = try SquadTiers.compute(tactic: ordered[high].tactic, players: book.allPlayers,
                                           ownClub: book.ownClub(override: ownClubName), catalog: catalog,
                                           profile: try RatingProfile.standard(), parameters: parameters)
        let assignments = try ordered[high].tactic.assignments(catalog: catalog)
        let byID = Dictionary(uniqueKeysWithValues: book.allPlayers.map { ($0.id, $0) })
        let standIn = try #require(tiers.first[.GK].flatMap { byID[$0] })
        #expect(standIn.name == "Brayden Daniel" && standIn.familiarity[.goalkeeper] == 1)
        // The scale the planner measured for the fixtures' tactic.
        let scale = try #require(plan.fixtures[high].selection.pointScale)
        let weights = parameters.importanceWeights.value
        func product(_ f: ProjectedFitness) -> Double {
            FitnessModel.factors(condition: f.condition, sharpness: f.sharpness, jadedness: Int(f.jadedness.rounded()),
                                 scale: scale, parameters: parameters).product
        }
        var fitterRested: [FixtureID: Set<String>] = [:]
        for index in 0..<high {
            let fixture = ordered[index]
            let later = ordered[(index + 1)...]
            var rested: Set<String> = []
            for heavier in later where weights[heavier.importance]! > weights[fixture.importance]! {
                let gap = fixture.date.days(to: heavier.date)
                for id in tiers.first.values.sorted(by: { $0.key < $1.key }) {
                    let player = try #require(byID[id])
                    let today = try #require(plan.fixtures[index].fitness[id])
                    let rest = try FitnessProjection.afterDays(gap, today, player: player, training: training, parameters: parameters)
                    for assignment in assignments {
                        let played = try FitnessProjection.afterMatch(today, player: player, position: assignment.ipPosition,
                                                                      parameters: parameters)
                        let play = try FitnessProjection.afterDays(gap, played, player: player, training: training,
                                                                   parameters: parameters)
                        if product(play) <= product(rest) { rested.insert("\(player.name) at \(assignment.slot.rawValue)") }
                    }
                }
            }
            fitterRested[fixture.id] = rested
            for player in book.allPlayers.sorted(by: { $0.id.key < $1.id.key }) {
                let today = try #require(plan.fixtures[index].fitness[player.id])
                for assignment in assignments {
                    let cost = try SavingPlayers.adjustment(
                        for: player, fitness: today, position: assignment.ipPosition, today: fixture,
                        later: later.map { LaterFixture(fixture: $0, tiers: tiers, scale: scale) }, settings: .standard,
                        parameters: parameters)
                    let key = "\(player.name) at \(assignment.slot.rawValue)"
                    #expect((cost.map { $0.cost > 0 } ?? false) == rested.contains(key), "\(key) in \(fixture.id.raw)")
                }
            }
        }
        let firstEleven = tiers.first.values.compactMap { byID[$0]?.name }
        let outfield = assignments.map(\.slot).filter { $0 != .GK }
        func at(_ names: [String], _ slots: [SlotID]) -> Set<String> {
            Set(names.flatMap { name in slots.map { "\(name) at \($0.rawValue)" } })
        }
        #expect(firstEleven.count == 11)
        #expect(firstEleven.contains("Brayden Daniel"))
        #expect(fitterRested[ordered[0].id] == at(["Brayden Daniel"], outfield.filter { $0 != .D_CL && $0 != .D_CR && $0 != .ST_C }))
        #expect(fitterRested[ordered[1].id] == [])
    }

    @Test func aRunOfStartsFollowsThePlayerInTheRealPlan() throws {
        let (plan, fixtures, _) = try realPlan(savingPlayers: 1)
        let ordered = fixtures.sorted { $0.date < $1.date }
        let parameters = EngineParameters.fm27
        var history = StartHistory(try JSONDecoder().decode([ConfirmedLineup].self, from: Fixtures.data("plans/sample-history.json")))
        var checked = 0
        for (fixture, planned) in zip(ordered, plan.fixtures) {
            // A player whose run carries a factor at the slot of his last start carries at least that factor wherever he starts.
            for pick in planned.lineup.picks where fixture.importance != .high {
                let run = history.consecutiveStarts(of: pick.player, before: fixture.date,
                                                    windowDays: parameters.consecutiveStartWindowDays.value)
                guard let usual = history.recentSlots(of: pick.player, before: fixture.date, limit: 1).first,
                      let step = parameters.consecutiveStartSteps.value[usual.position]?
                          .filter({ $0.starts <= run }).max(by: { $0.starts < $1.starts }),
                      step.factor < 1 else { continue }
                checked += 1
                let factor = pick.adjustments.first { $0.kind == .consecutiveStarts }?.factor
                #expect(factor.map { $0 <= step.factor } == true,
                        "\(pick.name) at \(pick.slot.rawValue) in \(fixture.id.raw), after \(run) starts, last at \(usual.rawValue)")
            }
            history = history.adding(ConfirmedLineup(
                fixture: fixture.id, date: fixture.date,
                starters: Dictionary(uniqueKeysWithValues: planned.lineup.picks.map { ($0.slot, $0.player) })))
        }
        #expect(checked > 0)
    }

    @Test func theRegularAttackingMidfielderIsPickedOrToldWhyInTheRealPlan() throws {
        let (plan, fixtures, book) = try realPlan(savingPlayers: 1)
        let day = try #require(Day(iso: "2026-11-24"))
        let index = try #require(fixtures.sorted { $0.date < $1.date }.firstIndex { $0.date == day })
        let lineup = plan.fixtures[index].lineup
        let zac = try #require(book.allPlayers.first { $0.name == "Zac McEachran" }).id
        let picked = lineup.picks.contains { $0.player == zac }
        let omission = lineup.omissions.first { $0.player == zac }
        #expect(picked || omission.map { $0.reason.hasPrefix("Left out: ") && $0.reason.count > "Left out: ".count } == true)
    }

    @Test(arguments: ["carried-over", "fm27-engine-tests"])
    func thePostMatchSnapshotFieldsWhoItCan(_ profileID: String) throws {
        var book = SquadBook()
        let firstTeam = try Importer.importPlayers(clipboard: Fixtures.text("captures/first-team-with-id.tsv"),
                                                   fmrteConfig: Fixtures.data("captures/first-team-with-id.grids.json"), squad: .firstTeam)
        let u21 = try Importer.importPlayers(clipboard: Fixtures.text("captures/u21-with-id.tsv"),
                                             fmrteConfig: Fixtures.data("captures/u21-with-id.grids.json"), squad: .u21)
        book.apply(firstTeam, to: .firstTeam)
        book.apply(u21, to: .u21)
        #expect(!(firstTeam.warnings + u21.warnings).contains(.identifiedByName))
        #expect(book.allPlayers.count == 24)

        let ownClub = book.ownClub(override: "Oxford City")
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let parameters = EngineParameters.fm27
        let profile = try RatingProfile.named(profileID)
        let selector = LineupSelector(catalog: try .fm27(), profile: profile, parameters: parameters)
        let lineup = try selector.select(.init(tactic: tactic, players: book.allPlayers, ownClub: ownClub,
                                               importance: .high, isNextFixture: true, overrides: [:], rejected: []))

        #expect(lineup.picks.count + lineup.unfilled.count == 11)
        #expect(Set(lineup.picks.map(\.player)).count == lineup.picks.count)
        #expect(lineup.picks.allSatisfy { $0.player.key.hasPrefix("fmrte:") })
        let byID = Dictionary(uniqueKeysWithValues: book.allPlayers.map { ($0.id, $0) })
        for pick in lineup.picks {
            let player = try #require(byID[pick.player])
            #expect(!player.isInjured, "\(player.name) is injured")
            #expect(player.loanedTo == nil, "\(player.name) is out on loan")
            #expect(player.condition >= parameters.conditionFloor.value, "\(player.name) is below the condition floor")
        }
        #expect(!lineup.picks.map(\.name).contains("Max Treml"))
    }

    @Test func theReportEqualsTheAdvisorsCalledOneByOne() throws {
        let book = try realBook()
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let catalog = try RoleCatalog.fm27()
        let other = try AdvisorsTests.twoStrikers(from: tactic, catalog: catalog)
        let profile = try RatingProfile.standard()
        let history = try JSONDecoder().decode([ConfirmedLineup].self, from: Fixtures.data("plans/sample-history.json"))
        let request = AdvisorsRequest(primary: tactic, tactics: [tactic, other], players: book.allPlayers,
                                      ownClub: book.ownClub(override: ownClubName), history: StartHistory(history),
                                      asOf: try #require(Day(iso: "2026-11-13")), training: .standard, accepted: [],
                                      rejected: [])
        let together = try Advisors.report(request, money: book.moneyStyle, catalog: catalog, profile: profile,
                                           parameters: .fm27)
        #expect(together == (try AdvisorsTests.oneByOne(request, money: book.moneyStyle, catalog: catalog,
                                                        profile: profile, parameters: .fm27)))
        #expect(!together.removal.advisedToLeave.isEmpty && !together.depth.thin.isEmpty)
    }

    @Test func theAdvisorsRunOnTheRealSquad() throws {
        let book = try realBook()
        let players = book.allPlayers
        let ownClub = book.ownClub(override: ownClubName)
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let catalog = try RoleCatalog.fm27()
        let profile = try RatingProfile.standard()
        let parameters = EngineParameters.fm27
        let asOf = try #require(Day(iso: "2026-11-13"))
        let history = try JSONDecoder().decode([ConfirmedLineup].self, from: Fixtures.data("plans/sample-history.json"))

        let onLoan = Set(players.filter { if case .loanedOut = LoanStatus.of($0, ownClub: ownClub) { true } else { false } }.map(\.id))
        let own = Set(players.filter { LoanStatus.of($0, ownClub: ownClub) == .own }.map(\.id))
        #expect(!onLoan.isEmpty)

        // The elevens: a full first eleven, nobody twice, nobody out on loan.
        let elevens = try Elevens.report(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                                         profile: profile, parameters: parameters)
        #expect(elevens.first.count == 11)
        let placed = (elevens.first + elevens.second).map(\.player)
        #expect(Set(placed).count == placed.count)
        #expect(onLoan.isDisjoint(with: placed))

        // Depth: nobody out on loan among the options; the goalkeeper's slot is thin with no cover, because one
        // goalkeeper is injured and the other is out on loan, where he is listed.
        let depth = try Depth.report(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                                     profile: profile, parameters: parameters)
        for slot in depth.slots { #expect(onLoan.isDisjoint(with: slot.options.map(\.player)), "\(slot.slot.rawValue)") }
        let keeper = try #require(depth.slots.first { $0.slot == .GK })
        #expect(keeper.isThin && keeper.cover == 0)
        #expect(depth.thin.contains(.GK))
        #expect(keeper.onLoan.map(\.name).contains("Max Treml"))
        #expect(keeper.options.contains { $0.name == "Jonny Maxted" && $0.unavailable == .injured })
        // The two U21 centre-backs, at 76% and 79% condition (above the floor of 70% since 3 December 2026, and a day
        // short of the old one of 85% until then), can step in, but they rate under 80% of either first choice, so they do
        // not count as cover. Since the role score's share fell to 0.05 and the lab's
        // cells were set (3 December 2026) Canice Carroll is a first-choice centre-back and Ludwig Francillette is not, so
        // each centre-back slot has two who count as cover (the other first choice and Francillette) and neither is thin.
        // (Until then each had one, and both were thin.)
        for slot in [SlotID.D_CL, .D_CR] {
            let centre = try #require(depth.slots.first { $0.slot == slot })
            let youths = centre.options.filter { ["Caleb Moir", "Aydin Ulas"].contains($0.name) }
            #expect(youths.count == 2 && youths.allSatisfy { $0.isStandIn && $0.isBelowCoverShare && !$0.countsAsCover },
                    "\(slot.rawValue)")
            #expect(centre.standIns == 4 && centre.cover == 2 && !centre.isThin, "\(slot.rawValue)")
            #expect(centre.options.filter(\.countsAsCover).map(\.name).contains("Ludwig Francillette"), "\(slot.rawValue)")
        }

        // Rest: nobody out on loan.
        let rest = try Rest.advice(players: players, ownClub: ownClub, history: StartHistory(history), asOf: asOf,
                                   training: PlanSettings.standard.training, parameters: parameters)
        #expect(onLoan.isDisjoint(with: rest.map(\.player)))
        #expect(rest.allSatisfy { !$0.reasons.isEmpty })

        // Training: every thin slot is covered by a recommendation, already being retrained, or a need nobody suits;
        // every recommendation is explained and names one of the club's own players, and none a player Player
        // Removal advises moving on.
        let removal = try Removal.report(tactic: tactic, players: players, ownClub: ownClub, money: .weeklyPounds,
                                         history: StartHistory(history), asOf: asOf, retraining: [],
                                         catalog: catalog, profile: profile, parameters: parameters)
        let training = try Training.report(tactics: [tactic], players: players, ownClub: ownClub, accepted: [], rejected: [],
                                           leaving: removal.advisedToLeave, catalog: catalog, profile: profile,
                                           parameters: parameters)
        #expect(!removal.advisedToLeave.isEmpty)
        for recommendation in training.recommendations {
            #expect(!removal.advisedToLeave.contains(recommendation.choice.player), "\(recommendation.name)")
        }
        let recommended = Set(training.recommendations.flatMap(\.needs).map(\.slot))
        for slot in depth.thin {
            let need = RetrainingNeed(tactic: tactic.name, slot: slot)
            #expect(recommended.contains(slot) || training.needsBeingRetrained.contains(need)
                    || training.needsWithoutCandidates.contains(need), "\(slot.rawValue)")
        }
        // Nobody recommended is first choice at another slot, and each is solid at the slot's other position.
        let firstAt = Dictionary(uniqueKeysWithValues: elevens.tiers.first.map { ($0.value, $0.key) })
        let assignments = Dictionary(uniqueKeysWithValues: try tactic.assignments(catalog: catalog).map { ($0.slot, $0) })
        let byID = Dictionary(uniqueKeysWithValues: players.map { ($0.id, $0) })
        for recommendation in training.recommendations {
            #expect(!recommendation.reasons.isEmpty && !recommendation.cautions.isEmpty, "\(recommendation.name)")
            #expect(own.contains(recommendation.choice.player), "\(recommendation.name)")
            let player = try #require(byID[recommendation.choice.player])
            for need in recommendation.needs {
                if let home = firstAt[player.id] { #expect(home == need.slot, "\(recommendation.name)") }
                let assignment = try #require(assignments[need.slot])
                for other in [assignment.ipPosition, assignment.oopPosition] where other != recommendation.choice.position {
                    #expect(try #require(player.familiarity[other]) >= parameters.depthSolidFamiliarity.value,
                            "\(recommendation.name) at \(other.rawValue)")
                }
            }
        }

        // Player Removal: nobody out on loan; every piece of advice has a reason, and its score is their sum.
        #expect(onLoan.isDisjoint(with: removal.advice.map(\.player) + removal.loans.map(\.player)))
        for advice in removal.advice {
            #expect(!advice.reasons.isEmpty, "\(advice.name)")
            #expect(advice.score == advice.reasons.map(\.points).reduce(0, +), "\(advice.name)")
        }
        // The first-choice goalkeeper, with nobody behind him, earns nothing for it, and his Consistency 8 and Important
        // Matches 7 earn nothing now (a caution for the second): on the other rules (−40 + 10 + 15 + 25 + 15 + 5 = 30) he
        // is kept, and no replacement is asked for. With them he was 65, sold, and advised to be replaced in goal first.
        let goalkeeper = try #require(elevens.tiers.first[.GK])
        let keeperAdvice = try #require(removal.advice.first { $0.player == goalkeeper })
        #expect(keeperAdvice.name == "Jonny Maxted")
        #expect(keeperAdvice.score == 30 && keeperAdvice.level == .medium)
        #expect(keeperAdvice.reasons.contains { $0.points == 0 && $0.text.hasPrefix("Important Matches 7: a caution, not counted.") })
        #expect(!removal.advisedToLeave.contains(goalkeeper))
        #expect(keeperAdvice.replaceBeforeGoing == nil)

        // The importance suggestion: every fixture gets one, with reasons.
        let entries = try JSONDecoder().decode([FixtureEntry].self,
                                               from: Fixtures.data("plans/sample-fixtures-with-competitions.json"))
        #expect(entries.count == 5)
        #expect(entries.allSatisfy { $0.competition != nil && $0.opponentStrength != nil })
        let fixtures = entries.map {
            Fixture(id: $0.id, date: $0.date, opponent: $0.opponent, importance: $0.importance, tactic: tactic,
                    overrides: $0.overrides ?? [:], rejected: Set($0.rejected ?? []),
                    competition: $0.competition, opponentStrength: $0.opponentStrength)
        }
        let tiers = try SquadTiers.compute(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                                           profile: profile, parameters: parameters)
        for fixture in fixtures {
            let suggestion = try ImportanceAdvisor.suggest(for: fixture, among: fixtures, confirmed: history, players: players,
                                                           tiers: tiers, situation: .inContention, league: nil, parameters: parameters)
            #expect(!suggestion.reasons.isEmpty, "\(fixture.id.raw)")
            // A league match against a much stronger side, with only one match in the six days before it.
            if fixture.date == Day(iso: "2026-11-21") { #expect(suggestion.importance == .high, "\(suggestion.reasons)") }
        }
        #expect(fixtures.contains { $0.date == Day(iso: "2026-11-21") })
    }

    @Test func theCapturedSquadsHaveScoutingNeeds() throws {
        // Jonny Maxted (32), the only goalkeeper at the club, is kept as captured; given Controversy 20 he is advised to
        // leave, so the squad that stays has nobody in goal: Brayden Daniel would fill in there out of position (an outfield
        // player in goal is rated on the goalkeeper's measured weights, Agility and Reflexes first, since 28 November 2026).
        let needs = try checkScoutingNeeds(keeperAbility: nil, keepingKeeper: false)
        let nobody = try #require(needs.betterPlayers.first)
        #expect(nobody.slot == .GK && nobody.kind == .nobody && nobody.firstChoice?.name == "Brayden Daniel")
        #expect(nobody.goingFirstChoice?.name == "Jonny Maxted" && nobody.goingFirstChoice?.reason == .advisedToLeave)
        // Nobody can step in in goal, injured or not.
        let inGoal = try #require(needs.moreDepth.first)
        #expect(inGoal.depth.slot == .GK && inGoal.injured.isEmpty && !inGoal.lastsOnlyWhileInjured)
        #expect(inGoal.firstChoice?.name == "Brayden Daniel" && inGoal.nextBestShareUnder == nil)
        // Since solid starts at a position rating of 10 (2 December 2026) central attacking midfield has its cover, and
        // no need lasts only while a player is injured. Since the role score's share fell to 0.05 and the lab's cells
        // were set (3 December 2026) the centre-back slots have their cover, and the outfield needs are at the two
        // defensive midfield slots and left back, where Keegan Bloom is the next best and far closer to the first choice.
        // (Until then they were at the two centre-back slots and left back, Josh Ashby the next best, 18.0%, 15.7% and
        // 8.4% under.)
        #expect(needs.moreDepth.map(\.depth.slot) == [.GK, .DM_L, .D_L, .DM_R])
        #expect(needs.moreDepth.allSatisfy { !$0.lastsOnlyWhileInjured })
        #expect(needs.moreDepth.dropFirst().allSatisfy { need in
            need.depth.options.first { $0.player == need.depth.nextBest }?.name == "Keegan Bloom"
        })
        #expect(needs.moreDepth.compactMap(\.nextBestShareUnder).map { Display.onePercentDecimal($0) }
                == ["6.4%", "6.2%", "4.4%"])
    }

    @Test func theCapturedSquadsHaveScoutingNeedsWithTheGoalkeeperKept() throws {
        // Kept in the squad scouting judges, as he is as captured.
        let needs = try checkScoutingNeeds(keeperAbility: nil, keepingKeeper: true)
        // Max Treml, a goalkeeper of 18 out on loan, has a potential of 53, below Jonny Maxted's ability of 63, so he
        // is no successor to Maxted (32), whatever the ratings say: the slot has an ageing need.
        let ageing = try #require(needs.betterPlayers.first { $0.slot == .GK })
        #expect(ageing.kind == .ageing && ageing.firstChoice?.name == "Jonny Maxted")
        // Jonny Maxted is injured and the goalkeeper's slot has nobody else: the need would stay when he is back.
        let keeper = try #require(needs.moreDepth.first { $0.depth.slot == .GK })
        #expect(keeper.injured.map(\.name) == ["Jonny Maxted"] && !keeper.lastsOnlyWhileInjured)
        #expect(keeper.firstChoice?.name == "Jonny Maxted" && keeper.nextBestShareUnder == nil)
        // Central attacking midfield has its cover since solid starts at a position rating of 10; since 3 December 2026
        // the outfield needs are at the two defensive midfield slots and left back (the test above), and none lasts only
        // while a player is injured.
        #expect(needs.moreDepth.map(\.depth.slot) == [.GK, .DM_L, .D_L, .DM_R])
        #expect(needs.moreDepth.allSatisfy { !$0.lastsOnlyWhileInjured })
        for need in needs.moreDepth {
            guard let share = need.nextBestShareUnder else { continue }
            let first = try #require(need.depth.options.first { $0.name == need.firstChoice?.name })
            let next = try #require(need.depth.options.first { $0.player == need.depth.nextBest })
            #expect(abs(share - (1 - next.rating / first.rating)) < 1e-9, "\(need.depth.slot.rawValue)")
        }
        let shares = needs.moreDepth.compactMap(\.nextBestShareUnder).map { Display.onePercentDecimal($0) }
        #expect(shares == ["6.4%", "6.2%", "4.4%"])
    }

    /// The captured goalkeeper is ageing, so his need has no measure; at a current ability of 30 he is weak, measured
    /// by ability. Player Removal advises him to leave, which takes him out of the squad scouting judges, so he is kept
    /// in it here.
    @Test func aWeakCapturedGoalkeeperIsMeasuredByAbility() throws {
        let needs = try checkScoutingNeeds(keeperAbility: 30, keepingKeeper: true)
        let keeper = try #require(needs.betterPlayers.first { $0.slot == .GK })
        #expect(keeper.kind == .weak && keeper.firstChoice?.name == "Jonny Maxted")
        guard case .ability(let his, _)? = keeper.measure else { Issue.record("the goalkeeper is measured by ability"); return }
        #expect(his == 30)
    }

    /// Scouting's needs on the captured squads, with Jonny Maxted's ability set to `keeperAbility` when given, and,
    /// when `keepingKeeper`, with him left out of those Player Removal advises to leave.
    @discardableResult
    func checkScoutingNeeds(keeperAbility: Int?, keepingKeeper: Bool) throws -> ScoutingNeeds {
        let book = try realBook()
        var players = book.allPlayers
        if let keeperAbility {
            let index = try #require(players.firstIndex { $0.name == "Jonny Maxted" })
            players[index].currentAbility = keeperAbility
        }
        if !keepingKeeper {
            let index = try #require(players.firstIndex { $0.name == "Jonny Maxted" })
            players[index].attributes[.controversy] = 20
        }
        let ownClub = book.ownClub(override: ownClubName)
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let catalog = try RoleCatalog.fm27()
        let profile = try RatingProfile.standard()
        let parameters = EngineParameters.fm27
        let asOf = try #require(Day(iso: "2026-11-13"))
        let history = try JSONDecoder().decode([ConfirmedLineup].self, from: Fixtures.data("plans/sample-history.json"))
        let removal = try Removal.report(tactic: tactic, players: players, ownClub: ownClub, money: book.moneyStyle,
                                         history: StartHistory(history), asOf: asOf, retraining: [],
                                         catalog: catalog, profile: profile, parameters: parameters)
        let going = Scouting.going(players: players, ownClub: ownClub, marks: [:],
                                   advisedToLeave: removal.advisedToLeave.filter { !keepingKeeper || $0.key != "jonny maxted" })
        let needs = try Scouting.needs(tactic: tactic, players: players, ownClub: ownClub, going: going, retraining: [],
                                       catalog: catalog, profile: profile, parameters: parameters)

        let slots = try tactic.assignments(catalog: catalog).map(\.slot)
        let better = Set(needs.betterPlayers.map(\.slot))
        let depth = Set(needs.moreDepth.map(\.depth.slot))
        #expect(better.count == needs.betterPlayers.count && depth.count == needs.moreDepth.count)
        for slot in slots {
            let places = (better.contains(slot) ? 1 : 0) + (depth.contains(slot) ? 1 : 0) + (needs.fine.contains(slot) ? 1 : 0)
            if needs.fine.contains(slot) {
                #expect(places == 1, "\(slot.rawValue)")
            } else {
                #expect(places >= 1, "\(slot.rawValue)")
            }
        }
        if let keeper = needs.betterPlayers.first(where: { $0.slot == .GK }), let measure = keeper.measure {
            if case .ability = measure {} else { Issue.record("the goalkeeper is measured by ability") }
        }
        return needs
    }

    /// The captured first team (with FMRTE's Id) is the squad and the captured U21 search grid is the paste, once with
    /// every player's club set to another club and once as captured, when they are the owner's own.
    @Test func capturedRowsReadAsCandidates() throws {
        var book = SquadBook()
        let firstTeam = try Importer.importPlayers(clipboard: Fixtures.text("captures/first-team-with-id.tsv"),
                                                   fmrteConfig: Fixtures.data("captures/first-team-with-id.grids.json"),
                                                   squad: .firstTeam)
        book.apply(firstTeam, to: .firstTeam)
        let paste = try Importer.importPlayers(clipboard: Fixtures.text("captures/u21.tsv"),
                                               fmrteConfig: Fixtures.data("captures/u21.grids.json"), squad: .firstTeam)
        let players = book.allPlayers
        let ownClub = book.ownClub(override: ownClubName)
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let catalog = try RoleCatalog.fm27()
        let profile = try RatingProfile.standard()
        let parameters = EngineParameters.fm27
        let asOf = try #require(Day(iso: "2026-11-13"))
        let history = try JSONDecoder().decode([ConfirmedLineup].self, from: Fixtures.data("plans/sample-history.json"))
        let removal = try Removal.report(tactic: tactic, players: players, ownClub: ownClub, money: book.moneyStyle,
                                         history: StartHistory(history), asOf: asOf, retraining: [],
                                         catalog: catalog, profile: profile, parameters: parameters)
        let going = Scouting.going(players: players, ownClub: ownClub, marks: [:], advisedToLeave: removal.advisedToLeave)
        let needs = try Scouting.needs(tactic: tactic, players: players, ownClub: ownClub, going: going, retraining: [],
                                       catalog: catalog, profile: profile, parameters: parameters)

        func report(_ pasted: [Player]) throws -> CandidatesReport {
            try Scouting.candidates(pasted: pasted, held: players, ownClub: ownClub, tactic: tactic, needs: needs,
                                    catalog: catalog, profile: profile, parameters: parameters)
        }
        let elsewhere = paste.players.map { player -> Player in
            var other = player
            other.club = "Banbury United"
            return other
        }
        let strangers = try report(elsewhere)
        #expect(!paste.players.isEmpty && strangers.leftOut.isEmpty && strangers.candidates.count == paste.players.count)
        // As the run gives them since 2 December 2026. Jonny Maxted, the only goalkeeper at the club, is advised to
        // leave, so the squad that stays has nobody in goal. With solid cover starting at a position rating of 10 the
        // squad has no depth need any of the outfield candidates would answer at his own slots.
        let expectedParts: [String: (part: CandidatePart, headline: SlotID, answer: NeedAnswer?)] = [
            // He would start where the squad that stays has nobody.
            "Max Treml": (.answersToday, .GK, .betterPlayerToday),
            // Four are judged at the other of two slots at their position since the first choices moved with the role
            // score's share and the lab's cells (3 December 2026): until then AM_R, DM_R, D_CR and D_CR.
            "Kauan Bitencourt de Oliveira": (.rest, .AM_L, nil),
            "Brayden Daniel": (.rest, .AM_R, nil),
            "Tyrae Njogu": (.rest, .DM_L, nil),
            "Caleb Moir": (.rest, .D_CL, nil),
            "Aydin Ulas": (.rest, .D_CL, nil),
        ]
        #expect(Set(strangers.candidates.map(\.player.name)) == Set(expectedParts.keys))
        #expect(strangers.groups(orderedBy: .today).map(\.part) == [.answersToday, .rest])
        let words = SlotID.allCases.map(\.rawValue).filter { $0.contains("_") }
        for candidate in strangers.candidates {
            let name = candidate.player.name
            let expected = try #require(expectedParts[name], "\(name)")
            #expect(candidate.part == expected.part && candidate.headline == expected.headline
                        && candidate.headlineAnswer == expected.answer, "\(name)")
            if candidate.player.age <= parameters.developingUpToAge.value {
                #expect(candidate.outlook != nil, "\(name)")
            } else {
                #expect(candidate.outlook == nil, "\(name)")
            }
            let lines = candidate.slots.flatMap { AdvisorText.otherSlotLines($0) } + AdvisorText.laterLines(candidate)
            for line in lines {
                #expect(line.hasSuffix("."), "\(name): \(line)")
                #expect(!words.contains { line.contains($0) }, "\(name): \(line)")
                #expect(line.range(of: #"\bGK\b"#, options: .regularExpression) == nil, "\(name): \(line)")
            }
        }

        // As captured their club is the owner's own, so every player is left out.
        let own = try report(paste.players)
        #expect(own.candidates.isEmpty && own.leftOut == paste.players.map(\.name))
    }

    @Test func theYoungPlayersOfTheCapturedSquadsEachHaveAnOutlookAndAnAdvice() throws {
        let book = try realBook()
        let players = book.allPlayers
        let ownClub = book.ownClub(override: ownClubName)
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let history = try JSONDecoder().decode([ConfirmedLineup].self, from: Fixtures.data("plans/sample-history.json"))
        let removal = try Removal.report(tactic: tactic, players: players, ownClub: ownClub, money: book.moneyStyle,
                                         history: StartHistory(history), asOf: try #require(Day(iso: "2026-11-13")),
                                         retraining: [], catalog: try .fm27(), profile: try .standard(),
                                         parameters: .fm27)
        let young = players.filter {
            LoanStatus.of($0, ownClub: ownClub) == .own && $0.age <= EngineParameters.fm27.developingUpToAge.value
        }
        #expect(young.count >= 10)
        var belowTheBar = 0, notWorth = 0
        for player in young {
            let a = try #require(removal.advice.first { $0.player == player.id })
            #expect(player.currentAbility > 0 && a.outlook != nil, "\(player.id.key)")
            #expect(a.matchesHere != nil, "\(player.id.key)")
            switch a.action {
            case .terminate:
                #expect(a.level == .high || a.level == .critical, "\(player.id.key)")
                // A youth contract is released where a full-time one is terminated.
                #expect(!a.onYouthContract, "\(player.id.key)")
            case .sell:
                // A youth contract can be sold (the owner's correction of 22 November 2026).
                #expect(a.level == .high || a.level == .critical, "\(player.id.key)")
            case .loanForMatches:
                #expect((player.monthsLeft ?? 0) > 12 && player.contractType != .youth, "\(player.id.key)")
                #expect(!removal.advisedToLeave.contains(player.id), "\(player.id.key)")
            case .release, .monitor, .develop, .play, .keep:
                break
            }
            #expect((a.action == .develop) == (a.keepReason != nil), "\(player.id.key)")
            #expect((a.action == .monitor) == (a.watchReason != nil), "\(player.id.key)")
            if a.matchesHere?.isCounted == false {
                #expect(!AdvisorText.why(a.action, for: a).contains("not getting matches"), "\(player.id.key)")
            }
            #expect(a.onYouthContract == (player.contractType == .youth && player.monthsLeft != 0), "\(player.id.key)")
            // Not worth developing: never told to renew his contract.
            if a.outlook?.level == .couldBeCover || a.outlook?.level == .markedlyLower {
                notWorth += 1
                #expect(!a.reasons.contains { $0.text.contains("renew it") }, "\(player.id.key)")
            }
            // Not expected to pass the first choice at his best slot, and his reach below the bar there: not worth
            // developing, so neither kept to develop (for any reason, his age included) nor loaned for matches.
            let parameters = EngineParameters.fm27
            if let best = a.outlook?.best, best.band == .notExpected, let first = best.firstChoice {
                let bar = player.age <= parameters.youngestUpToAge.value
                    ? parameters.markedlyLowerShareYoungest.value : parameters.markedlyLowerShare.value
                if best.reachRating < bar * first.compared {
                    belowTheBar += 1
                    #expect(a.outlook?.level == .markedlyLower, "\(player.id.key)")
                    #expect(a.action != .develop && a.action != .loanForMatches, "\(player.id.key)")
                }
            }
        }
        // The three U21 19-year-olds of ability 25 are below the bar at their best slots.
        #expect(belowTheBar >= 3)
        #expect(notWorth >= 3)
        // The U21 18-year-old stood in goal in the second eleven until 2 December 2026 and was watched as not worth
        // developing. With a position rating costing what the lab measured, he is second choice at left attacking
        // midfield and his reach could make the second eleven: he is kept to play. (Another U21 player stands in goal.)
        // Since the role score's share fell to 0.05 and the lab's cells were set (3 December 2026) his second-eleven slot
        // is right attacking midfield.
        let eighteen = try #require(young.first { $0.squad == .u21 && $0.age == 18 })
        let watched = try #require(removal.advice.first { $0.player == eighteen.id })
        #expect(watched.tier == .second(.AM_R) && watched.watchReason == nil)
        #expect(watched.outlook?.level == .couldMakeSecond && watched.action == .play)
        #expect(AdvisorText.why(watched.action, for: watched)
                == "He is second choice here, and too few matches are confirmed to count his starts.")
        // An outfield player who is the second eleven's goalkeeper is not getting his matches because of it.
        var standIns = 0
        for player in young {
            let a = try #require(removal.advice.first { $0.player == player.id })
            if case .second(.GK)? = a.tier, (player.familiarity[.goalkeeper] ?? 0) < 15 {
                standIns += 1
                #expect(a.matchesHere?.isEnough == false, "\(player.id.key)")
                #expect(a.action != .play, "\(player.id.key)")
            }
        }
        #expect(standIns == 1)
        // The first-team 23-year-old attacking midfielder, Ewan Clark: with the injured Fernando Forestieri kept in the
        // elevens he is second choice at a defensive midfield slot (the right since 3 December 2026, the left until then),
        // a slot he is not solid at, so he is kept to develop and told his starts are not counted. Since 3 December 2026
        // the U21's Brayden Daniel, now second choice at left back, is in the same case; they are the only two on the
        // captures.
        let notCounted = removal.advice.filter { $0.action == .develop && $0.matchesHere?.basis == .tooFewConfirmed }
        let clark = try #require(young.first { $0.name == "Ewan Clark" })
        let daniel = try #require(young.first { $0.name == "Brayden Daniel" })
        #expect(Set(notCounted.map(\.player)) == [clark.id, daniel.id] && notCounted.count == 2)
        #expect(removal.advice.first { $0.player == daniel.id }?.tier == .second(.D_L))
        let clarkAdvice = try #require(removal.advice.first { $0.player == clark.id })
        #expect(clarkAdvice.tier == .second(.DM_R) && clarkAdvice.action == .develop)
    }

    @Test func mentoringRunsOnTheCapturedSquads() throws {
        let book = try realBook()
        let asOf = Day(year: 2026, month: 11, day: 13)!
        let q = EngineParameters.fm27
        let ownClub = book.ownClub(override: ownClubName)
        func report(_ squad: Squad, dynamics: [PlayerID: PlayerDynamics] = [:]) throws -> MentoringReport {
            let request = MentoringRequest(
                squad: squad, players: book.allPlayers, ownClub: ownClub, dynamics: dynamics,
                dynamicsUpdatedOn: nil, groups: [], readings: [:], arrows: [], names: [:], leaving: [], asOf: asOf)
            return try Mentoring.report(request, parameters: q)
        }
        /// The squad's players not out on loan who belong to the club and are below a ceiling.
        func candidates(_ squad: Squad) -> Set<PlayerID> {
            Set(book.allPlayers.filter { player in
                guard player.squad == squad, case .own = book.loanStatus(of: player, override: ownClubName) else { return false }
                return Mentoring.counted(q).contains { attribute in
                    (player.attributes[attribute] ?? 0) < (q.mentoringCeilings.value[attribute] ?? 0)
                }
            }.map(\.id))
        }

        // With no levels and no readings every guess is None.
        for squad in [Squad.firstTeam, .u21] {
            let result = try report(squad)
            #expect(result.needsHierarchy)
            #expect(result.suggestions.isEmpty)
            #expect(Set(result.notPlaced.map(\.player)) == candidates(squad))
            #expect(result.notPlaced.allSatisfy { $0.reason == .noInfluence })
        }

        let present = book.allPlayers.filter { player in
            guard player.squad == .firstTeam else { return false }
            if case .loanedOut = book.loanStatus(of: player, override: ownClubName) { return false }
            return true
        }
        let eldest = present.sorted { $0.age != $1.age ? $0.age > $1.age : $0.id.key < $1.id.key }.prefix(3)
        let leaders = Dictionary(uniqueKeysWithValues: eldest.map { ($0.id, PlayerDynamics(standing: .teamLeader)) })
        let led = try report(.firstTeam, dynamics: leaders)
        #expect(!led.needsHierarchy)
        #expect(!led.suggestions.isEmpty)
        let keys = Set(present.map(\.id))
        let members = led.suggestions.flatMap { $0.members.map(\.player) }
        #expect(Set(members).count == members.count, "no player is in two groups")
        #expect(members.allSatisfy(keys.contains), "every member is of the first team")
        for group in led.suggestions { #expect(Set(group.members.map(\.player)).count == Mentoring.groupSize) }
        #expect(Set(members).isDisjoint(with: led.notPlaced.map(\.player)))
    }

    /// A straight line, rating = a + b × ability, fitted by least squares to each outfield player's best rating over the
    /// slots where he is solid in both phases, with injured players kept in: the fit `ratingAbilityOffset` is set from.
    private func capturedRatingFit() throws -> (a: Double, b: Double, rSquared: Double, count: Int) {
        let book = try realBook()
        let players = book.allPlayers
        let ownClub = book.ownClub(override: ownClubName)
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let catalog = try RoleCatalog.fm27()
        let parameters = EngineParameters.fm27
        let assignments = try tactic.assignments(catalog: catalog)
        let tiers = try SquadTiers.compute(tactic: tactic, players: players, ownClub: ownClub, catalog: catalog,
                                           profile: try RatingProfile.standard(), parameters: parameters,
                                           ignoringInjuries: true)
        let solid = parameters.depthSolidFamiliarity.value
        var points: [(ability: Double, rating: Double)] = []
        for player in players.sorted(by: { $0.id.key < $1.id.key }) {
            if case .loanedOut = LoanStatus.of(player, ownClub: ownClub) { continue }
            if (player.familiarity[.goalkeeper] ?? 0) >= solid { continue }
            let best = assignments
                .filter { $0.slot != .GK && (player.familiarity[$0.ipPosition] ?? 0) >= solid
                    && (player.familiarity[$0.oopPosition] ?? 0) >= solid }
                .compactMap { tiers.ratings[player.id]?[$0.slot] }
                .max()
            guard let best else { continue }
            points.append((Double(player.currentAbility), best))
        }
        let n = Double(points.count)
        let meanX = points.map(\.ability).reduce(0, +) / n, meanY = points.map(\.rating).reduce(0, +) / n
        let sxy = points.map { ($0.ability - meanX) * ($0.rating - meanY) }.reduce(0, +)
        let sxx = points.map { ($0.ability - meanX) * ($0.ability - meanX) }.reduce(0, +)
        let syy = points.map { ($0.rating - meanY) * ($0.rating - meanY) }.reduce(0, +)
        let b = sxy / sxx, a = meanY - b * meanX
        return (a, b, sxy * sxy / (sxx * syy), points.count)
    }

    @Test func theRatingOffsetIsCloseToTheCapturedSquadsFit() throws {
        let fit = try capturedRatingFit()
        // On the captures since the role score's share became 0.05 and the lab's four cells were set (3 December 2026):
        // a = 61.0, b = 0.686, an offset of 88.8, R² 0.72 over 22 players. (Before, since solid starts at a position rating
        // of 10: a = 54.4, b = 0.805, an offset of 67.6, R² 0.85. A rating follows ability less closely now: ability counts
        // the technical attributes the role score held and the match does not reward.)
        #expect(fit.count == 22, "a change to the captures that drops players from the fit")
        #expect(fit.b > 0)
        #expect(fit.rSquared >= 0.6)
        #expect(abs(EngineParameters.fm27.ratingAbilityOffset.value - fit.a / fit.b) <= 10)
    }

    @Test func theOwnersTableReachesTheSuggestion() throws {
        let parameters = EngineParameters.fm27
        let table = try LeagueTableImporter.read(clipboard: Fixtures.leagueTable, fmrteConfig: Fixtures.leagueTableGrids,
                                                 ownClub: ownClubName, parameters: parameters)
        let reading = try League.read(table: table, format: LeagueFormat(promoted: 1, playOffs: 6, relegated: 4),
                                      club: ownClubName, parameters: parameters)
        let today = Day(iso: "2026-11-20")!
        let tactic = try PlannerFixture.tactic()
        var fixture = Fixture(id: FixtureID("buxton"), date: today, opponent: "Buxton", importance: .medium, tactic: tactic)
        fixture.competition = .league
        fixture.opponentStrength = .similar
        let pasted = Day(iso: "2026-11-19")!
        let spoken = League.spokenFor(matchesLeft: reading.matchesLeft, pastedOn: pasted,
                                      leagueFixtures: [(fixture.id, fixture.date, false)])
        #expect(spoken == [fixture.id])
        let context = LeagueContext(reading: reading, speaksFor: spoken)
        let suggestion = try ImportanceAdvisor.suggest(for: fixture, among: [], confirmed: [], players: [],
                                                       tiers: SquadTiers(first: [:], second: [:], ratings: [:]),
                                                       situation: nil, league: context, parameters: parameters)
        #expect(suggestion.importance == .high)
        // The suggestion writes the base reason with the base value after it.
        #expect(suggestion.reasons.first == "\(AdvisorText.leagueBaseReason(reading)): 100")
        let buxton = try #require(reading.rivals.first { $0.name == "Buxton" })
        #expect(suggestion.reasons.contains(AdvisorText.battlingReason(buxton, factor: 1.2)))
    }

    // MARK: Loans

    @Test func theCapturedSquadsLoansAgreeWithPlayerRemoval() throws {
        let book = try realBook()
        let tactic = try JSONDecoder().decode(Tactic.self, from: Fixtures.data("tactics/sample-4231.json"))
        let loans = LoanOutInputs(entries: [:], leagues: try LoanLeagueCatalog.bundled(), clubLeague: "Sky Bet League One")
        let removal = try Removal.report(
            tactic: tactic, players: book.allPlayers, ownClub: book.ownClub(override: ownClubName),
            money: book.moneyStyle, history: StartHistory([]), asOf: Day(year: 2026, month: 11, day: 13)!, retraining: [],
            catalog: try .fm27(), profile: try .standard(), parameters: .fm27, loans: loans)
        let report = removal.loanOut
        // Max Treml is out on loan in the capture.
        #expect(report.outOnLoan.contains { $0.name == "Max Treml" })
        #expect(!report.loanOut.isEmpty || !report.betterStaying.isEmpty)
        #expect(report.clubLeague?.name == "Sky Bet League One")
        for advice in removal.advice where advice.action == .loanForMatches {
            #expect(report.loanOut.contains { $0.player == advice.player }, "\(advice.name)")
        }
        let considered = Set(report.loanOut.map(\.player) + report.betterStaying.map(\.player)
                             + report.notConsidered.map(\.player))
        #expect(considered == Set(removal.advice.map(\.player)))
    }

}
