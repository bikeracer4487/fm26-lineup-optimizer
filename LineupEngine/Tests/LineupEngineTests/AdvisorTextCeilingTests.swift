import Testing
@testable import LineupEngine

/// The words about where a young player's ceiling comes from: the likely caps, the facilities assumed, a stall, and a
/// "Possible" whose ceiling falls short of the first choice.
extension AdvisorTextTests {
    /// A hand-built estimate: age 19, ability `current`, potential `potential`, a ceiling and its working.
    func ceilingEstimate(current: Int = 80, potential: Int = 100, ceiling: Double, reach: Double? = nil,
                         caps: [(share: Double, ability: Double)] = [(0.85, 85), (0.95, 95)], score: Double? = 14, assumed: Int? = nil,
                         stall: GrowthStall? = nil) -> ReachEstimate {
        let top = reach ?? ceiling
        return ReachEstimate(age: 19, current: current, potential: potential, professionalism: 15, ambition: 10,
                             determination: 10, seasonGrowth: 8, bySeason: [Double(current), top], ceiling: ceiling,
                             reachesCeiling: top >= ceiling && ceiling > Double(current), score: score, likelyCaps: caps,
                             assumedFacilities: assumed, stall: stall, ambitionSlows: false, determinationSlows: false,
                             professionalismHoldsBack: false, growthFallsLater: true)
    }

