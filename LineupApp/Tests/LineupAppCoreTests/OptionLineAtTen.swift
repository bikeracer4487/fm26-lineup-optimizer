import LineupEngine

extension EngineParameters {
    /// These parameters with an outfield player an option for a slot only from a position rating of 10, as it was until
    /// 2 December 2026. On the shipped line every outfield player is an option at every outfield slot, so no candidate
    /// "plays no slot" and none is natural at one slot alone; what the screens do with such a candidate is still tested,
    /// on this setting.
    var withTheOptionLineAtTen: EngineParameters {
        var q = self
        q.depthCoverFamiliarity = Parameter(10, .derived, source: "test: an option from a position rating of 10")
        return q
    }
}
