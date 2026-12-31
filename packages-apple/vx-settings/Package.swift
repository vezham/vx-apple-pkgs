// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxSettings",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: [.library(name: "VxSettings", targets: ["VxSettings"])],
    targets: [
        .target(name: "VxSettings"),
        .testTarget(name: "VxSettingsTests", dependencies: ["VxSettings"])
    ]
)
