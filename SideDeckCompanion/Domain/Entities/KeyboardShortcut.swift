import Foundation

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

    var displayName: String {
        var parts: [String] = []
        if control { parts.append("⌃") }
        if option { parts.append("⌥") }
        if shift { parts.append("⇧") }
        if command { parts.append("⌘") }
        parts.append(Self.keyName(for: keyCode))
        return parts.joined()
    }

    static func keyName(for keyCode: UInt16) -> String {
        switch keyCode {
        case 36: return "Return"
        case 48: return "Tab"
        case 49: return "Space"
        case 51: return "Delete"
        case 53: return "Escape"
        case 123: return "Left"
        case 124: return "Right"
        case 125: return "Down"
        case 126: return "Up"
        case 105: return "F13"
        case 106: return "F14"
        case 107: return "F15"
        case 109: return "F10"
        case 111: return "F12"
        case 103: return "F11"
        case 96: return "F5"
        case 97: return "F6"
        case 98: return "F7"
        case 99: return "F3"
        case 100: return "F8"
        case 101: return "F9"
        case 118: return "F4"
        case 120: return "F2"
        case 122: return "F1"
        default:
            if let scalar = keyCharacters[keyCode] {
                return scalar
            }
            return "Key \(keyCode)"
        }
    }

    private static let keyCharacters: [UInt16: String] = [
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X", 8: "C", 9: "V",
        11: "B", 12: "Q", 13: "W", 14: "E", 15: "R", 16: "Y", 17: "T", 18: "1", 19: "2",
        20: "3", 21: "4", 22: "6", 23: "5", 24: "=", 25: "9", 26: "7", 27: "-", 28: "8",
        29: "0", 30: "]", 31: "O", 32: "U", 33: "[", 34: "I", 35: "P", 37: "L", 38: "J",
        39: "'", 40: "K", 41: ";", 42: "\\", 43: ",", 44: "/", 45: "N", 46: "M", 47: ".",
        50: "`"
    ]
}
