import Foundation
import Security
import SideDeckProtocol

final class PairingSession: @unchecked Sendable {
    static let lifetime: TimeInterval = 120

    private let lock = NSLock()
    private let lifetime: TimeInterval
    private var offer: PairingOffer?

    init(lifetime: TimeInterval = PairingSession.lifetime) {
        self.lifetime = lifetime
    }

    func currentOffer() -> PairingOffer? {
        lock.lock()
        defer { lock.unlock() }
        if let offer, offer.isExpired {
            self.offer = nil
        }
        return offer
    }

    func start(macId: String, port: UInt16) -> PairingOffer {
        var key = Data(count: 32)
        key.withUnsafeMutableBytes { buffer in
            _ = SecRandomCopyBytes(kSecRandomDefault, 32, buffer.baseAddress!)
        }
        let offer = PairingOffer(
            macId: macId,
            keyId: UUID().uuidString.lowercased(),
            key: key,
            expiresAt: Date().addingTimeInterval(lifetime),
            port: port
        )
        lock.lock()
        self.offer = offer
        lock.unlock()
        return offer
    }

    func consumeIfValid(keyId: String) -> PairingOffer? {
        lock.lock()
        defer { lock.unlock() }
        guard let offer, !offer.isExpired, offer.keyId == keyId else {
            if let offer, offer.isExpired {
                self.offer = nil
            }
            return nil
        }
        self.offer = nil
        return offer
    }

    func cancel() {
        lock.lock()
        offer = nil
        lock.unlock()
    }
}

struct StartPairing: Sendable {
    private let store: any DeviceStoring
    private let session: PairingSession
    private let port: UInt16

    init(store: any DeviceStoring, session: PairingSession, port: UInt16) {
        self.store = store
        self.session = session
        self.port = port
    }

    func execute() throws -> PairingOffer {
        session.start(macId: try store.macId(), port: port)
    }
}

struct CompletePairing: Sendable {
    private let store: any DeviceStoring
    private let session: PairingSession

    init(store: any DeviceStoring, session: PairingSession) {
        self.store = store
        self.session = session
    }

    func execute(keyId: String, deviceId: String, name: String) throws -> PairedDevice? {
        guard let offer = session.consumeIfValid(keyId: keyId) else { return nil }
        let device = PairedDevice(
            deviceId: deviceId,
            name: name,
            keyId: offer.keyId,
            key: offer.key,
            pairedAt: Date()
        )
        try store.save(device)
        return device
    }
}

struct ListPairedDevices: Sendable {
    private let store: any DeviceStoring

    init(store: any DeviceStoring) {
        self.store = store
    }

    func execute() throws -> [PairedDevice] {
        try store.devices()
    }
}

struct RemovePairedDevice: Sendable {
    private let store: any DeviceStoring

    init(store: any DeviceStoring) {
        self.store = store
    }

    func execute(keyId: String) throws {
        try store.remove(keyId: keyId)
    }
}
