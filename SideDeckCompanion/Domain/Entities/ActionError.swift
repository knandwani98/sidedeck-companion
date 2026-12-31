enum ActionError: Error, Equatable, Sendable {
    case volumeUnavailable
    case brightnessUnavailable
    case accessibilityRequired
    case applicationNotFound(String)
    case invalidURL(String)
    case shortcutFailed(String)
    case unknownButton(String)
    case unknownAction(String)
    case underlying(String)

    var errorCode: String {
        switch self {
        case .volumeUnavailable:
            return "volume_unavailable"
        case .brightnessUnavailable:
            return "brightness_unavailable"
        case .accessibilityRequired:
            return "accessibility_required"
        case .applicationNotFound:
            return "app_not_found"
        case .invalidURL:
            return "invalid_url"
        case .shortcutFailed:
            return "shortcut_failed"
        case .unknownButton:
            return "unknown_button"
        case .unknownAction:
            return "unknown_action"
        case .underlying:
            return "action_failed"
        }
    }
}
