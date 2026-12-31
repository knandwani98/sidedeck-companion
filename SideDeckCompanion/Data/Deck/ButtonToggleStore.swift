import Foundation

/// Remembers which two-state buttons are on. Mute buttons follow Mac mute instead.
final class ButtonToggleStore: ButtonToggleStoring, @unchecked Sendable {
    static var defaultURL: URL {
        FileDeckRepository.defaultDirectory.appendingPathComponent("button-state.json")
    }

    private let queue = DispatchQueue(label: "app.sidedeck.companion.button-toggles")
    private let fileURL: URL
    private var active: Set<String>

    init(fileURL: URL = ButtonToggleStore.defaultURL) {
        self.fileURL = fileURL
        if let data = try? Data(contentsOf: fileURL),
           let ids = try? JSONDecoder().decode([String].self, from: data) {
            self.active = Set(ids)
        } else {
            self.active = []
        }
    }

    func activeButtons() -> [String] {
        queue.sync { Array(active).sorted() }
    }

    func toggle(_ buttonId: String) {
        queue.sync {
            if active.contains(buttonId) {
                active.remove(buttonId)
            } else {
                active.insert(buttonId)
            }
            persistLocked()
        }
    }

    func clear(_ buttonId: String) {
        queue.sync {
            active.remove(buttonId)
            persistLocked()
        }
    }

    private func persistLocked() {
        let ids = Array(active).sorted()
        guard let data = try? JSONEncoder().encode(ids) else { return }
        try? FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? data.write(to: fileURL, options: .atomic)
    }
}
