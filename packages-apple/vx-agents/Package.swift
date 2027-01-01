// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxAgents",
    platforms: [.macOS("26.0")],
    products: [.library(name: "VxAgents", targets: ["VxAgents"])],
    targets: [
        .target(name: "VxAgents"),
        .testTarget(name: "VxAgentsTests", dependencies: ["VxAgents"])
    ]
)
