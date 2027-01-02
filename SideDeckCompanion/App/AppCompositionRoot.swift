import AppKit

/// Wires Data adapters into Domain use cases and Presentation view models.
@MainActor
@Observable
final class AppCompositionRoot {
    let menuBarViewModel: MenuBarViewModel
    let pairingViewModel: PairingViewModel
    let editorViewModel: EditorViewModel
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
        let deck = FileDeckRepository()
        let systemActions = MacSystemActionRunner()
        let executor = ActionExecutor(
            toggleMute: ToggleMute(audio: audio),
            setVolume: SetVolume(audio: audio),
            setMuted: SetMuted(audio: audio),
            setBrightness: SetBrightness(brightness: brightness),
            openApplication: OpenApplication(opener: opener),
            openWebsite: OpenWebsite(opener: opener),
            postKeyboardShortcut: PostKeyboardShortcut(keyboard: keyboard),
            runAppleShortcut: RunAppleShortcut(runner: shortcuts),
            systemActions: systemActions
        )
        let router = ActionRouter(deck: deck, executor: executor)
        let toggles = ButtonToggleStore()
        let pressButton = PressButton(router: router, deck: deck, toggles: toggles)
        let linkServer = LinkServer(
            getAudioState: GetAudioState(audio: audio),
            setVolume: SetVolume(audio: audio),
            getBrightness: GetBrightness(brightness: brightness),
            setBrightness: SetBrightness(brightness: brightness),
            observeAudioState: ObserveAudioState(audio: audio),
            pressButton: pressButton,
            deck: deck,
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
        self.editorViewModel = EditorViewModel(
            loadDeck: LoadDeck(deck: deck),
            saveDeck: SaveDeck(deck: deck),
            runAppleShortcut: RunAppleShortcut(runner: shortcuts),
            systemActions: systemActions,
            onSaved: { linkServer.publishDeck() }
        )
        linkServer.onDevicesChanged = { [weak self] in
            Task { @MainActor in
                self?.pairingViewModel.refreshDevices()
                self?.refreshMenuPairingState()
            }
        }
        linkServer.onConnectionChanged = { [weak self] _ in
            Task { @MainActor in
                self?.refreshMenuPairingState()
            }
        }
        pairingViewModel.onDevicesChanged = { [weak self] in
            self?.refreshMenuPairingState()
        }
        CompanionRuntime.shared.editorViewModel = editorViewModel
        NSApp.appearance = NSAppearance(named: .darkAqua)
        DispatchQueue.main.async { [weak self] in
            CompanionRuntime.shared.showEditor()
            self?.pairingViewModel.refreshDevices()
            self?.refreshMenuPairingState()
            self?.linkServer.start()
        }
    }

    private func refreshMenuPairingState() {
        menuBarViewModel.updatePairingState(
            deviceCount: pairingViewModel.devices.count,
            connected: linkServer.hasConnectedClient
        )
    }
}
