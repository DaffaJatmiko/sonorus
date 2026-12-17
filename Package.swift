// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Sonorus",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "SonorusCore"),
        .executableTarget(name: "Sonorus", dependencies: ["SonorusCore"]),
        .testTarget(name: "SonorusCoreTests", dependencies: ["SonorusCore"]),
    ]
)
