import AppKit
import Foundation
import SideDeckProtocol
import SwiftUI
import UniformTypeIdentifiers

struct EditorAppChoice: Identifiable, Hashable {
    var id: String { bundleId }
    var name: String
    var bundleId: String
    var path: String
}

enum EditorIconSource: String, CaseIterable, Identifiable {
    case symbol
    case image
    case app

    var id: String { rawValue }

    var title: String {
        switch self {
        case .symbol: return "Symbol"
        case .image: return "Image"
        case .app: return "App icon"
        }
    }
}

@MainActor
@Observable
final class EditorViewModel {
    var deck: DeckFile = DefaultDeck.make()
    var selectedSlot = 0
    var inspectorVisible = true
    var label = ""
    var color = Color(hex: "#2F6FED")
    var opacity = 1.0
    var iconKind = "symbol"
    var iconRef = "app.fill"
    var iconSource: EditorIconSource = .symbol
    var iconQuery = ""
    var usesTwoStates = false
    var editingOnState = false
    var onLabel = ""
    var onColor = Color(hex: "#2F6FED")
    var onOpacity = 1.0
    var onIconKind = "symbol"
    var onIconRef = "square.grid.3x3.fill"
    var actionType = "openApp"
    var actionQuery = ""
    var appQuery = ""
    var selectedCategory: DeckActionCategory? = nil
    var bundleId = "com.apple.TextEdit"
    var url = "https://apple.com"
    var shortcutName = ""
    var volume = 0.5
    var brightness = 0.5
    var muteOn = true
    var keyCode: UInt16 = 105
    var command = false
    var shift = false
    var option = false
    var control = false
    var isRecordingShortcut = false
    var shortcutNames: [String] = []
    var wifiNetworks: [String] = []
    var bluetoothDevices: [String] = []
    var playlists: [String] = []
    var apps: [EditorAppChoice] = []
    var statusMessage = "Click a slot to edit that button, or drag a button to another slot."
    var isDirty = false

    let icons = [
        "speaker.slash.fill", "speaker.wave.2.fill", "speaker.wave.3.fill", "mic.slash.fill", "mic.fill",
        "headphones", "hifispeaker.fill", "airpodspro",
        "sun.max.fill", "sun.min.fill", "lightbulb.fill", "lightbulb", "moon.fill", "circle.lefthalf.filled",
        "display", "laptopcomputer", "iphone", "applewatch",
        "doc.text", "doc.fill", "folder.fill", "tray.fill", "note.text",
        "safari", "globe", "link", "envelope.fill", "message.fill",
        "person.crop.square", "person.fill", "person.2.fill", "video.fill", "phone.fill",
        "keyboard", "command", "option", "escape",
        "play.fill", "pause.fill", "playpause.fill", "stop.fill", "backward.fill", "forward.fill",
        "app.fill", "square.grid.3x3.fill", "plus.app.fill",
        "bolt.fill", "star.fill", "heart.fill", "flag.fill", "bookmark.fill",
        "house.fill", "wifi", "lock.fill", "gearshape.fill", "switch.2",
        "camera.fill", "photo.fill", "film.fill", "camera.viewfinder",
        "calendar", "clock.fill", "magnifyingglass", "bell.fill",
        "music.note", "music.note.list", "power", "rectangle.3.group"
    ]

    private let loadDeck: LoadDeck
    private let saveDeck: SaveDeck
    private let runAppleShortcut: RunAppleShortcut
    private let systemActions: any SystemActionRunning
    private let onSaved: () -> Void
    private var isSelecting = false
    private var keyMonitor: Any?

    init(
        loadDeck: LoadDeck,
        saveDeck: SaveDeck,
        runAppleShortcut: RunAppleShortcut,
        systemActions: any SystemActionRunning,
        onSaved: @escaping () -> Void
    ) {
        self.loadDeck = loadDeck
        self.saveDeck = saveDeck
        self.runAppleShortcut = runAppleShortcut
        self.systemActions = systemActions
        self.onSaved = onSaved
    }

    var selectedButton: DeckButton? {
        deck.button(at: selectedSlot)
    }

    var showsAppearance: Bool {
        guard !actionType.isEmpty else { return false }
        return !DeckActionCatalog.hidesAppearance(for: actionType)
    }

