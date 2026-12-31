import Foundation
import SideDeckProtocol

struct PairingOffer: Equatable, Sendable {
    var macId: String
    var keyId: String
    var key: Data
    var expiresAt: Date
    var port: UInt16

    var isExpired: Bool { Date() >= expiresAt }

    func payload() -> PairingPayload {
        PairingPayload(macId: macId, keyId: keyId, key: key, port: port)
    }
}
