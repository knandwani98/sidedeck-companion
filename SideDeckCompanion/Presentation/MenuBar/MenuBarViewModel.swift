import Foundation

@MainActor
@Observable
final class MenuBarViewModel {
    private(set) var statusText: String
    private(set) var pairedDeviceCount = 0
    private(set) var isPhoneConnected = false

    var onQuit: () -> Void = {}

    var showsScanQR: Bool {
        pairedDeviceCount == 0 || !isPhoneConnected
    }

    private let getCompanionStatus: GetCompanionStatus

    init(getCompanionStatus: GetCompanionStatus) {
        self.getCompanionStatus = getCompanionStatus
        self.statusText = getCompanionStatus.execute().summary
    }

    func refreshStatus() {
        statusText = getCompanionStatus.execute().summary
    }

    func updatePairingState(deviceCount: Int, connected: Bool) {
        pairedDeviceCount = deviceCount
        isPhoneConnected = connected
    }

    func updateStatus(_ text: String) {
        statusText = text
    }

    func quitTapped() {
        onQuit()
    }
}
