import AppKit
import Foundation
import SideDeckProtocol

@MainActor
@Observable
final class PairingViewModel {
    var devices: [PairedDevice] = []
    var qrPayload: String?
    var statusMessage = "Choose Pair to show a code."
    var secondsRemaining = 0

    private let startPairing: StartPairing
    private let listDevices: ListPairedDevices
    private let removeDevice: RemovePairedDevice
    private let pairingSession: PairingSession
    private let onOfferStarted: (PairingOffer) -> Void
    private let onOfferCleared: () -> Void
    private let onRemoveDevice: (String) -> Void
    var onDevicesChanged: () -> Void = {}
    private var timer: Timer?
    private var hadOffer = false

    init(
        startPairing: StartPairing,
        listDevices: ListPairedDevices,
        removeDevice: RemovePairedDevice,
        pairingSession: PairingSession,
        onOfferStarted: @escaping (PairingOffer) -> Void,
        onOfferCleared: @escaping () -> Void,
        onRemoveDevice: @escaping (String) -> Void
    ) {
        self.startPairing = startPairing
        self.listDevices = listDevices
        self.removeDevice = removeDevice
        self.pairingSession = pairingSession
        self.onOfferStarted = onOfferStarted
        self.onOfferCleared = onOfferCleared
        self.onRemoveDevice = onRemoveDevice
    }

    func appear() {
        refreshDevices()
        if pairingSession.currentOffer() == nil {
            beginPairing()
        } else {
            syncOffer()
        }
    }

    func beginPairing() {
        do {
            let offer = try startPairing.execute()
            qrPayload = try offer.payload().jsonString()
            statusMessage = "Scan this code with SideDeck. It works once, then expires."
            hadOffer = true
            onOfferStarted(offer)
            startTimer()
            syncOffer()
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func copyPayload() {
        guard let qrPayload else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(qrPayload, forType: .string)
        statusMessage = "Pairing code copied. Use it with sidedeck-cli pair until the iPhone app exists."
    }

    func remove(_ device: PairedDevice) {
        do {
            try removeDevice.execute(keyId: device.keyId)
            onRemoveDevice(device.keyId)
            refreshDevices()
            onDevicesChanged()
            statusMessage = "Removed \(device.name)."
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func refreshDevices() {
        devices = (try? listDevices.execute()) ?? []
        syncOffer()
        onDevicesChanged()
    }

    private func syncOffer() {
        if let offer = pairingSession.currentOffer() {
            hadOffer = true
            qrPayload = try? offer.payload().jsonString()
            secondsRemaining = max(0, Int(offer.expiresAt.timeIntervalSinceNow.rounded(.up)))
        } else if hadOffer {
            hadOffer = false
            qrPayload = nil
            secondsRemaining = 0
            onOfferCleared()
            if statusMessage.contains("Scan") || statusMessage.contains("copied") {
                statusMessage = "Pairing code expired or already used. Choose New pairing code to try again."
            }
        }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.syncOffer()
            }
        }
    }
}
