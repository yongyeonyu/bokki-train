// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GagaCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "GagaCore",
            targets: ["GagaCore"]
        ),
        .executable(
            name: "GagaArenaCLI",
            targets: ["GagaArenaCLI"]
        )
    ],
    targets: [
        .target(
            name: "GagaCore",
            path: "Sources/GagaCore"
        ),
        .executableTarget(
            name: "GagaArenaCLI",
            dependencies: ["GagaCore"],
            path: "Sources/GagaArenaCLI"
        ),
        .testTarget(
            name: "GagaCoreTests",
            dependencies: ["GagaCore"],
            path: "Tests/GagaCoreTests"
        )
    ]
)
