// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Sensors",
    platforms: [.iOS(.v16)],
    products: [
        .library(
            name: "Sensors",
            targets: ["SensorsPlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor.git", from: "9.0.0")
    ],
    targets: [
        .target(
            name: "SensorsPlugin",
            dependencies: [
                .product(name: "Capacitor", package: "capacitor")
            ],
            path: "ios/Sources/SensorsPlugin"),
        .testTarget(
            name: "SensorsPluginTests",
            dependencies: ["SensorsPlugin"],
            path: "ios/Tests/SensorsPluginTests")
    ]
)