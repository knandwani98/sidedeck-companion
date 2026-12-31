import Foundation
import SideDeckProtocol

/// Writes the active pairing payload so the CLI can pair without a phone.
enum PairingOfferFile {
    static var url: URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SideDeck Companion", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("current-pairing.json")
    }

    static func write(_ offer: PairingOffer) {
        guard let json = try? offer.payload().jsonString() else { return }
        try? json.write(to: url, atomically: true, encoding: .utf8)
    }

    static func clear() {
        try? FileManager.default.removeItem(at: url)
    }
}
