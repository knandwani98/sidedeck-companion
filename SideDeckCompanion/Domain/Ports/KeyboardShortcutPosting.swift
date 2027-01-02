/// Port for posting keyboard shortcuts. Needs Accessibility permission.
protocol KeyboardShortcutPosting: Sendable {
    func isAccessibilityTrusted() -> Bool
    func post(_ shortcut: KeyboardShortcut) throws
}
