import Foundation
import SideDeckProtocol

/// Stores the deck as JSON in Application Support, with a backup of the last good file.
final class FileDeckRepository: DeckRepository, @unchecked Sendable {
    static var defaultDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SideDeck Companion", isDirectory: true)
    }

    private let queue = DispatchQueue(label: "app.sidedeck.companion.deck")
    private let fileURL: URL
    private let backupURL: URL

    init(directory: URL = FileDeckRepository.defaultDirectory) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        self.fileURL = directory.appendingPathComponent("deck.json")
        self.backupURL = directory.appendingPathComponent("deck.json.bak")
    }

    func load() throws -> DeckFile {
        try queue.sync {
            if let file = try? read(fileURL) {
                return file
            }
            if let backup = try? read(backupURL) {
                try? write(backup, to: fileURL)
                return backup
            }
            let seed = DefaultDeck.make()
            try write(seed, to: fileURL)
            return seed
        }
    }

    func save(_ file: DeckFile) throws {
        try queue.sync {
            if FileManager.default.fileExists(atPath: fileURL.path) {
                try? FileManager.default.removeItem(at: backupURL)
                try FileManager.default.copyItem(at: fileURL, to: backupURL)
            }
            try write(file, to: fileURL)
        }
    }

    private func read(_ url: URL) throws -> DeckFile {
        let data = try Data(contentsOf: url)
        return try DeckLoader.load(data)
    }

    private func write(_ file: DeckFile, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(file)
        try data.write(to: url, options: .atomic)
    }
}
