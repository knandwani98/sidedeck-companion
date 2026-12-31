import Foundation
import Security

final class KeychainDeviceStore: DeviceStoring, @unchecked Sendable {
    private let service = "app.sidedeck.companion"
    private let macIdAccount = "mac-id"
    private let devicesAccount = "paired-devices"
    private let lock = NSLock()

    func macId() throws -> String {
        lock.lock()
        defer { lock.unlock() }
        if let existing = try readString(account: macIdAccount) {
            return existing
        }
        let created = UUID().uuidString.lowercased()
        try writeString(created, account: macIdAccount)
        return created
    }

    func devices() throws -> [PairedDevice] {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try readData(account: devicesAccount) else { return [] }
        return try JSONDecoder().decode([PairedDevice].self, from: data)
    }

    func save(_ device: PairedDevice) throws {
        lock.lock()
        defer { lock.unlock() }
        var current = (try? decodeDevicesLocked()) ?? []
        current.removeAll { $0.keyId == device.keyId || $0.deviceId == device.deviceId }
        current.append(device)
        try writeData(try JSONEncoder().encode(current), account: devicesAccount)
    }

    func remove(keyId: String) throws {
        lock.lock()
        defer { lock.unlock() }
        var current = (try? decodeDevicesLocked()) ?? []
        current.removeAll { $0.keyId == keyId }
        try writeData(try JSONEncoder().encode(current), account: devicesAccount)
    }

    private func decodeDevicesLocked() throws -> [PairedDevice] {
        guard let data = try readData(account: devicesAccount) else { return [] }
        return try JSONDecoder().decode([PairedDevice].self, from: data)
    }

    private func readString(account: String) throws -> String? {
        guard let data = try readData(account: account) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func writeString(_ value: String, account: String) throws {
        try writeData(Data(value.utf8), account: account)
    }

    private func readData(account: String) throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else {
            throw ActionError.underlying("Keychain read failed (\(status)).")
        }
        return item as? Data
    }

    private func writeData(_ data: Data, account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw ActionError.underlying("Keychain write failed (\(status)).")
        }
    }
}
