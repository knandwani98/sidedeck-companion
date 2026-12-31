import Foundation
import SideDeckProtocol

/// Looks up a button ID and runs its actions. A second press is ignored while that button is running.
actor ActionRouter {
    private let deck: any DeckRepository
    private let executor: any ActionRunning
    private var running: Set<String> = []

    init(deck: any DeckRepository, executor: any ActionRunning) {
        self.deck = deck
        self.executor = executor
    }

    func runningButtons() -> [String] {
        Array(running).sorted()
    }

    func press(_ buttonId: String) async throws {
        if running.contains(buttonId) {
            return
        }
        guard let button = try button(id: buttonId) else {
            throw ActionError.unknownButton(buttonId)
        }

        running.insert(buttonId)
        defer { running.remove(buttonId) }

        for action in button.actions {
            if let delayMs = action.delayMs, delayMs > 0 {
                try await Task.sleep(for: .milliseconds(delayMs))
            }
            try await executor.run(action)
        }
    }

    private func button(id: String) throws -> DeckButton? {
        let file = try deck.load()
        for page in file.profiles.first?.pages ?? [] {
            if let match = page.buttons.first(where: { $0.id == id }) {
                return match
            }
        }
        return nil
    }
}
