// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "makdok",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "CSystem"),
        .target(name: "MakdokCore", dependencies: ["CSystem"]),
        .testTarget(name: "MakdokCoreTests", dependencies: ["MakdokCore"]),
    ]
)
