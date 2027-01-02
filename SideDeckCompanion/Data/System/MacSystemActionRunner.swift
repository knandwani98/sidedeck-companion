import AppKit
import ApplicationServices
import CoreGraphics
import CoreWLAN
import Foundation
import IOBluetooth
import SideDeckProtocol

/// Runs device, media, capture, and settings actions on this Mac.
final class MacSystemActionRunner: SystemActionRunning, @unchecked Sendable {
    func run(_ action: DeckAction) async throws {
        switch action.type {
        case "brightnessUp":
            try await postMediaKey(2)
        case "brightnessDown":
            try await postMediaKey(3)
        case "volumeUp":
            try await postMediaKey(0)
        case "volumeDown":
            try await postMediaKey(1)
        case "missionControl":
            try openApp(path: "/System/Applications/Mission Control.app")
        case "spotlight":
            try await postKey(keyCode: 49, command: true)
        case "shutdown":
            try runAppleScript("tell application \"System Events\" to shut down")
        case "toggleBluetooth":
            try toggleBluetooth()
        case "toggleWifi":
            try toggleWifi()
        case "toggleAirDrop", "openAirDrop":
            try openAirDrop()
        case "controlCenter":
            try openControlCenter()
        case "darkMode":
            try toggleDarkMode()
        case "shazam":
            try openShazam()
        case "nightShift":
            try toggleNightShift()
        case "trueTone":
            try toggleTrueTone()
        case "selectWifi":
            if let name = action.shortcutName, !name.isEmpty {
                try joinWifi(named: name)
            } else {
                try openSettings("com.apple.wifi-settings-extension")
            }
        case "selectBluetooth":
            if let name = action.shortcutName, !name.isEmpty {
                try connectBluetooth(named: name)
            } else {
                try openSettings("com.apple.BluetoothSettings")
            }
        case "takePhoto":
            try openBundle("com.apple.PhotoBooth")
        case "takeVideo":
            try openBundle("com.apple.QuickTimePlayerX")
        case "recordAudio":
            try openBundle("com.apple.VoiceMemos")
        case "screenshot":
            try await takeScreenshot()
        case "mediaPlayPause":
            try await controlMedia(.playPause)
        case "mediaNext":
            try await controlMedia(.next)
        case "mediaPrevious":
            try await controlMedia(.previous)
        case "openPlaylist":
            try openPlaylist(named: action.shortcutName ?? "")
        case "openMessages":
            try openBundle("com.apple.MobileSMS")
        case "openMail":
            try openBundle("com.apple.mail")
        case "openDocuments":
            try openFolder(.documentDirectory)
        case "openDownloads":
            try openFolder(.downloadsDirectory)
        case "openDesktop":
            try openFolder(.desktopDirectory)
        case "openFinder":
            try openBundle("com.apple.finder")
        case "openNotes":
            try openBundle("com.apple.Notes")
        case "openSafari":
            try openBundle("com.apple.Safari")
        default:
            throw ActionError.unknownAction(action.type)
        }
    }

