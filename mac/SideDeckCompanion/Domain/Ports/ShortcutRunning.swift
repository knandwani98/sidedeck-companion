/// Port for running Apple Shortcuts by name.
protocol ShortcutRunning: Sendable {
    func availableShortcutNames() async throws -> [String]
    func runShortcut(named name: String) async throws
}