    var filteredIcons: [String] {
        let query = iconQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return icons }
        return icons.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    var filteredApps: [EditorAppChoice] {
        let query = appQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return apps }
        return apps.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var visibleCategories: [DeckActionCategory] {
        DeckActionCategory.allCases
    }

    var visibleActions: [DeckActionChoice] {
        let query = actionQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let source: [DeckActionChoice]
        if let selectedCategory, query.isEmpty {
            source = DeckActionCatalog.choices(in: selectedCategory)
        } else {
            source = DeckActionCatalog.choices
        }
        guard !query.isEmpty else { return source }
        return source.filter {
            $0.title.localizedCaseInsensitiveContains(query) || $0.category.title.localizedCaseInsensitiveContains(query)
        }
    }

    var previewLabel: String {
        let value = editingOnState && usesTwoStates ? onLabel : label
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Button" : trimmed
    }

    var previewColor: Color {
        editingOnState && usesTwoStates ? onColor : color
    }

    var previewOpacity: Double {
        editingOnState && usesTwoStates ? onOpacity : opacity
    }

    var previewIcon: DeckIcon {
        if editingOnState && usesTwoStates {
            return DeckIcon(kind: onIconKind, ref: onIconRef)
        }
        return DeckIcon(kind: iconKind, ref: iconRef)
    }

    var recordedShortcutLabel: String {
        KeyboardShortcut(
            keyCode: keyCode,
            command: command,
            shift: shift,
            option: option,
            control: control
        ).displayName
    }

    func appear() {
        reload()
        apps = Self.installedApps()
        Task { await loadShortcuts() }
        Task { await loadActionListsIfNeeded() }
    }

