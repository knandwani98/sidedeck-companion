public enum ProtocolError: Error, Equatable, Sendable {
    case emptyFrame
    case oversizedFrame(Int)
    case truncatedFrame
    case invalidJSON
    case unsupportedVersion(Int)
    case unsupportedSchema(Int)
    case payloadMismatch(MessageType)
}
