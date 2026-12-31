import Foundation

public enum FrameCodec {
    public static func encode(_ message: Message) throws -> Data {
        let json = try MessageCodec.encodeJSON(message)
        guard !json.isEmpty else { throw ProtocolError.emptyFrame }
        guard json.count <= ProtocolVersion.maxFrameSize else {
            throw ProtocolError.oversizedFrame(json.count)
        }

        var length = UInt32(json.count).bigEndian
        var frame = Data(bytes: &length, count: 4)
        frame.append(json)
        return frame
    }

    public static func decode(_ frame: Data) throws -> Message {
        var buffer = FrameBuffer()
        let messages = try buffer.append(frame)
        guard messages.count == 1, buffer.pendingByteCount == 0 else {
            throw ProtocolError.truncatedFrame
        }
        return messages[0]
    }
}

public struct FrameBuffer: Sendable {
    private var buffer = Data()

    public init() {}

    public var pendingByteCount: Int { buffer.count }

    public mutating func append(_ data: Data) throws -> [Message] {
        buffer.append(data)
        var messages: [Message] = []

        while buffer.count >= 4 {
            let length = buffer.prefix(4).reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
            if length == 0 {
                throw ProtocolError.emptyFrame
            }
            if length > ProtocolVersion.maxFrameSize {
                throw ProtocolError.oversizedFrame(Int(length))
            }

            let total = 4 + Int(length)
            guard buffer.count >= total else { break }

            let json = buffer.subdata(in: 4..<total)
            messages.append(try MessageCodec.decodeJSON(json))
            buffer.removeSubrange(0..<total)
        }

        return messages
    }
}
