// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxSync",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: [.library(name: "VxSync", targets: ["VxSync"])],
    targets: [
        .target(name: "VxSync"),
        .testTarget(name: "VxSyncTests", dependencies: ["VxSync"])
    ]
)
