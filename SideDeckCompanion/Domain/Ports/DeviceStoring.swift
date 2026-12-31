import Foundation

protocol DeviceStoring: Sendable {
    func macId() throws -> String
    func devices() throws -> [PairedDevice]
    func save(_ device: PairedDevice) throws
    func remove(keyId: String) throws
}
