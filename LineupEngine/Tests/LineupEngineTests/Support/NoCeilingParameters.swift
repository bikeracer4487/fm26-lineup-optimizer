@testable import LineupEngine

extension EngineParameters {
    /// The fm27 parameters, on the lines the advisors' scenarios were written on (`fm27OnTheOldLines`), with a growth
    /// table that gives every score the 100% cap with certainty, so a young player's
    /// ceiling is his potential. For tests of what an advisor does with a reach, where the ceiling would only move the
    /// figures the test is built on; the ceiling's own rule is tested in `ReachTests`.
    static var fm27WithoutCeiling: EngineParameters {
        var q = EngineParameters.fm27OnTheOldLines
        var rules = q.growthRules.value
        rules.tierChances = Array(repeating: [0, 0, 0, 0, 100], count: 20)
        q.growthRules = Parameter(rules, .derived, source: "test: no ceiling below potential")
        return q
    }
}
