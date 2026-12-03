import Foundation
import Testing
@testable import LineupEngine

@Suite struct IndividualTrainingTextTests {
    func advice(slot: SlotID = .D_CL, basis: TrainingSlotBasis = .firstEleven, ipRole: String = "Wide Centre-Back",
                ipIsTheTactics: Bool = false, oopRole: String = "Covering Centre-Back",
                worthMost: [Attribute] = [.jumpingReach, .anticipation, .acceleration, .pace],
                ipPosition: Position = .defenderLeft, ipRolePosition: Position? = nil) -> IndividualTrainingAdvice {
        IndividualTrainingAdvice(
            player: PlayerID(key: "a"), name: "A Player", age: 22, squad: .firstTeam, slot: slot, basis: basis,
            ipPosition: ipPosition, ipRolePosition: ipRolePosition ?? ipPosition,
            focus: TrainingOption(name: "Quickness", attributes: [.acceleration, .pace], worth: 1.5),
            ipRole: TrainingOption(name: ipRole, attributes: [.heading], worth: 2), ipRoleIsTheTactics: ipIsTheTactics,
            oopRole: TrainingOption(name: oopRole, attributes: [.marking], worth: 1), oopRoleIsTheTactics: false,
            worthMost: worthMost)
    }

    @Test func theInPossessionRoleIsNamedOrIsThePlayingPosition() {
        #expect(AdvisorText.ipRole(advice()) == "Wide Centre-Back")
        #expect(AdvisorText.ipRole(advice(ipRole: "Ball-Playing Centre-Back", ipIsTheTactics: true))
            == "Playing position (Ball-Playing Centre-Back)")
        #expect(AdvisorText.playingPosition == "Playing position")
    }

    @Test func theOutOfPossessionRoleIsNamed() {
        #expect(AdvisorText.oopRole(advice()) == "Covering Centre-Back")
    }

    @Test func worthMostListsTheAttributesInOrder() {
        #expect(AdvisorText.worthMost(advice())
            == "Worth most to him at left centre-back: Jumping Reach, Anticipation, Acceleration and Pace")
        #expect(AdvisorText.worthMost(advice(slot: .ST_C, worthMost: [.pace, .finishing]))
            == "Worth most to him at striker: Pace and Finishing")
        #expect(AdvisorText.worthMost(advice(slot: .GK, worthMost: [.agility])) == "Worth most to him at goalkeeper: Agility")
        #expect(AdvisorText.worthMost(advice(worthMost: [])) == nil)
    }

    @Test func aSlotChosenForAnUnusualReasonIsExplained() {
        #expect(AdvisorText.judgedAt(advice(slot: .D_L, basis: .retraining))
            == "Judged at left back, the position he is learning.")
        #expect(AdvisorText.judgedAt(advice(slot: .D_L, basis: .noOwnSlot))
            == "He is out of position at every slot of the tactic: judged at left back, where he rates best.")
        // A position the tactic uses only out of possession: the role menu is the learned position's.
        #expect(AdvisorText.judgedAt(advice(slot: .AM_L, basis: .retraining, ipPosition: .attackingMidLeft,
                                            ipRolePosition: .midfielderLeft))
            == "Judged at left attacking midfield, which defends at left midfield, the position he is learning: "
            + "choose his In Possession role under left midfield.")
        for basis in [TrainingSlotBasis.firstEleven, .secondEleven, .ownSlot] {
            #expect(AdvisorText.judgedAt(advice(basis: basis)) == nil)
        }
    }

    @Test func playersWithNoSlotAreNamed() {
        #expect(AdvisorText.noSlotToJudge(["A", "B"]) == "No slot of the tactic to judge them at: A and B.")
        #expect(AdvisorText.noSlotToJudge(["A"]) == "No slot of the tactic to judge him at: A.")
        #expect(AdvisorText.noSlotToJudge([]) == nil)
    }

    @Test func theExplanationSaysWhatTheAdviceRestsOnAndWhatItCannotSee() {
        let lines = AdvisorText.individualTrainingLines
        #expect(lines.count == 5)
        #expect(lines[0].contains("worth most to his rating"))
        #expect(lines.contains { $0.contains("not measured") })
        #expect(lines.contains { $0.contains("Out of Possession") && $0.contains("FM26") })
        #expect(lines.last == "This app cannot read what is set in the game. Press Set when a player's training is as "
            + "advised: he is then hidden until the advice for him changes, he moves to another squad, or an import finds "
            + "him out on loan, after which he is listed when he is back.")
    }

    @Test func whatChangedSinceThePlayerWasSetIsNamed() {
        let now = advice()   // Quickness, Wide Centre-Back under left back, Covering Centre-Back
        let same = TrainingSetting(focus: "Quickness", ipRolePosition: .defenderLeft, ipRole: "Wide Centre-Back",
                                   oopRole: "Covering Centre-Back")
        #expect(now.setting == same)
        #expect(AdvisorText.changedSinceSet(now, was: same) == nil)
        var was = same
        was.focus = "Resistance"
        #expect(AdvisorText.changedSinceSet(now, was: was) == "Changed since you set him: Focus (was Resistance).")
        was.oopRole = "Centre-Back"
        #expect(AdvisorText.changedSinceSet(now, was: was)
            == "Changed since you set him: Focus (was Resistance) and Out of Possession role (was Centre-Back).")
        was.ipRole = nil
        #expect(AdvisorText.changedSinceSet(now, was: was)
            == "Changed since you set him: Focus (was Resistance), In Possession role (was Playing position) and "
            + "Out of Possession role (was Centre-Back).")
        // The same role under another position is another entry of the game's menu.
        var moved = same
        moved.ipRolePosition = .defenderRight
        #expect(AdvisorText.changedSinceSet(now, was: moved)
            == "Changed since you set him: In Possession role (was Wide Centre-Back under right back).")
    }
}
