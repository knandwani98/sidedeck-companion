import SideDeckProtocol

/// Runs Mac actions that are not audio, brightness, apps, keys, or Shortcuts.
protocol SystemActionRunning: Sendable {
    func run(_ action: DeckAction) async throws
    func wifiNetworks() -> [String]
    func bluetoothDevices() -> [String]
    func musicPlaylists() async -> [String]
}