    func wifiNetworks() -> [String] {
        guard let interface = CWWiFiClient.shared().interface() else { return [] }
        let networks = (try? interface.scanForNetworks(withSSID: nil)) ?? []
        let names = networks.compactMap(\.ssid).filter { !$0.isEmpty }
        return Array(Set(names)).sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    func bluetoothDevices() -> [String] {
        guard Bundle.main.object(forInfoDictionaryKey: "NSBluetoothAlwaysUsageDescription") != nil else {
            return []
        }
        let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []
        return devices.compactMap(\.name).filter { !$0.isEmpty }
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    func musicPlaylists() async -> [String] {
        let script = """
        tell application "Music"
            set names to name of playlists
            set AppleScript's text item delimiters to linefeed
            return names as text
        end tell
        """
        guard let output = try? runAppleScriptReturning(script) else { return [] }
        return output
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func toggleWifi() throws {
        guard let interface = CWWiFiClient.shared().interface() else {
            throw ActionError.underlying("Wi-Fi is not available on this Mac.")
        }
        try interface.setPower(!interface.powerOn())
    }

    private func joinWifi(named name: String) throws {
        guard let interface = CWWiFiClient.shared().interface() else {
            throw ActionError.underlying("Wi-Fi is not available on this Mac.")
        }
        let networks = try interface.scanForNetworks(withSSID: nil)
        guard let network = networks.first(where: { $0.ssid == name }) else {
            throw ActionError.underlying("Could not find Wi-Fi network \(name).")
        }
        try interface.associate(to: network, password: nil)
    }

    private func toggleBluetooth() throws {
        let current = IOBluetoothPreferenceGetControllerPowerState()
        IOBluetoothPreferenceSetControllerPowerState(current == 0 ? 1 : 0)
        let updated = IOBluetoothPreferenceGetControllerPowerState()
        if updated == current {
            try openSettings("com.apple.BluetoothSettings")
        }
    }

    private func connectBluetooth(named name: String) throws {
        guard Bundle.main.object(forInfoDictionaryKey: "NSBluetoothAlwaysUsageDescription") != nil else {
            throw ActionError.underlying("Bluetooth permission is not configured.")
        }
        let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []
        guard let device = devices.first(where: { $0.name == name }) else {
            throw ActionError.underlying("Could not find Bluetooth device \(name).")
        }
        let result = device.openConnection()
        if result != kIOReturnSuccess {
            throw ActionError.underlying("Could not connect to \(name).")
        }
    }

    private func toggleDarkMode() throws {
        try requireAccessibility()
        try runAppleScript("""
        tell application "System Events"
            tell appearance preferences
                set dark mode to not dark mode
            end tell
        end tell
        """)
    }

    private func toggleNightShift() throws {
        if setNightShiftEnabled(!nightShiftEnabled()) {
            return
        }
        try openSettings("com.apple.Displays-Settings.extension")
    }

    private func toggleTrueTone() throws {
        if setTrueToneEnabled(!trueToneEnabled()) {
            return
        }
        try openSettings("com.apple.Displays-Settings.extension")
    }

    private func openShazam() throws {
        if NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.ShazamMac") != nil {
            try openBundle("com.apple.ShazamMac")
            return
        }
        try openControlCenter()
    }

    private func openControlCenter() throws {
        try requireAccessibility()
        try runAppleScript("""
        tell application "System Events"
            tell process "ControlCenter"
                click menu bar item 1 of menu bar 1
            end tell
        end tell
        """)
    }

    private func openAirDrop() throws {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preferences.sharing?AirDrop") {
            NSWorkspace.shared.open(url)
        }
        try runAppleScript("""
        tell application "Finder"
            activate
            open POSIX file "/System/Library/CoreServices/Finder.app/Contents/Applications/AirDrop.app"
        end tell
        """)
    }

    private func openPlaylist(named name: String) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            try openBundle("com.apple.Music")
            return
        }
        let escaped = trimmed.replacingOccurrences(of: "\"", with: "\\\"")
        try runAppleScript("""
        tell application "Music"
            activate
            play playlist "\(escaped)"
        end tell
        """)
    }

    private func takeScreenshot() async throws {
        if !CGPreflightScreenCaptureAccess() {
            _ = CGRequestScreenCaptureAccess()
        }
        let folder = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let file = folder.appendingPathComponent("SideDeck Screenshot \(formatter.string(from: Date())).png")
        do {
            try runProcess("/usr/sbin/screencapture", arguments: ["-i", file.path], wait: true)
            return
        } catch {
            try await postKey(keyCode: 21, command: true, shift: true)
        }
    }

    private func controlMedia(_ command: MediaCommand) async throws {
        if AXIsProcessTrusted() {
            try await postMediaKey(command.mediaKey)
            return
        }
        if try controlRunningPlayer(command) {
            return
        }
        try requireAccessibility()
        try await postMediaKey(command.mediaKey)
    }

    private func controlRunningPlayer(_ command: MediaCommand) throws -> Bool {
        let players: [(bundleId: String, appName: String)] = [
            ("com.apple.Music", "Music"),
            ("com.spotify.client", "Spotify")
        ]
        for player in players {
            guard NSWorkspace.shared.runningApplications.contains(where: { $0.bundleIdentifier == player.bundleId }) else {
                continue
            }
            try runAppleScript("""
            tell application "\(player.appName)"
                \(command.appleScript)
            end tell
            """)
            return true
        }
        return false
    }

    private func openSettings(_ pane: String) throws {
        let candidates = [
            "x-apple.systempreferences:\(pane)",
            "x-apple.systempreferences:com.apple.preference.\(pane)"
        ]
        for candidate in candidates {
            if let url = URL(string: candidate), NSWorkspace.shared.open(url) {
                return
            }
        }
        let settings = URL(fileURLWithPath: "/System/Applications/System Settings.app")
        if NSWorkspace.shared.open(settings) {
            return
        }
        throw ActionError.underlying("Could not open Settings.")
    }

    private func openBundle(_ bundleId: String) throws {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId) else {
            throw ActionError.applicationNotFound(bundleId)
        }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }

    private func openApp(path: String) throws {
        let url = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: path) else {
            throw ActionError.underlying("Could not open \(path).")
        }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }

    private func openFolder(_ directory: FileManager.SearchPathDirectory) throws {
        let url = FileManager.default.urls(for: directory, in: .userDomainMask)[0]
        NSWorkspace.shared.open(url)
    }

    private func postKey(keyCode: CGKeyCode, command: Bool, shift: Bool = false) async throws {
        try requireAccessibility()
        try await onMainThread {
            let source = CGEventSource(stateID: .hidSystemState)
            guard
                let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
                let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
            else {
                throw ActionError.underlying("Could not create keyboard events.")
            }
            var flags: CGEventFlags = []
            if command { flags.insert(.maskCommand) }
            if shift { flags.insert(.maskShift) }
            keyDown.flags = flags
            keyUp.flags = flags
            keyDown.post(tap: .cghidEventTap)
            usleep(8_000)
            keyUp.post(tap: .cghidEventTap)
        }
    }

    private func postMediaKey(_ key: Int32) async throws {
        try requireAccessibility()
        try await onMainThread {
            func post(down: Bool) {
                let flags = NSEvent.ModifierFlags(rawValue: down ? 0xA00 : 0xB00)
                let data1 = Int((key << 16) | ((down ? 0xA : 0xB) << 8))
                let event = NSEvent.otherEvent(
                    with: .systemDefined,
                    location: .zero,
                    modifierFlags: flags,
                    timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: 0,
                    context: nil,
                    subtype: 8,
                    data1: data1,
                    data2: -1
                )
                event?.cgEvent?.post(tap: .cghidEventTap)
            }
            post(down: true)
            usleep(8_000)
            post(down: false)
        }
    }

    private func requireAccessibility() throws {
        if AXIsProcessTrusted() { return }
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        throw ActionError.accessibilityRequired
    }

    private func onMainThread(_ work: @escaping @Sendable () throws -> Void) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            DispatchQueue.main.async {
                do {
                    try work()
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func runAppleScript(_ source: String) throws {
        _ = try runAppleScriptReturning(source)
    }

    @discardableResult
    private func runAppleScriptReturning(_ source: String) throws -> String {
        var error: NSDictionary?
        guard let script = NSAppleScript(source: source) else {
            throw ActionError.underlying("Could not create AppleScript.")
        }
        let result = script.executeAndReturnError(&error)
        if let error {
            let message = error[NSAppleScript.errorMessage] as? String ?? "AppleScript failed."
            throw ActionError.underlying(message)
        }
        return result.stringValue ?? ""
    }

    private func runProcess(_ path: String, arguments: [String], wait: Bool = false) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        try process.run()
        if wait {
            process.waitUntilExit()
        }
    }

    private func nightShiftEnabled() -> Bool {
        blueLightClient()?.enabled ?? false
    }

    private func setNightShiftEnabled(_ enabled: Bool) -> Bool {
        guard let client = blueLightClient() else { return false }
        return client.setEnabled(enabled)
    }

    private func trueToneEnabled() -> Bool {
        trueToneClient()?.enabled ?? false
    }

    private func setTrueToneEnabled(_ enabled: Bool) -> Bool {
        guard let client = trueToneClient() else { return false }
        return client.setEnabled(enabled)
    }

    private func blueLightClient() -> BlueLightClient? {
        BlueLightClient.shared
    }

    private func trueToneClient() -> TrueToneClient? {
        TrueToneClient.shared
    }
}

