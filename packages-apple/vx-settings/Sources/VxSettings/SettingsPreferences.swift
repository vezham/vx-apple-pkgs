import SwiftUI
#if os(macOS)

/// The app supplies the live appearance binding and applies changes to its windows.
public struct SettingsAppearance: View {
    @Binding var appearance: String
    @Binding var glass: Bool
    let apply: (String) -> Void

    public init(appearance: Binding<String>, glass: Binding<Bool>, apply: @escaping (String) -> Void) {
        _appearance = appearance
        _glass = glass
        self.apply = apply
    }

    public var body: some View {
        HStack(spacing: 17) {
            VStack(alignment: .leading, spacing: 9) {
                Text("Color scheme").foregroundStyle(.secondary).id("Color scheme")
                HStack(spacing: 12) {
                    appearanceChoice("Auto", value: "")
                    appearanceChoice("Light", value: "light")
                    appearanceChoice("Dark", value: "dark")
                }
            }
            Divider()
            VStack(alignment: .leading, spacing: 9) {
                Text("Interface style").foregroundStyle(.secondary).id("Interface style")
                HStack(spacing: 12) {
                    styleChoice("Classic", translucent: false)
                    styleChoice("Glass", translucent: true)
                }
            }
        }
        .padding(.horizontal, 5)
        .padding(.top, 12).padding(.bottom, 8)
    }

    private func styleChoice(_ title: String, translucent: Bool) -> some View {
        choice(title, selected: glass == translucent, action: { glass = translucent }) {
            Circle().fill(.white.opacity(translucent ? 0.86 : 1)).frame(width: 40, height: 40)
        }
    }

    private func appearanceChoice(_ title: String, value: String) -> some View {
        choice(title, selected: appearance == value, action: {
            appearance = value
            apply(value)
        }) { appearancePreview(value) }
    }

    private func choice<Preview: View>(_ title: String, selected: Bool, action: @escaping () -> Void,
                                       @ViewBuilder preview: () -> Preview) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    LinearGradient(colors: [.cyan, .blue, Color(red: 0.02, green: 0.24, blue: 0.66)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Rectangle().fill(.white.opacity(0.11)).rotationEffect(.degrees(32)).offset(x: -55)
                    Rectangle().fill(.black.opacity(0.10)).rotationEffect(.degrees(45)).offset(x: 75)
                    preview()
                }
                    .frame(minWidth: 75, maxWidth: 109)
                    .frame(height: 84)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay {
                        RoundedRectangle(cornerRadius: 15)
                            .strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 2)
                            .padding(-4)
                    }
                Text(title).font(.callout.weight(selected ? .semibold : .regular))
                    .foregroundStyle(selected ? .primary : .secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title) appearance")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func appearancePreview(_ value: String) -> some View {
        miniatureWindow(dark: value == "dark")
            .overlay {
                if value.isEmpty {
                    miniatureWindow(dark: true)
                        .mask(alignment: .trailing) {
                            Path { path in
                                path.move(to: CGPoint(x: 27, y: 0))
                                path.addLine(to: CGPoint(x: 44, y: 0))
                                path.addLine(to: CGPoint(x: 44, y: 41))
                                path.addLine(to: CGPoint(x: 14, y: 41))
                                path.closeSubpath()
                            }
                        }
                }
            }
            .accessibilityHidden(true)
    }

    private func miniatureWindow(dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 2) {
                ForEach([Color.red, .yellow, .green], id: \.self) { color in
                    Circle().fill(color).frame(width: 4, height: 4)
                }
            }
            RoundedRectangle(cornerRadius: 3).fill(dark ? Color.black.opacity(0.65) : Color.white.opacity(0.8))
                .frame(height: 14)
            HStack(spacing: 3) {
                RoundedRectangle(cornerRadius: 3).fill(dark ? Color.black.opacity(0.5) : Color.white.opacity(0.6))
                RoundedRectangle(cornerRadius: 3).fill(dark ? Color.black.opacity(0.5) : Color.white.opacity(0.6))
            }.frame(height: 10)
        }
        .padding(4)
        .frame(width: 44, height: 41)
        .background(dark ? Color(red: 0.12, green: 0.16, blue: 0.26) : Color(red: 0.77, green: 0.88, blue: 0.97),
                    in: RoundedRectangle(cornerRadius: 6))
        .overlay {
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(.black.opacity(0.18), lineWidth: 0.5)
        }
    }
}

/// Keep symbols and labels together even in narrow windows.
public struct SettingsSegments<Value: Hashable>: View {
    let title: String
    let selection: Binding<Value>
    let options: [(value: Value, title: String, symbol: String)]

    public init(_ title: String, selection: Binding<Value>, options: [(value: Value, title: String, symbol: String)]) {
        self.title = title
        self.selection = selection
        self.options = options
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                Button {
                    selection.wrappedValue = option.value
                } label: {
                    Label(option.title, systemImage: option.symbol)
                        .labelStyle(.titleAndIcon)
                        .padding(.horizontal, 10).frame(height: 24)
                        .background {
                            if selection.wrappedValue == option.value {
                                Capsule().fill(Color(nsColor: .controlBackgroundColor))
                                    .overlay { Capsule().strokeBorder(.primary.opacity(0.22), lineWidth: 0.5) }
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(.primary.opacity(0.07), in: Capsule())
        .accessibilityRepresentation {
            Picker(title, selection: selection) {
                ForEach(options, id: \.value) { Text($0.title).tag($0.value) }
            }
            .pickerStyle(.segmented)
        }
    }
}

#endif

public struct SettingsSyncRows: View {
    let folder: String?
    let status: String
    let lastSynced: Date?
    let canSync: Bool
    let choose: () -> Void
    let sync: () -> Void

    public init(folder: String?, status: String, lastSynced: Date?, canSync: Bool,
                choose: @escaping () -> Void, sync: @escaping () -> Void) {
        self.folder = folder
        self.status = status
        self.lastSynced = lastSynced
        self.canSync = canSync
        self.choose = choose
        self.sync = sync
    }

    public var body: some View {
        LabeledContent("Folder", value: folder ?? "Not configured").id("Folder")
        LabeledContent("Status", value: status).id("Status")
        if let lastSynced {
            LabeledContent("Last synced", value: lastSynced.formatted(.relative(presentation: .named))).id("Last synced")
        }
        Button("Choose Shared Folder…", systemImage: "folder", action: choose).id("Choose Shared Folder…")
        Button("Sync Now", systemImage: "arrow.triangle.2.circlepath", action: sync)
            .id("Sync Now").disabled(!canSync)
    }
}

public struct SettingsVersionRows: View {
    let bundle: Bundle

    public init(bundle: Bundle = .main) { self.bundle = bundle }

    public var body: some View {
        LabeledContent("Version", value: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown").id("Version")
        LabeledContent("Build", value: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "Unknown").id("Build")
    }
}