    func reload() {
        do {
            deck = EditorImage.refreshedAppIcons(in: try loadDeck.execute())
            select(slot: selectedSlot)
            statusMessage = "Loaded deck revision \(deck.revision)."
            isDirty = false
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func toggleInspector() {
        inspectorVisible.toggle()
    }

    func select(slot: Int) {
        stopRecordingShortcut()
        if !isSelecting {
            applySelectedSlotIfNamed()
        }
        isSelecting = true
        defer { isSelecting = false }

        selectedSlot = slot
        editingOnState = false
        iconQuery = ""
        if let button = deck.button(at: slot) {
            actionQuery = ""
            appQuery = ""
            label = button.label
            color = Color(hex: button.color)
            opacity = button.resolvedOpacity
            iconKind = button.icon.kind
            iconRef = button.icon.ref
            iconSource = Self.source(for: button.icon)
            if let onAppearance = button.onAppearance {
                usesTwoStates = true
                onLabel = onAppearance.label ?? button.label
                onColor = Color(hex: onAppearance.color)
                onOpacity = onAppearance.opacity
                onIconKind = onAppearance.icon.kind
                onIconRef = onAppearance.icon.ref
            } else if button.usesMuteState {
                usesTwoStates = true
                onLabel = button.label == "Mute" ? "Unmute" : button.label
                onColor = Color(hex: button.color)
                onOpacity = 1
                onIconKind = "symbol"
                onIconRef = "speaker.wave.2.fill"
            } else {
                usesTwoStates = false
                resetOnAppearance(from: button)
            }
            let action = button.actions.first ?? DeckAction(type: "openApp")
            actionType = action.type
            selectedCategory = DeckActionCatalog.choice(for: action.type)?.category ?? .apps
            bundleId = action.bundleId ?? "com.apple.TextEdit"
            url = action.url ?? "https://"
            shortcutName = action.shortcutName ?? shortcutNames.first ?? ""
            volume = action.value ?? 0.5
            brightness = action.value ?? 0.5
            muteOn = (action.value ?? 1) >= 0.5
            keyCode = action.keyCode ?? 105
            command = action.command ?? false
            shift = action.shift ?? false
            option = action.option ?? false
            control = action.control ?? false
            Task { await loadActionListsIfNeeded() }
        } else {
            resetEmptySlot()
            statusMessage = "Empty slot \(slot + 1). Choose an action, or leave it blank."
        }
    }

    func chooseCategory(_ category: DeckActionCategory?) {
        selectedCategory = category
        actionQuery = ""
    }

    func chooseAction(_ choice: DeckActionChoice) {
        actionType = choice.type
        selectedCategory = choice.category
        applyActionDefaults(choice)
        if choice.type == "toggleMute" || choice.type == "setMute" {
            setUsesTwoStates(true)
        } else {
            usesTwoStates = false
            editingOnState = false
        }
        if choice.type == "openApp" {
            if let app = apps.first(where: { $0.bundleId == bundleId }) ?? apps.first {
                chooseApp(app)
            }
        } else {
            applyLiveEdits()
        }
        Task { await loadActionListsIfNeeded() }
    }

    @discardableResult
    func assignAction(_ type: String, to slot: Int) -> Bool {
        guard let choice = DeckActionCatalog.choice(for: type) else { return false }
        stopRecordingShortcut()
        applySelectedSlotIfNamed()
        select(slot: slot)
        chooseAction(choice)
        return deck.button(at: slot) != nil
    }

    func chooseApp(_ app: EditorAppChoice) {
        bundleId = app.bundleId
        label = app.name
        color = Color(hex: "#2C2C2E")
        opacity = 1
        usesTwoStates = false
        if let encoded = Self.appIconBase64(path: app.path) {
            iconKind = "image"
            iconRef = encoded
            iconSource = .app
        }
        applyLiveEdits()
    }

    func setUsesTwoStates(_ enabled: Bool) {
        usesTwoStates = enabled
        if enabled {
            if onIconRef.isEmpty {
                seedOnAppearanceFromCurrent()
            }
            if actionType == "toggleMute" || actionType == "setMute" {
                if onIconKind == "symbol", onIconRef == iconRef, iconRef == "speaker.slash.fill" {
                    onIconRef = "speaker.wave.2.fill"
                }
                if onLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || onLabel == label {
                    onLabel = label == "Mute" ? "Unmute" : label
                }
            }
        } else {
            editingOnState = false
        }
        applyLiveEdits()
    }

    func chooseSymbol(_ symbol: String) {
        setCurrentIcon(kind: "symbol", ref: symbol, source: .symbol)
        applyLiveEdits()
    }

    func chooseImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .heic, .webP, .gif, .icns, .tiff]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Choose an image or logo for this button."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let image = NSImage(contentsOf: url), let encoded = EditorImage.pngBase64(from: image) else {
            statusMessage = "Could not read that image."
            return
        }
        setCurrentIcon(kind: "image", ref: encoded, source: .image)
        applyLiveEdits()
    }

    func useAppIcon() {
        guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId) else {
            statusMessage = "Choose an installed app first."
            return
        }
        let image = NSWorkspace.shared.icon(forFile: appURL.path)
        guard let encoded = EditorImage.pngBase64(from: image) else {
            statusMessage = "Could not read that app icon."
            return
        }
        setCurrentIcon(kind: "image", ref: encoded, source: .app)
        applyLiveEdits()
    }

    func startRecordingShortcut() {
        stopRecordingShortcut()
        isRecordingShortcut = true
        statusMessage = "Press the shortcut keys now."
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if event.keyCode == 53 && event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty {
                self.stopRecordingShortcut()
                self.statusMessage = "Shortcut recording cancelled."
                return nil
            }
            self.keyCode = event.keyCode
            self.command = event.modifierFlags.contains(.command)
            self.shift = event.modifierFlags.contains(.shift)
            self.option = event.modifierFlags.contains(.option)
            self.control = event.modifierFlags.contains(.control)
            self.stopRecordingShortcut()
            self.applyLiveEdits()
            self.statusMessage = "Recorded \(self.recordedShortcutLabel)."
            return nil
        }
    }

    func stopRecordingShortcut() {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
        }
        keyMonitor = nil
        isRecordingShortcut = false
    }

    func applyLiveEdits() {
        guard !isSelecting else { return }
        applySelectedSlotIfNamed()
    }

    func applySelectedSlot() {
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            statusMessage = "Give the button a name first."
            return
        }
        let onAppearance: DeckButtonAppearance? = usesTwoStates
            ? DeckButtonAppearance(
                label: onLabel.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
                icon: DeckIcon(kind: onIconKind, ref: onIconRef),
                color: onColor.hexString,
                opacity: onOpacity
            )
            : nil
        let button = DeckButton(
            id: selectedButton?.id ?? "b\(selectedSlot)-\(UUID().uuidString.prefix(8))",
            slot: selectedSlot,
            label: trimmed,
            icon: DeckIcon(kind: iconKind, ref: iconRef),
            color: color.hexString,
            actions: [makeAction()],
            opacity: opacity,
            onAppearance: onAppearance
        )
        deck.setButton(button, at: selectedSlot)
        isDirty = true
        statusMessage = "Updated slot \(selectedSlot + 1). Save to send it to the phone."
    }

    func clearSelectedSlot() {
        stopRecordingShortcut()
        deck.setButton(nil, at: selectedSlot)
        isDirty = true
        isSelecting = true
        resetEmptySlot()
        isSelecting = false
        statusMessage = "Cleared slot \(selectedSlot + 1). Save to send it to the phone."
    }

    @discardableResult
    func moveButton(from source: Int, to destination: Int) -> Bool {
        stopRecordingShortcut()
        applySelectedSlotIfNamed()
        let swapped = deck.button(at: destination) != nil
        guard deck.moveButton(from: source, to: destination) else { return false }
        isDirty = true
        isSelecting = true
        select(slot: destination)
        statusMessage = swapped
            ? "Swapped slots \(source + 1) and \(destination + 1). Save to send it to the phone."
            : "Moved slot \(source + 1) to slot \(destination + 1). Save to send it to the phone."
        return true
    }

    func save() {
        applySelectedSlotIfNamed()
        do {
            deck = try saveDeck.execute(deck)
            isDirty = false
            statusMessage = "Saved deck revision \(deck.revision)."
            onSaved()
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func applyActionDefaults(_ choice: DeckActionChoice) {
        label = choice.title
        onLabel = choice.title
        shortcutName = ""
        iconKind = "symbol"
        iconRef = choice.icon
        iconSource = .symbol
        color = Color(hex: choice.color)
        opacity = 1
        if choice.type == "openMessages" {
            bundleId = "com.apple.MobileSMS"
            label = "Messages"
            applyBundledAppLook(bundleId: bundleId, fallbackName: "Messages")
        } else if choice.type == "openMail" {
            bundleId = "com.apple.mail"
            label = "Mail"
            applyBundledAppLook(bundleId: bundleId, fallbackName: "Mail")
        } else if choice.type == "openFinder" {
            bundleId = "com.apple.finder"
            label = "Finder"
            applyBundledAppLook(bundleId: bundleId, fallbackName: "Finder")
        } else if choice.type == "openNotes" {
            bundleId = "com.apple.Notes"
            label = "Notes"
            applyBundledAppLook(bundleId: bundleId, fallbackName: "Notes")
        } else if choice.type == "openSafari" {
            bundleId = "com.apple.Safari"
            label = "Safari"
            applyBundledAppLook(bundleId: bundleId, fallbackName: "Safari")
        }
    }

    private func applyBundledAppLook(bundleId: String, fallbackName: String) {
        label = fallbackName
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId),
           let encoded = Self.appIconBase64(path: url.path) {
            iconKind = "image"
            iconRef = encoded
            iconSource = .app
        }
    }

    private func applySelectedSlotIfNamed() {
        if !label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            applySelectedSlot()
        }
    }

    private func resetEmptySlot() {
        label = ""
        color = Color(hex: "#2F6FED")
        opacity = 1
        iconKind = "symbol"
        iconRef = "app.fill"
        iconSource = .symbol
        usesTwoStates = false
        editingOnState = false
        onLabel = ""
        onColor = Color(hex: "#2F6FED")
        onOpacity = 1
        onIconKind = "symbol"
        onIconRef = "square.grid.3x3.fill"
        actionType = ""
        bundleId = "com.apple.TextEdit"
        url = "https://apple.com"
        shortcutName = ""
    }

    private func resetOnAppearance(from button: DeckButton) {
        onLabel = button.label
        onColor = Color(hex: button.color)
        onOpacity = 1
        onIconKind = button.icon.kind
        onIconRef = button.icon.ref
    }

    private func seedOnAppearanceFromCurrent() {
        onLabel = label
        onColor = color
        onOpacity = 1
        onIconKind = iconKind
        onIconRef = iconRef
    }

    private func setCurrentIcon(kind: String, ref: String, source: EditorIconSource) {
        if editingOnState && usesTwoStates {
            onIconKind = kind
            onIconRef = ref
        } else {
            iconKind = kind
            iconRef = ref
        }
        iconSource = source
    }

    private func makeAction() -> DeckAction {
        switch actionType {
        case "setVolume":
            return DeckAction(type: "setVolume", value: volume)
        case "setMute":
            return DeckAction(type: "setMute", value: muteOn ? 1 : 0)
        case "setBrightness":
            return DeckAction(type: "setBrightness", value: brightness)
        case "openApp":
            return DeckAction(type: "openApp", bundleId: bundleId)
        case "openURL":
            return DeckAction(type: "openURL", url: url)
        case "keystroke":
            return DeckAction(
                type: "keystroke",
                keyCode: keyCode,
                command: command,
                shift: shift,
                option: option,
                control: control
            )
        case "shortcut", "selectWifi", "selectBluetooth", "openPlaylist":
            return DeckAction(type: actionType, shortcutName: shortcutName)
        case "openMessages", "openMail", "openFinder", "openNotes", "openSafari":
            return DeckAction(type: actionType, bundleId: bundleId)
        default:
            return DeckAction(type: actionType)
        }
    }

    private func loadShortcuts() async {
        shortcutNames = (try? await runAppleShortcut.availableNames()) ?? []
        if shortcutName.isEmpty {
            shortcutName = shortcutNames.first ?? ""
        }
    }

    private func loadActionListsIfNeeded() async {
        switch actionType {
        case "selectWifi":
            wifiNetworks = systemActions.wifiNetworks()
            adoptListedName(wifiNetworks)
        case "selectBluetooth":
            bluetoothDevices = systemActions.bluetoothDevices()
            adoptListedName(bluetoothDevices)
        case "openPlaylist":
            playlists = await systemActions.musicPlaylists()
            adoptListedName(playlists)
        case "shortcut":
            adoptListedName(shortcutNames)
        default:
            break
        }
    }

    private func adoptListedName(_ names: [String]) {
        guard !names.isEmpty else { return }
        if shortcutName.isEmpty || !names.contains(shortcutName) {
            shortcutName = names[0]
            applyLiveEdits()
        }
    }

    private static func source(for icon: DeckIcon) -> EditorIconSource {
        icon.kind == "image" || icon.kind == "avatar" ? .image : .symbol
    }

    private static func appIconBase64(path: String) -> String? {
        EditorImage.pngBase64(from: NSWorkspace.shared.icon(forFile: path))
    }

    static func installedApps() -> [EditorAppChoice] {
        let folders = [
            URL(fileURLWithPath: "/Applications"),
            URL(fileURLWithPath: "/System/Applications"),
            URL(fileURLWithPath: "/System/Applications/Utilities"),
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications")
        ]
        var seen: Set<String> = []
        var choices: [EditorAppChoice] = []
        for folder in folders {
            collectApps(in: folder, seen: &seen, into: &choices)
        }
        return choices.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private static func collectApps(in folder: URL, seen: inout Set<String>, into choices: inout [EditorAppChoice]) {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )) ?? []
        for url in urls {
            if url.pathExtension == "app" {
                guard let bundle = Bundle(url: url), let bundleId = bundle.bundleIdentifier else { continue }
                guard seen.insert(bundleId).inserted else { continue }
                let name = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
                    ?? bundle.object(forInfoDictionaryKey: "CFBundleName") as? String
                    ?? url.deletingPathExtension().lastPathComponent
                choices.append(EditorAppChoice(name: name, bundleId: bundleId, path: url.path))
            } else if (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                collectApps(in: url, seen: &seen, into: &choices)
            }
        }
    }
}

