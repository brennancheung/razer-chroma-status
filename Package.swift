// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "razer-chroma-status",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "RazerProtocol", targets: ["RazerProtocol"]),
        .library(name: "RazerPresets", targets: ["RazerPresets"]),
        .library(name: "RazerState", targets: ["RazerState"]),
        .library(name: "RazerUSB", targets: ["RazerUSB"]),
        .executable(name: "razer-chroma-status", targets: ["razer-chroma-status"]),
        .executable(name: "razer-chroma-menubar", targets: ["razer-chroma-menubar"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.3.0"),
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.0.0"),
    ],
    targets: [
        .target(name: "RazerProtocol"),
        .target(name: "RazerPresets"),
        .target(name: "RazerState"),
        .target(
            name: "RazerUSB",
            dependencies: ["RazerProtocol"]
        ),
        .executableTarget(
            name: "razer-chroma-status",
            dependencies: [
                "RazerProtocol",
                "RazerPresets",
                "RazerState",
                "RazerUSB",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "Hummingbird", package: "hummingbird"),
            ]
        ),
        .executableTarget(
            name: "razer-chroma-menubar",
            dependencies: [
                "RazerProtocol",
                "RazerPresets",
                "RazerState",
                "RazerUSB",
            ]
        ),
        .testTarget(
            name: "RazerProtocolTests",
            dependencies: ["RazerProtocol"]
        ),
        .testTarget(
            name: "RazerPresetsTests",
            dependencies: ["RazerPresets"]
        ),
        .testTarget(
            name: "RazerStateTests",
            dependencies: ["RazerState"]
        ),
    ]
)
