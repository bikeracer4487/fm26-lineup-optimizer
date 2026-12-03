import Foundation
import Testing
@testable import LineupEngine

@Suite struct RatingProfileTests {
    let carried = try! RatingProfile.carriedOver()
    let fm27 = try! RatingProfile.engineTests()

    @Test func theStandardProfileIsTheFM27FourTacticTests() throws {
        let standard = try RatingProfile.standard()
        #expect(standard.id == "fm27-four-tactic-tests")
        #expect(standard.tables.positionWeights == four.tables.positionWeights)
        #expect(standard.weakerFootWeights == four.weakerFootWeights)
        let all = try RatingProfile.all()
        #expect(all.map(\.id) == ["fm27-four-tactic-tests", "carried-over"])
        #expect(all.map(\.name) == ["FM27 four-tactic tests", "Carried over from FM26"])
    }

    @Test func allListsTwoProfilesStandardFirst() throws {
        #expect(try RatingProfile.all().map(\.id) == ["fm27-four-tactic-tests", "carried-over"])
        #expect(try RatingProfile.standard().id == "fm27-four-tactic-tests")
    }

    @Test func theEngineTestsProfileIsTheTestsOwnAndNotAChoice() throws {
        #expect(try RatingProfile.all().allSatisfy { $0.id != "fm27-engine-tests" })
        #expect(fm27.id == "fm27-engine-tests")
        #expect(fm27.weakerFootWeights.isEmpty)
        #expect(fm27.tables.positionWeights != (try RatingProfile.standard()).tables.positionWeights)
    }

    @Test func fm27PositionWeightsSumToOneForAllFourteenPositions() {
        #expect(fm27.tables.positionWeights.count == 14)
        for position in Position.allCases {
            let weights = fm27.tables.positionWeights[position] ?? [:]
            #expect(!weights.isEmpty, "\(position.rawValue)")
            #expect(abs(weights.values.reduce(0, +) - 1) < 1e-9, "\(position.rawValue)")
            #expect(weights.values.allSatisfy { $0 > 0 }, "\(position.rawValue)")
        }
    }

    @Test func positionalEmphasisFollowsTheFM26Tables() throws {
        // Each as a ratio to Natural Fitness, which FM26 weighs nowhere (multiplier 1), so normalising cancels.
        func ratio(_ attribute: Attribute, at position: Position) throws -> Double {
            let weights = try #require(fm27.tables.positionWeights[position])
            return try #require(weights[attribute]) / #require(weights[.naturalFitness])
        }
        // FM26: Finishing 0.100 for strikers against an average of 0.235 / 13, so r is capped at 2.
        #expect(abs(try ratio(.finishing, at: .striker) - (0.0281 * 1.5) / 0.0432) < 1e-9)
        // FM26 gives centre-backs no Finishing weight: r = 0.
        #expect(abs(try ratio(.finishing, at: .defenderCentral) - (0.0281 * 0.5) / 0.0432) < 1e-9)
        // r = 0.115 × 13 / 0.80 = 1.86875, under the cap.
        #expect(abs(try ratio(.jumpingReach, at: .defenderCentral) - (0.0938 * 1.434375) / 0.0432) < 1e-9)
        // An attribute the research weighs at 0 appears in no outfield table.
        for position in Position.allCases where position != .goalkeeper {
            #expect(fm27.tables.positionWeights[position]?[.passing] == nil, "\(position.rawValue)")
            #expect(fm27.tables.positionWeights[position]?[.tackling] == nil, "\(position.rawValue)")
        }
    }

    @Test func withAShareOfZeroEveryOutfieldPositionHasTheBaseTable() throws {
        let flat = try RatingProfile.fm27(positionalEmphasisShare: 0)
        let base = try #require(RatingProfile.fm27ResourceObject()["outfieldBaseWeights"] as? [String: Double])
        let total = base.sorted { $0.key < $1.key }.reduce(0) { $0 + $1.value }
        for position in Position.allCases where position != .goalkeeper {
            let weights = try #require(flat.tables.positionWeights[position])
            #expect(weights.count == base.count, "\(position.rawValue)")
            for (name, weight) in base {
                let attribute = try #require(Attribute(catalogName: name))
                #expect(abs((weights[attribute] ?? 0) - weight / total) < 1e-12, "\(position.rawValue) \(name)")
            }
        }
        // The emphasis is what differs: the standard profile's centre-back table is not the base table.
        #expect(flat.tables.positionWeights[.defenderCentral] != fm27.tables.positionWeights[.defenderCentral])
        #expect(flat.tables.positionWeights[.goalkeeper] == fm27.tables.positionWeights[.goalkeeper])
    }

    @Test func aShareOfOneDropsAnAttributeFM26DoesNotWeighAtAPosition() throws {
        let full = try RatingProfile.fm27(positionalEmphasisShare: 1)
        // FM26 gives centre-backs no Finishing weight, so with share 1 the multiplier is 0 and the weight is dropped.
        #expect(full.tables.positionWeights[.defenderCentral]?[.finishing] == nil)
        #expect(full.tables.positionWeights[.striker]?[.finishing] != nil)
        // At the standard share it stays, at half.
        #expect(fm27.tables.positionWeights[.defenderCentral]?[.finishing] != nil)
    }

    @Test func fm27GoalkeeperWeightsAreTheFM27MeasuredEffects() throws {
        let gk = try #require(fm27.tables.positionWeights[.goalkeeper])
        // League points a season for each attribute point, from the 200,000-match FM27 goalkeeper campaign
        // (docs/Research/fm27-goalkeeper-attributes.md): the four confirmed effects, then the four positive leans.
        let measured: [Attribute: Double] = [.agility: 0.50, .reflexes: 0.45, .aerialReach: 0.19, .concentration: 0.13,
                                             .acceleration: 0.07, .commandOfArea: 0.07, .handling: 0.07, .anticipation: 0.06]
        #expect(Set(gk.keys) == Set(measured.keys))
        for (attribute, points) in measured {
            #expect(abs((gk[attribute] ?? 0) - points / 1.54) < 1e-9, "\(attribute.rawValue)")
        }
        // Tested in FM27 and found to have no measurable effect: a finding, so no weight.
        for attribute in [Attribute.oneOnOnes, .positioning, .communication, .kicking, .throwing, .decisions, .composure,
                          .firstTouch, .passing, .rushingOutTendency] {
            #expect(gk[attribute] == nil, "\(attribute.rawValue)")
        }
    }