private enum MediaCommand {
    case playPause
    case next
    case previous

    var mediaKey: Int32 {
        switch self {
        case .playPause: return 16
        case .next: return 17
        case .previous: return 18
        }
    }

    var appleScript: String {
        switch self {
        case .playPause: return "playpause"
        case .next: return "next track"
        case .previous: return "previous track"
        }
    }
}

private final class BlueLightClient: @unchecked Sendable {
    static let shared: BlueLightClient? = {
        guard let handle = dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_LAZY),
              dlsym(handle, "OBJC_CLASS_$_CBBlueLightClient") != nil,
              let cls = NSClassFromString("CBBlueLightClient") as? NSObject.Type
        else {
            return nil
        }
        return BlueLightClient(client: cls.init())
    }()

    private let client: NSObject

    private init(client: NSObject) {
        self.client = client
    }

    var enabled: Bool {
        var status = [UInt8](repeating: 0, count: 64)
        let selector = NSSelectorFromString("getBlueLightStatus:")
        guard client.responds(to: selector) else { return false }
        typealias Getter = @convention(c) (AnyObject, Selector, UnsafeMutableRawPointer) -> Bool
        let method = unsafeBitCast(client.method(for: selector), to: Getter.self)
        let ok = status.withUnsafeMutableBytes { buffer in
            method(client, selector, buffer.baseAddress!)
        }
        return ok && status[1] != 0
    }

    func setEnabled(_ enabled: Bool) -> Bool {
        let selector = NSSelectorFromString("setEnabled:")
        guard client.responds(to: selector) else { return false }
        typealias Setter = @convention(c) (AnyObject, Selector, Bool) -> Bool
        let method = unsafeBitCast(client.method(for: selector), to: Setter.self)
        return method(client, selector, enabled)
    }
}