    @Test func theWorkingSaysWhereTheCeilingComesFrom() {
        #expect(AdvisorText.reachWorking(ceilingEstimate(ceiling: 88))
                == "Ability 80, potential 100. At 19 with Professionalism 15 this tool expects about 8 points a season now, "
                    + "fewer later: could reach about 88. Players with his personality most often stop at 85% or 95% of "
                    + "their potential (85 or 95). This tool takes his ceiling as about 88 (its own estimate; the score is carried over "
                    + "from FM24).")
        // One likely cap names one.
        #expect(AdvisorText.reachWorking(ceilingEstimate(ceiling: 95, caps: [(0.95, 95)])).contains(
            "Players with his personality most often stop at 95% of their potential (95). This tool takes his ceiling as about 95 "))
        // None: the sentence about caps is left out, the ceiling is still said.
        let none = AdvisorText.reachWorking(ceilingEstimate(ceiling: 100, caps: []))
        #expect(!none.contains("most often stop"))
        #expect(none.contains("This tool takes his ceiling as about 100 (its own estimate; the score is carried over from FM24)."))
        // Without a score (at his potential already) there is nothing about the ceiling.
        #expect(!AdvisorText.reachWorking(ceilingEstimate(ceiling: 80, caps: [], score: nil)).contains("This tool takes"))
    }

    @Test func theWorkingSaysWhenFacilitiesAreAssumed() {
        #expect(AdvisorText.reachWorking(ceilingEstimate(ceiling: 88, assumed: 10)).hasSuffix(
            " Training facilities are not set in Settings, so 10 of 20 is used."))
        #expect(!AdvisorText.reachWorking(ceilingEstimate(ceiling: 88)).contains("Training facilities"))
    }

    @Test func aStallLineAtACapAndBetweenCaps() {
        let may = Day(iso: "2026-05-07")!
        #expect(AdvisorText.stallLine(GrowthStall(capShare: 0.85, isAtCap: true, since: may))
                == "His growth seems to have stopped at 85% of his potential: no growth in his readings since 7 May 2026 "
                    + "(this tool's estimate; the caps are FM27, read from save files).")
        #expect(AdvisorText.stallLine(GrowthStall(capShare: 0.75, isAtCap: false, since: may))
                == "His growth seems to have stopped: he is above the 75% cap and has not grown in his readings since "
                    + "7 May 2026 (this tool's estimate; the caps are FM27, read from save files).")
    }

    @Test func aStalledPlayerIsToldHisAbilityAndTheStallAndNothingAboutExpectedGrowth() {
        let stall = GrowthStall(capShare: 0.75, isAtCap: true, since: Day(iso: "2026-05-01")!)
        let estimate = ceilingEstimate(current: 75, potential: 100, ceiling: 75, caps: [], score: nil, stall: stall)
        let working = AdvisorText.reachWorking(estimate)
        #expect(working == "Ability 75, potential 100. " + AdvisorText.stallLine(stall))
        #expect(!working.contains("expects") && !working.contains("could reach") && !working.contains("most often stop"))
        // Through youngLines: the stall line is there once, and no sentence about likely caps.
        let base = young(.play, .firstChoice)
        let outlook = standingOutlook(smith: smith(age: 28))
        let stalled = Outlook(player: outlook.player, estimate: estimate, slots: outlook.slots, best: outlook.best,
                              level: outlook.level, average: nil)
        let advice = RemovalAdvice(player: base.player, name: base.name, level: base.level, action: base.action, score: 0,
                                   reasons: [], tier: nil, neededAt: nil, worth: nil, outlook: stalled,
                                   matchesHere: base.matchesHere, keepReason: nil, watchReason: nil, loanOnlyToStart: false,
                                   onYouthContract: false, isFalseProspect: false, isMentor: false, releaseCost: nil,
                                   mutualCost: nil, basis: .derived)
        let lines = AdvisorText.youngLines(advice, names: { PositionText.plain($0.position) })
        #expect(lines.filter { $0.contains("His growth seems to have stopped") }.count == 1)
        #expect(!lines.contains { $0.contains("most often stop") || $0.contains("expects about") })
    }

    @Test func aStalledPlayersStandingSaysNothingOfExpectedGrowth() {
        let stall = GrowthStall(capShare: 0.75, isAtCap: true, since: Day(iso: "2026-05-01")!)
        let estimate = ceilingEstimate(current: 75, ceiling: 75, caps: [], score: nil, stall: stall)
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        // Not expected, with Smith at 110: his ability, not a reach, is said to fall short.
        let able = Rival(player: PlayerID(key: "smith"), name: "Smith", age: 28, rating: 70, compared: 70, ability: 110,
                         comparedAbility: 110, isAgeNamed: false)
        #expect(AdvisorText.standing(bandOutlook(estimate, band: .notExpected, rival: able), names: names)
                == "Needs about 3 more ability points to match Smith at left back. Not expected. "
                    + "His ability, 75, is below Smith's ability, 110.")
        #expect(AdvisorText.fallsShortLine(estimate, of: able) == "His ability, 75, is below Smith's ability, 110.")
    }

    @Test func aStalledPlayerWhoseBandIsPossibleIsToldHeNeedsToGrowAgain() {
        let stall = GrowthStall(capShare: 0.75, isAtCap: true, since: Day(iso: "2026-05-01")!)
        let estimate = ceilingEstimate(current: 75, ceiling: 75, caps: [], score: nil, stall: stall)
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        let text = AdvisorText.standing(bandOutlook(estimate, band: .possible, rival: eightyThree), names: names)
        #expect(text == "Needs about 3 more ability points to match Smith at left back. "
                + "Possible only if he grows again: his ability, 75, is below Smith's ability, 83.")
        #expect(text?.contains("likely ceiling") == false && text?.contains("capped") == false)
        // Smith's ability at or under his own: plain.
        let level = Rival(player: PlayerID(key: "smith"), name: "Smith", age: 28, rating: 70, compared: 70, ability: 75,
                          comparedAbility: 75, isAgeNamed: false)
        #expect(AdvisorText.standing(bandOutlook(estimate, band: .possible, rival: level), names: names)?
                    .hasSuffix("Possible.") == true)
    }

    @Test func noSecondChoiceIsExpectedToPassFirstAfterALimitedPossible() {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        let jones = Rival(player: PlayerID(key: "jones"), name: "Jones", age: 17, rating: 60, compared: 90, ability: 70,
                          comparedAbility: 140, isAgeNamed: false)
        let stall = GrowthStall(capShare: 0.75, isAtCap: true, since: Day(iso: "2026-05-01")!)
        let stalled = ceilingEstimate(current: 75, ceiling: 75, caps: [], score: nil, stall: stall)
        let capped = ceilingEstimate(current: 80, potential: 100, ceiling: 81.6)
        for estimate in [stalled, capped] {
            let text = AdvisorText.standing(bandOutlook(estimate, band: .possible, rival: eightyThree, second: jones,
                                                        level: .couldMakeSecond), names: names)
            #expect(text?.contains("Possible only if") == true && text?.contains("expected to pass") == false)
        }
        // Where Possible is plain, the clause stays.
        let free = ceilingEstimate(current: 80, potential: 100, ceiling: 95)
        #expect(AdvisorText.standing(bandOutlook(free, band: .possible, rival: eightyThree, second: jones,
                                                 level: .couldMakeSecond), names: names)?
                    .hasSuffix("Jones is 17 and expected to pass Smith there first.") == true)
    }

    var eightyThree: Rival {
        Rival(player: PlayerID(key: "smith"), name: "Smith", age: 28, rating: 70, compared: 70, ability: 83,
              comparedAbility: 83, isAgeNamed: false)
    }

    /// An outlook behind `rival` at left back, needing 3 points, with `estimate` and `band`.
    func bandOutlook(_ estimate: ReachEstimate, band: ReachBand, rival: Rival, second: Rival? = nil,
                     level: ReachLevel = .couldPassFirst) -> Outlook {
        let best = SlotOutlook(slot: .D_L, rating: 50, reachRating: 75, isFirstChoice: false, firstChoice: rival,
                               secondChoice: second, band: band, pointsNeeded: 3, level: level)
        return Outlook(player: PlayerID(key: "young"), estimate: estimate, slots: [best], best: best, level: level,
                       average: nil)
    }

    /// An outlook behind Smith (ability 83) whose band is Possible, with the ceiling the estimate has.
    func possibleOutlook(ceiling: Double, age: Int = 28) -> Outlook {
        let rival = Rival(player: PlayerID(key: "smith"), name: "Smith", age: age, rating: 70, compared: 70, ability: 83,
                          comparedAbility: 83, isAgeNamed: false)
        let estimate = ceilingEstimate(current: 80, potential: 100, ceiling: ceiling, reach: ceiling)
        let best = SlotOutlook(slot: .D_L, rating: 50, reachRating: 75, isFirstChoice: false, firstChoice: rival,
                               secondChoice: nil, band: .possible, pointsNeeded: 3, level: .couldPassFirst)
        return Outlook(player: PlayerID(key: "young"), estimate: estimate, slots: [best], best: best, level: .couldPassFirst,
                       average: nil)
    }

    @Test func possibleSaysSoHonestlyWhenTheCeilingIsBelowTheFirstChoice() {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        #expect(AdvisorText.standing(possibleOutlook(ceiling: 81.6), names: names)
                == "Needs about 3 more ability points to match Smith at left back; this tool expects about 8 a season. "
                    + "Possible only if his growth is not capped: his likely ceiling, about 82, is below Smith's ability, 83.")
        // A first choice who is developing too is named by where he could get.
        var developing = possibleOutlook(ceiling: 81.6)
        let tourle = Rival(player: PlayerID(key: "tourle"), name: "Tourle", age: 18, rating: 70, compared: 70, ability: 70,
                           comparedAbility: 90, isAgeNamed: false)
        let slot = SlotOutlook(slot: .D_L, rating: 50, reachRating: 75, isFirstChoice: false, firstChoice: tourle,
                               secondChoice: nil, band: .possible, pointsNeeded: 3, level: .couldPassFirst)
        developing = Outlook(player: developing.player, estimate: developing.estimate, slots: [slot], best: slot,
                             level: .couldPassFirst, average: nil)
        #expect(AdvisorText.standing(developing, names: names)?.hasSuffix(
            "Possible only if his growth is not capped: his likely ceiling, about 82, is below the ability Tourle could reach, about 90.")
                == true)
    }

    @Test func possibleStaysPlainWhenTheCeilingReachesTheFirstChoiceOrTheBandIsAnother() {
        let names: (SlotID) -> String = { PositionText.plain($0.position) }
        #expect(AdvisorText.standing(possibleOutlook(ceiling: 90), names: names)?.hasSuffix("expects about 8 a season. Possible.")
                == true)
        #expect(AdvisorText.standing(possibleOutlook(ceiling: 83), names: names)?.hasSuffix("Possible.") == true)
        // Another band is never given the sentence, a short ceiling or not.
        #expect(AdvisorText.standing(standingOutlook(smith: smith(age: 28)), names: names)?.hasSuffix("On course.") == true)
    }

    @Test func trainingFacilitiesWords() {
        #expect(AdvisorText.trainingFacilitiesHelp == "Read it in FMRTE's club view, from 1 to 20. It sets how far young "
                + "players' ability is likely to grow, which this tool estimates; until it is typed, 10 is used.")
        #expect(AdvisorText.trainingFacilitiesRefused("21") == "Training facilities must be a whole number from 1 to 20, not 21.")
        #expect(AdvisorText.trainingFacilitiesRefused("good") == "Training facilities must be a whole number from 1 to 20, not good.")
    }
}
