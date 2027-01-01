// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxCanvas",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: [.library(name: "VxCanvas", targets: ["VxCanvas"])],
    targets: [
        .target(name: "VxCanvas"),
        .testTarget(name: "VxCanvasTests", dependencies: ["VxCanvas"])
    ]
)
