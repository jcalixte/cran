// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Cran",
    platforms: [.macOS(.v14)],
    targets: [
        // SwiftPM cannot link an executable target into a test target, so everything tested
        // lives here.
        .target(
            name: "CranCore",
            path: "Sources/CranCore",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .executableTarget(
            name: "Cran",
            dependencies: ["CranCore"],
            path: "Sources/Cran",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "CranCoreTests",
            dependencies: ["CranCore"],
            path: "Tests/CranCoreTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
