@testable import LineupEngine

extension EngineParameters {
    /// These parameters with a position rating that costs so much (15 attribute points at a rating of 5 or under) that
    /// nobody is worth a place out of position. For scenarios about another rule on a squad of one natural a slot, where
    /// a player moved from another slot would only change who the scenario is about. What a position rating costs with
    /// the shipped figure is tested in `RatingEngineTests`, and on the captured squads in `EndToEndTests`.
    func withSpecialists() -> EngineParameters {
        var q = self
        q.familiarityCost = Parameter(FamiliarityCost(perPoint: 1, heldAt: 5), .derived,
                                      source: "test: nobody is worth a place out of position")
        return q
    }
}
