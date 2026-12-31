import SideDeckProtocol

/// Runs the actions for one deck button.
struct PressButton: Sendable {
    private let router: ActionRouter
    private let deck: any DeckRepository
    private let toggles: any ButtonToggleStoring

    init(router: ActionRouter, deck: any DeckRepository, toggles: any ButtonToggleStoring) {
        self.router = router
        self.deck = deck
        self.toggles = toggles
    }

    func execute(buttonId: String) async throws {
        try await router.press(buttonId)
        guard let button = try button(id: buttonId),
              button.onAppearance != nil,
              !button.usesMuteState else {
            return
        }
        toggles.toggle(buttonId)
    }

    func runningButtons() async -> [String] {
        await router.runningButtons()
    }

    func activeButtons() -> [String] {
        toggles.activeButtons()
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
