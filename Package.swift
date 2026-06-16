// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HueKit",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
        .tvOS(.v15),
        .watchOS(.v8),
    ],
    products: [
        .library(name: "HueKit", targets: ["HueKit"])
    ],
    targets: [
        .target(
            name: "HueKit",
            dependencies: [],
            path: "Sources/HueKit"
        ),
        .testTarget(
            name: "HueKitTests",
            dependencies: ["HueKit"],
            path: "Tests/HueKitTests"
        ),
    ]
)