    @Test func theCarriedOverGoalkeeperTableIsLeftAsItWas() throws {
        let carriedGK = try #require(carried.tables.positionWeights[.goalkeeper])
        #expect(carriedGK[.oneOnOnes] == 0.095 && carriedGK[.kicking] == 0.025 && carriedGK[.acceleration] == nil)
        #expect(carriedGK.count == 17)
    }

    @Test func fm27RatesAGoalkeeperOnThePositionScoreAlone() {
        #expect(fm27.goalkeeperPositionShare.value == 1 && fm27.goalkeeperRoleShare.value == 0)
        // Outfield players keep the role share.
        #expect(fm27.positionShare.value == 0.70 && fm27.roleShare.value == 0.30)
        #expect(fm27.goalkeeperRoleShare.evidence == .derived)
        #expect(fm27.goalkeeperRoleShare.source.contains("fm27-goalkeeper-attributes.md"))
    }

    @Test func theCarriedOverProfileGivesAGoalkeeperTheOutfieldShares() {
        #expect(carried.goalkeeperPositionShare.value == carried.positionShare.value)
        #expect(carried.goalkeeperRoleShare.value == carried.roleShare.value)
    }

    @Test func curvesRunFromZeroAtOneToOneAtTwenty() {
        #expect(fm27.curves.count == 16)
        for (attribute, _) in fm27.curves {
            #expect(abs(fm27.scaled(1, for: attribute)) < 1e-9, "\(attribute.rawValue)")
            #expect(abs(fm27.scaled(20, for: attribute) - 1) < 1e-9, "\(attribute.rawValue)")
            for v in 1..<20 {
                #expect(fm27.scaled(v + 1, for: attribute) >= fm27.scaled(v, for: attribute), "\(attribute.rawValue) \(v)")
            }
        }
    }

    @Test func paceIsSteepestInTheMiddleBand() {
        func step(_ v: Int) -> Double { fm27.scaled(v + 1, for: .pace) - fm27.scaled(v, for: .pace) }
        #expect(step(8) > step(15))
        #expect(step(8) > step(3))
    }

    @Test func workRateIsFlatAboveTwelve() {
        let s = { (v: Int) in fm27.scaled(v, for: .workRate) }
        #expect(s(12) == s(18) && s(18) == s(20))
        // The slopes 3.16, 1.03 and 0 per point put 15.8 of the 21.98 total below 6: about 0.72.
        #expect(s(6) > 0.7)
        #expect(abs(s(6) - 15.8 / 21.98) < 1e-9)
    }

    @Test func anAttributeWithoutACurveIsLinear() {
        for v in 1...20 {
            #expect(abs(fm27.scaled(v, for: .passing) - Double(v - 1) / 19) < 1e-12)
            #expect(carried.scaled(v, for: .pace) == (Double(v) - 1) / 19)
        }
        #expect(carried.curves.isEmpty)
        #expect(fm27.curves[.passing] == nil)
    }

    @Test func everyProfileNumberHasEvidenceAndASource() {
        for profile in [carried, fm27] {
            #expect(!profile.evidence.isEmpty, "\(profile.id)")
            #expect(profile.evidence.allSatisfy { !$0.source.isEmpty }, "\(profile.id)")
            #expect(Set(profile.evidence.map(\.name)).count == profile.evidence.count, "\(profile.id)")
            for name in ["positionShare", "roleShare", "consensusShare", "roleScoreRule"] {
                #expect(profile.evidence.contains { $0.name == name }, "\(profile.id) \(name)")
            }
        }
        #expect(fm27.evidence.contains { $0.evidence == .fm27Measured })
        #expect(fm27.evidence.contains { $0.evidence == .derived })
        #expect(fm27.evidence.contains { $0.name == "positionalEmphasis" && $0.evidence == .carriedOverFM26 })
        // The goalkeeper's numbers rest on the goalkeeper research; every other on the weights research.
        for entry in fm27.evidence {
            let research = entry.name.hasPrefix("goalkeeper") ? "docs/Research/fm27-goalkeeper-attributes.md"
                : "docs/Research/fm27-attribute-weights-and-role-thresholds.md"
            #expect(entry.source.contains(research), "\(entry.name)")
        }
        #expect(carried.evidence.allSatisfy { $0.evidence == .carriedOverFM26 })
    }

    @Test func theCarriedOverProfileKeepsTodaysNumbers() throws {
        #expect(carried.positionShare.value == 0.60 && carried.roleShare.value == 0.35 && carried.consensusShare.value == 0.05)
        #expect(carried.roleScoreRule.value == .weightedUnion(keyWeight: 1.5, preferableWeight: 1.2))
        let bundled = try RatingTables.bundled()
        #expect(carried.tables.positionWeights == bundled.positionWeights)
        #expect(carried.tables.consensusBonuses == bundled.consensusBonuses)
        #expect(carried.tables.thresholds == bundled.thresholds)
    }

    @Test func theCarriedOverTablesCiteThePython() throws {
        let entries = carried.evidence.filter { ["positionWeights", "consensusBonuses", "thresholds"].contains($0.name) }
        #expect(entries.map(\.name) == ["positionWeights", "consensusBonuses", "thresholds"])
        for (entry, table) in zip(entries, ["POSITION_WEIGHTS", "CONSENSUS_BONUSES", "THRESHOLDS"]) {
            #expect(entry.source.contains("rating_calculator.py") && entry.source.contains(table), "\(entry.name): \(entry.source)")
        }
        let thresholds = try #require(entries.first { $0.name == "thresholds" })
        #expect(thresholds.source.contains("elite"))
    }

