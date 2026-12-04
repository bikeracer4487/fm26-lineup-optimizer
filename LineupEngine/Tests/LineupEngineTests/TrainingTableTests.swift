import Foundation
import Testing
@testable import LineupEngine

@Suite struct TrainingTableTests {
    @Test func theStandardTableIsTheOwners() {
        let table = TrainingTable.standard
        #expect(ConditionBand.allCases.map { table[$0] } == [.none, .none, .none, .normal, .double])
    }

    @Test func bandsAreReadAgainstTheLines() {
        let lines = EngineParameters.fm27.trainingRecovery.value.lines
        #expect(lines == ConditionBandLines(poor: 0.55, fair: 0.655, good: 0.757, excellent: 0.860))
        let read = [0.0, 0.54, 0.55, 0.654, 0.655, 0.756, 0.757, 0.859, 0.86, 1.0].map(lines.band(at:))
        #expect(read == [.veryPoor, .veryPoor, .poor, .poor, .fair, .fair, .good, .good, .excellent, .excellent])
    }

    @Test func aTableComesBackAsItWent() throws {
        let table = TrainingTable([.veryPoor: .none, .poor: .half, .fair: .half, .good: .normal, .excellent: .double])
        let data = try JSONEncoder().encode(table)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(object.keys) == ["veryPoor", "poor", "fair", "good", "excellent"])
        #expect(object["poor"] as? String == "half")
        #expect(try JSONDecoder().decode(TrainingTable.self, from: data) == table)
    }

    @Test func aTableWithABandMissingIsAnError() {
        let data = Data(#"{"veryPoor":"none","poor":"none","fair":"none","good":"normal"}"#.utf8)
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(TrainingTable.self, from: data) }
    }

    @Test func theStandardLinesHaveNoProblem() {
        #expect(!FitnessModel.problems(in: .fm27).contains { $0.contains("trainingRecovery") })
    }

    @Test func linesOutOfOrderAreAProblem() {
        var parameters = EngineParameters.fm27
        var recovery = parameters.trainingRecovery.value
        recovery.lines = ConditionBandLines(poor: 0.55, fair: 0.80, good: 0.757, excellent: 0.86)
        parameters.trainingRecovery = Parameter(recovery, .derived, source: "test")
        #expect(FitnessModel.problems(in: parameters).contains {
            $0 == "trainingRecovery's band lines must rise from poor to excellent, each between 0 and 1"
        })
        recovery.lines = ConditionBandLines(poor: 0, fair: 0.655, good: 0.757, excellent: 0.86)
        parameters.trainingRecovery = Parameter(recovery, .derived, source: "test")
        #expect(FitnessModel.problems(in: parameters).contains { $0.hasPrefix("trainingRecovery's band lines") })
    }
}
