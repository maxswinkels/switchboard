import SwiftUI

struct EntryRowView: View {
    @Binding var entry: HostEntry
    var onDelete: () -> Void
    var onDuplicate: () -> Void
    var onEdit: () -> Void

    @State private var isHovered = false
    @State private var showDeleteConfirm = false

    private var hasValidationError: Bool {
        !entry.domain.isEmpty && !entry.isValid
    }

    var body: some View {
        HStack(spacing: 0) {
            Toggle("", isOn: $entry.isEnabled)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
                .tint(.green)
                .padding(.trailing, 14)

            // IP
            Text(entry.ip.isEmpty ? "127.0.0.1" : entry.ip)
                .font(.system(size: NSFont.systemFontSize - 1, design: .monospaced))
                .foregroundColor(entry.ip.isEmpty ? .secondary.opacity(0.3) : .secondary)
                .frame(width: 120, alignment: .leading)
                .opacity(entry.isEnabled ? 1.0 : 0.35)

            Text("→")
                .font(.caption)
                .foregroundColor(.secondary.opacity(0.5))
                .padding(.horizontal, 8)

            // Domain
            Text(entry.domain.isEmpty ? "domain.com" : entry.domain)
                .font(.system(size: NSFont.systemFontSize - 1, weight: .medium, design: .monospaced))
                .foregroundColor(entry.domain.isEmpty ? .secondary.opacity(0.3) : .primary)
                .opacity(entry.isEnabled ? 1.0 : 0.35)

            Spacer(minLength: 8)

            if hasValidationError && entry.isEnabled {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 10))
                    .foregroundColor(.orange)
                    .help(!entry.isValidIP ? "Invalid IP address" : "Invalid domain name")
                    .padding(.trailing, 6)
            }

            HStack(spacing: 4) {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color(.controlBackgroundColor).opacity(0.001))
                        )
                }
                .buttonStyle(.plain)
                .opacity(isHovered ? 1.0 : 0.0)
                .help("Edit")

                Button(action: { showDeleteConfirm = true }) {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color(.controlBackgroundColor).opacity(0.001))
                        )
                }
                .buttonStyle(.plain)
                .opacity(isHovered ? 1.0 : 0.0)
                .help("Delete")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isHovered
                    ? Color(.unemphasizedSelectedContentBackgroundColor).opacity(0.5)
                    : Color(.controlBackgroundColor)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(
                            hasValidationError && entry.isEnabled ? Color.orange.opacity(0.4) : Color.clear,
                            lineWidth: 1
                        )
                )
        )
        .onHover { isHovered = $0 }
        .contextMenu {
            Button("Edit") { onEdit() }
            Button("Duplicate") { onDuplicate() }
            Button(entry.isEnabled ? "Disable" : "Enable") {
                entry.isEnabled.toggle()
            }
            Divider()
            Button("Delete", role: .destructive) { showDeleteConfirm = true }
        }
        .alert("Delete Entry", isPresented: $showDeleteConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { onDelete() }
        } message: {
            if entry.domain.isEmpty {
                Text("Delete this empty entry?")
            } else {
                Text("Delete \(entry.domain)?")
            }
        }
    }
}
