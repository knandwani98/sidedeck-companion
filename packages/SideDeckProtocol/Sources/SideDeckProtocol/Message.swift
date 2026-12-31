import Foundation

public struct Message: Equatable, Sendable {
    public var v: Int
    public var id: String
    public var type: MessageType
    public var payload: MessagePayload

    public init(
        v: Int = ProtocolVersion.current,
        id: String,
        type: MessageType,
        payload: MessagePayload
    ) {
        self.v = v
        self.id = id
        self.type = type
        self.payload = payload
    }
}

public enum MessagePayload: Equatable, Sendable {
    case hello(HelloPayload)
    case welcome(WelcomePayload)
    case deck(ClientDeck)
    case getIcon(GetIconPayload)
    case icon(IconPayload)
    case press(PressPayload)
    case setValue(SetValuePayload)
    case result(ResultPayload)
    case state(StatePayload)
    case ping
    case pong
    case error(ErrorPayload)
}

extension Message: Codable {
    private enum CodingKeys: String, CodingKey {
        case v, id, type, payload
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        v = try container.decode(Int.self, forKey: .v)
        id = try container.decode(String.self, forKey: .id)
        type = try container.decode(MessageType.self, forKey: .type)
        payload = try MessagePayload.decode(type: type, from: container.superDecoder(forKey: .payload))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(v, forKey: .v)
        try container.encode(id, forKey: .id)
        try container.encode(type, forKey: .type)
        try payload.encode(to: container.superEncoder(forKey: .payload))
    }
}

extension MessagePayload {
    static func decode(type: MessageType, from decoder: Decoder) throws -> MessagePayload {
        switch type {
        case .hello:
            return .hello(try HelloPayload(from: decoder))
        case .welcome:
            return .welcome(try WelcomePayload(from: decoder))
        case .deck:
            return .deck(try ClientDeck(from: decoder))
        case .getIcon:
            return .getIcon(try GetIconPayload(from: decoder))
        case .icon:
            return .icon(try IconPayload(from: decoder))
        case .press:
            return .press(try PressPayload(from: decoder))
        case .setValue:
            return .setValue(try SetValuePayload(from: decoder))
        case .result:
            return .result(try ResultPayload(from: decoder))
        case .state:
            return .state(try StatePayload(from: decoder))
        case .ping:
            return .ping
        case .pong:
            return .pong
        case .error:
            return .error(try ErrorPayload(from: decoder))
        }
    }

    func encode(to encoder: Encoder) throws {
        switch self {
        case .hello(let payload):
            try payload.encode(to: encoder)
        case .welcome(let payload):
            try payload.encode(to: encoder)
        case .deck(let payload):
            try payload.encode(to: encoder)
        case .getIcon(let payload):
            try payload.encode(to: encoder)
        case .icon(let payload):
            try payload.encode(to: encoder)
        case .press(let payload):
            try payload.encode(to: encoder)
        case .setValue(let payload):
            try payload.encode(to: encoder)
        case .result(let payload):
            try payload.encode(to: encoder)
        case .state(let payload):
            try payload.encode(to: encoder)
        case .ping, .pong:
            try EmptyPayload().encode(to: encoder)
        case .error(let payload):
            try payload.encode(to: encoder)
        }
    }
}

public enum MessageCodec {
    public static func encodeJSON(_ message: Message) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(message)
    }

    public static func decodeJSON(_ data: Data) throws -> Message {
        do {
            let message = try JSONDecoder().decode(Message.self, from: data)
            guard message.v == ProtocolVersion.current else {
                throw ProtocolError.unsupportedVersion(message.v)
            }
            return message
        } catch let error as ProtocolError {
            throw error
        } catch {
            throw ProtocolError.invalidJSON
        }
    }
}
