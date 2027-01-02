import Foundation
import SideDeckProtocol

/// Maps a deck action type to the matching Mac use case.
struct ActionExecutor: ActionRunning {
    private let toggleMute: ToggleMute
    private let setVolume: SetVolume
    private let setMuted: SetMuted
    private let setBrightness: SetBrightness
    private let openApplication: OpenApplication
    private let openWebsite: OpenWebsite
    private let postKeyboardShortcut: PostKeyboardShortcut
    private let runAppleShortcut: RunAppleShortcut
    private let systemActions: any SystemActionRunning

    init(
        toggleMute: ToggleMute,
        setVolume: SetVolume,
        setMuted: SetMuted,
        setBrightness: SetBrightness,
        openApplication: OpenApplication,
        openWebsite: OpenWebsite,
        postKeyboardShortcut: PostKeyboardShortcut,
        runAppleShortcut: RunAppleShortcut,
        systemActions: any SystemActionRunning
    ) {
        self.toggleMute = toggleMute
        self.setVolume = setVolume
        self.setMuted = setMuted
        self.setBrightness = setBrightness
        self.openApplication = openApplication
        self.openWebsite = openWebsite
        self.postKeyboardShortcut = postKeyboardShortcut
        self.runAppleShortcut = runAppleShortcut
        self.systemActions = systemActions
    }

    func run(_ action: DeckAction) async throws {
        switch action.type {
        case "toggleMute":
            _ = try toggleMute.execute()
        case "setVolume":
            try setVolume.execute(Float(action.value ?? 0))
        case "setMute":
            try setMuted.execute((action.value ?? 0) >= 0.5)
        case "setBrightness":
            try setBrightness.execute(Float(action.value ?? 0))
        case "openApp":
            guard let bundleId = action.bundleId, !bundleId.isEmpty else {
                throw ActionError.unknownAction(action.type)
            }
            try await openApplication.execute(bundleIdentifier: bundleId)
        case "openURL":
            guard let url = action.url, !url.isEmpty else {
                throw ActionError.unknownAction(action.type)
            }
            try await openWebsite.execute(urlString: url)
        case "keystroke":
            guard let keyCode = action.keyCode else {
                throw ActionError.unknownAction(action.type)
            }
            try postKeyboardShortcut.execute(
                KeyboardShortcut(
                    keyCode: keyCode,
                    command: action.command ?? false,
                    shift: action.shift ?? false,
                    option: action.option ?? false,
                    control: action.control ?? false
                )
            )
        case "shortcut":
            guard let name = action.shortcutName, !name.isEmpty else {
                throw ActionError.unknownAction(action.type)
            }
            try await runAppleShortcut.execute(named: name)
        default:
            try await systemActions.run(action)
        }
    }
}
