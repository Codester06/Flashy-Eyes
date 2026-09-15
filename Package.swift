// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FlashyEyes",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "FlashyEyes",
            targets: ["FlashyEyes"]
        )
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "FlashyEyes",
            dependencies: [],
            path: "Sources/FlashyEyes"
        )
    ]
)
