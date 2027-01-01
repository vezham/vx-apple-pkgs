// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxWorkspace",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: [.library(name: "VxWorkspace", targets: ["VxWorkspace"])],
    dependencies: [.package(path: "../vx-ui")],
    targets: [
        .target(name: "VxWorkspace", dependencies: [.product(name: "VxUI", package: "vx-ui")]),
        .testTarget(name: "VxWorkspaceTests", dependencies: ["VxWorkspace"])
    ]
)
