import Foundation

/// Contents of the Mac pairing QR code.
public struct PairingPayload: Codable, Equatable, Sendable {
    public var v: Int
    public var macId: String
    public var keyId: String
    public var key: Data
    public var port: UInt16

    public init(v: Int = 1, macId: String, keyId: String, key: Data, port: UInt16) {
        self.v = v
        self.macId = macId
        self.keyId = keyId
        self.key = key
        self.port = port
    }

    public func jsonString() throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(self)
        guard let string = String(data: data, encoding: .utf8) else {
            throw ProtocolError.invalidJSON
        }
        return string
    }

    public static func parse(_ string: String) throws -> PairingPayload {
        guard let data = string.data(using: .utf8) else {
            throw ProtocolError.invalidJSON
        }
        let payload: PairingPayload
        do {
            payload = try JSONDecoder().decode(PairingPayload.self, from: data)
        } catch {
            throw ProtocolError.invalidJSON
        }
        guard payload.v == 1, payload.key.count == 32, !payload.keyId.isEmpty, !payload.macId.isEmpty else {
            throw ProtocolError.invalidJSON
        }
        return payload
    }
}
