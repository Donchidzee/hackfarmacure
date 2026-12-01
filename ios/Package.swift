// swift-tools-version: 6.4
import PackageDescription

// The rules on their own, so their tests run with swift test, without Xcode.
let package = Package(
    name: "FarmacoSicuro",
    platforms: [.iOS(.v26), .macOS(.v26)],
    targets: [
        .target(
            name: "Rules",
            path: "Rules",
            exclude: ["ProtectionStatus+Verdict.swift", "SavedThreat+Verdict.swift"],
            resources: [.process("Data")],
            swiftSettings: [
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
                .enableUpcomingFeature("InferIsolatedConformances"),
            ]
        ),
        .testTarget(name: "RulesTests", dependencies: ["Rules"], path: "RulesTests"),
    ]
)
