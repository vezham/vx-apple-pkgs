import SwiftUI

/// Use the same options for the settings controls, their search results and commands.
public struct WorkspaceSettings: Sendable {
    public let tabs: Bool
    public let splitPanes: Bool
    public let customizableTabs: Bool
    public let numberedItems: Bool
    public var layoutTitle: String { tabs ? "Tab layout" : "Sidebar position" }

    public init(tabs: Bool = true, splitPanes: Bool = true, customizableTabs: Bool = false,
                numberedItems: Bool = true) {
        self.tabs = tabs
        self.splitPanes = splitPanes
        self.customizableTabs = tabs && customizableTabs
        self.numberedItems = tabs && numberedItems
    }

    public func interface(extra: [String] = []) -> SettingsPane {
        var items = ["Appearance", "Color scheme", "Interface style", "Tint with Space theme"]
        if splitPanes { items.append("Use glass for pane headers") }
        items += ["Toolbar", layoutTitle, "Sidebar behavior"]
        if customizableTabs { items.append("Customize tabs") }
        if splitPanes { items += ["Panes", "Pane style", "Pane header behavior", "Show divider handles"] }
        return SettingsPane(id: "interface", title: "Interface", symbol: "macwindow",
                            color: .blue, items: items + extra)
    }

    public func spaces(extra: [String] = []) -> SettingsPane {
        var items = ["Add Space"]
        if numberedItems { items.insert(Self.shortcutTitle, at: 0) }
        return SettingsPane(id: "spaces", title: "Spaces", symbol: "square.stack.fill",
                            color: .purple, items: items + extra)
    }

    public static let shortcutTitle = "Use Command-1–9 for Spaces and Control-1–9 for tabs"

    public static func app(title: String, symbol: String = "app", color: Color = .gray,
                           details: [String]) -> SettingsPane {
        SettingsPane(id: "app", title: title, symbol: symbol, color: color,
                     items: ["Membership card", "Version", "Build", "View app details…"] + details)
    }

    public static func general(items: [String], children: [SettingsPane] = []) -> SettingsPane {
        SettingsPane(id: "general", title: "General", symbol: "gearshape.fill", color: .gray,
                     items: items, children: children)
    }

    public static func sync(extra: [String] = []) -> SettingsPane {
        SettingsPane(id: "sync", title: "Sync", symbol: "arrow.triangle.2.circlepath", color: .cyan,
                     items: ["Folder", "Status", "Last synced", "Choose Shared Folder…", "Sync Now"] + extra)
    }

    public static func catalog(_ groups: [[SettingsPane]], aliases: [String: String] = [:]) -> SettingsCatalog {
        let layout = "toolbar sidebar position above below top left right bottom"
        let common = [
            "Membership card": "issued anniversary stamps",
            "View app details…": "about version credits",
            "Tab layout": layout, "Sidebar position": layout,
            "Sidebar behavior": "toolbar always show dock hide hover reveal",
            "Color scheme": "appearance colour light dark auto",
            "Interface style": "liquid glass classic",
            "Tint with Space theme": "folder list theme",
            "Customize tabs": "toolbar",
            "Show divider handles": "customize panes split",
            "Software Update": "updates sparkle install on quit relaunch now when idle",
            "Check for Updates…": "check now last checked",
            "Check frequency": "hourly daily weekly schedule"
        ]
        return SettingsCatalog(groups, aliases: common.merging(aliases) { $0 + " " + $1 })
    }
}

#if os(macOS)
public struct SettingsAppDetails: View {
    let name: String
    let show: () -> Void

    public init(_ name: String, show: @escaping () -> Void) {
        self.name = name
        self.show = show
    }

    public var body: some View {
        SettingsAboutSection(appName: name) {
            Button("View app details…", action: show).id("View app details…")
        }
    }
}
#elseif os(iOS)
public struct SettingsMobileInterface: View {
    private let features: WorkspaceSettings
    @Binding private var appearance: String
    @Binding private var glass: Bool
    @Binding private var compact: Bool
    @Binding private var focused: Bool
    @Binding private var grips: Bool

    public init(features: WorkspaceSettings = .init(), appearance: Binding<String>,
                glass: Binding<Bool> = .constant(true), compact: Binding<Bool> = .constant(false),
                focused: Binding<Bool> = .constant(false), grips: Binding<Bool> = .constant(true)) {
        self.features = features
        _appearance = appearance
        _glass = glass
        _compact = compact
        _focused = focused
        _grips = grips
    }

    public var body: some View {
        Form {
            Picker("Color scheme", selection: $appearance) {
                Text("Automatic").tag("system")
                Text("Light").tag("light")
                Text("Dark").tag("dark")
            }.pickerStyle(.inline)
            if features.splitPanes {
                Section("Panes") {
                    Toggle("Use glass for pane headers", isOn: $glass)
                    Toggle("Compact panes", isOn: $compact)
                    Toggle("Show only the focused header", isOn: $focused)
                    Toggle("Show divider handles", isOn: $grips)
                }
            }
        }.navigationTitle("Interface")
    }
}
#endif
