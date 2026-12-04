// swift-tools-version: 6.0
import PackageDescription

// Reads the snapshots the app keeps of each import and the study's hand-written files, pairs each player's
// consecutive readings and sets the engine's fitness forecast beside what happened. Every path it is given lies
// outside this repository: the snapshots are the owner's save.
let package = Package(
    name: "save-study",
    platforms: [.macOS("26.0")],
    dependencies: [.package(path: "../../LineupEngine")],
    targets: [
        .target(name: "SaveStudy", dependencies: [.product(name: "LineupEngine", package: "LineupEngine")]),
        .executableTarget(name: "save-study", dependencies: ["SaveStudy", .product(name: "LineupEngine", package: "LineupEngine")]),
        .testTarget(name: "SaveStudyTests", dependencies: ["SaveStudy", .product(name: "LineupEngine", package: "LineupEngine")]),
    ]
)
