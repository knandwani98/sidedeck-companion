import AppKit
import SwiftUI

struct MenuBarView: View {
    @Bindable var viewModel: MenuBarViewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text(viewModel.statusText)

        if viewModel.showsScanQR {
            Button("Scan QR") {
                openWindowAndActivate(id: AppWindowID.pairing)
            }
        }

        Button("Open SideDeck") {
            CompanionRuntime.shared.showEditor()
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
