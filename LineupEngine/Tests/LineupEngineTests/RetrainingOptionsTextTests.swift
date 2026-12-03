import Foundation
import Testing
@testable import LineupEngine

@Suite struct RetrainingOptionsTextTests {
    func suggestion(first: Double, second: Double, familiarity: Int = 6, weeks: Int? = 14) -> RetrainingSuggestion {
        RetrainingSuggestion(choice: RetrainingChoice(player: PlayerID(key: "a"), position: .defenderLeft), name: "A Player",
                             age: 21, squad: .firstTeam, familiarity: familiarity, slots: [.D_L],
                             firstElevenGain: first, secondElevenGain: second, weeks: weeks, cautions: [])
    }

    @Test func theBenefitIsSaidForEachEleven() {
        #expect(AdvisorText.retrainingReasons(suggestion(first: 1.24, second: 0.83)) == [
            "As a natural at left back he would lift the first eleven's ratings by 1.2 in all and the second eleven's by 0.8",
            "About 14 weeks to be rated 10 there, at his age and Versatility",
        ])
        #expect(AdvisorText.retrainingReasons(suggestion(first: 0, second: 2.06, weeks: nil))
            == ["As a natural at left back he would lift the second eleven's ratings by 2.1 in all"])
        // What one eleven gains the other may lose, when he moves up.
        #expect(AdvisorText.retrainingReasons(suggestion(first: 3.0, second: -1.26, weeks: nil))
            == ["As a natural at left back he would lift the first eleven's ratings by 3.0 in all and lower the second eleven's by 1.3"])
        // Too little to write as a figure.
        #expect(AdvisorText.retrainingReasons(suggestion(first: 0.02, second: 0.01, weeks: nil))
            == ["As a natural at left back he would lift the two elevens' ratings a little"])
    }

    @Test func theTablesPassageSaysWhatAFigureIsAndWhatPressingItDoes() {
        let lines = AdvisorText.retrainingTableLines
        #expect(lines.count == 3)
        #expect(lines[0] == "Each figure is the player's rating at that slot of the primary tactic if he were natural there, with his position rating now under it.")
        #expect(lines[1].contains("Press a figure"))
        #expect(lines[1].contains("Stop one before choosing another"))
        #expect(AdvisorText.alreadyLearning(name: "A Player", position: .defenderLeft)
            == "A Player is learning left back. Stop that before choosing another position for him.")
        #expect(lines[2].contains("goalkeeper"))
    }
}
