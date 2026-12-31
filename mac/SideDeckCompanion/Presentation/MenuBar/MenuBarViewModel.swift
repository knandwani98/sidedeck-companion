import Foundation

@MainActor
@Observable
final class MenuBarViewModel {
    private(set) var statusText: String

    var onQuit: () -> Void = {}

    private let getCompanionStatus: GetCompanionStatus

    init(getCompanionStatus: GetCompanionStatus) {
        self.getCompanionStatus = getCompanionStatus
        self.statusText = getCompanionStatus.execute().summary
    }

    func refreshStatus() {
        statusText = getCompanionStatus.execute().summary
    }

    func updateStatus(_ text: String) {
        statusText = text
    }

    func quitTapped() {
        onQuit()
    }
}
