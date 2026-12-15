// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "HiveBar",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        // CLI probe: enumerate AX menu bar items + divider push test
        .executableTarget(
            name: "AXProbe",
            dependencies: ["HivebarCore"],
            path: "Sources/AXProbe"
        ),
        // Pure logic + AppKit primitives, no UI layer
        .target(
            name: "HivebarCore",
            path: "Sources/HivebarCore"
        ),
        // AppKit entry + SwiftUI settings UI
        .executableTarget(
            name: "Hivebar",
            dependencies: ["HivebarCore"],
            path: "Sources/HivebarApp"
        ),
        .testTarget(
            name: "HivebarCoreTests",
            dependencies: ["HivebarCore"],
            path: "Tests/HivebarCoreTests"
        ),
    ],
    swiftLanguageModes: [.v5]
)
