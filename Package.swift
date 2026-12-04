// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ASVABPrep",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "ASVABPrep",
            path: "Sources/ASVABPrep",
            resources: [.process("Resources")]
        )
    ]
)
