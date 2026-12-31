/// Remembers which two-state buttons are currently on.
protocol ButtonToggleStoring: Sendable {
    func activeButtons() -> [String]
    func toggle(_ buttonId: String)
}
