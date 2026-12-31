import Foundation

/// Port for opening apps and websites on the Mac.
protocol ApplicationOpening: Sendable {
    func openApplication(bundleIdentifier: String) async throws
    func openURL(_ url: URL) async throws
}
