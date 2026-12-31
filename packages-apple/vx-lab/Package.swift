// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VxLab",
    platforms: [.macOS("26.0")],
    products: [
        .library(name: "VxLab", targets: ["VxLab"]),
        .executable(name: "vx-lab-record", targets: ["VxLabRecorder"])
    ],
    targets: [
        .target(name: "VxLab"),
        .executableTarget(name: "VxLabRecorder", path: "Tools/VxLabRecorder"),
        .testTarget(name: "VxLabTests", dependencies: ["VxLab"])
    ]
)
