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

    @Test func clientDeckKeepsOnAppearanceAndOpacity() throws {
        let json = """
        {
          "schemaVersion": 1,
          "revision": 3,
          "profiles": [{
            "id": "p1",
            "name": "Default",
            "pages": [{
              "id": "pg1",
              "buttons": [{
                "id": "mute",
                "slot": 0,
                "label": "Mute",
                "icon": { "kind": "symbol", "ref": "speaker.slash.fill" },
                "color": "#2F6FED",
                "opacity": 0.4,
                "onAppearance": {
                  "label": "Unmute",
                  "icon": { "kind": "symbol", "ref": "speaker.wave.2.fill" },
                  "color": "#1F8A4C",
                  "opacity": 1
                },
                "actions": [{ "type": "toggleMute" }]
              }]
            }]
          }]
        }
        """
        let file = try DeckLoader.load(Data(json.utf8))
        let client = DeckLoader.clientDeck(from: file, isPro: false)
        let button = client.pages[0].buttons[0]

        #expect(button.opacity == 0.4)
        #expect(button.activeWhen == "mute")
        #expect(button.onAppearance?.label == "Unmute")
        #expect(button.onAppearance?.icon.ref == "speaker.wave.2.fill")
        #expect(button.onAppearance?.color == "#1F8A4C")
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
