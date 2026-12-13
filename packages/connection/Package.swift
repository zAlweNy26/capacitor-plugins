// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Connection",
    platforms: [.iOS(.v16)],
    products: [
        .library(
            name: "Connection",
            targets: ["ConnectionPlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor.git", from: "9.0.0")
    ],
    targets: [
        .target(
            name: "ConnectionPlugin",
            dependencies: [
                .product(name: "Capacitor", package: "capacitor")
            ],
            path: "ios/Sources/ConnectionPlugin"),
        .testTarget(
            name: "ConnectionPluginTests",
            dependencies: ["ConnectionPlugin"],
            path: "ios/Tests/ConnectionPluginTests")
    ]
)