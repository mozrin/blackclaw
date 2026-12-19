// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "BlackclawCensusExample",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(path: "../../../packages/swift"),
    ],
    targets: [
        .executableTarget(
            name: "Example",
            dependencies: [.product(name: "BlackclawCensus", package: "swift")]
        ),
    ]
)
