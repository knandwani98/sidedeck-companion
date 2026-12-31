import Foundation

@MainActor
@Observable
final class ActionSpikeViewModel {
    var volume: Float = 0
    var isMuted = false
    var canControlVolume = false
    var brightness: Float = 0
    var canControlBrightness = false
    var accessibilityTrusted = false
    var shortcutNames: [String] = []
    var selectedShortcutName = ""
    var statusMessage = "Use these controls to test Mac actions."

    private let getAudioState: GetAudioState
    private let setVolume: SetVolume
    private let setMuted: SetMuted
    private let observeAudioState: ObserveAudioState
    private let getBrightness: GetBrightness
    private let setBrightness: SetBrightness
    private let openApplication: OpenApplication
    private let openWebsite: OpenWebsite
    private let postKeyboardShortcut: PostKeyboardShortcut
    private let runAppleShortcut: RunAppleShortcut
    private var observeTask: Task<Void, Never>?
    private var brightnessTask: Task<Void, Never>?

    init(
        getAudioState: GetAudioState,
        setVolume: SetVolume,
        setMuted: SetMuted,
        observeAudioState: ObserveAudioState,
        getBrightness: GetBrightness,
        setBrightness: SetBrightness,
        openApplication: OpenApplication,
        openWebsite: OpenWebsite,
        postKeyboardShortcut: PostKeyboardShortcut,
        runAppleShortcut: RunAppleShortcut
    ) {
        self.getAudioState = getAudioState
        self.setVolume = setVolume
        self.setMuted = setMuted
        self.observeAudioState = observeAudioState
        self.getBrightness = getBrightness
        self.setBrightness = setBrightness
        self.openApplication = openApplication
        self.openWebsite = openWebsite
        self.postKeyboardShortcut = postKeyboardShortcut
        self.runAppleShortcut = runAppleShortcut
    }

    func start() {
        refresh()
        observeTask?.cancel()
        observeTask = Task { [weak self] in
            guard let self else { return }
            for await state in self.observeAudioState.execute() {
                self.apply(audio: state)
            }
        }
        brightnessTask?.cancel()
        brightnessTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.refreshBrightness()
                try? await Task.sleep(for: .seconds(1))
            }
        }
        Task { await loadShortcuts() }
    }

    func stop() {
        observeTask?.cancel()
        brightnessTask?.cancel()
    }

    func refresh() {
        do {
            apply(audio: try getAudioState.execute())
        } catch {
            statusMessage = error.localizedDescription
        }
        refreshBrightness()
        accessibilityTrusted = postKeyboardShortcut.isAccessibilityTrusted()
    }

    func volumeChanged(_ value: Float) {
        do {
            try setVolume.execute(value)
            volume = value
            statusMessage = "Volume set to \(Int(value * 100))%."
        } catch {
            statusMessage = message(for: error)
        }
    }

    func muteToggled(_ muted: Bool) {
        do {
            try setMuted.execute(muted)
            isMuted = muted
            statusMessage = muted ? "Muted." : "Unmuted."
        } catch {
            statusMessage = message(for: error)
        }
    }

    func brightnessChanged(_ value: Float) {
        do {
            try setBrightness.execute(value)
            brightness = value
            statusMessage = "Brightness set to \(Int(value * 100))%."
        } catch {
            statusMessage = message(for: error)
        }
    }

    func openTextEdit() async {
        do {
            try await openApplication.execute(bundleIdentifier: "com.apple.TextEdit")
            statusMessage = "Opened TextEdit."
        } catch {
            statusMessage = message(for: error)
        }
    }

    func openAppleWebsite() async {
        do {
            try await openWebsite.execute(urlString: "https://www.apple.com")
            statusMessage = "Opened apple.com."
        } catch {
            statusMessage = message(for: error)
        }
    }

    func requestAccessibility() {
        postKeyboardShortcut.promptForAccessibilityTrust()
        postKeyboardShortcut.openAccessibilitySettings()
        accessibilityTrusted = postKeyboardShortcut.isAccessibilityTrusted()
        statusMessage = accessibilityTrusted
            ? "Accessibility is allowed."
            : "Allow SideDeck Companion in Accessibility, then try the shortcut again."
    }

    func sendTestShortcut() {
        do {
            try postKeyboardShortcut.execute(.phase1Test)
            statusMessage = "Sent the F13 test shortcut."
        } catch {
            accessibilityTrusted = postKeyboardShortcut.isAccessibilityTrusted()
            statusMessage = message(for: error)
        }
    }

    func runSelectedShortcut() async {
        do {
            try await runAppleShortcut.execute(named: selectedShortcutName)
            statusMessage = "Ran shortcut “\(selectedShortcutName)”."
        } catch {
            statusMessage = message(for: error)
        }
    }

    private func loadShortcuts() async {
        do {
            shortcutNames = try await runAppleShortcut.availableNames()
            if selectedShortcutName.isEmpty {
                selectedShortcutName = shortcutNames.first ?? ""
            }
        } catch {
            statusMessage = message(for: error)
        }
    }

    private func refreshBrightness() {
        do {
            let state = try getBrightness.execute()
            brightness = state.value
            canControlBrightness = state.isAvailable
        } catch {
            canControlBrightness = false
        }
    }

    private func apply(audio state: AudioState) {
        volume = state.volume
        isMuted = state.isMuted
        canControlVolume = state.canControlVolume
    }

    private func message(for error: Error) -> String {
        switch error {
        case ActionError.volumeUnavailable:
            return "This output has no volume control."
        case ActionError.brightnessUnavailable:
            return "This display does not allow brightness control."
        case ActionError.accessibilityRequired:
            return "Accessibility permission is required to send shortcuts."
        case ActionError.applicationNotFound(let bundleID):
            return "App not installed: \(bundleID)."
        case ActionError.invalidURL(let value):
            return "Invalid URL: \(value)."
        case ActionError.shortcutFailed(let message):
            return message
        case ActionError.underlying(let message):
            return message
        default:
            return error.localizedDescription
        }
    }
}
