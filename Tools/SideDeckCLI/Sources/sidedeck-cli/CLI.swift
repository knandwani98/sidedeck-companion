import Foundation
import SideDeckProtocol

@main
struct SideDeckCLI {
    static func main() async {
        let args = Array(CommandLine.arguments.dropFirst())
        do {
            switch args.first {
            case nil, "demo":
                try runDemo()
            case "encode-hello":
                try encodeHello()
            case "pair":
                let rest = Array(args.dropFirst())
                let host = rest.first(where: { !$0.hasPrefix("-") && !$0.hasPrefix("{") && !FileManager.default.fileExists(atPath: $0) }) ?? "127.0.0.1"
                let payloadSource = rest.first(where: { $0.hasPrefix("{") || FileManager.default.fileExists(atPath: $0) })
                try await LinkClient.pair(host: host, payloadSource: payloadSource)
            case "mute":
                let rest = Array(args.dropFirst())
                let forceDevelopmentKey = rest.contains("--dev")
                let host = rest.first(where: { $0 != "--dev" }) ?? "127.0.0.1"
                try await LinkClient.press(buttonId: "mute", host: host, forceDevelopmentKey: forceDevelopmentKey)
            case "set":
                let rest = Array(args.dropFirst())
                let forceDevelopmentKey = rest.contains("--dev")
                let values = rest.filter { $0 != "--dev" }
                guard values.count >= 2, let amount = Double(values[1]) else {
                    fputs("Usage: sidedeck-cli set <volume|brightness> <0-1> [--dev]\n", stderr)
                    Foundation.exit(1)
                }
                try await LinkClient.setValue(control: values[0], value: amount, host: "127.0.0.1", forceDevelopmentKey: forceDevelopmentKey)
            case "press":
                let rest = Array(args.dropFirst())
                let forceDevelopmentKey = rest.contains("--dev")
                let values = rest.filter { $0 != "--dev" }
                guard let buttonId = values.first else {
                    fputs("Usage: sidedeck-cli press <buttonId> [host] [--dev]\n", stderr)
                    Foundation.exit(1)
                }
                let host = values.dropFirst().first ?? "127.0.0.1"
                try await LinkClient.press(buttonId: buttonId, host: host, forceDevelopmentKey: forceDevelopmentKey)
            case "help", "--help", "-h":
                printHelp()
            default:
                fputs("Unknown command. Use sidedeck-cli help.\n", stderr)
                Foundation.exit(1)
            }
        } catch {
            fputs("Error: \(error)\n", stderr)
            Foundation.exit(1)
        }
    }

    static func printHelp() {
        print(
            """
            sidedeck-cli demo          Encode, split, and decode sample protocol messages
            sidedeck-cli encode-hello  Print a framed hello message as hex
            sidedeck-cli pair [host]   Pair with the Mac using the current Pair window code
            sidedeck-cli mute [host]   Toggle mute with the saved pairing key, or the development key
            sidedeck-cli mute --dev    Toggle mute with the Debug development key
            sidedeck-cli press <id>    Press a deck button by ID
            sidedeck-cli set volume 0.4 --dev
            sidedeck-cli set brightness 0.6 --dev
            sidedeck-cli help          Show this help
            """
        )
    }

    static func runDemo() throws {
        print("SideDeck protocol demo (v\(ProtocolVersion.current))")
        print("Max frame size: \(ProtocolVersion.maxFrameSize) bytes")
        print("")

        let hello = Message(
            id: "cli-1",
            type: .hello,
            payload: .hello(HelloPayload(deviceId: "cli-device", appVersion: "0.1.0", isPro: false))
        )
        let press = Message(
            id: "cli-2",
            type: .press,
            payload: .press(PressPayload(buttonId: "b7"))
        )
        let setValue = Message(
            id: "cli-3",
            type: .setValue,
            payload: .setValue(SetValuePayload(control: .volume, value: 0.4))
        )

        try showRoundTrip(hello)
        try showRoundTrip(press)
        try showRoundTrip(setValue)

        let framedHello = try FrameCodec.encode(hello)
        var buffer = FrameBuffer()
        print("Partial read test")
        let first = try buffer.append(framedHello.prefix(5))
        print("  after 5 bytes: \(first.count) messages, pending \(buffer.pendingByteCount)")
        let rest = try buffer.append(framedHello.dropFirst(5))
        print("  after remaining bytes: \(rest.map(\.type.rawValue))")
        print("")

        var two = try FrameCodec.encode(Message(id: "cli-4", type: .ping, payload: .ping))
        two.append(try FrameCodec.encode(Message(id: "cli-5", type: .pong, payload: .pong)))
        var twoBuffer = FrameBuffer()
        let both = try twoBuffer.append(two)
        print("Two frames in one read: \(both.map(\.type.rawValue))")
        print("")

        do {
            var bad = FrameBuffer()
            _ = try bad.append(Data([0, 0, 0, 0]))
            print("Zero-length frame: unexpected success")
        } catch {
            print("Zero-length frame rejected: \(error)")
        }

        do {
            var length = UInt32(ProtocolVersion.maxFrameSize + 1).bigEndian
            var oversized = FrameBuffer()
            _ = try oversized.append(Data(bytes: &length, count: 4))
            print("Oversized frame: unexpected success")
        } catch {
            print("Oversized frame rejected: \(error)")
        }

        print("")
        print("Demo finished. Protocol framing is working.")
    }

    static func encodeHello() throws {
        let hello = Message(
            id: UUID().uuidString,
            type: .hello,
            payload: .hello(HelloPayload(deviceId: "cli-device", appVersion: "0.1.0", isPro: false))
        )
        let frame = try FrameCodec.encode(hello)
        print(frame.map { String(format: "%02x", $0) }.joined())
    }

    static func showRoundTrip(_ message: Message) throws {
        let json = try MessageCodec.encodeJSON(message)
        let frame = try FrameCodec.encode(message)
        let decoded = try FrameCodec.decode(frame)
        print("\(message.type.rawValue)")
        print("  json: \(String(decoding: json, as: UTF8.self))")
        print("  frame bytes: \(frame.count)")
        print("  decoded id: \(decoded.id)")
        print("")
    }
}
