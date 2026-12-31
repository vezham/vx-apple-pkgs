# Vezham Apple packages

Add `https://github.com/vezham/vx-apple-pkgs.git` in Xcode and select a published version. In local development, add the checkout as a local Swift package. Select only the products used by each app target. Swift imports stay the same.

The root [Package.swift](Package.swift) targets macOS 26 and iOS 26. For a smaller dependency graph, use the standalone manifests in `packages-apple/` from a pinned checkout. The manifests share their sources and tests with the root package.

| Swift product                                   | Platforms     | Purpose                                     |
| ----------------------------------------------- | ------------- | ------------------------------------------- |
| [VxBrand](packages-apple/vx-brand)              | macOS and iOS | Vezham mark and attribution                 |
| [VxAbout](packages-apple/vx-about)              | macOS and iOS | About, credits and app icons                |
| [VxMembership](packages-apple/vx-membership)    | macOS and iOS | Membership cards and optional CloudKit sync |
| [VxBenchmark](packages-apple/vx-benchmark)      | macOS and iOS | Performance metrics and Python tools        |
| [VxShare](packages-apple/vx-share)              | macOS and iOS | Encrypted snapshot sharing                  |
| [VxUI](packages-apple/vx-ui)                    | macOS         | SwiftUI tooltips                            |
| [VxUpdates](packages-apple/vx-updates)          | macOS         | Sparkle update controls                     |
| [VxVideoPlayer](packages-apple/vx-video-player) | macOS         | Playback and timeline views                 |

The standalone VxShare and VxBenchmark packages also support macOS 14 and iOS 17. VxUpdates uses Sparkle. Select it only for compatible Mac distribution targets. Use a single source for each module in an app.

[Config](packages-apple/config) is a separate TypeScript tool for generating Apple app metadata and navigation from YAML. Keep app IDs, signing, sync containers, feeds, artwork and release policy in each consuming app.

The Nx release publishes [@vezham/config-apple](https://www.npmjs.com/package/@vezham/config-apple) and attaches `vx-apple-benchmark-tools-<version>.zip` and its `.sha256` file to the same GitHub release. Pin the archive digest in each consuming app before running the Python helpers. The ZIP contains the suite planner, baseline verifier and measurement module. It has no third-party Python dependencies.

## Verify locally

Run the following from the repository root with Xcode 26 or later and the workspace Node and pnpm versions.

```sh
swift test
pnpm install --frozen-lockfile
pnpm nx run-many -t build test-swift --projects=tag:platform:macos --parallel=2
pnpm nx run-many -p config-apple -t build typecheck lint test
```

Update the root and standalone manifests together when adding a target, resource or dependency. Publish a semantic version tag only after pushing the tested commit. Consumers that also use the TypeScript or Python tools should pin the same repository revision for all of them.

## License

See [LICENSE](LICENSE).
