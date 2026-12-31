struct PostKeyboardShortcut: Sendable {
    private let keyboard: any KeyboardShortcutPosting

    init(keyboard: any KeyboardShortcutPosting) {
        self.keyboard = keyboard
    }

    func isAccessibilityTrusted() -> Bool {
        keyboard.isAccessibilityTrusted()
    }

    func promptForAccessibilityTrust() {
        keyboard.promptForAccessibilityTrust()
    }

    func openAccessibilitySettings() {
        keyboard.openAccessibilitySettings()
    }

    func execute(_ shortcut: KeyboardShortcut) throws {
        guard keyboard.isAccessibilityTrusted() else {
            throw ActionError.accessibilityRequired
        }
        try keyboard.post(shortcut)
    }
}

struct RunAppleShortcut: Sendable {
    private let runner: any ShortcutRunning

    init(runner: any ShortcutRunning) {
        self.runner = runner
    }

    func availableNames() async throws -> [String] {
        try await runner.availableShortcutNames()
    }

    func execute(named name: String) async throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ActionError.shortcutFailed("Choose a shortcut name first.")
        }
        try await runner.runShortcut(named: trimmed)
    }
}
