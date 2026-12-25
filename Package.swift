// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Dictation",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/argmaxinc/argmax-oss-swift.git", exact: "1.1.1")
    ],
    targets: [
        .target(
            name: "DictationKit",
            dependencies: [.product(name: "WhisperKit", package: "argmax-oss-swift")]
        ),
        .executableTarget(name: "Dictation", dependencies: ["DictationKit"]),
        .executableTarget(name: "dictation-cli", dependencies: ["DictationKit"]),
        .testTarget(name: "DictationKitTests", dependencies: ["DictationKit"]),
        .testTarget(name: "DictationTests", dependencies: ["Dictation"])
    ]
)
