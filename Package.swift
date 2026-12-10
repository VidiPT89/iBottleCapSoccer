// swift-tools-version:5.9
import PackageDescription

// Exposes the UI-free parts of the app (engine, storage, text catalogue) so they can be
// tested on macOS without a simulator. The app itself is built from iBottleCapSoccer.xcodeproj.
let package = Package(
    name: "BottleCapCore",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "BottleCapCore", targets: ["BottleCapCore"]),
    ],
    targets: [
        .target(
            name: "BottleCapCore",
            path: "iBottleCapSoccer",
            exclude: ["App.swift", "AppModel.swift", "Info.plist", "PrivacyInfo.xcprivacy", "Assets.xcassets", "Audio", "Design", "Match", "Screens"],
            sources: ["Engine", "Storage", "Localization"]
        ),
        .testTarget(
            name: "BottleCapCoreTests",
            dependencies: ["BottleCapCore"],
            path: "iBottleCapSoccerTests"
        ),
    ]
)
