# Vezham Apple packages

Add `https://github.com/vezham/vx-apple-pkgs.git` in Xcode and select a published version. In local development, add the checkout as a local Swift package. Select only the products used by each app target. Swift imports stay the same.

The root [Package.swift](Package.swift) targets macOS 26 and iOS 26. For a smaller dependency graph, use the standalone manifests in `packages-apple/` from a pinned checkout. The manifests share their sources and tests with the root package.

| Swift product                                   | Platforms     | Purpose                                                  |
| ----------------------------------------------- | ------------- | -------------------------------------------------------- |
| [VxAbout](packages-apple/vx-about)              | macOS and iOS | About, credits, app icons and release notes              |
| [VxAgents](packages-apple/vx-agents)            | macOS         | Loopback MCP, client setup and permission views          |
| [VxBenchmark](packages-apple/vx-benchmark)      | macOS and iOS | Performance metrics and Python tools                     |
| [VxBrand](packages-apple/vx-brand)              | macOS and iOS | Vezham mark and attribution                              |
| [VxCanvas](packages-apple/vx-canvas)            | macOS and iOS | Boards, cards, strokes and Mac export views              |
| [VxCommands](packages-apple/vx-commands)        | macOS and iOS | Commands, search ranking and calculation                 |
| [VxLab](packages-apple/vx-lab)                  | macOS Debug   | Local UI automation and sample servers                   |
| [VxMarkup](packages-apple/vx-markup)            | macOS and iOS | Annotations and geometry, with PNG and PDF export on Mac |
| [VxMembership](packages-apple/vx-membership)    | macOS and iOS | Membership cards and optional CloudKit sync              |
| [VxOnboarding](packages-apple/vx-onboarding)    | macOS and iOS | Setup progress, category selection and import summary    |
| [VxSettings](packages-apple/vx-settings)        | macOS and iOS | Navigation, search, appearance, reordering and updates   |
| [VxShare](packages-apple/vx-share)              | macOS and iOS | Encrypted snapshot sharing                               |
| [VxShortcuts](packages-apple/vx-shortcuts)      | macOS         | Key capture, presets, conflict handling and persistence  |
| [VxSync](packages-apple/vx-sync)                | macOS and iOS | Folder and private CloudKit sync with merge rules        |
| [VxUI](packages-apple/vx-ui)                    | macOS and iOS | Motion, gradients and adaptive controls                  |
| [VxUpdates](packages-apple/vx-updates)          | macOS         | Sparkle update controls                                  |
| [VxVideoPlayer](packages-apple/vx-video-player) | macOS         | Playback and timeline views                              |
| [VxWorkspace](packages-apple/vx-workspace)      | macOS and iOS | Desktop and adaptive mobile workspaces, panes and drag   |

The standalone VxShare and VxBenchmark packages also support macOS 14 and iOS 17. VxUpdates uses Sparkle. Select it only for compatible Mac distribution targets. Use a single source for each module in an app.

[Config](packages-apple/config) is a separate TypeScript tool for generating Apple app metadata and navigation from YAML. Keep app IDs, signing, sync containers, feeds, artwork and release policy in each consuming app.

The Nx release publishes [@vezham/config-apple](https://www.npmjs.com/package/@vezham/config-apple) and attaches benchmark and [Mac distribution tools](vx/tools/release-apple) ZIPs with their SHA-256 files to the same GitHub release. Pin the archive digest in each consuming app before running the Python helpers. The ZIP contains the suite planner, baseline verifier and measurement module. It has no third-party Python dependencies.

## Verify locally

Run the following from the repository root with Xcode 26 or later and the workspace Node and pnpm versions.

```sh
swift test
pnpm install --frozen-lockfile
pnpm nx run-many -t build test-swift --projects=tag:platform:macos --parallel=2
pnpm nx run-many -p config-apple -t build typecheck lint test
```

Update the root and standalone manifests together when adding a target, resource or dependency. Publish a semantic version tag only after pushing the tested commit. Consumers that also use the TypeScript or Python tools should pin the same repository revision for all of them.

## App integration

- Use VxReleaseHistory(bundle:resource:) with a Markdown file in the app bundle. A level-two heading starts each release. VxReleaseHistoryPage shows the full history. VxReleaseNotes presents the latest entries on macOS and calls the app’s navigation handler.
- Store SettingsNavigation in SwiftUI state. Pass the parent pane when restoring a nested destination. Build a SettingsSearchIndex from the app’s pane tree and aliases. Typing updates one search visit, including its scope and selected result. SettingsSearchResults displays matches and SettingsHistoryControls adds Mac toolbar navigation. Keep pane definitions, searchable content and routing in the app.
- On macOS use KeyCombo(event:) for capture, display for a label and keyboardShortcut for SwiftUI. The app owns conflict checks and reserved keys.
- `VxIconPicker` searches emoji and SF Symbols. It returns `emoji:` or `symbol:` values and returns nil on reset. `VxIcon` also accepts raw glyphs and symbol names. Its `menuLabel` keeps icons aligned in native macOS menus. The Unicode catalog and license ship with the VxUI resource bundle.
- VxUI includes VxMotion, VxGradient, VxGradientEditor and DeferredMenuContent. WindowButtons, MacHoverArea and tooltips require macOS. Use VxPostureReader on iOS to respond to size class changes. The same view handles regular-width iPad layouts and folding devices.

### Shared controls

- Add `GlassTabs` and `HorizontalSwipeArea` from `VxUI` to a view. Horizontal swiping is a macOS control. The app owns its selection, page transitions and content.
- `VxSettings.SettingsCatalog` drives a `SettingsWindow` from grouped panes, aliases and a restored selection. Compose the membership card, version and optional updater with `SettingsAppPage`. Lower-level controls include `SettingsSidebar`, `SettingsLinkSection` and `settingsWindowSize()`. Each app provides its own pane tree, icons, search terms and routes. Standalone scrolling panes can use `settingsPaneHeight(maximum:)`.
- `VxShortcuts.ShortcutRecorder` accepts the current keys, a reserved set, optional standalone keys and callbacks. Use `WorkspaceShortcutStore` with a `WorkspaceShortcutCommand` enum and `WorkspaceShortcutEditor` for editable shortcuts. Hosts with dynamic targets or custom presets can use `ShortcutConfiguration` directly and persist the resulting overrides in their own suite.
- Link [VxLab](packages-apple/vx-lab) only to a separate macOS Debug harness. That target owns test data, custom commands and ports.

## License

See [LICENSE](LICENSE).
