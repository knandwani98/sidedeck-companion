/// Phase 1 status: the Mac can run local test actions from the menu bar.
struct PlaceholderCompanionStatus: CompanionStatusProviding {
    func currentStatus() -> CompanionStatus {
        CompanionStatus(summary: "Ready to test Mac actions")
    }
}
