// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Feather",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "Trackpad", linkerSettings: [.linkedFramework("CoreFoundation")]),
        .target(name: "ScaleCore"),
        .executableTarget(name: "Feather", dependencies: ["Trackpad", "ScaleCore"]),
        .testTarget(name: "ScaleCoreTests", dependencies: ["ScaleCore", "Trackpad"])
    ]
)
