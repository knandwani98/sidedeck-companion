/// Supplies the current companion status. Data implements this.
protocol CompanionStatusProviding: Sendable {
    func currentStatus() -> CompanionStatus
}
