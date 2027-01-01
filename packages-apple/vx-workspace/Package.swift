// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxWorkspace",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: [.library(name: "VxWorkspace", targets: ["VxWorkspace"])],
    dependencies: [.package(path: "../vx-ui"), .package(path: "../vx-commands"), .package(path: "../vx-sync")],
    targets: [
        .target(name: "VxWorkspace", dependencies: [
            .product(name: "VxUI", package: "vx-ui"),
            .product(name: "VxCommands", package: "vx-commands"),
            .product(name: "VxSync", package: "vx-sync")
        ]),
        .testTarget(name: "VxWorkspaceTests", dependencies: ["VxWorkspace"])
    ]
)
