import Foundation
import Testing
@testable import SideDeckProtocol

struct FrameCodecTests {
    @Test func roundTripsHello() throws {
        let message = Message(
            id: "m1",
            type: .hello,
            payload: .hello(HelloPayload(deviceId: "phone-1", appVersion: "0.1.0", isPro: false))
        )

        let frame = try FrameCodec.encode(message)
        let decoded = try FrameCodec.decode(frame)
        #expect(decoded == message)
    }

    @Test func reassemblesPartialReads() throws {
        let message = Message(id: "m2", type: .ping, payload: .ping)
        let frame = try FrameCodec.encode(message)
        var buffer = FrameBuffer()

        let first = try buffer.append(frame.prefix(3))
        #expect(first.isEmpty)

        let second = try buffer.append(frame.suffix(from: 3))
        #expect(second == [message])
        #expect(buffer.pendingByteCount == 0)
    }

    @Test func readsTwoFramesFromOneChunk() throws {
        let ping = Message(id: "p1", type: .ping, payload: .ping)
        let pong = Message(id: "p2", type: .pong, payload: .pong)
        var chunk = try FrameCodec.encode(ping)
        chunk.append(try FrameCodec.encode(pong))

        var buffer = FrameBuffer()
        let messages = try buffer.append(chunk)
        #expect(messages == [ping, pong])
    }

    @Test func rejectsZeroLength() {
        var buffer = FrameBuffer()
        #expect(throws: ProtocolError.emptyFrame) {
            try buffer.append(Data([0, 0, 0, 0]))
        }
    }

    @Test func rejectsOversizedLength() {
        var length = UInt32(ProtocolVersion.maxFrameSize + 1).bigEndian
        let header = Data(bytes: &length, count: 4)
        var buffer = FrameBuffer()
        #expect(throws: ProtocolError.oversizedFrame(ProtocolVersion.maxFrameSize + 1)) {
            try buffer.append(header)
        }
    }

    @Test func rejectsUnsupportedVersion() throws {
        let json = """
        {"v":2,"id":"x","type":"ping","payload":{}}
        """.data(using: .utf8)!
        #expect(throws: ProtocolError.unsupportedVersion(2)) {
            try MessageCodec.decodeJSON(json)
        }
    }
}
