import AppKit
import Foundation
import SideDeckProtocol
import Testing
@testable import SideDeckCompanion

struct EditorImageTests {
    @Test func encodesAppIconsAtKeyPixelSize() throws {
        let image = NSWorkspace.shared.icon(forFile: "/System/Applications/Music.app")
        let encoded = try #require(EditorImage.pngBase64(from: image))
        let data = try #require(Data(base64Encoded: encoded))
        let size = try pngSize(data)

        #expect(size.width == 256)
        #expect(size.height == 256)
        #expect(data.count < 60_000)
    }

    @Test func doesNotUpscaleSmallSources() throws {
        let image = NSImage(size: NSSize(width: 32, height: 32))
        image.lockFocus()
        NSColor.red.setFill()
        NSRect(x: 0, y: 0, width: 32, height: 32).fill()
        image.unlockFocus()

        let encoded = try #require(EditorImage.pngBase64(from: image))
        let data = try #require(Data(base64Encoded: encoded))
        let size = try pngSize(data)

        #expect(size.width <= 64)
        #expect(size.height <= 64)
    }

    @Test func refreshesStoredOpenAppIcons() throws {
        var deck = DefaultDeck.make()
        deck.setButton(
            DeckButton(
                id: "music",
                slot: 5,
                label: "Music",
                icon: DeckIcon(kind: "image", ref: "aaaa"),
                color: "#2C2C2E",
                actions: [DeckAction(type: "openApp", bundleId: "com.apple.Music")]
            ),
            at: 5
        )

        let refreshed = EditorImage.refreshedAppIcons(in: deck)
        let icon = try #require(refreshed.button(at: 5)?.icon)
        let data = try #require(Data(base64Encoded: icon.ref))
        let size = try pngSize(data)

        #expect(icon.kind == "image")
        #expect(size.width == 256)
        #expect(size.height == 256)
    }

    private func pngSize(_ data: Data) throws -> (width: Int, height: Int) {
        #expect(data.count >= 24)
        let width = data[16..<20].reduce(0) { ($0 << 8) | Int($1) }
        let height = data[20..<24].reduce(0) { ($0 << 8) | Int($1) }
        return (width, height)
    }
}
