import AppKit

/// Wires Data adapters into Domain use cases and Presentation view models.
@MainActor
@Observable
final class AppCompositionRoot {
    let menuBarViewModel: MenuBarViewModel
    let actionSpikeViewModel: ActionSpikeViewModel
    let pairingViewModel: PairingViewModel
    private let linkServer: LinkServer

    init(
        statusProvider: any CompanionStatusProviding = PlaceholderCompanionStatus(),
        audio: any AudioControlling = CoreAudioController(),
        brightness: any BrightnessController = DisplayServicesBrightnessController(),
        opener: any ApplicationOpening = WorkspaceApplicationOpener(),
        keyboard: any KeyboardShortcutPosting = CGEventKeyboardShortcutPoster(),
        shortcuts: any ShortcutRunning = ProcessShortcutRunner(),
        store: any DeviceStoring = KeychainDeviceStore()
    ) {
        let getCompanionStatus = GetCompanionStatus(statusProvider: statusProvider)
        self.menuBarViewModel = MenuBarViewModel(getCompanionStatus: getCompanionStatus)
        self.menuBarViewModel.onQuit = {
            NSApplication.shared.terminate(nil)
        }

        let pairingSession = PairingSession()
        let completePairing = CompletePairing(store: store, session: pairingSession)
        let linkServer = LinkServer(
            getAudioState: GetAudioState(audio: audio),
            setVolume: SetVolume(audio: audio),
            toggleMute: ToggleMute(audio: audio),
            getBrightness: GetBrightness(brightness: brightness),
            setBrightness: SetBrightness(brightness: brightness),
            store: store,
            pairingSession: pairingSession,
            completePairing: completePairing
        )
        linkServer.onStatusChange = { [weak menuBarViewModel = self.menuBarViewModel] status in
            Task { @MainActor in
                menuBarViewModel?.updateStatus(status)
            }
        }
        self.linkServer = linkServer

        self.pairingViewModel = PairingViewModel(
            startPairing: StartPairing(store: store, session: pairingSession, port: DevelopmentLinkKey.port),
            listDevices: ListPairedDevices(store: store),
            removeDevice: RemovePairedDevice(store: store),
            pairingSession: pairingSession,
            onOfferStarted: { offer in
                PairingOfferFile.write(offer)
                linkServer.reloadKeys()
            },
            onOfferCleared: {
                PairingOfferFile.clear()
                linkServer.reloadKeys()
            },
            onRemoveDevice: { keyId in linkServer.disconnect(keyId: keyId) }
        )
        linkServer.onDevicesChanged = { [weak pairingViewModel = self.pairingViewModel] in
            Task { @MainActor in
                pairingViewModel?.refreshDevices()
            }
        }
        linkServer.start()

        self.actionSpikeViewModel = ActionSpikeViewModel(
            getAudioState: GetAudioState(audio: audio),
            setVolume: SetVolume(audio: audio),
            setMuted: SetMuted(audio: audio),
            observeAudioState: ObserveAudioState(audio: audio),
            getBrightness: GetBrightness(brightness: brightness),
            setBrightness: SetBrightness(brightness: brightness),
            openApplication: OpenApplication(opener: opener),
            openWebsite: OpenWebsite(opener: opener),
            postKeyboardShortcut: PostKeyboardShortcut(keyboard: keyboard),
            runAppleShortcut: RunAppleShortcut(runner: shortcuts)
        )
    }
}
