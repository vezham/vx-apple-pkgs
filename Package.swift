// swift-tools-version: 6.0
import PackageDescription

// Each library also has a standalone manifest for local, platform-specific builds.
let modules: [(name: String, folder: String, dependencies: [Target.Dependency])] = [
    ("VxCommands", "vx-commands", []),
    ("VxOnboarding", "vx-onboarding", []),
    ("VxCanvas", "vx-canvas", []),
    ("VxMarkup", "vx-markup", []),
    ("VxSync", "vx-sync", []),
    ("VxAgents", "vx-agents", []),
    ("VxAbout", "vx-about", ["VxBrand"]),
    ("VxBenchmark", "vx-benchmark", []),
    ("VxBrand", "vx-brand", []),
    ("VxLab", "vx-lab", []),
    ("VxMembership", "vx-membership", ["VxBrand"]),
    ("VxSettings", "vx-settings", []),
    ("VxShare", "vx-share", []),
    ("VxShortcuts", "vx-shortcuts", []),
    ("VxUI", "vx-ui", []),
    ("VxUpdates", "vx-updates", [
        "VxAbout", "VxSettings",
        .product(name: "Sparkle", package: "Sparkle", condition: .when(platforms: [.macOS]))
    ]),
    ("VxVideoPlayer", "vx-video-player", []),
    ("VxWorkspace", "vx-workspace", ["VxUI", "VxCommands", "VxSync"])
]

let package = Package(
    name: "VxApplePackages",
    platforms: [.macOS("26.0"), .iOS("26.0")],
    products: modules.map { .library(name: $0.name, targets: [$0.name]) },
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.10.0")
    ],
    targets: modules.flatMap { module -> [Target] in
        let root = "packages-apple/\(module.folder)"
        let library = Target.target(
            name: module.name,
            dependencies: module.dependencies,
            path: "\(root)/Sources/\(module.name)",
            resources: ["VxBrand", "VxUI"].contains(module.name) ? [.process("Resources")] : []
        )
        if module.name == "VxBrand" { return [library] }
        let tests = Target.testTarget(
            name: "\(module.name)Tests",
            dependencies: [.target(name: module.name)],
            path: "\(root)/Tests/\(module.name)Tests"
        )
        return [library, tests]
    }
)
