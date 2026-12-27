// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SprintTriage",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "TriageCore", targets: ["TriageCore"]),
        .executable(name: "triage-eval", targets: ["TriageEval"])
    ],
    targets: [
        .target(name: "TriageCore"),
        .executableTarget(name: "TriageEval", dependencies: ["TriageCore"]),
        .testTarget(name: "TriageCoreTests", dependencies: ["TriageCore"])
    ]
)
