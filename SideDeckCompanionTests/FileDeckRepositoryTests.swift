import Foundation
import SideDeckProtocol
import Testing
@testable import SideDeckCompanion

struct FileDeckRepositoryTests {
    @Test func seedsDefaultDeckWhenFileIsMissing() throws {
        let directory = try makeTempDirectory()
        let repository = FileDeckRepository(directory: directory)

        let deck = try repository.load()

        #expect(deck.profiles[0].pages[0].buttons.count == 5)
        #expect(FileManager.default.fileExists(atPath: directory.appendingPathComponent("deck.json").path))
    }

    @Test func saveWritesBackupAndIncrementsThroughUseCase() throws {
        let directory = try makeTempDirectory()
        let repository = FileDeckRepository(directory: directory)
        let saveDeck = SaveDeck(deck: repository)
        var deck = try repository.load()
        deck.setButton(
            DeckButton(
                id: "notes",
                slot: 5,
                label: "Notes",
                icon: DeckIcon(kind: "symbol", ref: "doc.text"),
                color: "#3D8B6E",
                actions: [DeckAction(type: "openApp", bundleId: "com.apple.Notes")]
            ),
            at: 5
        )

        let saved = try saveDeck.execute(deck)
        let loaded = try repository.load()

        #expect(saved.revision == deck.revision + 1)
        #expect(loaded.button(at: 5)?.label == "Notes")
        #expect(FileManager.default.fileExists(atPath: directory.appendingPathComponent("deck.json.bak").path))
    }

    @Test func loadUsesBackupWhenDeckFileIsCorrupt() throws {
        let directory = try makeTempDirectory()
        let repository = FileDeckRepository(directory: directory)
        let original = try repository.load()
        try repository.save(original)
        try Data("not-json".utf8).write(to: directory.appendingPathComponent("deck.json"))

        let loaded = try repository.load()

        #expect(loaded.revision == original.revision)
        #expect(loaded.button(at: 0)?.id == "mute")
    }

    private func makeTempDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("sidedeck-deck-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}
