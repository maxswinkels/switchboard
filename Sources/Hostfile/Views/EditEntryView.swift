import SwiftUI

struct EditEntryView: View {
    @Binding var entry: HostEntry
    var isNew: Bool
    var savedIPs: [SavedIP] = []
    var onSaveIP: (String) -> Void = { _ in }
    var onManageIPs: () -> Void = {}
    @Environment(\.dismiss) private var dismiss

    @State private var ip: String = ""
    @State private var domain: String = ""
    @State private var showIPMenu = false
    @State private var ipFieldFrame: CGRect = .zero

    private var trimmedIP: String {
        ip.trimmingCharacters(in: .whitespaces)
    }

    private var canSaveCurrentIP: Bool {
        !trimmedIP.isEmpty
            && HostEntry.isValidIP(trimmedIP)
            && !savedIPs.contains { $0.address.trimmingCharacters(in: .whitespaces) == trimmedIP }
    }

    private var isValid: Bool {
        !ip.isEmpty && !domain.isEmpty
    }

    /// Only valid addresses are offered for selection.
    private var pickableIPs: [SavedIP] {
        savedIPs.filter { $0.isValidAddress }
    }

    private func closeMenu() {
        withAnimation(.easeOut(duration: 0.14)) { showIPMenu = false }
    }

    // Chevron that toggles the custom dropdown.
    private var ipMenuToggle: some View {
        Button {
            withAnimation(.easeOut(duration: 0.14)) { showIPMenu.toggle() }
        } label: {
            Image(systemName: "chevron.down")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondary)
                .rotationEffect(.degrees(showIPMenu ? 180 : 0))
                .frame(width: 18, height: 18)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Pick a saved IP address")
    }

    // App-styled dropdown panel listing saved IPs + actions.
    private var ipDropdown: some View {
        VStack(alignment: .leading, spacing: 0) {
            if pickableIPs.isEmpty {
                Text("No saved addresses")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
            } else {
                ForEach(pickableIPs) { saved in
                    DropdownButton {
                        ip = saved.address
                        closeMenu()
                    } content: {
                        HStack(spacing: 8) {
                            Text(saved.displayName)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(saved.address)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }

            if canSaveCurrentIP {
                if !pickableIPs.isEmpty { dropdownDivider }
                DropdownButton {
                    onSaveIP(trimmedIP)
                    closeMenu()
                } content: {
                    Label("Save “\(trimmedIP)”", systemImage: "plus.circle")
                        .font(.system(size: 12))
                        .foregroundColor(.primary)
                }
            }

            dropdownDivider
            DropdownButton {
                closeMenu()
                onManageIPs()
            } content: {
                Label("Manage IP Addresses…", systemImage: "slider.horizontal.3")
                    .font(.system(size: 12))
                    .foregroundColor(.primary)
            }
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(.windowBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.28), radius: 14, y: 6)
    }

    private var dropdownDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(height: 1)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(isNew ? "New Entry" : "Edit Entry")
                    .font(.title3)
                    .fontWeight(.semibold)
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)
            .padding(.bottom, 18)

            // Fields
            VStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("IP ADDRESS")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                        .tracking(0.5)
                    HStack(spacing: 6) {
                        EditableTextField(placeholder: "127.0.0.1", text: $ip)
                        ipMenuToggle
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(.controlBackgroundColor))
                    )
                    .background(
                        GeometryReader { g in
                            Color.clear
                                .onAppear { ipFieldFrame = g.frame(in: .global) }
                                .onChange(of: g.frame(in: .global)) { ipFieldFrame = $0 }
                        }
                    )
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("DOMAIN")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                        .tracking(0.5)
                    HStack(spacing: 0) {
                        EditableTextField(placeholder: "domain.com", text: $domain, isBold: true)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(.controlBackgroundColor))
                    )
                }
            }
            .padding(.horizontal, 24)

            Spacer().frame(height: 20)

            Divider()

            // Footer buttons
            HStack {
                Button(action: { dismiss() }) {
                    Text("Cancel")
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.controlBackgroundColor))
                        )
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)

                Button(action: {
                    entry.ip = ip
                    entry.domain = domain
                    dismiss()
                }) {
                    Text(isNew ? "Add" : "Save")
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(isValid ? Color.accentColor : Color.accentColor.opacity(0.4))
                        )
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
                .disabled(!isValid)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .frame(width: 360)
        .background(Color(.windowBackgroundColor))
        // Floating dropdown: overlays the content below the IP field, so the
        // sheet height never changes when it opens. The IP field's global frame
        // is converted into the overlay's local space for positioning.
        .overlay {
            GeometryReader { proxy in
                if showIPMenu {
                    let origin = proxy.frame(in: .global).origin
                    ZStack(alignment: .topLeading) {
                        // Tap anywhere else to dismiss.
                        Color.black.opacity(0.001)
                            .contentShape(Rectangle())
                            .onTapGesture { closeMenu() }
                        ipDropdown
                            .frame(width: ipFieldFrame.width)
                            .offset(
                                x: ipFieldFrame.minX - origin.x,
                                y: ipFieldFrame.maxY - origin.y + 4
                            )
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
        }
        .onAppear {
            ip = entry.ip
            domain = entry.domain
        }
    }
}

// A dropdown row with a hover highlight, matching the app's dark styling.
private struct DropdownButton<Content: View>: View {
    var action: () -> Void
    @ViewBuilder var content: () -> Content
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            content()
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(hovered ? Color.primary.opacity(0.1) : Color.clear)
                        .padding(.horizontal, 4)
                )
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}
