// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MicGain",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "MicGainCore"),
        .executableTarget(name: "MicGain", dependencies: ["MicGainCore"]),
        .testTarget(name: "MicGainCoreTests", dependencies: ["MicGainCore"]),
    ]
)
