import Foundation
import SideDeckProtocol

enum DeckActionCategory: String, CaseIterable, Identifiable {
    case apps
    case controls
    case device
    case media
    case capture
    case sharing
    case documents
    case web

    var id: String { rawValue }

    var title: String {
        switch self {
        case .apps: return "Apps"
        case .controls: return "Controls"
        case .device: return "Device"
        case .media: return "Media"
        case .capture: return "Capture"
        case .sharing: return "Sharing"
        case .documents: return "Documents"
        case .web: return "Web"
        }
    }

    var icon: String {
        switch self {
        case .apps: return "square.grid.2x2.fill"
        case .controls: return "switch.2"
        case .device: return "laptopcomputer"
        case .media: return "play.fill"
        case .capture: return "camera.fill"
        case .sharing: return "square.and.arrow.up"
        case .documents: return "folder.fill"
        case .web: return "safari"
        }
    }

    var tint: String {
        switch self {
        case .apps: return "#8E8E93"
        case .controls: return "#0A84FF"
        case .device: return "#64D2FF"
        case .media: return "#FF453A"
        case .capture: return "#BF5AF2"
        case .sharing: return "#30D158"
        case .documents: return "#FF9F0A"
        case .web: return "#0A84FF"
        }
    }
}

struct DeckActionChoice: Identifiable, Hashable {
    var id: String { type }
    var type: String
    var title: String
    var category: DeckActionCategory
    var icon: String
    var color: String
    var hidesAppearance: Bool
}