    @Test func theFM27ProfileHasItsSharesAndNoBonusesOrThresholds() {
        #expect(fm27.positionShare.value == 0.70 && fm27.roleShare.value == 0.30 && fm27.consensusShare.value == 0)
        #expect(fm27.roleScoreRule.value == .keyWithPreferableTieBreak(preferableShare: 0.05))
        #expect(fm27.tables.consensusBonuses.isEmpty)
        #expect(fm27.tables.thresholds.isEmpty)
        let curveSource = fm27.evidence.first { $0.name == "curveSlopes" }?.source ?? ""
        #expect(curveSource.contains("third party") && curveSource.contains("standard error"))
        #expect(!fm27.evidence.contains { $0.name == "positionMultipliers" })
        let emphasis = fm27.evidence.first { $0.name == "positionalEmphasis" }
        #expect(emphasis?.evidence == .carriedOverFM26)
        #expect(emphasis?.source.contains("rating_tables.json") == true && emphasis?.source.contains("spec 8.4") == true)
        for name in ["positionalEmphasisShare", "positionalEmphasisCap"] {
            let entry = fm27.evidence.first { $0.name == name }
            #expect(entry?.evidence == .derived, "\(name)")
            #expect(entry?.source.contains("spec 8.4") == true, "\(name)")
        }
        let goalkeeper = fm27.evidence.first { $0.name == "goalkeeperWeights" }
        #expect(goalkeeper?.evidence == .fm27Measured)
        #expect(goalkeeper?.source.contains("fm27-goalkeeper-attributes.md") == true)
        #expect(goalkeeper?.source.contains("27.0") == true)
        for name in ["goalkeeperPositionShare", "goalkeeperRoleShare"] {
            #expect(fm27.evidence.first { $0.name == name }?.evidence == .derived, "\(name)")
        }
    }

    // MARK: - A damaged resource fails to load and says why

    /// The engine-tests profile's numbers (the fixture `profiles/rating_profile_fm27.json`) as a JSON object.
    private func fixtureObject() throws -> [String: Any] {
        try RatingProfile.fm27ResourceObject()
    }

    private func load(_ object: [String: Any]) throws -> RatingProfile {
        try RatingProfile.fm27EngineTests(json: JSONSerialization.data(withJSONObject: object), carriedOver: carried)
    }

    /// The control for the tests below: the same numbers, undamaged, load. (Until the clean-up this compared the
    /// library's bundled copy with the source tree's; the profile is no longer bundled, so there is one copy.)
    @Test func theUndamagedNumbersLoad() throws {
        let loaded = try load(try fixtureObject())
        #expect(loaded.id == "fm27-engine-tests")
        #expect(!loaded.curves.isEmpty)
        #expect(Position.allCases.allSatisfy { loaded.tables.positionWeights[$0]?.isEmpty == false })
    }

