// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Norte",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Norte",
            path: "Sources/Norte",
            resources: [.copy("Resources/core.json"), .copy("Resources/voice"), .copy("Resources/icons")]  // gerados por scripts/sync.sh
        )
    ]
)
