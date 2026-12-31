import AppKit
import Foundation
import SideDeckProtocol
import SwiftUI
import UniformTypeIdentifiers

struct EditorAppChoice: Identifiable, Hashable {
    var id: String { bundleId }
    var name: String
    var bundleId: String
}

struct EditorKeyChoice: Identifiable, Hashable {
    var id: UInt16 { keyCode }
    var name: String
    var keyCode: UInt16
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
    var label = ""
    var color = Color(hex: "#2F6FED")
    var opacity = 1.0
    var iconKind = "symbol"
    var iconRef = "square.grid.3x3.fill"
    var iconSource: EditorIconSource = .symbol
    var iconQuery = ""
    var usesTwoStates = false
    var editingOnState = false
    var onLabel = ""
    var onColor = Color(hex: "#2F6FED")
    var onOpacity = 1.0
    var onIconKind = "symbol"
    var onIconRef = "square.grid.3x3.fill"
    var actionType = "toggleMute"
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
    var shortcutNames: [String] = []
    var apps: [EditorAppChoice] = []
    var statusMessage = "Click a slot to edit that button."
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
        "play.fill", "pause.fill", "stop.fill", "backward.fill", "forward.fill", "shuffle", "repeat",
        "app.fill", "square.grid.3x3.fill", "plus.app.fill",
        "bolt.fill", "star.fill", "heart.fill", "flag.fill", "bookmark.fill",
        "house.fill", "lightswitch.on.fill", "fan.fill", "thermometer.medium",
        "wifi", "antenna.radiowaves.left.and.right", "lock.fill", "lock.open.fill",
        "gearshape.fill", "slider.horizontal.3", "switch.2",
        "camera.fill", "photo.fill", "film.fill",
        "calendar", "clock.fill", "timer", "alarm.fill",
        "checkmark.circle.fill", "xmark.circle.fill", "exclamationmark.triangle.fill",
        "magnifyingglass", "bell.fill", "bell.slash.fill",
        "cart.fill", "creditcard.fill", "bag.fill",
        "map.fill", "location.fill", "car.fill",
        "gamecontroller.fill", "tv.fill", "music.note",
        "terminal.fill", "chevron.left.forwardslash.chevron.right",
        "hand.raised.fill", "eye.fill", "eye.slash.fill"
    ]

    let keys: [EditorKeyChoice] = [
        EditorKeyChoice(name: "F13", keyCode: 105),
        EditorKeyChoice(name: "Return", keyCode: 36),
        EditorKeyChoice(name: "Space", keyCode: 49),
        EditorKeyChoice(name: "Escape", keyCode: 53),
        EditorKeyChoice(name: "Tab", keyCode: 48),
        EditorKeyChoice(name: "Delete", keyCode: 51),
        EditorKeyChoice(name: "Left", keyCode: 123),
        EditorKeyChoice(name: "Right", keyCode: 124),
        EditorKeyChoice(name: "Down", keyCode: 125),
        EditorKeyChoice(name: "Up", keyCode: 126)
    ]

    private let loadDeck: LoadDeck
    private let saveDeck: SaveDeck
    private let runAppleShortcut: RunAppleShortcut
    private let onSaved: () -> Void
    private var isSelecting = false

    init(
        loadDeck: LoadDeck,
        saveDeck: SaveDeck,
        runAppleShortcut: RunAppleShortcut,
        onSaved: @escaping () -> Void
    ) {
        self.loadDeck = loadDeck
        self.saveDeck = saveDeck
        self.runAppleShortcut = runAppleShortcut
        self.onSaved = onSaved
    }

    var selectedButton: DeckButton? {
        deck.button(at: selectedSlot)
    }

    var filteredIcons: [String] {
        let query = iconQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return icons }
        return icons.filter { $0.localizedCaseInsensitiveContains(query) }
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

    func appear() {
        reload()
        apps = Self.installedApps()
        Task { await loadShortcuts() }
    }

    func reload() {
        do {
            deck = try loadDeck.execute()
            select(slot: selectedSlot)
            statusMessage = "Loaded deck revision \(deck.revision)."
            isDirty = false
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func select(slot: Int) {
        if !isSelecting {
            applySelectedSlotIfNamed()
        }
        isSelecting = true
        defer {
            DispatchQueue.main.async { [weak self] in
                self?.isSelecting = false
            }
        }

        selectedSlot = slot
        editingOnState = false
        iconQuery = ""
        if let button = deck.button(at: slot) {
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
            let action = button.actions.first ?? DeckAction(type: "toggleMute")
            actionType = action.type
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
        } else {
            resetEmptySlot()
            statusMessage = "Empty slot \(slot + 1). Add a button or leave it blank."
        }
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
        deck.setButton(nil, at: selectedSlot)
        isDirty = true
        isSelecting = true
        resetEmptySlot()
        isSelecting = false
        statusMessage = "Cleared slot \(selectedSlot + 1). Save to send it to the phone."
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
        iconRef = "square.grid.3x3.fill"
        iconSource = .symbol
        usesTwoStates = false
        editingOnState = false
        onLabel = ""
        onColor = Color(hex: "#2F6FED")
        onOpacity = 1
        onIconKind = "symbol"
        onIconRef = "square.grid.3x3.fill"
        actionType = "toggleMute"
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
        case "shortcut":
            return DeckAction(type: "shortcut", shortcutName: shortcutName)
        default:
            return DeckAction(type: "toggleMute")
        }
    }

    private func loadShortcuts() async {
        shortcutNames = (try? await runAppleShortcut.availableNames()) ?? []
        if shortcutName.isEmpty {
            shortcutName = shortcutNames.first ?? ""
        }
    }

    private static func source(for icon: DeckIcon) -> EditorIconSource {
        icon.kind == "image" || icon.kind == "avatar" ? .image : .symbol
    }

    private static func installedApps() -> [EditorAppChoice] {
        let folders = [
            URL(fileURLWithPath: "/Applications"),
            URL(fileURLWithPath: "/System/Applications")
        ]
        var choices: [EditorAppChoice] = []
        for folder in folders {
            let urls = (try? FileManager.default.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: nil
            )) ?? []
            for url in urls where url.pathExtension == "app" {
                guard let bundle = Bundle(url: url), let bundleId = bundle.bundleIdentifier else { continue }
                let name = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String
                    ?? url.deletingPathExtension().lastPathComponent
                choices.append(EditorAppChoice(name: name, bundleId: bundleId))
            }
        }
        return choices.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}

enum EditorImage {
    static func pngBase64(from image: NSImage, maxSide: CGFloat = 128) -> String? {
        let longest = max(image.size.width, image.size.height)
        let scale = longest > 0 ? min(1, maxSide / longest) : 1
        let size = NSSize(
            width: max(1, (image.size.width * scale).rounded()),
            height: max(1, (image.size.height * scale).rounded())
        )
        let output = NSImage(size: size)
        output.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        image.draw(
            in: NSRect(origin: .zero, size: size),
            from: NSRect(origin: .zero, size: image.size),
            operation: .copy,
            fraction: 1
        )
        output.unlockFocus()
        guard let tiff = output.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            return nil
        }
        return png.base64EncodedString()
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
