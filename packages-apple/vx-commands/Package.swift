// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxCommands",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: [.library(name: "VxCommands", targets: ["VxCommands"])],
    targets: [
        .target(name: "VxCommands"),
        .testTarget(name: "VxCommandsTests", dependencies: ["VxCommands"])
    ]
)
