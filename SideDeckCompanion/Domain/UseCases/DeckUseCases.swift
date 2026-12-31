import SideDeckProtocol

struct LoadDeck: Sendable {
    private let deck: any DeckRepository

    init(deck: any DeckRepository) {
        self.deck = deck
    }

    func execute() throws -> DeckFile {
        try deck.load()
    }
}

struct SaveDeck: Sendable {
    private let deck: any DeckRepository

    init(deck: any DeckRepository) {
        self.deck = deck
    }

    func execute(_ file: DeckFile) throws -> DeckFile {
        var next = file
        next.schemaVersion = 1
        next.revision += 1
        if next.profiles.isEmpty {
            next = DefaultDeck.make()
            next.revision = file.revision + 1
        }
        try deck.save(next)
        return next
    }
}
