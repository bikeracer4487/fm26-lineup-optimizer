import Foundation

extension AdvisorText {
    /// What a player adds over another at a slot, in league points a season. The figure is rounded to one decimal
    /// before the wording is chosen, so no line prints a sign on 0.0:
    /// "Worth about +1.8 league points a season over A (FM27 measured on one tactic).",
    /// "Worth about 0.6 league points a season less than A (...).",
    /// "Worth about the same as A in league points a season (...).", and where the test had no player at the slot,
    /// "Not measured at left back: the FM27 test had no player there." A goalkeeper's bracket reads "FM27 measured on
    /// one goalkeeper". For the next best, the name is followed by ", the next best at striker".
    public static func resultsLine(_ comparison: ResultsComparison) -> String {
        let position = PositionText.plain(comparison.slot)
        guard case .points(let points) = comparison.figure else {
            return "Not measured at \(position): the FM27 test had no player there."
        }
        let evidence = "(FM27 measured on one \(comparison.isGoalkeeperSlot ? "goalkeeper" : "tactic"))"
        let against = comparison.againstName + (comparison.againstIsNextBest ? ", the next best at \(position)" : "")
        let rounded = (points * 10).rounded() / 10
        let size = String(format: "%.1f", abs(rounded))
        if rounded >= 0.1 { return "Worth about +\(size) league points a season over \(against) \(evidence)." }
        if rounded <= -0.1 { return "Worth about \(size) league points a season less than \(against) \(evidence)." }
        let same = comparison.againstIsNextBest ? "\(against)," : against
        return "Worth about the same as \(same) in league points a season \(evidence)."
    }
}
