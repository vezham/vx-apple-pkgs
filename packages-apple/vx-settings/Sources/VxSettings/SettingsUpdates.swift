#if os(macOS)
import SwiftUI

public struct SettingsUpdates<Status: View, Automatic: View, Notes: View>: View {
    let status: Status
    let automatic: Automatic
    let notes: Notes

    public init(@ViewBuilder status: () -> Status, @ViewBuilder automatic: () -> Automatic,
                @ViewBuilder notes: () -> Notes) {
        self.status = status()
        self.automatic = automatic()
        self.notes = notes()
    }

    public var body: some View {
        Form {
            Section {
                status.id("Check for Updates…")
            }
            automatic
            Section("Release Notes") {
                notes
            }
        }
        .formStyle(.grouped)
    }
}
#endif
