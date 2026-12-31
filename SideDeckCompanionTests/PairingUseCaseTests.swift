import Foundation
import Testing
@testable import SideDeckCompanion

struct PairingUseCaseTests {
    @Test func startPairingCreatesMacIdAndThirtyTwoByteKey() throws {
        let store = MemoryDeviceStore()
        let session = PairingSession()
        let offer = try StartPairing(store: store, session: session, port: 8742).execute()

        #expect(!offer.macId.isEmpty)
        #expect(offer.key.count == 32)
        #expect(offer.port == 8742)
        #expect(session.currentOffer()?.keyId == offer.keyId)
        #expect(try store.macId() == offer.macId)
    }

    @Test func completePairingStoresDeviceAndConsumesOffer() throws {
        let store = MemoryDeviceStore()
        let session = PairingSession()
        let offer = try StartPairing(store: store, session: session, port: 8742).execute()
        let complete = CompletePairing(store: store, session: session)

        let device = try complete.execute(keyId: offer.keyId, deviceId: "phone-1", name: "iPhone")
        #expect(device?.deviceId == "phone-1")
        #expect(try store.devices().count == 1)
        #expect(session.currentOffer() == nil)

        let second = try complete.execute(keyId: offer.keyId, deviceId: "phone-2", name: "iPad")
        #expect(second == nil)
        #expect(try store.devices().count == 1)
    }

    @Test func completePairingRejectsWrongKey() throws {
        let store = MemoryDeviceStore()
        let session = PairingSession()
        _ = try StartPairing(store: store, session: session, port: 8742).execute()

        #expect(try CompletePairing(store: store, session: session)
            .execute(keyId: "other", deviceId: "phone-1", name: "iPhone") == nil)
        #expect(try store.devices().isEmpty)
        #expect(session.currentOffer() != nil)
    }

    @Test func completePairingRejectsExpiredOffer() throws {
        let store = MemoryDeviceStore()
        let session = PairingSession(lifetime: 0)
        let offer = try StartPairing(store: store, session: session, port: 8742).execute()

        #expect(try CompletePairing(store: store, session: session)
            .execute(keyId: offer.keyId, deviceId: "phone-1", name: "iPhone") == nil)
        #expect(try store.devices().isEmpty)
    }

    @Test func removePairedDeviceDeletesKey() throws {
        let store = MemoryDeviceStore()
        let session = PairingSession()
        let offer = try StartPairing(store: store, session: session, port: 8742).execute()
        _ = try CompletePairing(store: store, session: session)
            .execute(keyId: offer.keyId, deviceId: "phone-1", name: "iPhone")

        try RemovePairedDevice(store: store).execute(keyId: offer.keyId)
        #expect(try ListPairedDevices(store: store).execute().isEmpty)
    }
}

private final class MemoryDeviceStore: DeviceStoring, @unchecked Sendable {
    private var storedMacId: String?
    private var storedDevices: [PairedDevice] = []

    func macId() throws -> String {
        if let storedMacId { return storedMacId }
        let created = "mac-test"
        storedMacId = created
        return created
    }

    func devices() throws -> [PairedDevice] {
        storedDevices
    }

    func save(_ device: PairedDevice) throws {
        storedDevices.removeAll { $0.keyId == device.keyId || $0.deviceId == device.deviceId }
        storedDevices.append(device)
    }

    func remove(keyId: String) throws {
        storedDevices.removeAll { $0.keyId == keyId }
    }
}
