public enum MessageType: String, Codable, Sendable, CaseIterable {
    case hello
    case welcome
    case deck
    case getIcon
    case icon
    case press
    case setValue
    case result
    case state
    case ping
    case pong
    case error
}
