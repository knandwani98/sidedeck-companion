import Foundation
import Network
import Security
import SideDeckProtocol

struct LinkCredentials: Sendable {
    var host: String
    var port: UInt16
    var identity: String
    var psk: Data
}

enum LinkClient {
    static let developmentPort: UInt16 = 8742
    static let developmentIdentity = "sidedeck-dev-v1"
    static let developmentPSK = Data([
        0x53, 0x69, 0x64, 0x65, 0x44, 0x65, 0x63, 0x6B,
        0x44, 0x65, 0x76, 0x4B, 0x65, 0x79, 0x21, 0x31,
        0x9A, 0x2C, 0x71, 0x08, 0xE4, 0x55, 0xB0, 0x17,
        0x6D, 0xC3, 0x4F, 0xA8, 0x22, 0x91, 0x0B, 0x7E
    ])

    static var pairingOfferURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SideDeck Companion", isDirectory: true)
            .appendingPathComponent("current-pairing.json")
    }

    static var savedPairingURL: URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("sidedeck-cli", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("pairing.json")
    }

    static func developmentCredentials(host: String) -> LinkCredentials {
        LinkCredentials(
            host: host,
            port: developmentPort,
            identity: developmentIdentity,
            psk: developmentPSK
        )
    }

    static func parameters(for credentials: LinkCredentials) -> NWParameters {
        let tls = NWProtocolTLS.Options()
        let pskData = credentials.psk.withUnsafeBytes { DispatchData(bytes: $0) }
        let identityData = Data(credentials.identity.utf8).withUnsafeBytes { DispatchData(bytes: $0) }
        sec_protocol_options_add_pre_shared_key(
            tls.securityProtocolOptions,
            pskData as dispatch_data_t,
            identityData as dispatch_data_t
        )
        sec_protocol_options_append_tls_ciphersuite(
            tls.securityProtocolOptions,
            tls_ciphersuite_t(rawValue: UInt16(TLS_PSK_WITH_AES_128_GCM_SHA256))!
        )
        return NWParameters(tls: tls, tcp: NWProtocolTCP.Options())
    }

    static func pair(host: String, payloadSource: String?) async throws {
        let payload = try loadPairingPayload(from: payloadSource)
        let credentials = LinkCredentials(
            host: host,
            port: payload.port,
            identity: payload.keyId,
            psk: payload.key
        )
        let session = try await connect(credentials)
        try await session.sendHello()
        let welcome = try await session.receive(until: .welcome)
        print("Paired with \(welcome.summary)")
        try savePairing(payload)
        print("Saved pairing to \(savedPairingURL.path)")
        session.close()
    }

    static func mute(host: String, forceDevelopmentKey: Bool) async throws {
        try await press(buttonId: "mute", host: host, forceDevelopmentKey: forceDevelopmentKey)
    }

    static func press(buttonId: String, host: String, forceDevelopmentKey: Bool) async throws {
        let credentials: LinkCredentials
        if !forceDevelopmentKey, let saved = try loadSavedPairing() {
            credentials = LinkCredentials(
                host: host,
                port: saved.port,
                identity: saved.keyId,
                psk: saved.key
            )
            print("Using saved pairing key \(saved.keyId)")
        } else {
            credentials = developmentCredentials(host: host)
            print("Using development key")
        }

        let session = try await connect(credentials)
        try await session.sendHello()
        let welcome = try await session.receive(until: .welcome)
        print("Connected to \(welcome.summary)")

        try await session.send(
            Message(
                id: "cli-press",
                type: .press,
                payload: .press(PressPayload(buttonId: buttonId))
            )
        )
        let result = try await session.receive(until: .result)
        print(result.summary)
        let state = try await session.receive(until: .state)
        print(state.summary)
        session.close()
    }

    static func setValue(control: String, value: Double, host: String, forceDevelopmentKey: Bool) async throws {
        guard let kind = ControlKind(rawValue: control) else {
            throw CLIError.unknownControl(control)
        }
        let credentials: LinkCredentials
        if !forceDevelopmentKey, let saved = try loadSavedPairing() {
            credentials = LinkCredentials(
                host: host,
                port: saved.port,
                identity: saved.keyId,
                psk: saved.key
            )
            print("Using saved pairing key \(saved.keyId)")
        } else {
            credentials = developmentCredentials(host: host)
            print("Using development key")
        }

        let session = try await connect(credentials)
        try await session.sendHello()
        let welcome = try await session.receive(until: .welcome)
        print("Connected to \(welcome.summary)")

        try await session.send(
            Message(
                id: "cli-set",
                type: .setValue,
                payload: .setValue(SetValuePayload(control: kind, value: value))
            )
        )
        let result = try await session.receive(until: .result)
        print(result.summary)
        let state = try await session.receive(until: .state)
        print(state.summary)
        session.close()
    }

    private static func connect(_ credentials: LinkCredentials) async throws -> LinkSession {
        let connection = NWConnection(
            host: NWEndpoint.Host(credentials.host),
            port: NWEndpoint.Port(rawValue: credentials.port)!,
            using: parameters(for: credentials)
        )
        let session = LinkSession(connection: connection)
        try await session.start()
        return session
    }

    private static func loadPairingPayload(from source: String?) throws -> PairingPayload {
        if let source {
            if source.hasPrefix("{") {
                return try PairingPayload.parse(source)
            }
            let data = try Data(contentsOf: URL(fileURLWithPath: source))
            guard let string = String(data: data, encoding: .utf8) else {
                throw ProtocolError.invalidJSON
            }
            return try PairingPayload.parse(string.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        guard FileManager.default.fileExists(atPath: pairingOfferURL.path) else {
            throw CLIError.missingPairingOffer(pairingOfferURL.path)
        }
        let string = try String(contentsOf: pairingOfferURL, encoding: .utf8)
        return try PairingPayload.parse(string.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private static func savePairing(_ payload: PairingPayload) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        try encoder.encode(payload).write(to: savedPairingURL, options: .atomic)
    }

    private static func loadSavedPairing() throws -> PairingPayload? {
        guard FileManager.default.fileExists(atPath: savedPairingURL.path) else { return nil }
        let string = try String(contentsOf: savedPairingURL, encoding: .utf8)
        return try PairingPayload.parse(string.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

enum CLIError: Error, CustomStringConvertible {
    case missingPairingOffer(String)
    case unknownControl(String)

    var description: String {
        switch self {
        case .missingPairingOffer(let path):
            return "No active pairing code at \(path). Open Pair in SideDeck Companion first."
        case .unknownControl(let control):
            return "Unknown control \(control). Use volume or brightness."
        }
    }
}

private struct ReceivedMessage {
    var type: MessageType
    var summary: String
}

private final class LinkSession: @unchecked Sendable {
    private let connection: NWConnection
    private let queue = DispatchQueue(label: "sidedeck.cli.link")
    private var buffer = FrameBuffer()
    private var waiters: [(MessageType, CheckedContinuation<ReceivedMessage, Error>)] = []

    init(connection: NWConnection) {
        self.connection = connection
    }

    func start() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    continuation.resume()
                    self.connection.stateUpdateHandler = nil
                    self.receiveLoop()
                case .failed(let error):
                    continuation.resume(throwing: error)
                default:
                    break
                }
            }
            connection.start(queue: queue)
        }
    }

    func sendHello() async throws {
        try await send(
            Message(
                id: "cli-hello",
                type: .hello,
                payload: .hello(HelloPayload(deviceId: "sidedeck-cli", appVersion: "0.1.0", isPro: false))
            )
        )
    }

    func send(_ message: Message) async throws {
        let frame = try FrameCodec.encode(message)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.send(content: frame, completion: .contentProcessed { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            })
        }
    }

    func receive(until type: MessageType) async throws -> ReceivedMessage {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                self.waiters.append((type, continuation))
            }
        }
    }

    func close() {
        connection.cancel()
    }

    private func receiveLoop() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            if let data, !data.isEmpty {
                self.handle(data)
            }
            if let error {
                self.fail(error)
                return
            }
            if isComplete {
                self.fail(ProtocolError.truncatedFrame)
                return
            }
            self.receiveLoop()
        }
    }

    private func handle(_ data: Data) {
        do {
            let messages = try buffer.append(data)
            for message in messages {
                let received = ReceivedMessage(type: message.type, summary: describe(message))
                if message.type == .error {
                    fail(CLIErrorMessage(received.summary))
                    return
                }
                if let index = waiters.firstIndex(where: { $0.0 == message.type }) {
                    let waiter = waiters.remove(at: index)
                    waiter.1.resume(returning: received)
                } else {
                    print(received.summary)
                }
            }
        } catch {
            fail(error)
        }
    }

    private func fail(_ error: Error) {
        for waiter in waiters {
            waiter.1.resume(throwing: error)
        }
        waiters.removeAll()
    }

    private func describe(_ message: Message) -> String {
        switch message.payload {
        case .welcome(let payload):
            return "welcome from \(payload.macName), volume \(payload.capabilities.volume), brightness \(payload.capabilities.brightness)"
        case .result(let payload):
            return payload.success ? "result: success" : "result: \(payload.errorCode ?? "failed")"
        case .state(let payload):
            return "state volume=\(payload.volume) mute=\(payload.mute) brightness=\(payload.brightness)"
        case .error(let payload):
            return "error \(payload.code): \(payload.message)"
        default:
            return message.type.rawValue
        }
    }
}

private struct CLIErrorMessage: Error, CustomStringConvertible {
    var description: String
    init(_ description: String) { self.description = description }
}
