// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxMarkup",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: [.library(name: "VxMarkup", targets: ["VxMarkup"])],
    targets: [
        .target(name: "VxMarkup"),
        .testTarget(name: "VxMarkupTests", dependencies: ["VxMarkup"])
    ]
)
