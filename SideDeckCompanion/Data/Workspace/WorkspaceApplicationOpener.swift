import AppKit
import Foundation

final class WorkspaceApplicationOpener: ApplicationOpening, @unchecked Sendable {
    func openApplication(bundleIdentifier: String) async throws {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            throw ActionError.applicationNotFound(bundleIdentifier)
        }
        let configuration = NSWorkspace.OpenConfiguration()
        try await NSWorkspace.shared.openApplication(at: url, configuration: configuration)
    }

    func openURL(_ url: URL) async throws {
        let opened = NSWorkspace.shared.open(url)
        if !opened {
            throw ActionError.underlying("Could not open \(url.absoluteString).")
        }
    }
}