private final class TrueToneClient: @unchecked Sendable {
    static let shared: TrueToneClient? = {
        guard let handle = dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_LAZY),
              dlsym(handle, "OBJC_CLASS_$_CBTrueToneClient") != nil,
              let cls = NSClassFromString("CBTrueToneClient") as? NSObject.Type
        else {
            return nil
        }
        return TrueToneClient(client: cls.init())
    }()

    private let client: NSObject

    private init(client: NSObject) {
        self.client = client
    }

    var enabled: Bool {
        let selector = NSSelectorFromString("enabled")
        guard client.responds(to: selector) else { return false }
        typealias Getter = @convention(c) (AnyObject, Selector) -> Bool
        let method = unsafeBitCast(client.method(for: selector), to: Getter.self)
        return method(client, selector)
    }

    func setEnabled(_ enabled: Bool) -> Bool {
        let selector = NSSelectorFromString("setEnabled:")
        guard client.responds(to: selector) else { return false }
        typealias Setter = @convention(c) (AnyObject, Selector, Bool) -> Bool
        let method = unsafeBitCast(client.method(for: selector), to: Setter.self)
        return method(client, selector, enabled)
    }
}

@_silgen_name("IOBluetoothPreferenceGetControllerPowerState")
private func IOBluetoothPreferenceGetControllerPowerState() -> Int32

@_silgen_name("IOBluetoothPreferenceSetControllerPowerState")
private func IOBluetoothPreferenceSetControllerPowerState(_ state: Int32)
