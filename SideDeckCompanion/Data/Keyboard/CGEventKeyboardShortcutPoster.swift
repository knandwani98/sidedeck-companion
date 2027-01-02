import ApplicationServices
import Foundation

final class CGEventKeyboardShortcutPoster: KeyboardShortcutPosting, @unchecked Sendable {
    func isAccessibilityTrusted() -> Bool {
        AXIsProcessTrusted()
    }

    func post(_ shortcut: KeyboardShortcut) throws {
        guard isAccessibilityTrusted() else {
            throw ActionError.accessibilityRequired
        }

        let source = CGEventSource(stateID: .hidSystemState)
        guard
            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: shortcut.keyCode, keyDown: true),
            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: shortcut.keyCode, keyDown: false)
        else {
            throw ActionError.underlying("Could not create keyboard events.")
        }

        let flags = eventFlags(for: shortcut)
        keyDown.flags = flags
        keyUp.flags = flags
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    private func eventFlags(for shortcut: KeyboardShortcut) -> CGEventFlags {
        var flags: CGEventFlags = []
        if shortcut.command { flags.insert(.maskCommand) }
        if shortcut.shift { flags.insert(.maskShift) }
        if shortcut.option { flags.insert(.maskAlternate) }
        if shortcut.control { flags.insert(.maskControl) }
        return flags
    }
}
