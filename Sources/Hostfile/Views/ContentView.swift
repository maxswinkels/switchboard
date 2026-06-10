import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class HostsViewModel: ObservableObject {
    @Published var entries: [HostEntry] = []
    @Published var searchText = ""
    @Published var alertMessage = ""
    @Published var showAlert = false
    @Published var isSuccess = false
    @Published var hasUnsavedChanges = false
    @Published var toastMessage = ""
    @Published var showToast = false
    @Published var showExportPanel = false
    @Published var showImportPanel = false
    @Published var editingEntryID: UUID? = nil
    @Published var showEditSheet = false
    @Published var savedIPs: [SavedIP] = []
    @Published var showManageIPs = false
    // Set when the user jumps from the entry editor to the IP manager, so the
    // manager opens only after the editor sheet has fully dismissed.
    private var pendingManageIPs = false

    private let manager = HostsFileManager()
    private let ipStore = IPAddressStore()

    init() {
        loadSavedIPs()
    }

    var filteredEntries: [HostEntry] {
        if searchText.isEmpty {
            return entries
        }
        return entries.filter {
            $0.domain.localizedCaseInsensitiveContains(searchText) ||
            $0.ip.localizedCaseInsensitiveContains(searchText)
        }
    }

    var enabledCount: Int {
        entries.filter { $0.isEnabled && !$0.domain.isEmpty }.count
    }

    var totalCount: Int {
        entries.count
    }

    var invalidCount: Int {
        entries.filter { $0.isEnabled && !$0.domain.isEmpty && !$0.isValid }.count
    }

    func load() {
        do {
            entries = try manager.load()
            hasUnsavedChanges = false
        } catch {
            showError(error.localizedDescription)
        }
    }

    func save() {
        let validEntries = entries.filter { !$0.domain.trimmingCharacters(in: .whitespaces).isEmpty }
        do {
            try manager.save(entries: validEntries)
            entries = validEntries
            hasUnsavedChanges = false
            showToastMessage("Saved successfully")
        } catch {
            showError(error.localizedDescription)
        }
    }

    func addEntry() {
        let newEntry = HostEntry()
        entries.insert(newEntry, at: 0)
        editingEntryID = newEntry.id
        showEditSheet = true
        markChanged()
    }

    func editEntry(_ entry: HostEntry) {
        editingEntryID = entry.id
        showEditSheet = true
    }

    /// Jump from the entry editor to the IP manager. Dismiss the editor first;
    /// `finishEditing()` (the editor sheet's onDismiss) opens the manager once
    /// the editor is fully gone, avoiding two sheets presenting at once.
    func requestManageIPsFromEditor() {
        pendingManageIPs = true
        showEditSheet = false
    }

    /// Runs when the entry editor sheet dismisses (any reason). Discards a
    /// brand-new entry the user never filled in, then performs any pending
    /// hand-off to the IP manager.
    func finishEditing() {
        if let id = editingEntryID,
           let entry = entries.first(where: { $0.id == id }),
           entry.domain.trimmingCharacters(in: .whitespaces).isEmpty {
            entries.removeAll { $0.id == id }
        }
        if pendingManageIPs {
            pendingManageIPs = false
            showManageIPs = true
        }
    }

    func duplicateEntry(_ entry: HostEntry) {
        let copy = HostEntry(domain: entry.domain, ip: entry.ip, isEnabled: entry.isEnabled)
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries.insert(copy, at: index + 1)
        } else {
            entries.append(copy)
        }
        markChanged()
    }

    func deleteEntry(_ entry: HostEntry) {
        entries.removeAll { $0.id == entry.id }
        markChanged()
    }

    func moveEntry(from source: IndexSet, to destination: Int) {
        entries.move(fromOffsets: source, toOffset: destination)
        markChanged()
    }

    func exportEntries() {
        do {
            let data = try manager.exportEntries(entries)
            let panel = NSSavePanel()
            panel.allowedContentTypes = [.json]
            panel.nameFieldStringValue = "switchboard-hosts.json"
            panel.title = "Export Host Entries"
            if panel.runModal() == .OK, let url = panel.url {
                try data.write(to: url)
            }
        } catch {
            showError("Export failed: \(error.localizedDescription)")
        }
    }

    func importEntries() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.title = "Import Host Entries"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                let imported = try manager.importEntries(from: data)
                entries.append(contentsOf: imported)
                markChanged()
                showToastMessage("Imported \(imported.count) entries")
            } catch {
                showError("Import failed: \(error.localizedDescription)")
            }
        }
    }

    func bindingForEntry(id: UUID) -> Binding<HostEntry> {
        Binding(
            get: {
                self.entries.first(where: { $0.id == id }) ?? HostEntry()
            },
            set: { newValue in
                if let index = self.entries.firstIndex(where: { $0.id == id }) {
                    self.entries[index] = newValue
                    self.markChanged()
                }
            }
        )
    }

    // MARK: - Saved IP addresses

    func loadSavedIPs() {
        if let stored = ipStore.load() {
            savedIPs = stored
        } else {
            // First launch: seed common addresses and persist them.
            savedIPs = IPAddressStore.defaultIPs
            ipStore.save(savedIPs)
        }
    }

    private func persistSavedIPs() {
        ipStore.save(savedIPs)
    }

    @discardableResult
    func addSavedIP(address: String = "", label: String = "") -> UUID {
        let ip = SavedIP(address: address, label: label)
        savedIPs.append(ip)
        persistSavedIPs()
        return ip.id
    }

    func deleteSavedIP(_ ip: SavedIP) {
        savedIPs.removeAll { $0.id == ip.id }
        persistSavedIPs()
    }

    func moveSavedIP(from source: IndexSet, to destination: Int) {
        savedIPs.move(fromOffsets: source, toOffset: destination)
        persistSavedIPs()
    }

    /// Drop rows that aren't a usable address — blank "add" rows the user never
    /// filled in, or invalid addresses that could never be picked successfully.
    func cleanupSavedIPs() {
        let cleaned = savedIPs.filter { $0.isValidAddress }
        if cleaned.count != savedIPs.count {
            savedIPs = cleaned
        }
        persistSavedIPs()
    }

    func bindingForSavedIP(id: UUID) -> Binding<SavedIP> {
        Binding(
            get: {
                self.savedIPs.first(where: { $0.id == id }) ?? SavedIP()
            },
            set: { newValue in
                if let index = self.savedIPs.firstIndex(where: { $0.id == id }) {
                    self.savedIPs[index] = newValue
                    self.persistSavedIPs()
                }
            }
        )
    }

    func markChanged() {
        hasUnsavedChanges = true
    }

    func showToastMessage(_ message: String) {
        toastMessage = message
        showToast = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            self.showToast = false
        }
    }

    private func showError(_ message: String) {
        isSuccess = false
        alertMessage = message
        showAlert = true
    }
}

