import Foundation
import SideDeckProtocol

enum DeckGrid {
    static let columns = 5
    static let rows = 3
    static let slotCount = columns * rows
}

extension DeckFile {
    var primaryPageIndex: Int { 0 }

    func button(at slot: Int) -> DeckButton? {
        profiles.first?.pages.first?.buttons.first(where: { $0.slot == slot })
    }

    mutating func setButton(_ button: DeckButton?, at slot: Int) {
        guard !profiles.isEmpty, !profiles[0].pages.isEmpty else { return }
        profiles[0].pages[0].buttons.removeAll { $0.slot == slot }
        if var button {
            button.slot = slot
            profiles[0].pages[0].buttons.append(button)
            profiles[0].pages[0].buttons.sort { $0.slot < $1.slot }
        }
    }
}

extension DeckAction {
    static let editableTypes = [
        "toggleMute",
        "setVolume",
        "setMute",
        "setBrightness",
        "openApp",
        "openURL",
        "keystroke",
        "shortcut"
    ]

    var typeLabel: String {
        switch type {
        case "toggleMute": return "Toggle mute"
        case "setVolume": return "Set volume"
        case "setMute": return "Set mute"
        case "setBrightness": return "Set brightness"
        case "openApp": return "Open app"
        case "openURL": return "Open website"
        case "keystroke": return "Keyboard shortcut"
        case "shortcut": return "Apple Shortcut"
        default: return type
        }
    }
}
