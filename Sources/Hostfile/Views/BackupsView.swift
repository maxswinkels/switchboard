import SwiftUI

struct BackupsView: View {
    var onRestore: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var backups: [HostsFileManager.Backup] = []
    @State private var selectedBackup: HostsFileManager.Backup?
    @State private var previewContent: String?
    @State private var showRestoreConfirm = false
    @State private var showDeleteConfirm = false
    @State private var alertMessage = ""
    @State private var showAlert = false

    private let manager = HostsFileManager()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Backups")
                        .font(.title3)
                        .fontWeight(.semibold)
                    Text("\(backups.count) backups stored")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()

                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            Divider()

            if backups.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 32, weight: .light))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("No backups yet")
                        .font(.callout)
                        .foregroundColor(.secondary)
                    Text("A backup is created automatically each time you save.")
                        .font(.caption)
                        .foregroundColor(.secondary.opacity(0.5))
                }
                Spacer()
            } else {
                HSplitView {
                    // Backup list
                    List(backups, selection: $selectedBackup) { backup in
                        BackupRow(backup: backup)
                            .tag(backup)
                    }
                    .listStyle(.plain)
                    .frame(minWidth: 260)
                    .onChange(of: selectedBackup) { newValue in
                        loadPreview(for: newValue)
                    }

                    // Preview pane
                    VStack(spacing: 0) {
                        if let content = previewContent, let backup = selectedBackup {
                            HStack {
                                Text(backup.formattedDate)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Button("Restore") { showRestoreConfirm = true }
                                    .buttonStyle(.borderedProminent)
                                    .controlSize(.small)
                                Button(role: .destructive, action: { showDeleteConfirm = true }) {
                                    Image(systemName: "trash")
                                }
                                .controlSize(.small)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)

                            Divider()

                            ScrollView {
                                Text(content)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.primary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(12)
                                    .textSelection(.enabled)
                            }
                        } else {
                            Spacer()
                            Text("Select a backup to preview")
                                .font(.callout)
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                    }
                    .frame(minWidth: 300)
                }
            }
        }
        .background(Color(.windowBackgroundColor))
        .alert("Restore Backup", isPresented: $showRestoreConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Restore") { restoreSelected() }
        } message: {
            Text("This will replace /etc/hosts with the selected backup. A backup of the current file will be created first.")
        }
        .alert("Delete Backup", isPresented: $showDeleteConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { deleteSelected() }
        } message: {
            Text("Delete this backup permanently?")
        }
        .alert("Backups", isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
        .onAppear { refreshBackups() }
        .frame(minWidth: 600, minHeight: 400)
    }

    private func refreshBackups() {
        backups = manager.listBackups()
    }

    private func loadPreview(for backup: HostsFileManager.Backup?) {
        guard let backup = backup else {
            previewContent = nil
            return
        }
        previewContent = try? String(contentsOfFile: backup.path, encoding: .utf8)
    }

    private func restoreSelected() {
        guard let backup = selectedBackup else { return }
        do {
            try manager.restoreBackup(backup)
            alertMessage = "Backup restored successfully. DNS cache flushed."
            showAlert = true
            refreshBackups()
            onRestore?()
        } catch {
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }

    private func deleteSelected() {
        guard let backup = selectedBackup else { return }
        do {
            try manager.deleteBackup(backup)
            selectedBackup = nil
            previewContent = nil
            refreshBackups()
        } catch {
            alertMessage = "Failed to delete: \(error.localizedDescription)"
            showAlert = true
        }
    }
}

struct BackupRow: View {
    let backup: HostsFileManager.Backup

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(backup.formattedDate)
                .font(.system(size: 12, weight: .medium))
            Text(backup.formattedSize)
                .font(.system(size: 10))
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

extension HostsFileManager.Backup: Hashable {
    static func == (lhs: HostsFileManager.Backup, rhs: HostsFileManager.Backup) -> Bool {
        lhs.id == rhs.id
    }
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
