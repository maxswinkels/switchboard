import SwiftUI

/// Sheet for managing the reusable IP addresses that can be picked when adding
/// a host entry. Rows are edited inline; every change persists immediately
/// through the view model. Driven entirely by `HostsViewModel`.
struct ManageIPsView: View {
    @ObservedObject var viewModel: HostsViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("IP Addresses")
                        .font(.title3)
                        .fontWeight(.semibold)
                    Text("\(viewModel.savedIPs.count) saved")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button(action: { viewModel.addSavedIP() }) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 30, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.controlBackgroundColor))
                        )
                }
                .buttonStyle(.plain)
                .help("Add IP address")

                Button(action: {
                    viewModel.cleanupSavedIPs()
                    dismiss()
                }) {
                    Text("Done")
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.accentColor)
                        )
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            Divider()

            if viewModel.savedIPs.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "network")
                        .font(.system(size: 32, weight: .light))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("No saved IP addresses")
                        .font(.callout)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    Text("Add addresses you reuse, then pick them when creating a host entry.")
                        .font(.caption)
                        .foregroundColor(.secondary.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 280)
                }
                Spacer()
            } else {
                // Column labels
                HStack(spacing: 10) {
                    Text("LABEL")
                        .frame(width: 150, alignment: .leading)
                    Text("IP ADDRESS")
                    Spacer()
                }
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary.opacity(0.5))
                .tracking(0.5)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 6)

                List {
                    ForEach(viewModel.savedIPs) { ip in
                        SavedIPRow(
                            ip: viewModel.bindingForSavedIP(id: ip.id),
                            onDelete: { viewModel.deleteSavedIP(ip) }
                        )
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 2, leading: 12, bottom: 2, trailing: 12))
                        .listRowBackground(Color.clear)
                    }
                    .onMove { viewModel.moveSavedIP(from: $0, to: $1) }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .frame(minWidth: 440, minHeight: 380)
        .background(Color(.windowBackgroundColor))
    }
}

private struct SavedIPRow: View {
    @Binding var ip: SavedIP
    var onDelete: () -> Void

    @State private var isHovered = false

    private var hasError: Bool {
        !ip.address.trimmingCharacters(in: .whitespaces).isEmpty && !ip.isValidAddress
    }

    var body: some View {
        HStack(spacing: 10) {
            field {
                EditableTextField(placeholder: "Label (optional)", text: $ip.label)
            }
            .frame(width: 150)

            field {
                EditableTextField(placeholder: "127.0.0.1", text: $ip.address)
            }

            Spacer(minLength: 4)

            if hasError {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 10))
                    .foregroundColor(.orange)
                    .help("Invalid IP address")
            }

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(isHovered ? 1.0 : 0.0)
            .help("Remove")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isHovered
                    ? Color(.unemphasizedSelectedContentBackgroundColor).opacity(0.5)
                    : Color(.controlBackgroundColor)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(hasError ? Color.orange.opacity(0.4) : Color.clear, lineWidth: 1)
                )
        )
        .onHover { isHovered = $0 }
    }

    @ViewBuilder
    private func field<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(.textBackgroundColor).opacity(0.6))
            )
    }
}
