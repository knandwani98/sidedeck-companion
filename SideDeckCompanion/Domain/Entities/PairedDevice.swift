import Foundation

struct PairedDevice: Codable, Equatable, Sendable, Identifiable {
    var id: String { keyId }
    var deviceId: String
    var name: String
    var keyId: String
    var key: Data
    var pairedAt: Date
}
