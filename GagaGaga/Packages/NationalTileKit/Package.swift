// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "NationalTileKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "NationalTileKit",
            targets: ["NationalTileKit"]
        ),
        .executable(
            name: "BuildRegionPackCLI",
            targets: ["BuildRegionPackCLI"]
        )
    ],
    targets: [
        .target(
            name: "NationalTileKit",
            path: "Sources/NationalTileKit"
        ),
        .executableTarget(
            name: "BuildRegionPackCLI",
            dependencies: ["NationalTileKit"],
            path: "Sources/BuildRegionPackCLI"
        ),
        .testTarget(
            name: "NationalTileKitTests",
            dependencies: ["NationalTileKit"],
            path: "Tests/NationalTileKitTests"
        )
    ]
)
