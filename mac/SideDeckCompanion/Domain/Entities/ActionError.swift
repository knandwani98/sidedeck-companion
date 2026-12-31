enum ActionError: Error, Equatable, Sendable {
    case volumeUnavailable
    case brightnessUnavailable
    case accessibilityRequired
    case applicationNotFound(String)
    case invalidURL(String)
    case shortcutFailed(String)
    case underlying(String)
}
