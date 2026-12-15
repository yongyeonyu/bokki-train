// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BOKKIKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "BOKKICityData", targets: ["BOKKICityData"]),
        .library(name: "BOKKIAgentBridge", targets: ["BOKKIAgentBridge"]),
        .library(name: "BOKKIStore", targets: ["BOKKIStore"]),
        .library(name: "BOKKICore", targets: ["BOKKICore"]),
        .library(name: "BOKKIDeduction", targets: ["BOKKIDeduction"]),
        .library(name: "BOKKIAI", targets: ["BOKKIAI"]),
        .library(name: "BOKKIPixelRenderer", targets: ["BOKKIPixelRenderer"]),
        .library(name: "BOKKIAudio", targets: ["BOKKIAudio"]),
        .library(name: "BOKKIKit", targets: ["BOKKICityData", "BOKKICore", "BOKKIDeduction", "BOKKIAI", "BOKKIPixelRenderer", "BOKKIAudio", "BOKKIStore", "BOKKIAgentBridge"]),
        .executable(name: "bokki-playtest", targets: ["BOKKIPlaytestCLI"])
    ],
    targets: [
        .target(name: "BOKKIStore", dependencies: ["BOKKICore"]),
        .target(name: "BOKKIAgentBridge", dependencies: ["BOKKIStore", "BOKKICore", "BOKKIAI", "BOKKICityData"]),
        .target(
            name: "BOKKICityData",
            resources: [
                .process("Resources")
            ]
        ),
        .target(
            name: "BOKKICore",
            dependencies: ["BOKKICityData"]
        ),
        .target(
            name: "BOKKIDeduction",
            dependencies: ["BOKKICityData", "BOKKICore"]
        ),
        .target(
            name: "BOKKIAI",
            dependencies: ["BOKKICityData", "BOKKICore", "BOKKIDeduction"]
        ),
        .target(
            name: "BOKKIPixelRenderer",
            dependencies: ["BOKKICityData", "BOKKICore", "BOKKIDeduction"],
            resources: [
                .process("Resources")
            ]
        ),
        .target(
            name: "BOKKIAudio",
            resources: [
                .process("Resources")
            ]
        ),
        .executableTarget(
            name: "BOKKIPlaytestCLI",
            dependencies: ["BOKKICityData", "BOKKICore", "BOKKIDeduction", "BOKKIAI"]
        ),
        .testTarget(
            name: "BOKKIKitTests",
            dependencies: ["BOKKICityData", "BOKKICore", "BOKKIDeduction", "BOKKIAI", "BOKKIPixelRenderer", "BOKKIAudio", "BOKKIStore", "BOKKIAgentBridge"]
        )
    ]
)