struct ContentView: View {
    @ObservedObject var viewModel: HostsViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Switchboard")
                        .font(.title2)
                        .fontWeight(.semibold)
                    HStack(spacing: 4) {
                        Text("\(viewModel.enabledCount) of \(viewModel.totalCount) routes active")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        if viewModel.invalidCount > 0 {
                            Text("· \(viewModel.invalidCount) invalid")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }
                }

                Spacer()

                // Search
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                        .font(.system(size: 12))
                    EditableTextField(placeholder: "Search...", text: $viewModel.searchText)
                        .frame(width: 140)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(.controlBackgroundColor))
                )

                // Import
                Button(action: viewModel.importEntries) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.controlBackgroundColor))
                        )
                }
                .buttonStyle(.plain)
                .help("Import entries from JSON")

                // Export
                Button(action: viewModel.exportEntries) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.controlBackgroundColor))
                        )
                }
                .buttonStyle(.plain)
                .disabled(viewModel.entries.isEmpty)
                .help("Export entries to JSON")

                // Manage IP addresses
                Button(action: { viewModel.showManageIPs = true }) {
                    Image(systemName: "network")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.controlBackgroundColor))
                        )
                }
                .buttonStyle(.plain)
                .help("Manage IP addresses")

                // Add
                Button(action: viewModel.addEntry) {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.controlBackgroundColor))
                        )
                }
                .buttonStyle(.plain)
                .keyboardShortcut("n", modifiers: .command)
                .help("Add entry (⌘N)")
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 14)

            // Column labels
            if !viewModel.entries.isEmpty || !viewModel.searchText.isEmpty {
                HStack(spacing: 0) {
                    Text("")
                        .frame(width: 46)
                    Text("IP ADDRESS")
                        .frame(width: 120, alignment: .leading)
                    Text("")
                        .frame(width: 32)
                    Text("DOMAIN")
                    Spacer()
                }
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary.opacity(0.5))
                .tracking(0.5)
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }

            // Entry list
            if viewModel.entries.isEmpty && viewModel.searchText.isEmpty {
                Spacer()
                VStack(spacing: 14) {
                    Image(systemName: "arrow.triangle.swap")
                        .font(.system(size: 36, weight: .light))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("No routes configured")
                        .font(.callout)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    Text("Press ⌘N to add your first host entry")
                        .font(.caption)
                        .foregroundColor(.secondary.opacity(0.5))
                }
                Spacer()
            } else if viewModel.filteredEntries.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 28, weight: .light))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("No results")
                        .font(.callout)
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                List {
                    ForEach(viewModel.filteredEntries) { entry in
                        EntryRowView(
                            entry: viewModel.bindingForEntry(id: entry.id),
                            onDelete: { viewModel.deleteEntry(entry) },
                            onDuplicate: { viewModel.duplicateEntry(entry) },
                            onEdit: { viewModel.editEntry(entry) }
                        )
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 2, leading: 12, bottom: 2, trailing: 12))
                        .listRowBackground(Color.clear)
                    }
                    .onMove { viewModel.moveEntry(from: $0, to: $1) }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }

            // Footer
            Divider()
            HStack {
                if viewModel.hasUnsavedChanges {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 5, height: 5)
                        Text("Unsaved changes")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                } else {
                    Text("/etc/hosts")
                        .font(.caption)
                        .foregroundColor(.secondary.opacity(0.5))
                }

                Spacer()

                Button(action: viewModel.save) {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.down.doc")
                            .font(.system(size: 11))
                        Text("Save")
                            .fontWeight(.medium)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(viewModel.hasUnsavedChanges
                                ? Color.accentColor
                                : Color(.controlBackgroundColor)
                            )
                    )
                    .foregroundColor(viewModel.hasUnsavedChanges ? .white : .secondary)
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.hasUnsavedChanges)
                .keyboardShortcut("s", modifiers: .command)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(Color(.windowBackgroundColor))
        .overlay(alignment: .top) {
            if viewModel.showToast {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.system(size: 13))
                    Text(viewModel.toastMessage)
                        .font(.system(size: 12, weight: .medium))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.ultraThinMaterial)
                        .shadow(color: .black.opacity(0.1), radius: 8, y: 2)
                )
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(.easeInOut(duration: 0.25), value: viewModel.showToast)
            }
        }
        .sheet(isPresented: $viewModel.showEditSheet, onDismiss: { viewModel.finishEditing() }) {
            if let id = viewModel.editingEntryID {
                EditEntryView(
                    entry: viewModel.bindingForEntry(id: id),
                    isNew: viewModel.entries.first(where: { $0.id == id })?.domain.isEmpty ?? true,
                    savedIPs: viewModel.savedIPs,
                    onSaveIP: { viewModel.addSavedIP(address: $0) },
                    onManageIPs: { viewModel.requestManageIPsFromEditor() }
                )
            }
        }
        .sheet(isPresented: $viewModel.showManageIPs) {
            ManageIPsView(viewModel: viewModel)
        }
        .alert("Error", isPresented: $viewModel.showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.alertMessage)
        }
        .onAppear {
            viewModel.load()
        }
        .frame(minWidth: 500, minHeight: 400)
    }
}
