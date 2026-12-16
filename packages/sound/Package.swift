// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Sound",
    platforms: [.iOS(.v16)],
    products: [
        .library(
            name: "Sound",
            targets: ["SoundPlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor.git", from: "9.0.0")
    ],
    targets: [
        .target(
            name: "SoundPlugin",
            dependencies: [
                .product(name: "Capacitor", package: "capacitor")
            ],
            path: "ios/Sources/SoundPlugin"),
        .testTarget(
            name: "SoundPluginTests",
            dependencies: ["SoundPlugin"],
            path: "ios/Tests/SoundPluginTests")
    ]
)
