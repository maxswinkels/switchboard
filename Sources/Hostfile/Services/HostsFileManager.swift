import Foundation

enum HostsFileError: LocalizedError {
    case readFailed
    case writeFailed(String)
    case permissionDenied
    case invalidEntries(Int)

    var errorDescription: String? {
        switch self {
        case .readFailed:
            return "Could not read /etc/hosts"
        case .writeFailed(let detail):
            return "Failed to write hosts file: \(detail)"
        case .permissionDenied:
            return "Permission denied — admin privileges required"
        case .invalidEntries(let count):
            return "\(count) entries have invalid IP addresses or domains"
        }
    }
}

final class HostsFileManager: Sendable {
    static let hostsPath = "/etc/hosts"
    static let startMarker = "## Switchboard App - Start ##"
    static let endMarker = "## Switchboard App - End ##"
    // Also recognize the old marker for migration
    static let oldStartMarker = "## Hostfile App - Start ##"
    static let oldEndMarker = "## Hostfile App - End ##"

    private static var backupDir: String {
        let path = NSHomeDirectory() + "/Library/Application Support/Switchboard/backups"
        try? FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
        return path
    }

    func load() throws -> [HostEntry] {
        guard let content = try? String(contentsOfFile: Self.hostsPath, encoding: .utf8) else {
            throw HostsFileError.readFailed
        }

        // Try new markers first, fall back to old
        let startMarker: String
        let endMarker: String
        if content.contains(Self.startMarker) {
            startMarker = Self.startMarker
            endMarker = Self.endMarker
        } else {
            startMarker = Self.oldStartMarker
            endMarker = Self.oldEndMarker
        }

        guard let startRange = content.range(of: startMarker),
              let endRange = content.range(of: endMarker) else {
            return []
        }

        let sectionContent = String(content[startRange.upperBound..<endRange.lowerBound])
        return parseEntries(from: sectionContent)
    }

    private func parseEntries(from section: String) -> [HostEntry] {
        var entries: [HostEntry] = []

        for line in section.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            let isDisabled = trimmed.hasPrefix("#")

            let cleaned = isDisabled
                ? String(trimmed.dropFirst())
                : trimmed

            let parts = cleaned.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
            guard parts.count >= 2 else { continue }

            let ip = parts[0]
            let domain = parts[1]
            entries.append(HostEntry(domain: domain, ip: ip, isEnabled: !isDisabled))
        }

