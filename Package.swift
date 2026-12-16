// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Twist",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "TwistCore"),
        .executableTarget(name: "Twist", dependencies: ["TwistCore"]),
        .testTarget(name: "TwistCoreTests", dependencies: ["TwistCore"]),
    ],
    swiftLanguageModes: [.v5]
)