enum DeckActionCatalog {
    static let choices: [DeckActionChoice] = [
        DeckActionChoice(type: "openApp", title: "Open Apps", category: .apps, icon: "app.fill", color: "#2F6FED", hidesAppearance: true),
        DeckActionChoice(type: "shortcut", title: "Apple Shortcut", category: .apps, icon: "bolt.fill", color: "#6B5B95", hidesAppearance: false),
        DeckActionChoice(type: "keystroke", title: "Keyboard Shortcut", category: .apps, icon: "keyboard", color: "#6B5B95", hidesAppearance: false),

        DeckActionChoice(type: "toggleBluetooth", title: "Toggle Bluetooth", category: .controls, icon: "wave.3.right", color: "#2F6FED", hidesAppearance: false),
        DeckActionChoice(type: "toggleWifi", title: "Toggle Wi-Fi", category: .controls, icon: "wifi", color: "#2F6FED", hidesAppearance: false),
        DeckActionChoice(type: "toggleAirDrop", title: "AirDrop", category: .controls, icon: "dot.radiowaves.left.and.right", color: "#2F6FED", hidesAppearance: false),
        DeckActionChoice(type: "controlCenter", title: "Control Center", category: .controls, icon: "switch.2", color: "#3A3A3C", hidesAppearance: false),
        DeckActionChoice(type: "darkMode", title: "Dark Mode", category: .controls, icon: "circle.lefthalf.filled", color: "#1C1C1E", hidesAppearance: false),
        DeckActionChoice(type: "shazam", title: "Shazam", category: .controls, icon: "waveform", color: "#0A84FF", hidesAppearance: false),
        DeckActionChoice(type: "nightShift", title: "Night Shift", category: .controls, icon: "moon.fill", color: "#C47B2B", hidesAppearance: false),
        DeckActionChoice(type: "trueTone", title: "True Tone", category: .controls, icon: "sun.max.fill", color: "#C47B2B", hidesAppearance: false),
        DeckActionChoice(type: "selectWifi", title: "Select Wi-Fi", category: .controls, icon: "wifi", color: "#2F6FED", hidesAppearance: false),
        DeckActionChoice(type: "selectBluetooth", title: "Select Bluetooth Device", category: .controls, icon: "headphones", color: "#2F6FED", hidesAppearance: false),

        DeckActionChoice(type: "brightnessUp", title: "Brightness Up", category: .device, icon: "sun.max.fill", color: "#C47B2B", hidesAppearance: false),
        DeckActionChoice(type: "brightnessDown", title: "Brightness Down", category: .device, icon: "sun.min.fill", color: "#C47B2B", hidesAppearance: false),
        DeckActionChoice(type: "volumeUp", title: "Volume Up", category: .device, icon: "speaker.wave.3.fill", color: "#2F6FED", hidesAppearance: false),
        DeckActionChoice(type: "volumeDown", title: "Volume Down", category: .device, icon: "speaker.wave.1.fill", color: "#2F6FED", hidesAppearance: false),
        DeckActionChoice(type: "missionControl", title: "Mission Control", category: .device, icon: "rectangle.3.group", color: "#3A3A3C", hidesAppearance: false),
        DeckActionChoice(type: "toggleMute", title: "Mute", category: .device, icon: "speaker.slash.fill", color: "#2F6FED", hidesAppearance: false),
        DeckActionChoice(type: "spotlight", title: "Spotlight", category: .device, icon: "magnifyingglass", color: "#3A3A3C", hidesAppearance: false),
        DeckActionChoice(type: "shutdown", title: "Shut Down", category: .device, icon: "power", color: "#C0392B", hidesAppearance: false),
        DeckActionChoice(type: "setVolume", title: "Set Volume", category: .device, icon: "speaker.wave.2.fill", color: "#2F6FED", hidesAppearance: false),
        DeckActionChoice(type: "setBrightness", title: "Set Brightness", category: .device, icon: "sun.max.fill", color: "#C47B2B", hidesAppearance: false),
        DeckActionChoice(type: "setMute", title: "Set Mute", category: .device, icon: "speaker.slash.fill", color: "#2F6FED", hidesAppearance: false),

        DeckActionChoice(type: "mediaPlayPause", title: "Play/Pause", category: .media, icon: "playpause.fill", color: "#C0392B", hidesAppearance: false),
        DeckActionChoice(type: "mediaPrevious", title: "Previous", category: .media, icon: "backward.fill", color: "#C0392B", hidesAppearance: false),
        DeckActionChoice(type: "mediaNext", title: "Next", category: .media, icon: "forward.fill", color: "#C0392B", hidesAppearance: false),
        DeckActionChoice(type: "openPlaylist", title: "Open Playlist", category: .media, icon: "music.note.list", color: "#C0392B", hidesAppearance: false),

        DeckActionChoice(type: "takePhoto", title: "Take Photo", category: .capture, icon: "camera.fill", color: "#3A3A3C", hidesAppearance: false),
        DeckActionChoice(type: "takeVideo", title: "Record Video", category: .capture, icon: "video.fill", color: "#3A3A3C", hidesAppearance: false),
        DeckActionChoice(type: "recordAudio", title: "Record Audio", category: .capture, icon: "mic.fill", color: "#3A3A3C", hidesAppearance: false),
        DeckActionChoice(type: "screenshot", title: "Screenshot", category: .capture, icon: "camera.viewfinder", color: "#3A3A3C", hidesAppearance: false),

        DeckActionChoice(type: "openAirDrop", title: "Open AirDrop", category: .sharing, icon: "square.and.arrow.up", color: "#2F6FED", hidesAppearance: false),
        DeckActionChoice(type: "openMessages", title: "Open Messages", category: .sharing, icon: "message.fill", color: "#34C759", hidesAppearance: true),
        DeckActionChoice(type: "openMail", title: "Open Mail", category: .sharing, icon: "envelope.fill", color: "#0A84FF", hidesAppearance: true),

        DeckActionChoice(type: "openDocuments", title: "Documents", category: .documents, icon: "folder.fill", color: "#C47B2B", hidesAppearance: false),
        DeckActionChoice(type: "openDownloads", title: "Downloads", category: .documents, icon: "arrow.down.circle.fill", color: "#C47B2B", hidesAppearance: false),
        DeckActionChoice(type: "openDesktop", title: "Desktop", category: .documents, icon: "menubar.dock.rectangle", color: "#C47B2B", hidesAppearance: false),
        DeckActionChoice(type: "openFinder", title: "Finder", category: .documents, icon: "folder.fill", color: "#2F6FED", hidesAppearance: true),
        DeckActionChoice(type: "openNotes", title: "Notes", category: .documents, icon: "note.text", color: "#C47B2B", hidesAppearance: true),

        DeckActionChoice(type: "openURL", title: "Open Website", category: .web, icon: "safari", color: "#C47B2B", hidesAppearance: false),
        DeckActionChoice(type: "openSafari", title: "Open Safari", category: .web, icon: "safari", color: "#0A84FF", hidesAppearance: true)
    ]

    static func choice(for type: String) -> DeckActionChoice? {
        choices.first { $0.type == type }
    }

    static func choices(in category: DeckActionCategory) -> [DeckActionChoice] {
        choices.filter { $0.category == category }
    }

    static func hidesAppearance(for type: String) -> Bool {
        choice(for: type)?.hidesAppearance ?? false
    }

    static func defaultLabel(for type: String) -> String {
        choice(for: type)?.title ?? type
    }
}

extension DeckAction {
    static let editableTypes = DeckActionCatalog.choices.map(\.type)

    var typeLabel: String {
        DeckActionCatalog.choice(for: type)?.title ?? type
    }
}
