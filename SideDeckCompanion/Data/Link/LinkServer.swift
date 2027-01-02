import AppKit
import ApplicationServices
import Foundation
import Network
import Security
import SideDeckProtocol

/// Advertises `_sidedeck._tcp` and accepts TLS sessions with paired or development keys.
final class LinkServer: @unchecked Sendable {
    var onStatusChange: (@Sendable (String) -> Void)?
    var onDevicesChanged: (@Sendable () -> Void)?
    var onConnectionChanged: (@Sendable (Bool) -> Void)?

    private let queue = DispatchQueue(label: "app.sidedeck.companion.link")
    private let getAudioState: GetAudioState
    private let setVolume: SetVolume
    private let getBrightness: GetBrightness
    private let setBrightness: SetBrightness
    private let observeAudioState: ObserveAudioState
    private let pressButton: PressButton
    private let deck: any DeckRepository
    private let store: any DeviceStoring
    private let pairingSession: PairingSession
    private let completePairing: CompletePairing
    private var listener: NWListener?
    private var connection: NWConnection?
    private var buffer = FrameBuffer()
    private var didReceiveHello = false
    private var connectedKeyId: String?
    private var clientConnected = false

    var hasConnectedClient: Bool {
        queue.sync { clientConnected }
    }
    private var clientIsPro = false
    private var stateTask: Task<Void, Never>?

    init(
        getAudioState: GetAudioState,
        setVolume: SetVolume,
        getBrightness: GetBrightness,
        setBrightness: SetBrightness,
        observeAudioState: ObserveAudioState,
        pressButton: PressButton,
        deck: any DeckRepository,
        store: any DeviceStoring,
        pairingSession: PairingSession,
        completePairing: CompletePairing
    ) {
        self.getAudioState = getAudioState
        self.setVolume = setVolume
        self.getBrightness = getBrightness
        self.setBrightness = setBrightness
        self.observeAudioState = observeAudioState
        self.pressButton = pressButton
        self.deck = deck
        self.store = store
        self.pairingSession = pairingSession
        self.completePairing = completePairing
    }

    func start() {
        startObservingState()
        queue.async { [weak self] in
            self?.restartLocked()
        }
    }

    func reloadKeys() {
        queue.async { [weak self] in
            self?.restartLocked()
        }
    }

    func disconnect(keyId: String) {
        queue.async { [weak self] in
            guard let self else { return }
            if self.connectedKeyId == keyId {
                self.connection?.cancel()
                self.connection = nil
                self.connectedKeyId = nil
                self.clientConnected = false
                self.onConnectionChanged?(false)
            }
            self.restartLocked()
        }
    }

    func publishDeck() {
        queue.async { [weak self] in
            guard let self, let connection = self.connection, self.didReceiveHello else { return }
            guard let deckFile = try? self.deck.load() else { return }
            let prepared = EditorImage.refreshedAppIcons(in: deckFile)
            self.send(
                Message(
                    id: UUID().uuidString,
                    type: .deck,
                    payload: .deck(DeckLoader.clientDeck(from: prepared, isPro: self.clientIsPro))
                ),
                on: connection
            )
        }
    }

    func stop() {
        stateTask?.cancel()
        stateTask = nil
        queue.async { [weak self] in
            self?.connection?.cancel()
            self?.listener?.cancel()
            self?.connection = nil
            self?.listener = nil
        }
    }

    private func restartLocked() {
        listener?.cancel()
        listener = nil
        startLocked()
    }

    private func startLocked() {
        do {
            let keys = currentKeys()
            guard !keys.isEmpty else {
                publish("Waiting for a paired device")
                return
            }
            let parameters = TLSParameters.make(keys: keys)
            let listener = try NWListener(
                using: parameters,
                on: NWEndpoint.Port(rawValue: DevelopmentLinkKey.port)!
            )
            listener.service = NWListener.Service(
                name: "SideDeck Companion",
                type: DevelopmentLinkKey.bonjourType
            )
            listener.stateUpdateHandler = { [weak self] state in
                self?.handleListenerState(state)
            }
            listener.newConnectionHandler = { [weak self] connection in
                self?.accept(connection)
            }
            listener.start(queue: queue)
            self.listener = listener
            publish("Advertising on port \(DevelopmentLinkKey.port)")
        } catch {
            publish("Link failed: \(error.localizedDescription)")
        }
    }

    private func currentKeys() -> [TLSKey] {
        var keys: [TLSKey] = []
        #if DEBUG
        keys.append(TLSKey(psk: DevelopmentLinkKey.psk, identity: DevelopmentLinkKey.identity))
        #endif
        if let offer = pairingSession.currentOffer() {
            keys.append(TLSKey(psk: offer.key, identity: offer.keyId))
        }
        if let devices = try? store.devices() {
            keys.append(contentsOf: devices.map { TLSKey(psk: $0.key, identity: $0.keyId) })
        }
        return keys
    }

