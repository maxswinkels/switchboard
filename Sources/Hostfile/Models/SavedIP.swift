import Foundation

/// A reusable IP address the user has saved so it can be picked when adding a
/// host entry, instead of being retyped each time. Persisted via `IPAddressStore`.
struct SavedIP: Identifiable, Hashable, Codable {
    let id: UUID
    var address: String
    var label: String

    init(id: UUID = UUID(), address: String = "", label: String = "") {
        self.id = id
        self.address = address
        self.label = label
    }

    var isValidAddress: Bool {
        HostEntry.isValidIP(address)
    }

    /// Human-facing name for menus: the label when present, otherwise the address.
    var displayName: String {
        let trimmed = label.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? address : trimmed
    }
}
