import Foundation
import SideDeckProtocol
import Testing
@testable import SideDeckCompanion

struct ActionRouterTests {
    @Test func pressRunsButtonActionsInOrder() async throws {
        let executor = FakeActionRunner()
        let router = ActionRouter(deck: FakeDeckRepository(file: sampleDeck), executor: executor)

        try await router.press("start")

        #expect(await executor.ran.map(\.type) == ["openApp", "setVolume"])
    }

    @Test func unknownButtonFails() async {
        let router = ActionRouter(deck: FakeDeckRepository(file: sampleDeck), executor: FakeActionRunner())

        await #expect(throws: ActionError.unknownButton("missing")) {
            try await router.press("missing")
        }
    }

    @Test func secondPressIsIgnoredWhileButtonIsRunning() async throws {
        let executor = FakeActionRunner(delayMs: 80)
        let router = ActionRouter(deck: FakeDeckRepository(file: sampleDeck), executor: executor)

        async let first: Void = router.press("slow")
        try await Task.sleep(for: .milliseconds(20))
        try await router.press("slow")
        try await first

        #expect(await executor.ran.count == 1)
    }

    @Test func multiActionStopsAtFirstFailure() async {
        let executor = FakeActionRunner(failOnType: "setVolume")
        let router = ActionRouter(deck: FakeDeckRepository(file: sampleDeck), executor: executor)

        await #expect(throws: ActionError.volumeUnavailable) {
            try await router.press("start")
        }
        #expect(await executor.ran.map(\.type) == ["openApp", "setVolume"])
    }
}

private let sampleDeck = DeckFile(
    schemaVersion: 1,
    revision: 1,
    profiles: [
        DeckProfile(
            id: "p1",
            name: "Default",
            pages: [
                DeckPage(
                    id: "pg1",
                    buttons: [
                        DeckButton(
                            id: "start",
                            slot: 0,
                            label: "Start",
                            icon: DeckIcon(kind: "symbol", ref: "play.fill"),
                            color: "#2F6FED",
                            actions: [
                                DeckAction(type: "openApp", bundleId: "com.apple.TextEdit"),
                                DeckAction(type: "setVolume", value: 0.3)
                            ]
                        ),
                        DeckButton(
                            id: "slow",
                            slot: 1,
                            label: "Slow",
                            icon: DeckIcon(kind: "symbol", ref: "timer"),
                            color: "#2F6FED",
                            actions: [DeckAction(type: "toggleMute")]
                        )
                    ]
                )
            ]
        )
    ]
)

private struct FakeDeckRepository: DeckRepository {
    let file: DeckFile

    func load() throws -> DeckFile { file }
    func save(_ file: DeckFile) throws {}
}

private actor FakeActionRunner: ActionRunning {
    private(set) var ran: [DeckAction] = []
    private let delayMs: Int
    private let failOnType: String?

    init(delayMs: Int = 0, failOnType: String? = nil) {
        self.delayMs = delayMs
        self.failOnType = failOnType
    }

    func run(_ action: DeckAction) async throws {
        if delayMs > 0 {
            try await Task.sleep(for: .milliseconds(delayMs))
        }
        ran.append(action)
        if action.type == failOnType {
            throw ActionError.volumeUnavailable
        }
    }
}
