// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxOnboarding",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: [.library(name: "VxOnboarding", targets: ["VxOnboarding"])],
    targets: [
        .target(name: "VxOnboarding"),
        .testTarget(name: "VxOnboardingTests", dependencies: ["VxOnboarding"])
    ]
)
