import SwiftUI
import UniformTypeIdentifiers

public struct SettingsInstalledApp<Icon: View>: View {
    let name: String
    let icon: () -> Icon

    public init(_ name: String, @ViewBuilder icon: @escaping () -> Icon) {
        self.name = name
        self.icon = icon
    }

    public var body: some View {
        HStack(spacing: 12) {
            icon().frame(width: 40, height: 40)
            VStack(alignment: .leading) {
                Text(name).font(.headline)
                #if os(macOS)
                Text("Installed on this Mac").foregroundStyle(.secondary)
                #else
                Text("Installed on this device").foregroundStyle(.secondary)
                #endif
            }
        }
    }
}

public struct SettingsAboutSection<Content: View>: View {
    let name: String
    let content: () -> Content

    public init(appName: String, @ViewBuilder content: @escaping () -> Content) {
        name = appName
        self.content = content
    }

    public var body: some View {
        Section("About \(name)", content: content)
    }
}

public struct SettingsReleaseNotes: View {
    @Binding var automatic: Bool
    let show: () -> Void

    public init(automatic: Binding<Bool>, show: @escaping () -> Void) {
        _automatic = automatic
        self.show = show
    }

    public var body: some View {
        Toggle("Show what’s new after updates", isOn: $automatic).id("Show what’s new after updates")
        Button("What’s New…", action: show).id("What’s New…")
    }
}

public struct SettingsSyncPage<Cloud: View, Details: View>: View {
    let name: String
    let folder: String?
    let status: String
    let lastSynced: Date?
    let configured: Bool
    let busy: Bool
    let select: (URL) throws -> Void
    let sync: () -> Void
    let disconnect: () -> Void
    let cloud: () -> Cloud
    let details: () -> Details
    @State private var choosingFolder = false
    @State private var errorMessage: String?

    public init(name: String, folder: String?, status: String, lastSynced: Date?,
                configured: Bool, busy: Bool, select: @escaping (URL) throws -> Void,
                sync: @escaping () -> Void, disconnect: @escaping () -> Void,
                @ViewBuilder cloud: @escaping () -> Cloud = { EmptyView() },
                @ViewBuilder details: @escaping () -> Details) {
        self.name = name
        self.folder = folder
        self.status = status
        self.lastSynced = lastSynced
        self.configured = configured
        self.busy = busy
        self.select = select
        self.sync = sync
        self.disconnect = disconnect
        self.cloud = cloud
        self.details = details
    }

    public var body: some View {
        Form {
            Section {
                SettingsSyncRows(folder: folder, status: status, lastSynced: lastSynced,
                                 canSync: configured && !busy, choose: { choosingFolder = true }, sync: sync)
                    .disabled(busy)
                cloud()
                if configured {
                    Button("Disconnect", role: .destructive, action: disconnect).disabled(busy)
                }
            }
            details()
        }
        .formStyle(.grouped)
        .fileImporter(isPresented: $choosingFolder, allowedContentTypes: [.folder]) { result in
            do {
                try select(result.get())
                sync()
            } catch is CancellationError {
            } catch CocoaError.userCancelled {
            } catch {
                errorMessage = error.localizedDescription
            }
        }
        .alert("\(name) Sync", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }
}

#if os(macOS)
public struct SettingsSpaceShortcuts: View {
    @Binding var enabled: Bool
    public init(enabled: Binding<Bool>) { _enabled = enabled }

    public var body: some View {
        Toggle(WorkspaceSettings.shortcutTitle, isOn: $enabled)
            .id(WorkspaceSettings.shortcutTitle)
    }
}

public struct SettingsSpacesPage<Item: Identifiable, Header: View, Row: View>: View {
    let spaces: [Item]
    let symbol: String
    let animation: Animation?
    let move: (IndexSet, Int) -> Void
    let add: () -> Void
    let header: () -> Header
    let row: (Item, @escaping (CGFloat) -> Void, @escaping () -> Void) -> Row
    @State private var scrollPosition = ScrollPosition()

    public init(_ spaces: [Item], symbol: String = "rectangle.stack.badge.plus",
                animation: Animation? = .snappy, move: @escaping (IndexSet, Int) -> Void,
                add: @escaping () -> Void, @ViewBuilder header: @escaping () -> Header,
                @ViewBuilder row: @escaping (Item, @escaping (CGFloat) -> Void, @escaping () -> Void) -> Row) {
        self.spaces = spaces
        self.symbol = symbol
        self.animation = animation
        self.move = move
        self.add = add
        self.header = header
        self.row = row
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                header()
                SettingsReorderList(spaces, animation: animation, move: move, row: row)
            }.padding(20)
        }
        .scrollPosition($scrollPosition)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    add()
                    scrollPosition.scrollTo(edge: .bottom)
                } label: {
                    Label("Add Space", systemImage: symbol).labelStyle(.titleAndIcon)
                }.id("Add Space")
            }
        }
    }
}
#endif

#if os(iOS)
public struct SettingsMobileAppPage<Card: View, Icon: View, History: View, About: View>: View {
    let name: String
    let card: () -> Card
    let icon: () -> Icon
    let history: () -> History
    let about: () -> About

    public init(_ name: String, @ViewBuilder card: @escaping () -> Card,
                @ViewBuilder icon: @escaping () -> Icon, @ViewBuilder history: @escaping () -> History,
                @ViewBuilder about: @escaping () -> About) {
        self.name = name
        self.card = card
        self.icon = icon
        self.history = history
        self.about = about
    }

    public var body: some View {
        Form {
            Section { card().frame(maxWidth: .infinity) }
            Section {
                SettingsInstalledApp(name, icon: icon)
                SettingsVersionRows()
            }
            SettingsAboutSection(appName: name) {
                NavigationLink("What’s New…", destination: history)
                    .accessibilityIdentifier("workspace.history")
                NavigationLink("About \(name)", destination: about)
            }
        }.navigationTitle("My \(name)").navigationBarTitleDisplayMode(.inline)
    }
}
#endif
