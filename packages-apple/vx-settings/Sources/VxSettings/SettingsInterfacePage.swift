#if os(macOS)
import SwiftUI

/// The host supplies preferences and applies platform and window changes.
public struct SettingsInterfacePage<Extra: View>: View {
    @Binding var appearance: String
    @Binding var sidebarPosition: String
    @Binding var glass: Bool
    @Binding var glassHeaders: Bool
    @Binding var spaceTint: Bool
    @Binding var compact: Bool
    @Binding var focusedHeaderOnly: Bool
    @Binding var dividerGrip: Bool
    @Binding var docked: Bool
    let features: WorkspaceSettings
    let apply: (String) -> Void
    let customizeTabs: (() -> Void)?
    let extra: () -> Extra

    public init(features: WorkspaceSettings = .init(customizableTabs: true), appearance: Binding<String>, position: Binding<String>, docked: Binding<Bool>,
                glass: Binding<Bool>, glassHeaders: Binding<Bool>, tint: Binding<Bool>,
                compact: Binding<Bool>, focusedHeaderOnly: Binding<Bool>, dividerGrip: Binding<Bool>,
                apply: @escaping (String) -> Void = { _ in }, customizeTabs: (() -> Void)? = nil,
                @ViewBuilder extra: @escaping () -> Extra = { EmptyView() }) {
        self.features = features
        _appearance = appearance
        _sidebarPosition = position
        _docked = docked
        _glass = glass
        _glassHeaders = glassHeaders
        _spaceTint = tint
        _compact = compact
        _focusedHeaderOnly = focusedHeaderOnly
        _dividerGrip = dividerGrip
        self.apply = apply
        self.customizeTabs = customizeTabs
        self.extra = extra
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .leading, spacing: 9) {
                    heading("Appearance").id("Appearance")
                    VStack(alignment: .leading, spacing: 0) {
                        SettingsAppearance(appearance: $appearance, glass: $glass, apply: apply)
                        Divider()
                        switchRow("Tint with Space theme", isOn: $spaceTint).id("Tint with Space theme")
                        if features.splitPanes {
                            Divider()
                            switchRow("Use glass for pane headers", isOn: $glassHeaders).id("Use glass for pane headers")
                        }
                    }
                    .modifier(InterfaceCard())
                    Label("Auto follows your Mac. A Space can use its own appearance.", systemImage: "info.circle")
                        .font(.callout).foregroundStyle(.secondary).padding(.horizontal, 10)
                }
                VStack(alignment: .leading, spacing: 9) {
                    heading("Toolbar").id("Toolbar")
                    VStack(spacing: 0) {
                        settingRow(features.layoutTitle) {
                            SettingsTabLayout(position: $sidebarPosition, title: features.layoutTitle)
                        }.frame(minHeight: 44).id(features.layoutTitle)
                        Divider()
                        settingRow("Sidebar behavior") {
                            SettingsSidebarBehavior(docked: $docked).labelsHidden().menuStyle(.borderlessButton).fixedSize()
                        }.frame(minHeight: 38).id("Sidebar behavior")
                        if features.customizableTabs, let customizeTabs {
                            Divider()
                            Button(action: customizeTabs) {
                            settingRow("Customize tabs") {
                                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                            }
                            .frame(minHeight: 38)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .id("Customize tabs")
                        }
                    }.modifier(InterfaceCard())
                }
                if features.splitPanes {
                    VStack(alignment: .leading, spacing: 9) {
                        heading("Panes").id("Panes")
                        VStack(spacing: 0) {
                            settingRow("Pane style") {
                                SettingsSegments("Pane style", selection: $compact, options: [
                                    (false, "Comfortable", "rectangle.grid.2x2"), (true, "Compact", "square.grid.2x2"),
                                ])
                            }.frame(minHeight: 44).id("Pane style")
                            Divider()
                            settingRow("Pane header behavior") {
                                Picker("Pane header behavior", selection: $focusedHeaderOnly) {
                                    Text("Always show").tag(false)
                                    Text("Focused pane only").tag(true)
                                }.labelsHidden().menuStyle(.borderlessButton).fixedSize()
                            }.frame(minHeight: 38).id("Pane header behavior")
                            Divider()
                            switchRow("Show divider handles", isOn: $dividerGrip).id("Show divider handles")
                        }.modifier(InterfaceCard())
                    }
                }
                extra()
            }
            .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 20)
        }
        .toggleStyle(.switch)
    }

    private func settingRow<Control: View>(_ title: String, @ViewBuilder control: () -> Control) -> some View {
        HStack {
            Text(title)
            Spacer()
            control()
        }
    }

    private func switchRow(_ title: String, isOn: Binding<Bool>) -> some View {
        settingRow(title) {
            Toggle(title, isOn: isOn).labelsHidden().controlSize(.mini)
        }.frame(minHeight: 38)
    }

    private func heading(_ title: String) -> some View {
        Text(title).font(.headline).padding(.leading, 10)
    }

    private struct InterfaceCard: ViewModifier {
        func body(content: Content) -> some View {
            content.padding(.horizontal, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
        }
    }

}
#endif
