@testable import LineupEngine

extension EngineParameters {
    /// The parameters as shipped, spelt out in suites that otherwise run on `fm27OnTheOldLines`.
    static var shipped: EngineParameters { .fm27 }

    /// The fm27 parameters with the two lines the advisors' scenarios were written on: a player is an option for a slot
    /// from a position rating of 10 in both phases, and solid from 15. Since 2 December 2026 the shipped lines are 1 and
    /// 10. Both are parameters, and what the advisors do with them does not depend on their values, so the scenarios
    /// keep the lines that let a squad hold a player who is no option, or an option who is not solid. The shipped lines
    /// are tested in `DepthTests` ("Who is an option, and who is solid") and on the captured squads in `EndToEndTests`.
    static var fm27OnTheOldLines: EngineParameters {
        var q = EngineParameters.fm27
        q.depthCoverFamiliarity = Parameter(10, .derived, source: "test: an option from a position rating of 10")
        q.depthSolidFamiliarity = Parameter(15, .derived, source: "test: solid from a position rating of 15")
        return q
    }
}