    @Test func anUnknownAttributeFailsToLoadAndNamesIt() throws {
        var object = try fixtureObject()
        var base = try #require(object["outfieldBaseWeights"] as? [String: Double])
        base["JumpingReach"] = 0.1
        object["outfieldBaseWeights"] = base
        let expected = CatalogError.malformed(
            reason: "rating_profile_fm27.json names an attribute the engine does not know in outfieldBaseWeights: JumpingReach")
        #expect(throws: expected) { try load(object) }
        #expect(ErrorDescriptions.describe(expected) == "The role or rating data is damaged: rating_profile_fm27.json names an "
            + "attribute the engine does not know in outfieldBaseWeights: JumpingReach")
    }

    @Test(arguments: [("share", -0.1), ("share", 1.1), ("cap", 0.5)])
    func aBadPositionalEmphasisFailsToLoad(_ field: String, _ value: Double) throws {
        var object = try fixtureObject()
        var emphasis = try #require(object["positionalEmphasis"] as? [String: Double])
        emphasis[field] = value
        object["positionalEmphasis"] = emphasis
        do {
            _ = try load(object)
            Issue.record("expected a load failure for \(field) \(value)")
        } catch let error as CatalogError {
            let text = ErrorDescriptions.describe(error)
            #expect(text.contains("positionalEmphasis"), "\(text)")
            #expect(text.contains(field), "\(text)")
        }
    }

    private func goalkeeper(_ change: (inout [String: Any]) -> Void) throws -> [String: Any] {
        var object = try fixtureObject()
        var goalkeeper = try #require(object["goalkeeper"] as? [String: Any])
        change(&goalkeeper)
        object["goalkeeper"] = goalkeeper
        return object
    }

    @Test func anUnknownGoalkeeperAttributeFailsToLoadAndNamesIt() throws {
        let object = try goalkeeper { $0["pointsPerSeasonPerAttributePoint"] = ["Agility": 0.5, "AerialReach": 0.19] }
        #expect(throws: CatalogError.malformed(
            reason: "rating_profile_fm27.json names an attribute the engine does not know in goalkeeper: AerialReach")) {
            try load(object)
        }
    }

    @Test func aGoalkeeperWeightBelowZeroFailsToLoadAndNamesIt() throws {
        let object = try goalkeeper { $0["pointsPerSeasonPerAttributePoint"] = ["Agility": 0.5, "Kicking": -0.04] }
        #expect(throws: CatalogError.malformed(reason: "the FM27 rating profile gives a goalkeeper's Kicking a negative weight")) {
            try load(object)
        }
    }

    @Test func aGoalkeeperTableWithNoWeightFailsToLoad() throws {
        let object = try goalkeeper { $0["pointsPerSeasonPerAttributePoint"] = [String: Double]() }
        #expect(throws: CatalogError.malformed(reason: "the FM27 rating profile leaves no weights for GK")) { try load(object) }
    }

    @Test(arguments: [-0.1, 1.1])
    func aGoalkeeperRoleShareOutsideNoughtToOneFailsToLoad(_ share: Double) throws {
        let object = try goalkeeper { $0["roleShare"] = share }
        #expect(throws: CatalogError.malformed(
            reason: "the FM27 rating profile's goalkeeper roleShare must be from 0 to 1, not \(share)")) { try load(object) }
    }

    @Test func aGoalkeeperRoleShareSetsBothGoalkeeperShares() throws {
        let object = try goalkeeper { $0["roleShare"] = 0.25 }
        let loaded = try load(object)
        #expect(loaded.goalkeeperRoleShare.value == 0.25 && loaded.goalkeeperPositionShare.value == 0.75)
    }

    @Test func positionalEmphasisAtItsLimitsLoads() throws {
        var object = try fixtureObject()
        object["positionalEmphasis"] = ["share": 1.0, "cap": 1.0]
        #expect(throws: Never.self) { try load(object) }
        object["positionalEmphasis"] = ["share": 0.0, "cap": 1.0]
        #expect(throws: Never.self) { try load(object) }
    }

    @Test func goalkeepersAreScaledWithoutCurves() {
        for v in 1...20 {
            #expect(fm27.scaled(v, for: .agility, at: .goalkeeper) == (Double(v) - 1) / 19)
            #expect(fm27.scaled(v, for: .agility, at: .defenderCentral) == fm27.scaled(v, for: .agility))
        }
        #expect(fm27.scaled(9, for: .agility) != 8.0 / 19)
    }

    @Test func aSlopeListThatDoesNotMatchTheBandsFailsToLoad() throws {
        var object = try fixtureObject()
        var slopes = try #require(object["curveSlopesPerPoint"] as? [String: [Double]])
        slopes["Pace"] = [2.64, 4.47]
        object["curveSlopesPerPoint"] = slopes
        let expected = CatalogError.malformed(reason: "the FM27 rating profile gives Pace 2 slopes for 3 bands in curveSlopesPerPoint")
        #expect(throws: expected) { try load(object) }
        #expect(ErrorDescriptions.describe(expected)
            == "The role or rating data is damaged: the FM27 rating profile gives Pace 2 slopes for 3 bands in curveSlopesPerPoint")
    }

    @Test func aNegativeSlopeFailsToLoad() throws {
        var object = try fixtureObject()
        var slopes = try #require(object["curveSlopesPerPoint"] as? [String: [Double]])
        slopes["Heading"] = [1.04, -0.27, 0]
        object["curveSlopesPerPoint"] = slopes
        #expect(throws: CatalogError.malformed(reason: "the FM27 rating profile gives Heading a negative slope")) {
            try load(object)
        }
    }

    @Test func bandsWithAGapFailToLoad() throws {
        var object = try fixtureObject()
        object["curveBands"] = [[1, 6], [7, 12], [12, 18]]
        #expect(throws: CatalogError.malformed(reason: "the FM27 rating profile's curve bands must run on from 1 without gaps")) {
            try load(object)
        }
    }

    @Test func aMissingFieldFailsToLoadInPlainWords() throws {
        var object = try fixtureObject()
        object["curveBands"] = nil
        do {
            _ = try load(object)
            Issue.record("expected a load failure")
        } catch let error as CatalogError {
            let text = ErrorDescriptions.describe(error)
            #expect(text == "The role or rating data is damaged: the FM27 rating profile cannot be read: missing the field 'curveBands'")
            #expect(text.contains("curveBands"))
            #expect(!text.contains("keyNotFound("))
        }
    }

    // MARK: - The four-tactic profile

    let four = try! RatingProfile.fm27FourTacticTests()
    func w(_ position: Position, _ attribute: Attribute) -> Double { four.tables.positionWeights[position]![attribute]! }
    func ratio(_ position: Position, _ a: Attribute, _ b: Attribute) -> Double { w(position, a) / w(position, b) }

    /// The resource's own figures: base weights, and Purity's multiplier = value / (team value × level) for a cell.
    struct Figures {
        let base: [String: Double], team: [String: Double], positions: [String: [String: Any]]
        init() throws {
            let object = try RatingProfile.fourTacticResourceObject()
            base = try #require(object["outfieldBaseWeights"] as? [String: Double])
            let measured = try #require(object["measuredEmphasis"] as? [String: Any])
            team = try #require(measured["team"] as? [String: Double])
            positions = try #require(measured["positions"] as? [String: [String: Any]])
        }
        func multiplier(_ position: Position, _ attribute: String) -> Double {
            let values = positions[position.rawValue]!["values"] as! [String: Double]
            let level = values.values.reduce(0, +) / team.values.reduce(0, +)
            return values[attribute]! / (team[attribute]! * level)
        }
        /// An attribute's weight at `position`, as a ratio to `reference`, before normalising.
        func expected(_ position: Position, _ attribute: String, over reference: String, _ referenceMultiplier: Double = 1) -> Double {
            base[attribute]! * multiplier(position, attribute) / (base[reference]! * referenceMultiplier)
        }
    }

    @Test func everyOutfieldPositionSumsToOneWithItsFoot() {
        for position in Position.allCases where position != .goalkeeper {
            let table = four.tables.positionWeights[position]?.values.reduce(0, +) ?? 0
            let foot = four.weakerFootWeights[position] ?? 0
            #expect(foot > 0, "\(position.rawValue)")
            #expect(abs(table + foot - 1) < 1e-9, "\(position.rawValue)")
        }
    }

    @Test func strikerEmphasisIsPuritysWhereItClearsTheMargin() throws {
        let f = try Figures()
        for (attribute, name) in [(Attribute.finishing, "Finishing"), (.jumpingReach, "Jumping Reach"), (.acceleration, "Acceleration"),
                                  (.stamina, "Stamina"), (.strength, "Strength")] {
            #expect(abs(ratio(.striker, attribute, .pace) - f.expected(.striker, name, over: "Pace")) < 1e-9, "\(name)")
        }
        // The rounded figures of the research, to three decimals.
        #expect(abs(f.multiplier(.striker, "Finishing") - 1.589) < 0.001)
        #expect(abs(f.multiplier(.striker, "Jumping Reach") - 1.367) < 0.001)
        #expect(abs(f.multiplier(.striker, "Acceleration") - 0.848) < 0.001)
        #expect(abs(f.multiplier(.striker, "Stamina") - 0.737) < 0.001)
        #expect(abs(f.multiplier(.striker, "Strength") - 0.618) < 0.001)
    }

    @Test func aCellInsideItsMarginChangesNothing() throws {
        let f = try Figures()
        // Striker Pace and Anticipation are within 0.09 of the team's value times the level.
        #expect(abs(ratio(.striker, .pace, .workRate) - f.base["Pace"]! / f.base["Work Rate"]!) < 1e-9)
        #expect(abs(ratio(.striker, .anticipation, .workRate) - f.base["Anticipation"]! / f.base["Work Rate"]!) < 1e-9)
        // At DM only Acceleration clears 0.06. (Jumping Reach is inside the margin too, and since 3 December 2026 takes
        // the lab's cell: with the lab's table empty it is at its base weight like the rest.)
        for name in ["Pace", "Stamina", "Anticipation", "Strength", "Finishing"] {
            let attribute = try #require(Attribute(catalogName: name))
            #expect(abs(ratio(.defensiveMidfielder, attribute, .workRate) - f.base[name]! / f.base["Work Rate"]!) < 1e-9, "\(name)")
        }
        let dm = try #require(try withoutLabCells().tables.positionWeights[.defensiveMidfielder])
        #expect(abs(dm[.jumpingReach]! / dm[.workRate]! - f.base["Jumping Reach"]! / f.base["Work Rate"]!) < 1e-9)
    }

    /// Of Purity's cells at DM only Acceleration moves; since 3 December 2026 the lab's cell stands in its place.
    @Test func defensiveMidfielderOnlyAccelerationMovesInPuritysTable() throws {
        let f = try Figures()
        #expect(abs(f.multiplier(.defensiveMidfielder, "Acceleration") - 1.486) < 0.001)
        let dm = try #require(try withoutLabCells().tables.positionWeights[.defensiveMidfielder])
        #expect(abs(dm[.acceleration]! / dm[.workRate]! - f.expected(.defensiveMidfielder, "Acceleration", over: "Work Rate")) < 1e-9)
        #expect(abs(ratio(.defensiveMidfielder, .acceleration, .workRate) - 1.1 * f.base["Acceleration"]! / f.base["Work Rate"]!) < 1e-9)
    }

    @Test func centreBackHasNoFinishingWeight() {
        #expect(four.tables.positionWeights[.defenderCentral]?[.finishing] == nil)
        #expect(four.tables.positionWeights[.defenderCentral]?[.jumpingReach] != nil)
    }

    @Test func attackingMidfielderAndWingBack() throws {
        let f = try Figures()
        for (name, expected) in [("Strength", 1.807), ("Finishing", 1.946), ("Jumping Reach", 0.221)] {
            #expect(abs(f.multiplier(.attackingMidCentral, name) - expected) < 0.001, "\(name)")
        }
        // Pace is inside AM (C)'s margin: its multiplier is 1, so each ratio to Pace is exact.
        #expect(abs(ratio(.attackingMidCentral, .strength, .pace) - f.expected(.attackingMidCentral, "Strength", over: "Pace")) < 1e-9)
        for position in [Position.wingBackLeft, .wingBackRight] {
            #expect(abs(f.multiplier(position, "Stamina") - 1.454) < 0.001)
            #expect(abs(f.multiplier(position, "Jumping Reach") - 0.448) < 0.001)
            #expect(abs(ratio(position, .stamina, .workRate) - f.expected(position, "Stamina", over: "Work Rate")) < 1e-9)
            #expect(abs(ratio(position, .jumpingReach, .workRate) - f.expected(position, "Jumping Reach", over: "Work Rate")) < 1e-9)
        }
    }

    @Test func theOtherSevenPositionsUseTheFM26Emphasis() throws {
        let f = try Figures()
        let fm26 = carried.tables.positionWeights
        let outfield = Position.allCases.filter { $0 != .goalkeeper }.sorted { $0.rawValue < $1.rawValue }
        func m26(_ attribute: Attribute, _ position: Position) -> Double {
            let mean = outfield.reduce(0) { $0 + (fm26[$1]?[attribute] ?? 0) } / 13
            let r = mean == 0 ? 1 : (fm26[position]?[attribute] ?? 0) / mean
            return 0.5 + 0.5 * min(r, 2)
        }
        let measured = Set(f.positions.keys)
        let others = outfield.filter { !measured.contains($0.rawValue) }
        #expect(others.count == 7)
        // The lab's cells (Stamina at the two wide attacking midfield positions) stand in place of FM26's, so the
        // FM26 emphasis is read with the lab's table empty.
        let without = try withoutLabCells().tables.positionWeights
        for position in others {
            for (a, b) in [(Attribute.pace, Attribute.workRate), (.jumpingReach, .stamina), (.finishing, .anticipation)] {
                let expected = f.base[a.rawValue]! * m26(a, position) / (f.base[b.rawValue]! * m26(b, position))
                let actual = without[position]![a]! / without[position]![b]!
                #expect(abs(actual - expected) < 1e-9, "\(position.rawValue) \(a.rawValue)/\(b.rawValue)")
            }
        }
    }

    @Test func untestedAndUnweightedAttributesHaveNoWeight() {
        for position in Position.allCases where position != .goalkeeper {
            for attribute in [Attribute.naturalFitness, .heading, .consistency, .importantMatches, .passing] {
                #expect(four.tables.positionWeights[position]?[attribute] == nil, "\(position.rawValue) \(attribute.rawValue)")
            }
        }
    }

    @Test func pressureIsWeighted() {
        #expect(w(.midfielderCentral, .pressure) > 0)
    }

    @Test func curvesRunToTwenty() {
        #expect(four.scaled(20, for: .pace) == 1)
        #expect(abs(four.scaled(18, for: .pace) - 0.918) < 0.001)
        #expect(abs(four.scaled(12, for: .workRate) - 0.993) < 0.001)
        #expect(four.scaled(4, for: .jumpingReach) == 0)
    }

    @Test func weakerFootCurveAndShare() {
        #expect(four.weakerFootCurve.last == CurvePoint(x: 20, factor: 1))
        #expect(FitnessModel.evaluate(four.weakerFootCurve, at: 20) == 1)
        #expect(FitnessModel.evaluate(four.weakerFootCurve, at: 4) == 0)
        #expect(FitnessModel.evaluate(four.weakerFootCurve, at: 1) == 0)
        #expect((four.weakerFootWeights[.striker] ?? 0) > 0)
        // The engine-tests profile has no weaker foot.
        #expect(fm27.weakerFootWeights.isEmpty && fm27.weakerFootCurve.isEmpty)
    }

    @Test func goalkeeperIsAsInTheEngineTestsProfile() {
        #expect(four.tables.positionWeights[.goalkeeper] == fm27.tables.positionWeights[.goalkeeper])
        #expect(four.weakerFootWeights[.goalkeeper] == nil)
        #expect(four.goalkeeperRoleShare.value == 0)
    }

    @Test func everyTableCarriesAnEvidenceLabel() {
        func entry(_ name: String) -> Evidence? { four.evidence.first { $0.name == name }?.evidence }
        for name in ["outfieldBaseWeights", "weakerFoot", "curveSlopes", "measuredEmphasis"] { #expect(entry(name) == .fm27Measured, "\(name)") }
        #expect(entry("fm26Emphasis") == .carriedOverFM26)
        #expect(four.evidence.allSatisfy { !$0.source.isEmpty })
        #expect(Set(four.evidence.map(\.name)).count == four.evidence.count)
        for name in ["positionShare", "roleShare", "consensusShare", "roleScoreRule", "goalkeeperWeights"] {
            #expect(entry(name) != nil, "\(name)")
        }
    }

    // MARK: - A damaged four-tactic resource fails to load and says why

    private func loadFour(_ change: (inout [String: Any]) throws -> Void) throws -> RatingProfile {
        var object = try RatingProfile.fourTacticResourceObject()
        try change(&object)
        return try RatingProfile.fourTactics(from: object)
    }

    private func editMeasured(_ object: inout [String: Any], _ change: (inout [String: Any]) -> Void) throws {
        var measured = try #require(object["measuredEmphasis"] as? [String: Any])
        change(&measured)
        object["measuredEmphasis"] = measured
    }

    /// `detail` is the part of the message only the guard under test writes.
    private func expectMalformed(_ section: String, detail: String? = nil, _ build: () throws -> RatingProfile) {
        do {
            _ = try build()
            Issue.record("expected a load failure naming \(section)")
        } catch let error as CatalogError {
            let text = ErrorDescriptions.describe(error)
            #expect(text.contains("rating_profile_fm27_four_tactics.json"), "\(text)")
            #expect(text.contains(section), "\(text)")
            if let detail { #expect(text.contains(detail), "\(text)") }
        } catch { Issue.record("unexpected error \(error)") }
    }

    @Test func theBundledFourTacticResourceLoadsThroughTheSamePath() throws {
        let loaded = try loadFour { _ in }
        #expect(loaded.tables.positionWeights == four.tables.positionWeights)
        #expect(loaded.weakerFootWeights == four.weakerFootWeights)
    }

    @Test func aPositionNotInPositionFailsToLoad() {
        expectMalformed("measuredEmphasis", detail: "names a position the emphasis does not cover in measuredEmphasis: CF") {
            try loadFour { object in
                try editMeasured(&object) { measured in
                    var positions = measured["positions"] as! [String: Any]
                    positions["CF"] = positions["DM"]
                    measured["positions"] = positions
                }
            }
        }
    }

    @Test func anAttributeInValuesMissingFromTeamFailsToLoad() {
        expectMalformed("measuredEmphasis", detail: "a value for Finishing in measuredEmphasis, which the team values lack") {
            try loadFour { object in
                try editMeasured(&object) { measured in
                    var team = measured["team"] as! [String: Double]
                    team["Finishing"] = nil
                    measured["team"] = team
                }
            }
        }
    }

    @Test func aMarginAtOrBelowZeroFailsToLoad() {
        for margin in [0.0, -0.05] {
            expectMalformed("measuredEmphasis", detail: "a margin of \(margin) in measuredEmphasis; it must be above 0") {
                try loadFour { object in
                    try editMeasured(&object) { measured in
                        var positions = measured["positions"] as! [String: [String: Any]]
                        positions["DM"]!["margin"] = margin
                        measured["positions"] = positions
                    }
                }
            }
        }
    }

    @Test func fiveBandsWithFourSlopesFailToLoad() {
        expectMalformed("Pace", detail: "Pace 4 slopes for 5 bands in curveSlopesPerPoint") {
            try loadFour { object in
                var slopes = object["curveSlopesPerPoint"] as! [String: [Double]]
                slopes["Pace"] = [2.55, 3.07, 3.26, 2.18]
                object["curveSlopesPerPoint"] = slopes
            }
        }
    }

    @Test(arguments: [0.0, -1.0])
    func aWeakerFootWeightNotAboveZeroFailsToLoad(_ weight: Double) {
        expectMalformed("weakerFoot") {
            try loadFour { object in
                var foot = object["weakerFoot"] as! [String: Any]
                foot["weight"] = weight
                object["weakerFoot"] = foot
            }
        }
    }

    @Test func aWeakerFootWithNoRiseFailsToLoad() {
        for slopes in [[0.0, 0, 0, 0, 0], [0.0, 0, 0, 0]] {
            expectMalformed("weakerFoot") {
                try loadFour { object in
                    var foot = object["weakerFoot"] as! [String: Any]
                    foot["slopesPerPoint"] = slopes
                    object["weakerFoot"] = foot
                }
            }
        }
    }

    @Test func aWeakerFootWithTooFewSlopesNamesItsSection() {
        expectMalformed("weakerFoot", detail: "the weaker foot 4 slopes for 5 bands in weakerFoot") {
            try loadFour { object in
                var foot = object["weakerFoot"] as! [String: Any]
                foot["slopesPerPoint"] = [0.0, 0.55, 0.25, 0.20]
                object["weakerFoot"] = foot
            }
        }
    }

    @Test func aNegativeWeakerFootSlopeFailsToLoad() {
        expectMalformed("weakerFoot", detail: "weakerFoot a negative slope") {
            try loadFour { object in
                var foot = object["weakerFoot"] as! [String: Any]
                foot["slopesPerPoint"] = [0.0, 0.55, -0.25, 0.20, 0.45]
                object["weakerFoot"] = foot
            }
        }
    }

    @Test func theGoalkeeperNamedInPositionsFailsToLoad() {
        expectMalformed("measuredEmphasis", detail: "names a position the emphasis does not cover in measuredEmphasis: GK") {
            try loadFour { object in
                try editMeasured(&object) { measured in
                    var positions = measured["positions"] as! [String: Any]
                    positions["GK"] = positions["DM"]
                    measured["positions"] = positions
                }
            }
        }
    }

    @Test(arguments: [0.0, -0.1])
    func aTeamValueNotAboveZeroFailsToLoad(_ value: Double) {
        expectMalformed("measuredEmphasis", detail: "a team value of \(value) for Finishing; it must be above 0") {
            try loadFour { object in
                try editMeasured(&object) { measured in
                    var team = measured["team"] as! [String: Double]
                    team["Finishing"] = value
                    measured["team"] = team
                }
            }
        }
    }

    // MARK: - The measured emphasis's cap and share, each where it changes an outcome

    /// The striker's Finishing weight over his Work Rate weight (which the measurement leaves at its base weight), as a
    /// multiple of the base weights' ratio: the multiplier Purity's figures give Finishing there.
    private func strikerFinishingMultiplier(_ profile: RatingProfile) throws -> Double {
        let f = try Figures()
        return (profile.tables.positionWeights[.striker]![.finishing]! / profile.tables.positionWeights[.striker]![.workRate]!)
            / (f.base["Finishing"]! / f.base["Work Rate"]!)
    }

    @Test func aMeasuredCellFarAboveItsExpectedValueIsHeldAtTheCap() throws {
        func withFinishing(_ value: Double, cap: Double) throws -> RatingProfile {
            try loadFour { object in
                try editMeasured(&object) { measured in
                    measured["cap"] = cap
                    var positions = measured["positions"] as! [String: [String: Any]]
                    var values = positions["ST (C)"]!["values"] as! [String: Double]
                    values["Finishing"] = value
                    positions["ST (C)"]!["values"] = values
                    measured["positions"] = positions
                }
            }
        }
        // Far above: held at the cap of 2, and at a cap of 3 held there instead.
        #expect(abs(try strikerFinishingMultiplier(withFinishing(5.0, cap: 2.0)) - 2.0) < 1e-9)
        #expect(abs(try strikerFinishingMultiplier(withFinishing(5.0, cap: 3.0)) - 3.0) < 1e-9)
        // Under the cap, the cap changes nothing: the bundled figure of about 1.589 stands at either cap.
        let bundled = try strikerFinishingMultiplier(four)
        #expect(abs(bundled - 1.589) < 0.001)
        #expect(abs(try strikerFinishingMultiplier(withFinishing(0.27, cap: 3.0)) - bundled) < 1e-9)
    }

    @Test func aMeasuredShareOfAHalfHalvesTheDepartureFromOne() throws {
        let half = try loadFour { object in try editMeasured(&object) { $0["share"] = 0.5 } }
        let full = try strikerFinishingMultiplier(four), halved = try strikerFinishingMultiplier(half)
        #expect(full > 1.5)
        #expect(abs((halved - 1) - 0.5 * (full - 1)) < 1e-9)
        // A share of 0 leaves every measured cell at its base weight.
        let none = try loadFour { object in try editMeasured(&object) { $0["share"] = 0.0 } }
        #expect(abs(try strikerFinishingMultiplier(none) - 1) < 1e-9)
    }

    @Test func theMeasuredAndFM26SharesAndCapsHaveEvidence() {
        for name in ["measuredEmphasisShare", "measuredEmphasisCap", "fm26EmphasisShare", "fm26EmphasisCap"] {
            #expect(four.evidence.first { $0.name == name }?.evidence == .derived, "\(name)")
        }
    }

    // MARK: - The role score's share (FM27 Match Lab, Studies 38 and 40)

    @Test func theStandardProfilesRoleShareIsFivePercent() throws {
        let standard = try RatingProfile.standard()
        #expect(standard.roleShare.value == 0.05)
        #expect(standard.positionShare.value == 0.95)
        #expect(standard.consensusShare.value == 0)
        #expect(standard.roleShare.evidence == .fm27Measured)
        #expect(standard.positionShare.evidence == .fm27Measured)
        for source in [standard.roleShare.source, standard.positionShare.source] {
            #expect(source.contains("Studies 38 and 40"))
            #expect(source.contains("docs/Research/fm27-attribute-values-in-the-saved-tactic.md"))
        }
        // The evidence list carries the same labels.
        for name in ["positionShare", "roleShare"] {
            #expect(standard.evidence.first { $0.name == name }?.evidence == .fm27Measured, "\(name)")
        }
        // A goalkeeper's shares do not move.
        #expect(standard.goalkeeperRoleShare.value == 0)
        #expect(standard.goalkeeperPositionShare.value == 1)
    }

    @Test func aRoleShareOutsideZeroToOneOrMissingIsRefusedByName() {
        expectMalformed("roleShare", detail: "1.2") { try loadFour { $0["roleShare"] = 1.2 } }
        expectMalformed("roleShare", detail: "-0.1") { try loadFour { $0["roleShare"] = -0.1 } }
        expectMalformed("roleShare") { try loadFour { $0["roleShare"] = nil } }
    }

    @Test func aRoleShareAtItsLimitsLoads() throws {
        #expect(try loadFour { $0["roleShare"] = 0.0 }.positionShare.value == 1)
        #expect(try loadFour { $0["roleShare"] = 1.0 }.positionShare.value == 0)
    }

    /// One level on each of a role's two key attributes, which the position's weights do not hold, against one level
    /// of Pace: at a share of 0.30 the role's man rates higher, at the standard 0.05 the quicker man does.
    @Test func theRoleScoreNoLongerOutweighsALevelOfPace() throws {
        let mc = Position.midfielderCentral
        func role(_ phase: Phase) -> Role { Role(name: "Probe", phase: phase, positions: [mc], key: [.passing, .tackling], preferable: []) }
        let slot = SlotAssignment(slot: .M_CL, ipPosition: mc, ipRole: role(.inPossession),
                                  oopSlot: .M_CL, oopPosition: mc, oopRole: role(.outOfPossession))
        #expect(four.tables.positionWeights[mc]?[.passing] == nil && four.tables.positionWeights[mc]?[.tackling] == nil)
        let plain = Player.fixture(name: "Plain", familiarity: [mc: 20])
        let rolesMan = Player.fixture(name: "Role", attributes: [.passing: 11, .tackling: 11], familiarity: [mc: 20])
        let quick = Player.fixture(name: "Quick", attributes: [.pace: 11], familiarity: [mc: 20])
        func rate(_ profile: RatingProfile, _ player: Player) throws -> Double {
            try RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27).rating(for: player, in: slot).value
        }
        let thirty = try loadFour { $0["roleShare"] = 0.30 }
        #expect(try rate(thirty, rolesMan) > rate(thirty, quick))
        #expect(try rate(four, rolesMan) < rate(four, quick))
        // What the share does not change: the quicker man is ahead of the plain one under both, and so is the role's man.
        for profile in [thirty, four] {
            #expect(try rate(profile, quick) > rate(profile, plain))
            #expect(try rate(profile, rolesMan) > rate(profile, plain))
        }
    }

    // MARK: - The lab's measured cells (FM27 Match Lab, Study 40)

    /// The multiplier a profile really applies to a base weight at a position: the weight over the foot's weight there,
    /// over the base weight over the foot's base weight.
    private func built(_ position: Position, _ attribute: Attribute, in profile: RatingProfile? = nil) throws -> Double {
        let profile = profile ?? four
        let object = try RatingProfile.fourTacticResourceObject()
        let base = try #require(object["outfieldBaseWeights"] as? [String: Double])
        let foot = try #require((object["weakerFoot"] as? [String: Any])?["weight"] as? Double)
        let weight = profile.tables.positionWeights[position]?[attribute] ?? 0
        return (weight / (try #require(profile.weakerFootWeights[position]))) / ((try #require(base[attribute.rawValue])) / foot)
    }

    private func withoutLabCells() throws -> RatingProfile { try loadFour { $0["labEmphasis"] = [String: Any]() } }

    @Test func theLabsCellsReplaceTheMultiplier() throws {
        #expect(abs(try built(.attackingMidLeft, .stamina) - 1.5) < 1e-9)
        #expect(abs(try built(.attackingMidRight, .stamina) - 1.5) < 1e-9)
        #expect(abs(try built(.defensiveMidfielder, .jumpingReach) - 0.3) < 1e-9)
        #expect(abs(try built(.defensiveMidfielder, .acceleration) - 1.1) < 1e-9)
        #expect(abs(try built(.defenderCentral, .stamina) - 0.5) < 1e-9)
        // What they replaced.
        let without = try withoutLabCells()
        #expect(abs(try built(.attackingMidLeft, .stamina, in: without) - 0.69) < 0.005)
        #expect(abs(try built(.defensiveMidfielder, .jumpingReach, in: without) - 1.0) < 1e-9)
        #expect(abs(try built(.defensiveMidfielder, .acceleration, in: without) - 1.486) < 0.001)
        #expect(abs(try built(.defenderCentral, .stamina, in: without) - 1.0) < 1e-9)
    }

    @Test func aCellNotInTheLabsTableIsAsBefore() throws {
        // A measured position's other cells keep Purity's multipliers, his level worked out from his own values.
        #expect(abs(try built(.defensiveMidfielder, .pace) - 1.0) < 1e-9)
        #expect(abs(try built(.defensiveMidfielder, .stamina) - 1.0) < 1e-9)
        #expect(abs(try built(.defenderCentral, .jumpingReach) - Figures().multiplier(.defenderCentral, "Jumping Reach")) < 1e-9)
        #expect(abs(try built(.defenderCentral, .pace) - Figures().multiplier(.defenderCentral, "Pace")) < 1e-9)
        // An FM26 position's other cells too.
        let without = try withoutLabCells()
        #expect(abs(try built(.attackingMidLeft, .pace) - built(.attackingMidLeft, .pace, in: without)) < 1e-9)
        // Jumping Reach at M (C) is left alone, and so is every position the table does not name.
        for position in [Position.midfielderCentral, .striker, .defenderLeft, .defenderRight, .wingBackLeft, .wingBackRight,
                         .attackingMidCentral, .midfielderLeft, .midfielderRight, .goalkeeper] {
            #expect(four.tables.positionWeights[position] == without.tables.positionWeights[position], "\(position.rawValue)")
            #expect(four.weakerFootWeights[position] == without.weakerFootWeights[position], "\(position.rawValue)")
        }
    }

    @Test func aMissingLabEmphasisIsRefused() {
        expectMalformed("labEmphasis") { try loadFour { $0["labEmphasis"] = nil } }
    }

    @Test func aDamagedLabEmphasisIsRefusedByName() {
        expectMalformed("labEmphasis", detail: "Nowhere") { try loadFour { $0["labEmphasis"] = ["Nowhere": ["Stamina": 1.0]] } }
        expectMalformed("labEmphasis", detail: "GK") { try loadFour { $0["labEmphasis"] = ["GK": ["Agility": 1.0]] } }
        expectMalformed("labEmphasis", detail: "Stamna") { try loadFour { $0["labEmphasis"] = ["DM": ["Stamna": 1.0]] } }
        // Passing has no base weight.
        expectMalformed("labEmphasis", detail: "Passing") { try loadFour { $0["labEmphasis"] = ["DM": ["Passing": 1.0]] } }
        expectMalformed("labEmphasis", detail: "-0.5") { try loadFour { $0["labEmphasis"] = ["DM": ["Stamina": -0.5]] } }
    }

    @Test func aZeroCellRemovesTheAttributeThere() throws {
        let zero = try loadFour { $0["labEmphasis"] = ["DM": ["Jumping Reach": 0.0]] }
        #expect(zero.tables.positionWeights[.defensiveMidfielder]?[.jumpingReach] == nil)
        let dm = zero.tables.positionWeights[.defensiveMidfielder]?.values.reduce(0, +) ?? 0
        #expect(abs(dm + (zero.weakerFootWeights[.defensiveMidfielder] ?? 0) - 1) < 1e-9)
    }

    @Test func theLabsCellsHaveEvidence() {
        let entry = four.evidence.first { $0.name == "labEmphasis" }
        #expect(entry?.evidence == .fm27Measured)
        #expect(entry?.source.contains("Study 40") == true)
        #expect(entry?.source.contains("docs/Research/fm27-attribute-values-in-the-saved-tactic.md") == true)
    }

    /// At AM (L), four levels of Stamina against four of Jumping Reach, under a role that keys neither.
    @Test func aWideAttackingMidfieldersStaminaNowOutweighsHisJumpingReach() throws {
        let aml = Position.attackingMidLeft
        func role(_ phase: Phase) -> Role { Role(name: "Probe", phase: phase, positions: [aml], key: [.passing], preferable: []) }
        let slot = SlotAssignment(slot: .AM_L, ipPosition: aml, ipRole: role(.inPossession),
                                  oopSlot: .AM_L, oopPosition: aml, oopRole: role(.outOfPossession))
        let plain = Player.fixture(name: "Plain", all: 8, familiarity: [aml: 20])
        let runner = Player.fixture(name: "Runner", all: 8, attributes: [.stamina: 12], familiarity: [aml: 20])
        let jumper = Player.fixture(name: "Jumper", all: 8, attributes: [.jumpingReach: 12], familiarity: [aml: 20])
        let quick = Player.fixture(name: "Quick", all: 8, attributes: [.pace: 12], familiarity: [aml: 20])
        func rate(_ profile: RatingProfile, _ player: Player) throws -> Double {
            try RatingEngine(profile: profile, parameters: .fm27, configuration: .fm27).rating(for: player, in: slot).value
        }
        let without = try withoutLabCells()
        #expect(try rate(four, runner) > rate(four, jumper))
        #expect(try rate(without, runner) < rate(without, jumper))
        let gain = try rate(four, runner) - rate(four, plain), gainBefore = try rate(without, runner) - rate(without, plain)
        // 1.5 over 0.69 is 2.17 times the weight, before the position's weights are divided by their larger sum.
        #expect(gain > 1.9 * gainBefore && gain < 2.17 * gainBefore)
        // What the cell does not change: four levels of Pace are worth more than either, under both.
        for profile in [four, without] {
            #expect(try rate(profile, quick) > rate(profile, runner))
            #expect(try rate(profile, quick) > rate(profile, jumper))
        }
    }
}