enum EditorImage {
    /// Longest side in pixels. Enough for retina keys, small enough to decode quickly.
    static let maxPixelSide: CGFloat = 256

    static func pngBase64(from image: NSImage, maxSide: CGFloat = maxPixelSide) -> String? {
        guard let source = bestCGImage(from: image) else { return nil }
        let srcW = CGFloat(source.width)
        let srcH = CGFloat(source.height)
        let longest = max(srcW, srcH)
        let scale = longest > 0 ? min(1, maxSide / longest) : 1
        let dstW = max(1, Int((srcW * scale).rounded()))
        let dstH = max(1, Int((srcH * scale).rounded()))

        guard let context = CGContext(
            data: nil,
            width: dstW,
            height: dstH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }
        context.interpolationQuality = .high
        context.draw(source, in: CGRect(x: 0, y: 0, width: dstW, height: dstH))
        guard let scaled = context.makeImage() else { return nil }
        let bitmap = NSBitmapImageRep(cgImage: scaled)
        guard let png = bitmap.representation(using: .png, properties: [:]) else {
            return nil
        }
        return png.base64EncodedString()
    }

    static func refreshedAppIcons(in file: DeckFile) -> DeckFile {
        var next = file
        for profileIndex in next.profiles.indices {
            for pageIndex in next.profiles[profileIndex].pages.indices {
                for buttonIndex in next.profiles[profileIndex].pages[pageIndex].buttons.indices {
                    next.profiles[profileIndex].pages[pageIndex].buttons[buttonIndex] = refreshedAppIcon(
                        next.profiles[profileIndex].pages[pageIndex].buttons[buttonIndex]
                    )
                }
            }
        }
        return next
    }

