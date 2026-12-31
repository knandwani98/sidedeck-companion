import SideDeckProtocol

/// Port for loading and saving the deck JSON file.
protocol DeckRepository: Sendable {
    func load() throws -> DeckFile
    func save(_ file: DeckFile) throws
}
