import Foundation

public struct DeckFile: Codable, Equatable, Sendable {
    public var schemaVersion: Int
    public var revision: Int
    public var profiles: [DeckProfile]

    public init(schemaVersion: Int, revision: Int, profiles: [DeckProfile]) {
        self.schemaVersion = schemaVersion
        self.revision = revision
        self.profiles = profiles
    }
}

public struct DeckProfile: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var pages: [DeckPage]

    public init(id: String, name: String, pages: [DeckPage]) {
        self.id = id
        self.name = name
        self.pages = pages
    }
}

public struct DeckPage: Codable, Equatable, Sendable {
    public var id: String
    public var buttons: [DeckButton]

    public init(id: String, buttons: [DeckButton]) {
        self.id = id
        self.buttons = buttons
    }
}

public struct DeckButtonAppearance: Codable, Equatable, Sendable {
    public var label: String?
    public var icon: DeckIcon
    public var color: String
    public var opacity: Double

    public init(
        label: String? = nil,
        icon: DeckIcon,
        color: String,
        opacity: Double = 1
    ) {
        self.label = label
        self.icon = icon
        self.color = color
        self.opacity = min(1, max(0, opacity))
    }
}

public struct DeckButton: Codable, Equatable, Sendable {
    public var id: String
    public var slot: Int
    public var label: String
    public var icon: DeckIcon
    public var color: String
    public var opacity: Double?
    public var onAppearance: DeckButtonAppearance?
    public var actions: [DeckAction]

    public init(
        id: String,
        slot: Int,
        label: String,
        icon: DeckIcon,
        color: String,
        actions: [DeckAction],
        opacity: Double? = nil,
        onAppearance: DeckButtonAppearance? = nil
    ) {
        self.id = id
        self.slot = slot
        self.label = label
        self.icon = icon
        self.color = color
        self.opacity = opacity
        self.onAppearance = onAppearance
        self.actions = actions
    }

    public var usesMuteState: Bool {
        actions.contains { $0.type == "toggleMute" || $0.type == "setMute" }
    }

    public var resolvedOpacity: Double {
        min(1, max(0, opacity ?? 1))
    }
}

public struct DeckIcon: Codable, Equatable, Sendable {
    public var kind: String
    public var ref: String

    public init(kind: String, ref: String) {
        self.kind = kind
        self.ref = ref
    }
}

public struct DeckAction: Codable, Equatable, Sendable {
    public var type: String
    public var bundleId: String?
    public var url: String?
    public var shortcutName: String?
    public var value: Double?
    public var delayMs: Int?
    public var keyCode: UInt16?
    public var command: Bool?
    public var shift: Bool?
    public var option: Bool?
    public var control: Bool?

    public init(
        type: String,
        bundleId: String? = nil,
        url: String? = nil,
        shortcutName: String? = nil,
        value: Double? = nil,
        delayMs: Int? = nil,
        keyCode: UInt16? = nil,
        command: Bool? = nil,
        shift: Bool? = nil,
        option: Bool? = nil,
        control: Bool? = nil
    ) {
        self.type = type
        self.bundleId = bundleId
        self.url = url
        self.shortcutName = shortcutName
        self.value = value
        self.delayMs = delayMs
        self.keyCode = keyCode
        self.command = command
        self.shift = shift
        self.option = option
        self.control = control
    }
}

/// Deck sent to the phone. Action details stay on the Mac.
public struct ClientDeck: Codable, Equatable, Sendable {
    public var revision: Int
    public var pages: [ClientPage]

    public init(revision: Int, pages: [ClientPage]) {
        self.revision = revision
        self.pages = pages
    }
}

public struct ClientPage: Codable, Equatable, Sendable {
    public var id: String
    public var buttons: [ClientButton]

    public init(id: String, buttons: [ClientButton]) {
        self.id = id
        self.buttons = buttons
    }
}

public struct ClientButton: Codable, Equatable, Sendable {
    public var id: String
    public var slot: Int
    public var label: String
    public var icon: DeckIcon
    public var color: String
    public var opacity: Double?
    public var onAppearance: DeckButtonAppearance?
    public var activeWhen: String?

    public init(
        id: String,
        slot: Int,
        label: String,
        icon: DeckIcon,
        color: String,
        opacity: Double? = nil,
        onAppearance: DeckButtonAppearance? = nil,
        activeWhen: String? = nil
    ) {
        self.id = id
        self.slot = slot
        self.label = label
        self.icon = icon
        self.color = color
        self.opacity = opacity
        self.onAppearance = onAppearance
        self.activeWhen = activeWhen
    }
}

public enum DeckPayload: Codable, Equatable, Sendable {
    case client(ClientDeck)

    public init(from decoder: Decoder) throws {
        self = .client(try ClientDeck(from: decoder))
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .client(let deck):
            try deck.encode(to: encoder)
        }
    }
}

public enum DeckLoader {
    public static func load(_ data: Data) throws -> DeckFile {
        let probe = try JSONDecoder().decode(SchemaProbe.self, from: data)
        guard probe.schemaVersion == 1 else {
            throw ProtocolError.unsupportedSchema(probe.schemaVersion)
        }
        return try JSONDecoder().decode(DeckFile.self, from: data)
    }

    public static func clientDeck(from file: DeckFile, isPro: Bool) -> ClientDeck {
        let profile = file.profiles.first
        let pages = (profile?.pages ?? []).enumerated().compactMap { index, page -> ClientPage? in
            if !isPro && index > 0 { return nil }
            return ClientPage(
                id: page.id,
                buttons: page.buttons.map {
                    ClientButton(
                        id: $0.id,
                        slot: $0.slot,
                        label: $0.label,
                        icon: $0.icon,
                        color: $0.color,
                        opacity: $0.resolvedOpacity,
                        onAppearance: $0.onAppearance,
                        activeWhen: $0.onAppearance == nil ? nil : ($0.usesMuteState ? "mute" : "toggle")
                    )
                }
            )
        }
        return ClientDeck(revision: file.revision, pages: pages)
    }
}

private struct SchemaProbe: Codable {
    var schemaVersion: Int
}