    private static func refreshedAppIcon(_ button: DeckButton) -> DeckButton {
        guard let encoded = appIconBase64(for: button) else { return button }
        var next = button
        if shouldRefreshAppIcon(button.icon, actions: button.actions) {
            next.icon = DeckIcon(kind: "image", ref: encoded)
        }
        if var appearance = next.onAppearance, shouldRefreshAppIcon(appearance.icon, actions: button.actions) {
            appearance.icon = DeckIcon(kind: "image", ref: encoded)
            next.onAppearance = appearance
        }
        return next
    }

    private static func shouldRefreshAppIcon(_ icon: DeckIcon, actions: [DeckAction]) -> Bool {
        guard icon.kind == "image" || icon.kind == "avatar" else { return false }
        return actions.contains { action in
            DeckActionCatalog.hidesAppearance(for: action.type) && appBundleId(for: action) != nil
        }
    }

    private static func appIconBase64(for button: DeckButton) -> String? {
        for action in button.actions {
            guard let bundleId = appBundleId(for: action),
                  let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId) else {
                continue
            }
            return pngBase64(from: NSWorkspace.shared.icon(forFile: url.path))
        }
        return nil
    }

    private static func appBundleId(for action: DeckAction) -> String? {
        if let bundleId = action.bundleId, !bundleId.isEmpty {
            return bundleId
        }
        switch action.type {
        case "openMessages": return "com.apple.MobileSMS"
        case "openMail": return "com.apple.mail"
        case "openFinder": return "com.apple.finder"
        case "openNotes": return "com.apple.Notes"
        case "openSafari": return "com.apple.Safari"
        default: return nil
        }
    }

    private static func bestCGImage(from image: NSImage) -> CGImage? {
        let best = image.representations.max { lhs, rhs in
            (lhs.pixelsWide * lhs.pixelsHigh) < (rhs.pixelsWide * rhs.pixelsHigh)
        }
        if let best {
            var rect = CGRect(x: 0, y: 0, width: best.pixelsWide, height: best.pixelsHigh)
            if let cgImage = best.cgImage(forProposedRect: &rect, context: nil, hints: nil) {
                return cgImage
            }
        }
        var rect = CGRect(origin: .zero, size: image.size)
        return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

    static func nsImage(from icon: DeckIcon) -> NSImage? {
        guard icon.kind == "image" || icon.kind == "avatar" else { return nil }
        let raw = icon.ref
        let base64: String
        if let range = raw.range(of: "base64,") {
            base64 = String(raw[range.upperBound...])
        } else {
            base64 = raw
        }
        guard let data = Data(base64Encoded: base64) else { return nil }
        return NSImage(data: data)
    }
}

private extension String {
    var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255
        self.init(red: red, green: green, blue: blue)
    }

    var hexString: String {
        let converted = NSColor(self).usingColorSpace(.sRGB) ?? NSColor(self)
        let red = Int((converted.redComponent * 255).rounded())
        let green = Int((converted.greenComponent * 255).rounded())
        let blue = Int((converted.blueComponent * 255).rounded())
        return String(format: "#%02X%02X%02X", red, green, blue)
    }
}
