import Foundation

public struct HelloPayload: Codable, Equatable, Sendable {
    public var deviceId: String
    public var appVersion: String
    public var isPro: Bool

    public init(deviceId: String, appVersion: String, isPro: Bool) {
        self.deviceId = deviceId
        self.appVersion = appVersion
        self.isPro = isPro
    }
}

public struct Capabilities: Codable, Equatable, Sendable {
    public var volume: Bool
    public var brightness: Bool
    public var accessibility: Bool

    public init(volume: Bool, brightness: Bool, accessibility: Bool) {
        self.volume = volume
        self.brightness = brightness
        self.accessibility = accessibility
    }
}

public struct WelcomePayload: Codable, Equatable, Sendable {
    public var macName: String
    public var capabilities: Capabilities
    public var deckRevision: Int

    public init(macName: String, capabilities: Capabilities, deckRevision: Int) {
        self.macName = macName
        self.capabilities = capabilities
        self.deckRevision = deckRevision
    }
}

public struct GetIconPayload: Codable, Equatable, Sendable {
    public var hash: String

    public init(hash: String) {
        self.hash = hash
    }
}

public struct IconPayload: Codable, Equatable, Sendable {
    public var hash: String
    public var data: Data

    public init(hash: String, data: Data) {
        self.hash = hash
        self.data = data
    }
}

public struct PressPayload: Codable, Equatable, Sendable {
    public var buttonId: String

    public init(buttonId: String) {
        self.buttonId = buttonId
    }
}

public enum ControlKind: String, Codable, Sendable {
    case volume
    case brightness
}

public struct SetValuePayload: Codable, Equatable, Sendable {
    public var control: ControlKind
    public var value: Double

    public init(control: ControlKind, value: Double) {
        self.control = control
        self.value = value
    }
}

public struct ResultPayload: Codable, Equatable, Sendable {
    public var requestId: String
    public var success: Bool
    public var errorCode: String?

    public init(requestId: String, success: Bool, errorCode: String? = nil) {
        self.requestId = requestId
        self.success = success
        self.errorCode = errorCode
    }
}

public struct StatePayload: Codable, Equatable, Sendable {
    public var volume: Double
    public var mute: Bool
    public var brightness: Double
    public var runningButtons: [String]
    public var activeButtons: [String]?

    public init(
        volume: Double,
        mute: Bool,
        brightness: Double,
        runningButtons: [String],
        activeButtons: [String]? = nil
    ) {
        self.volume = volume
        self.mute = mute
        self.brightness = brightness
        self.runningButtons = runningButtons
        self.activeButtons = activeButtons
    }
}

public struct ErrorPayload: Codable, Equatable, Sendable {
    public var code: String
    public var message: String
    public var updateTarget: String?

    public init(code: String, message: String, updateTarget: String? = nil) {
        self.code = code
        self.message = message
        self.updateTarget = updateTarget
    }
}

public struct EmptyPayload: Codable, Equatable, Sendable {
    public init() {}
}
