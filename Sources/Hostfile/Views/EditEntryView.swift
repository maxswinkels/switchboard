import SwiftUI

struct EditEntryView: View {
    @Binding var entry: HostEntry
    var isNew: Bool
    @Environment(\.dismiss) private var dismiss

    @State private var ip: String = ""
    @State private var domain: String = ""

    private var isValid: Bool {
        !ip.isEmpty && !domain.isEmpty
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
                    HStack(spacing: 0) {
                        EditableTextField(placeholder: "127.0.0.1", text: $ip)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(.controlBackgroundColor))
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
                Button(action: {
                    if isNew {
                        // Remove the empty entry on cancel
                        entry.domain = ""
                    }
                    dismiss()
                }) {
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
        .onAppear {
            ip = entry.ip
            domain = entry.domain
        }
    }
}
