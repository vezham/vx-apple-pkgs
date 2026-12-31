// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxShortcuts",
    platforms: [.macOS("26.0")],
    products: [.library(name: "VxShortcuts", targets: ["VxShortcuts"])],
    targets: [
        .target(name: "VxShortcuts"),
        .testTarget(name: "VxShortcutsTests", dependencies: ["VxShortcuts"])
    ]
)