    private func handleListenerState(_ state: NWListener.State) {
        switch state {
        case .ready:
            publish("Advertising on port \(DevelopmentLinkKey.port)")
        case .failed(let error):
            publish("Link failed: \(error.localizedDescription)")
        case .cancelled:
            break
        default:
            break
        }
    }

    private func accept(_ newConnection: NWConnection) {
        connection?.cancel()
        connection = newConnection
        buffer = FrameBuffer()
        didReceiveHello = false
        connectedKeyId = negotiatedKeyId(from: newConnection)

        newConnection.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                self.connectedKeyId = self.negotiatedKeyId(from: newConnection) ?? self.connectedKeyId
                self.publish("Client connected")
                self.receive(on: newConnection)
            case .failed(let error):
                self.publish("Client error: \(error.localizedDescription)")
            case .cancelled:
                if self.connection === newConnection {
                    self.connection = nil
                    self.didReceiveHello = false
                    self.connectedKeyId = nil
                    self.clientConnected = false
                    self.onConnectionChanged?(false)
                    self.publish("Advertising on port \(DevelopmentLinkKey.port)")
                }
            default:
                break
            }
        }
        newConnection.start(queue: queue)
    }

    private func receive(on connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            if let data, !data.isEmpty {
                self.handleIncoming(data, on: connection)
            }
            if isComplete || error != nil {
                connection.cancel()
                return
            }
            if self.connection === connection {
                self.receive(on: connection)
            }
        }
    }

    private func handleIncoming(_ data: Data, on connection: NWConnection) {
        do {
            let messages = try buffer.append(data)
            for message in messages {
                try handle(message, on: connection)
            }
        } catch ProtocolError.unsupportedVersion(let version) {
            send(
                Message(
                    id: UUID().uuidString,
                    type: .error,
                    payload: .error(
                        ErrorPayload(
                            code: "unsupported_version",
                            message: "Protocol version \(version) is not supported. Update SideDeck Companion.",
                            updateTarget: "mac"
                        )
                    )
                ),
                on: connection
            )
            connection.cancel()
        } catch {
            send(
                Message(
                    id: UUID().uuidString,
                    type: .error,
                    payload: .error(
                        ErrorPayload(
                            code: "bad_frame",
                            message: "The Mac could not read that message."
                        )
                    )
                ),
                on: connection
            )
            connection.cancel()
        }
    }

    private func handle(_ message: Message, on connection: NWConnection) throws {
        if !didReceiveHello && message.type != .hello {
            send(
                Message(
                    id: message.id,
                    type: .error,
                    payload: .error(ErrorPayload(code: "hello_required", message: "Send hello first."))
                ),
                on: connection
            )
            connection.cancel()
            return
        }

        switch message.payload {
        case .hello(let payload):
            didReceiveHello = true
            clientIsPro = payload.isPro
            let keyId = negotiatedKeyId(from: connection) ?? connectedKeyId
            connectedKeyId = keyId
            if let keyId, keyId != DevelopmentLinkKey.identity {
                if let device = try completePairing.execute(keyId: keyId, deviceId: payload.deviceId, name: payload.deviceId) {
                    PairingOfferFile.clear()
                    publish("Paired: \(device.name)")
                    onDevicesChanged?()
                } else if (try? store.devices().contains(where: { $0.keyId == keyId })) != true {
                    send(
                        Message(
                            id: message.id,
                            type: .error,
                            payload: .error(ErrorPayload(code: "unpaired", message: "Pair this device again."))
                        ),
                        on: connection
                    )
                    connection.cancel()
                    return
                } else {
                    publish("Connected: \(payload.deviceId)")
                }
            } else {
                publish("Connected: \(payload.deviceId)")
            }
            clientConnected = true
            onConnectionChanged?(true)
            let audio = try? getAudioState.execute()
            let brightness = try? getBrightness.execute()
            let deckFile = try? deck.load()
            send(
                Message(
                    id: message.id,
                    type: .welcome,
                    payload: .welcome(
                        WelcomePayload(
                            macName: Host.current().localizedName ?? "Mac",
                            capabilities: Capabilities(
                                volume: audio?.canControlVolume ?? false,
                                brightness: brightness?.isAvailable ?? false,
                                accessibility: AXIsProcessTrusted()
                            ),
                            deckRevision: deckFile?.revision ?? 0
                        )
                    )
                ),
                on: connection
            )
            if let deckFile {
                let prepared = EditorImage.refreshedAppIcons(in: deckFile)
                send(
                    Message(
                        id: message.id,
                        type: .deck,
                        payload: .deck(DeckLoader.clientDeck(from: prepared, isPro: payload.isPro))
                    ),
                    on: connection
                )
            }
            sendState(requestId: message.id, on: connection)
        case .press(let payload):
            let requestId = message.id
            let buttonId = payload.buttonId
            Task { [weak self] in
                await self?.handlePress(buttonId: buttonId, requestId: requestId, on: connection)
            }
        case .setValue(let payload):
            let clamped = min(1, max(0, payload.value))
            do {
                switch payload.control {
                case .volume:
                    try setVolume.execute(Float(clamped))
                case .brightness:
                    try setBrightness.execute(Float(clamped))
                }
                send(
                    Message(
                        id: message.id,
                        type: .result,
                        payload: .result(ResultPayload(requestId: message.id, success: true))
                    ),
                    on: connection
                )
            } catch let error as ActionError {
                send(
                    Message(
                        id: message.id,
                        type: .result,
                        payload: .result(
                            ResultPayload(requestId: message.id, success: false, errorCode: error.errorCode)
                        )
                    ),
                    on: connection
                )
            } catch {
                send(
                    Message(
                        id: message.id,
                        type: .result,
                        payload: .result(
                            ResultPayload(requestId: message.id, success: false, errorCode: "action_failed")
                        )
                    ),
                    on: connection
                )
            }
            sendState(requestId: message.id, on: connection)
        case .ping:
            send(Message(id: message.id, type: .pong, payload: .pong), on: connection)
        default:
            send(
                Message(
                    id: message.id,
                    type: .error,
                    payload: .error(
                        ErrorPayload(code: "unsupported_type", message: "Unsupported message \(message.type.rawValue).")
                    )
                ),
                on: connection
            )
        }
    }

    private func handlePress(buttonId: String, requestId: String, on connection: NWConnection) async {
        do {
            try await pressButton.execute(buttonId: buttonId)
            send(
                Message(
                    id: requestId,
                    type: .result,
                    payload: .result(ResultPayload(requestId: requestId, success: true))
                ),
                on: connection
            )
        } catch let error as ActionError {
            send(
                Message(
                    id: requestId,
                    type: .result,
                    payload: .result(
                        ResultPayload(requestId: requestId, success: false, errorCode: error.errorCode)
                    )
                ),
                on: connection
            )
        } catch {
            send(
                Message(
                    id: requestId,
                    type: .result,
                    payload: .result(
                        ResultPayload(requestId: requestId, success: false, errorCode: "action_failed")
                    )
                ),
                on: connection
            )
        }
        sendState(requestId: requestId, on: connection)
    }

    private func startObservingState() {
        stateTask?.cancel()
        stateTask = Task { [weak self] in
            guard let self else { return }
            for await _ in self.observeAudioState.execute() {
                self.queue.async {
                    guard let connection = self.connection, self.didReceiveHello else { return }
                    self.sendState(requestId: UUID().uuidString, on: connection)
                }
            }
        }
    }

    private func sendState(requestId: String, on connection: NWConnection) {
        let audio = try? getAudioState.execute()
        let brightness = try? getBrightness.execute()
        Task { [weak self] in
            let running = await self?.pressButton.runningButtons() ?? []
            let active = self?.pressButton.activeButtons() ?? []
            self?.send(
                Message(
                    id: requestId,
                    type: .state,
                    payload: .state(
                        StatePayload(
                            volume: Double(audio?.volume ?? 0),
                            mute: audio?.isMuted ?? false,
                            brightness: Double(brightness?.value ?? 0),
                            runningButtons: running,
                            activeButtons: active
                        )
                    )
                ),
                on: connection
            )
        }
    }

    private func send(_ message: Message, on connection: NWConnection) {
        guard let frame = try? FrameCodec.encode(message) else { return }
        connection.send(content: frame, completion: .contentProcessed { _ in })
    }

    private func negotiatedKeyId(from connection: NWConnection) -> String? {
        guard let metadata = connection.metadata(definition: NWProtocolTLS.definition) as? NWProtocolTLS.Metadata else {
            return nil
        }
        var identity: String?
        sec_protocol_metadata_access_pre_shared_keys(metadata.securityProtocolMetadata) { _, pskIdentity in
            identity = Self.string(from: pskIdentity)
        }
        return identity
    }

    private static func string(from data: dispatch_data_t) -> String? {
        var result = Data()
        (data as DispatchData).enumerateBytes { buffer, _, _ in
            result.append(contentsOf: buffer)
        }
        return String(data: result, encoding: .utf8)
    }

    private func publish(_ status: String) {
        onStatusChange?(status)
    }
}
