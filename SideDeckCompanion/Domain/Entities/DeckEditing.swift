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

    /// Moves the button in `source` to `destination`. If the destination is occupied, the two buttons swap.
    @discardableResult
    mutating func moveButton(from source: Int, to destination: Int) -> Bool {
        guard source != destination else { return false }
        guard (0..<DeckGrid.slotCount).contains(source),
              (0..<DeckGrid.slotCount).contains(destination) else { return false }
        guard let moving = button(at: source) else { return false }
        let displaced = button(at: destination)
        setButton(displaced, at: source)
        setButton(moving, at: destination)
        return true
    }
}

