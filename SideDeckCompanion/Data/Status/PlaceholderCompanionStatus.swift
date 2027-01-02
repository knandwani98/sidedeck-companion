/// Fallback status shown in the menu bar before the link server reports a connection.
struct PlaceholderCompanionStatus: CompanionStatusProviding {
    func currentStatus() -> CompanionStatus {
        CompanionStatus(summary: "Ready")
    }
}
