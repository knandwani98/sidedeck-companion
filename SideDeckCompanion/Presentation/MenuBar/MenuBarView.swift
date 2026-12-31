import AppKit
import SwiftUI

struct MenuBarView: View {
    @Bindable var viewModel: MenuBarViewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text(viewModel.statusText)

        Button("Test Actions…") {
            openWindowAndActivate(id: AppWindowID.testActions)
        }

        Button("Pair…") {
            openWindowAndActivate(id: AppWindowID.pairing)
        }

        Button("Open Editor") {
            openWindowAndActivate(id: AppWindowID.editor)
        }

        Divider()

        Button("Quit SideDeck Companion") {
            viewModel.quitTapped()
        }
        .onAppear {
            viewModel.refreshStatus()
        }
    }

    private func openWindowAndActivate(id: String) {
        NSApp.activate(ignoringOtherApps: true)
        openWindow(id: id)
    }
}
