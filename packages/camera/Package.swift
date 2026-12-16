// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CameraInfo",
    platforms: [.iOS(.v16)],
    products: [
        .library(
            name: "CameraInfo",
            targets: ["CameraInfoPlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor.git", from: "9.0.0")
    ],
    targets: [
        .target(
            name: "CameraInfoPlugin",
            dependencies: [
                .product(name: "Capacitor", package: "capacitor")
            ],
            path: "ios/Sources/CameraInfoPlugin"),
        .testTarget(
            name: "CameraInfoPluginTests",
            dependencies: ["CameraInfoPlugin"],
            path: "ios/Tests/CameraInfoPluginTests")
    ]
)
