import Foundation
import Testing
@testable import SideDeckProtocol

struct DeckLoaderTests {
    @Test func loadsSchemaVersion1() throws {
        let deck = try DeckLoader.load(Data(sampleDeck.utf8))
        #expect(deck.schemaVersion == 1)
        #expect(deck.revision == 12)
        #expect(deck.profiles[0].pages[0].buttons[0].actions.count == 2)
    }

    @Test func rejectsUnknownSchema() {
        let json = """
        {"schemaVersion": 99, "revision": 1, "profiles": []}
        """
        #expect(throws: ProtocolError.unsupportedSchema(99)) {
            try DeckLoader.load(Data(json.utf8))
        }
    }

    @Test func clientDeckOmitsActionsAndFreeHidesExtraPages() throws {
        let file = try DeckLoader.load(Data(sampleDeck.utf8))
        let free = DeckLoader.clientDeck(from: file, isPro: false)
        let pro = DeckLoader.clientDeck(from: file, isPro: true)

        #expect(free.pages.count == 1)
        #expect(pro.pages.count == 2)
        #expect(free.pages[0].buttons[0].label == "Start work")
    }
}

private let sampleDeck = """
{
  "schemaVersion": 1,
  "revision": 12,
  "profiles": [{
    "id": "p1",
    "name": "Default",
    "pages": [
      {
        "id": "pg1",
        "buttons": [{
          "id": "b7",
          "slot": 6,
          "label": "Start work",
          "icon": { "kind": "symbol", "ref": "play.fill" },
          "color": "#2F6FED",
          "actions": [
            { "type": "openApp", "bundleId": "com.microsoft.VSCode" },
            { "type": "setVolume", "value": 0.3, "delayMs": 500 }
          ]
        }]
      },
      {
        "id": "pg2",
        "buttons": []
      }
    ]
  }]
}
"""
