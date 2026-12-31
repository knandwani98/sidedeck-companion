import Foundation

struct OpenApplication: Sendable {
    private let opener: any ApplicationOpening

    init(opener: any ApplicationOpening) {
        self.opener = opener
    }

    func execute(bundleIdentifier: String) async throws {
        try await opener.openApplication(bundleIdentifier: bundleIdentifier)
    }
}

struct OpenWebsite: Sendable {
    private let opener: any ApplicationOpening

    init(opener: any ApplicationOpening) {
        self.opener = opener
    }

    func execute(urlString: String) async throws {
        guard let url = URL(string: urlString), url.scheme != nil else {
            throw ActionError.invalidURL(urlString)
        }
        try await opener.openURL(url)
    }
}
