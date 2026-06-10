import Foundation

struct HostEntry: Identifiable, Hashable, Codable {
    let id: UUID
    var domain: String
    var ip: String
    var isEnabled: Bool

    init(id: UUID = UUID(), domain: String = "", ip: String = "127.0.0.1", isEnabled: Bool = true) {
        self.id = id
        self.domain = domain
        self.ip = ip
        self.isEnabled = isEnabled
    }

    var isValidIP: Bool {
        Self.isValidIP(ip)
    }

    /// Shared IPv4/IPv6 validation, reused by `SavedIP` so there is a single source of truth.
    static func isValidIP(_ ip: String) -> Bool {
        // IPv4
        let ipv4Parts = ip.split(separator: ".")
        if ipv4Parts.count == 4 && ipv4Parts.allSatisfy({ part in
            guard let num = Int(part) else { return false }
            return num >= 0 && num <= 255
        }) {
            return true
        }
        // IPv6 shorthand
        if ip == "::1" { return true }
        // Full IPv6
        let ipv6Parts = ip.split(separator: ":")
        if ipv6Parts.count >= 2 && ipv6Parts.count <= 8 {
            return ipv6Parts.allSatisfy { part in
                part.count <= 4 && part.allSatisfy { $0.isHexDigit }
            }
        }
        return false
    }

    var isValidDomain: Bool {
        guard !domain.isEmpty else { return false }
        let pattern = #"^[a-zA-Z0-9]([a-zA-Z0-9\-]*[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9\-]*[a-zA-Z0-9])?)*$"#
        return domain.range(of: pattern, options: .regularExpression) != nil
    }

    var isValid: Bool {
        isValidIP && isValidDomain
    }
}
