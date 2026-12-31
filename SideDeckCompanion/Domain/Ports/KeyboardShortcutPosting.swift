/// Port for posting keyboard shortcuts. Needs Accessibility permission.
protocol KeyboardShortcutPosting: Sendable {
    func isAccessibilityTrusted() -> Bool
    func promptForAccessibilityTrust()
    func openAccessibilitySettings()
    func post(_ shortcut: KeyboardShortcut) throws
}
