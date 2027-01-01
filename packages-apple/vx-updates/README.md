# VxUpdates

Use this package for Developer ID apps on macOS 26 or later. One Sparkle
session drives Settings, the app menu and the Liquid Glass update notice.
The app supplies its own activity checks and Settings navigation.

## Add to a Mac target

Link the `VxUpdates` product from the root package or use the standalone
`packages-apple/vx-updates` package alongside `vx-about` and `vx-brand`. SwiftPM resolves Sparkle
and the Settings row gets its system-styled `VxAppIcon` from `VxAbout`.

Give each app its own feed and public key under
`targets.macos.release.sparkle` in `vx.deploy.yaml`. Use these Info.plist
properties in the Mac target's XcodeGen configuration.

```yaml
VxUpdatesEnabled: $(VX_SPARKLE_UPDATES)
SUFeedURL: $(VX_SPARKLE_FEED_URL)
SUPublicEDKey: $(VX_SPARKLE_PUBLIC_KEY)
SUEnableAutomaticChecks: true
SUAllowsAutomaticUpdates: false
```

Default `VX_SPARKLE_UPDATES` to `NO`. The [Developer ID release script](https://github.com/vezham/vx-ark/blob/timeline/vx/tools/release-apple/release-mac.sh)
sets it to `YES`. The shared driver handles background downloads so users
can choose when to install. Keep Sparkle's silent installer disabled.

## Connect the UI

Create one updater on the main actor at launch and retain it for the app's
lifetime. This example uses a single window.

```swift
import SwiftUI
import VxUpdates

@MainActor
func makeUpdater(hasEdits: @escaping @MainActor () -> Bool,
                 openSettings: @escaping @MainActor () -> Void) -> VxUpdater {
    VxUpdater(
        enabled: Bundle.main.object(forInfoDictionaryKey: "VxUpdatesEnabled") as? String == "YES",
        activity: { hasEdits() ? [.unsavedInput] : [] },
        openSettings: openSettings
    )
}
```

- Pass `.environment(updates)` to the main window and Settings. Overlay
  the window with a matching VxUpdateNotice. Use the same window ID for menu
  checks. Development builds can expose the page with the openSettings policy.
  The status link reads “Local build” and update controls remain disabled.
- Add `VxUpdateMenuItems(updates: updates)` immediately after About in the app menu.
  With Sparkle off, the command is hidden by default. Pass `unavailable: .disabled`
  to show it dimmed or `unavailable: .openSettings` to explain availability in Settings.
  The supplied `openSettings` action should navigate to Software Update.
- For multiple windows, give each notice a stable `window` UUID. Pass a
  `keyWindow` closure to the menu and a `noticeTarget` closure to the updater
  to select a fallback when the original window closes.

## Settings navigation

Give **General → Software Update** one destination in the host's navigation
history. The first row shows progress and install choices. The inline
Automatic Updates section contains the check switch, frequency picker
and download switch. Turning off checks disables the two dependent controls.

```swift
VxSoftwareUpdatePage {
    SettingsReleaseNotes(automatic: $showAfterUpdates) { showingNotes = true }
}
```

Use `VxUpdateStatusLink { openSoftwareUpdate() }` in the app overview. This
compact row reads the same session. The supplied action should only navigate
so Back returns to the overview without changing a download or install choice.
Keep release notes in the host app.

Use `SettingsPane.softwareUpdate(id:)` from VxUpdates to register the nested page and its search items. Each title also identifies the corresponding control for
`ScrollViewReader`. Restore the search and selection on Back and Forward. See
[Ark's Settings](https://github.com/vezham/vx-ark/blob/timeline/apps/ark/Mac/Sources/Views/SettingsView.swift) and the
[Mac QA checklist](https://github.com/vezham/vx-ark/blob/timeline/apps-docs/docs/content/docs/ark/mac-releases.mdx#testing-an-update).

## Protect work during relaunch

Report work in every window, including background activity. Use `.call`,
`.playback`, `.download`, `.unsavedInput`, `.prompt` or `.other("Waiting for export.")`.
The package also checks window visibility, modal dialogs and the Mac's
sleep and lock state. Relaunch When Idle requires ten quiet seconds.

In `applicationShouldTerminate`, return `.terminateCancel` if
`updates.allowTermination()` is false. Keep the app's normal quit checks
and call `updates.terminationCancelled()` if they cancel a requested restart.
See [Ark's integration](https://github.com/vezham/vx-ark/blob/timeline/apps/ark/Mac/Sources/Support/UpdateActivity.swift)
and [app delegate](https://github.com/vezham/vx-ark/blob/timeline/apps/ark/Mac/Sources/ArkMacApp.swift).

Run `pnpm nx run vx-updates-apple:test-swift` from the workspace root.
