// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "ScrollReverser",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "ScrollReverserCore"),
        .executableTarget(
            name: "ScrollReverser",
            dependencies: ["ScrollReverserCore"]
        ),
        .testTarget(
            name: "ScrollReverserCoreTests",
            dependencies: ["ScrollReverserCore"]
        ),
    ]
)
