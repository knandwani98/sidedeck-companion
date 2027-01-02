import AppKit
import SwiftUI

@main
struct SideDeckCompanionApp: App {
    @State private var compositionRoot = AppCompositionRoot()

    var body: some Scene {
        MenuBarExtra("SideDeck Companion", systemImage: "rectangle.grid.3x2") {
            MenuBarView(viewModel: compositionRoot.menuBarViewModel)
        }

        Window("Scan QR", id: AppWindowID.pairing) {
            PairingView(viewModel: compositionRoot.pairingViewModel)
        }
        .defaultSize(width: 420, height: 560)
    }
}

enum AppWindowID {
    static let pairing = "pairing"
    static let editor = "editor"
}

@MainActor
final class CompanionRuntime {
    static let shared = CompanionRuntime()
    var editorViewModel: EditorViewModel?
    private var editorWindow: NSWindow?

    func showEditor() {
        guard let editorViewModel else { return }
        if let editorWindow {
            editorWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1120, height: 880),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "SideDeck"
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(calibratedRed: 0.067, green: 0.067, blue: 0.075, alpha: 1)
        window.titlebarAppearsTransparent = false
        window.contentViewController = NSHostingController(rootView: EditorView(viewModel: editorViewModel))
        window.setFrame(NSRect(x: 200, y: 200, width: 1120, height: 880), display: true)
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        editorWindow = window
        NSApp.activate(ignoringOtherApps: true)
    }
}
