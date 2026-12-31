/// Reads companion status for the menu bar.
struct GetCompanionStatus: Sendable {
    private let statusProvider: any CompanionStatusProviding

    init(statusProvider: any CompanionStatusProviding) {
        self.statusProvider = statusProvider
    }

    func execute() -> CompanionStatus {
        statusProvider.currentStatus()
    }
}
