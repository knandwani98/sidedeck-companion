import SideDeckProtocol
import Testing
@testable import SideDeckCompanion

struct DeckEditingTests {
    @Test func moveButtonIntoEmptySlot() {
        var deck = DefaultDeck.make()

        let moved = deck.moveButton(from: 0, to: 7)

        #expect(moved)
        #expect(deck.button(at: 0) == nil)
        #expect(deck.button(at: 7)?.id == "mute")
        #expect(deck.button(at: 7)?.slot == 7)
        #expect(deck.button(at: 1)?.id == "textedit")
    }

    @Test func swapButtonsBetweenFilledSlots() {
        var deck = DefaultDeck.make()

        let moved = deck.moveButton(from: 0, to: 1)

        #expect(moved)
        #expect(deck.button(at: 0)?.id == "textedit")
        #expect(deck.button(at: 0)?.slot == 0)
        #expect(deck.button(at: 1)?.id == "mute")
        #expect(deck.button(at: 1)?.slot == 1)
    }

    @Test func ignoreMoveFromEmptySlotOrSameSlot() {
        var deck = DefaultDeck.make()

        let emptySource = deck.moveButton(from: 8, to: 9)
        let sameSlot = deck.moveButton(from: 0, to: 0)
        let outOfRange = deck.moveButton(from: 0, to: 99)
        #expect(!emptySource)
        #expect(!sameSlot)
        #expect(!outOfRange)
        #expect(deck.button(at: 0)?.id == "mute")
        #expect(deck.button(at: 8) == nil)
    }

    @Test func actionCatalogProvidesDefaultLabels() {
        #expect(DeckActionCatalog.defaultLabel(for: "brightnessDown") == "Brightness Down")
        #expect(DeckActionCatalog.defaultLabel(for: "mediaPlayPause") == "Play/Pause")
        #expect(DeckActionCatalog.defaultLabel(for: "mediaPrevious") == "Previous")
        #expect(DeckActionCatalog.defaultLabel(for: "screenshot") == "Screenshot")
        #expect(DeckActionCatalog.hidesAppearance(for: "openApp"))
        #expect(!DeckActionCatalog.hidesAppearance(for: "mediaNext"))
    }
}
