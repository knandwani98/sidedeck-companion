/// A keyboard shortcut the Mac can post. Key codes are hardware virtual keys.
struct KeyboardShortcut: Equatable, Sendable {
    var keyCode: UInt16
    var command: Bool
    var shift: Bool
    var option: Bool
    var control: Bool

    /// F13 is rarely bound, so it is a safe Phase 1 test key.
    static let phase1Test = KeyboardShortcut(
        keyCode: 105,
        command: false,
        shift: false,
        option: false,
        control: false
    )
}
