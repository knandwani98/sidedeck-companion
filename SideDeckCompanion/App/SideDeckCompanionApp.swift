import SwiftUI

@main
struct SideDeckCompanionApp: App {
    @State private var compositionRoot = AppCompositionRoot()

    var body: some Scene {
        MenuBarExtra("SideDeck Companion", systemImage: "rectangle.grid.3x2") {
            MenuBarView(viewModel: compositionRoot.menuBarViewModel)
        }

        Window("Test Actions", id: AppWindowID.testActions) {
            TestActionsView(viewModel: compositionRoot.testActionsViewModel)
        }
        .defaultSize(width: 460, height: 640)

        Window("Pair", id: AppWindowID.pairing) {
            PairingView(viewModel: compositionRoot.pairingViewModel)
        }
        .defaultSize(width: 420, height: 560)

        Window("Editor", id: AppWindowID.editor) {
            EditorPlaceholderView()
        }
        .defaultSize(width: 720, height: 480)
    }
}

enum AppWindowID {
    static let testActions = "testActions"
    static let pairing = "pairing"
    static let editor = "editor"
}
