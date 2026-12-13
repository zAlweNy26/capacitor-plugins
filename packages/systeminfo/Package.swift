// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Systeminfo",
    platforms: [.iOS(.v16)],
    products: [
        .library(
            name: "Systeminfo",
            targets: ["SystemInfoPlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor.git", from: "9.0.0")
    ],
    targets: [
        .target(
            name: "SystemInfoPlugin",
            dependencies: [
                .product(name: "Capacitor", package: "capacitor")
            ],
            path: "ios/Sources/SystemInfoPlugin"),
        .testTarget(
            name: "SystemInfoPluginTests",
            dependencies: ["SystemInfoPlugin"],
            path: "ios/Tests/SystemInfoPluginTests")
    ]
)