#if os(macOS)
import SwiftUI

/// Edits a draft. The host supplies its icon picker, optional fields and switcher,
/// and owns the commit and cancellation policy.
public struct WorkspaceSpaceForm<Icon: View, Fields: View, Footer: View, CancelLabel: View>: View {
    @Binding private var name: String
    @FocusState private var nameFocused: Bool
    private let details: String
    private let canCreate: Bool
    private let create: () -> Void
    private let cancel: () -> Void
    private let icon: Icon
    private let fields: Fields
    private let footer: Footer
    private let cancelLabel: CancelLabel

    public init(name: Binding<String>, details: String, canCreate: Bool = true,
                create: @escaping () -> Void, cancel: @escaping () -> Void,
                @ViewBuilder icon: () -> Icon,
                @ViewBuilder fields: () -> Fields = { EmptyView() },
                @ViewBuilder footer: () -> Footer = { EmptyView() },
                @ViewBuilder cancelLabel: () -> CancelLabel = { Text("Cancel") }) {
        _name = name
        self.details = details
        self.canCreate = canCreate
        self.create = create
        self.cancel = cancel
        self.icon = icon()
        self.fields = fields()
        self.footer = footer()
        self.cancelLabel = cancelLabel()
    }

    private var valid: Bool { canCreate && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    public var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 12) {
                    spaceIllustration
                        .padding(.top, 32)
                        .accessibilityHidden(true)
                    Text("Create a Space").font(.title3.bold()).padding(.top, 4)
                    Text(details)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 20)
                    HStack(spacing: 8) {
                        icon
                        TextField("Space name…", text: $name)
                            .textFieldStyle(.plain)
                            .focused($nameFocused)
                            .task {
                                await Task.yield()
                                guard !Task.isCancelled else { return }
                                nameFocused = true
                            }
                            .onSubmit { if valid { create() } }
                    }
                    .workspaceCreationRow()
                    fields
                }
                .padding(.horizontal, 14)
            }
            Spacer(minLength: 10)
            VStack(spacing: 12) {
                Button(action: create) {
                    Text("Create Space").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
                .disabled(!valid)
                .keyboardShortcut(.defaultAction)
                Button(action: cancel) { cancelLabel }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 20)
            footer
        }
    }

    private var spaceIllustration: some View {
        ZStack {
            illustrationCard("🌴").rotationEffect(.degrees(-15)).offset(x: -19, y: 2)
            illustrationCard("📚").rotationEffect(.degrees(15)).offset(x: 19, y: 2)
            illustrationCard("💻")
        }
        .frame(width: 76, height: 48)
    }

    private func illustrationCard(_ emoji: String) -> some View {
        Text(emoji).font(.system(size: 22))
            .frame(width: 32, height: 42)
            .background(.white, in: .rect(cornerRadius: 3))
            .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
    }
}

public extension View {
    func workspaceCreationRow() -> some View {
        self.padding(10)
            .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
            .background(.primary.opacity(0.08), in: .rect(cornerRadius: 8))
    }
}
#endif
