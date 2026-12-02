// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "lab-scoring",
    platforms: [.macOS("26.0")],
    dependencies: [.package(path: "../../LineupEngine")],
    targets: [.executableTarget(name: "lab-scoring", dependencies: [.product(name: "LineupEngine", package: "LineupEngine")])]
)