        return entries
    }

    func save(entries: [HostEntry]) throws {
        guard let content = try? String(contentsOfFile: Self.hostsPath, encoding: .utf8) else {
            throw HostsFileError.readFailed
        }

        // Validate entries
        let enabledEntries = entries.filter { $0.isEnabled && !$0.domain.isEmpty && !$0.ip.isEmpty }
        let invalidCount = enabledEntries.filter { !$0.isValid }.count
        if invalidCount > 0 {
            throw HostsFileError.invalidEntries(invalidCount)
        }

        // Backup before writing
        try createBackup(content: content)

        let newContent: String

        // Remove old markers if present, use new markers
        var working = content
        for (oldStart, oldEnd) in [(Self.oldStartMarker, Self.oldEndMarker), (Self.startMarker, Self.endMarker)] {
            if let startRange = working.range(of: oldStart),
               let endRange = working.range(of: oldEnd) {
                let before = String(working[working.startIndex..<startRange.lowerBound])
                let after = String(working[endRange.upperBound...])
                working = before + after
                break
            }
        }

        let section = generateSection(entries: entries)
        newContent = working.hasSuffix("\n")
            ? working + section
            : working + "\n" + section

        try writeWithPrivileges(content: newContent)
    }

    private func generateSection(entries: [HostEntry]) -> String {
        var lines: [String] = [Self.startMarker]

        let sorted = entries
            .filter { !$0.domain.isEmpty && !$0.ip.isEmpty }
            .sorted { $0.domain.localizedCaseInsensitiveCompare($1.domain) == .orderedAscending }

        for entry in sorted {
            if entry.isEnabled {
                lines.append("\(entry.ip)       \(entry.domain)")
            } else {
                lines.append("#\(entry.ip)       \(entry.domain)")
            }
        }

        lines.append(Self.endMarker)
        return lines.joined(separator: "\n") + "\n"
    }

    private func createBackup(content: String) throws {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let filename = "hosts_\(formatter.string(from: Date())).bak"
        let path = Self.backupDir + "/" + filename
        try content.write(toFile: path, atomically: true, encoding: .utf8)

        // Keep only last 20 backups
        let fm = FileManager.default
        if let files = try? fm.contentsOfDirectory(atPath: Self.backupDir).sorted().reversed() {
            for file in files.dropFirst(20) {
                try? fm.removeItem(atPath: Self.backupDir + "/" + file)
            }
        }
    }

    private func writeWithPrivileges(content: String) throws {
        let tmpPath = NSTemporaryDirectory() + "switchboard_hosts_tmp"
        try content.write(toFile: tmpPath, atomically: true, encoding: .utf8)

        let escapedTmpPath = tmpPath.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "'", with: "'\\''")
        let scriptSource = """
        do shell script "cp '\(escapedTmpPath)' /etc/hosts && chmod 644 /etc/hosts && dscacheutil -flushcache" with administrator privileges
        """

        var error: NSDictionary?
        guard let script = NSAppleScript(source: scriptSource) else {
            throw HostsFileError.writeFailed("Could not create AppleScript")
        }

        script.executeAndReturnError(&error)

        if let error = error {
            let message = error[NSAppleScript.errorMessage] as? String ?? "Unknown error"
            if message.localizedCaseInsensitiveContains("cancel") {
                throw HostsFileError.permissionDenied
            }
            throw HostsFileError.writeFailed(message)
        }

        try? FileManager.default.removeItem(atPath: tmpPath)
    }

    // MARK: - Backups

    struct Backup: Identifiable {
        let id: String // filename
        let date: Date
        let path: String
        let fileSize: Int

        var formattedDate: String {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .medium
            return formatter.string(from: date)
        }

        var formattedSize: String {
            ByteCountFormatter.string(fromByteCount: Int64(fileSize), countStyle: .file)
        }
    }

    func listBackups() -> [Backup] {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(atPath: Self.backupDir) else { return [] }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"

        return files
            .filter { $0.hasSuffix(".bak") }
            .sorted()
            .reversed()
            .compactMap { filename -> Backup? in
                let path = Self.backupDir + "/" + filename
                let dateStr = filename
                    .replacingOccurrences(of: "hosts_", with: "")
                    .replacingOccurrences(of: ".bak", with: "")
                guard let date = formatter.date(from: dateStr) else { return nil }
                let size = (try? fm.attributesOfItem(atPath: path)[.size] as? Int) ?? 0
                return Backup(id: filename, date: date, path: path, fileSize: size)
            }
    }

    func restoreBackup(_ backup: Backup) throws {
        let content = try String(contentsOfFile: backup.path, encoding: .utf8)
        // Backup current state before restoring
        if let current = try? String(contentsOfFile: Self.hostsPath, encoding: .utf8) {
            try createBackup(content: current)
        }
        try writeWithPrivileges(content: content)
    }

    func deleteBackup(_ backup: Backup) throws {
        try FileManager.default.removeItem(atPath: backup.path)
    }

    // MARK: - Export / Import

    func exportEntries(_ entries: [HostEntry]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(entries)
    }

    func importEntries(from data: Data) throws -> [HostEntry] {
        let decoder = JSONDecoder()
        let imported = try decoder.decode([HostEntry].self, from: data)
        // Assign new IDs to avoid conflicts
        return imported.map { HostEntry(domain: $0.domain, ip: $0.ip, isEnabled: $0.isEnabled) }
    }
}
