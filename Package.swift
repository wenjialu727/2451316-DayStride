// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DayStride",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(name: "DayStrideCore", targets: ["DayStrideCore"])
    ],
    targets: [
        .target(
            name: "DayStrideCore",
            path: "Sources/DayStrideCore"
        ),
        .testTarget(
            name: "DayStrideCoreTests",
            dependencies: ["DayStrideCore"],
            path: "Tests/DayStrideCoreTests"
        )
    ]
)
