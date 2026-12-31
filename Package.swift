// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "raise2-battery",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "raise2-battery"),
        .testTarget(name: "raise2-batteryTests", dependencies: ["raise2-battery"]),
    ]
)
