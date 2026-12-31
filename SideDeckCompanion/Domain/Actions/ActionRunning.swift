import SideDeckProtocol

/// Runs one deck action. Tests can replace this with a fake.
protocol ActionRunning: Sendable {
    func run(_ action: DeckAction) async throws
}
