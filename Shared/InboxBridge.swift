import Foundation

/// Only explicitly shared plain text goes into the device's app group.
enum InboxBridge {
    enum Issue: Error { case noGroup, invalid, full }
    static let maxLength = 240
    private static func folder() throws -> URL {
        let fm = FileManager.default
        guard let root = fm.containerURL(forSecurityApplicationGroupIdentifier: "group.io.github.mahranbayed.SprintTriage")
        else { throw Issue.noGroup }
        let inbox = root.appending(path: "Feedback", directoryHint: .isDirectory)
        if !fm.fileExists(atPath: inbox.path) {
            try fm.createDirectory(at: inbox, withIntermediateDirectories: true)
        }
        return inbox
    }

    static func texts() throws -> [(String, String)] {
        let files = try FileManager.default.contentsOfDirectory(at: folder(), includingPropertiesForKeys: [.fileSizeKey])
        return try files.sorted { $0.lastPathComponent < $1.lastPathComponent }.compactMap { url in
            let key = url.deletingPathExtension().lastPathComponent
            guard url.pathExtension == "txt", UUID(uuidString: key) != nil,
                  let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= 1024 else { return nil }
            let text = try String(contentsOf: url, encoding: .utf8)
            return ("S" + key.prefix(8), text)
        }
    }

    static func save(_ text: String) throws {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, clean.count <= maxLength, clean.utf8.count <= 1024 else { throw Issue.invalid }
        let records = try texts()
        if records.contains(where: { $0.1 == clean }) { return }
        guard records.count < 4 else { throw Issue.full }
        let url = try folder().appending(path: UUID().uuidString + ".txt")
        try Data(clean.utf8).write(to: url, options: [.atomic, .completeFileProtection])
    }

    static func remove(_ id: String) throws {
        let files = try FileManager.default.contentsOfDirectory(at: folder(), includingPropertiesForKeys: nil)
        for url in files where url.pathExtension == "txt" {
            let key = url.deletingPathExtension().lastPathComponent
            if UUID(uuidString: key) != nil && "S" + key.prefix(8) == id {
                try FileManager.default.removeItem(at: url)
                return
            }
        }
    }
}
