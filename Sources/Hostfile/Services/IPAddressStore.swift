import Foundation

/// Persists the user's reusable IP addresses (`SavedIP`) in `UserDefaults`.
///
/// Stateless and `Sendable`, mirroring `HostsFileManager`. `load()` returns
/// `nil` when nothing has ever been stored — or when the stored data can't be
/// decoded — so the caller can (re)seed defaults. An explicitly empty list is
/// preserved (returns `[]`, not `nil`) so clearing the list survives a relaunch.
struct IPAddressStore: Sendable {
    private static let key = "SwitchboardSavedIPs"

    /// Seeded the first time the app launches, when no list exists yet.
    static let defaultIPs: [SavedIP] = [
        SavedIP(address: "127.0.0.1", label: "Localhost"),
        SavedIP(address: "::1", label: "Localhost (IPv6)"),
        SavedIP(address: "0.0.0.0", label: "Block"),
    ]

    func load() -> [SavedIP]? {
        guard let data = UserDefaults.standard.data(forKey: Self.key) else {
            return nil
        }
        // A decode failure (corrupted data) returns nil so the caller reseeds
        // defaults rather than silently dropping the list. Valid empty data
        // decodes to [] and is preserved.
        return try? JSONDecoder().decode([SavedIP].self, from: data)
    }

    func save(_ ips: [SavedIP]) {
        guard let data = try? JSONEncoder().encode(ips) else { return }
        UserDefaults.standard.set(data, forKey: Self.key)
    }
}
