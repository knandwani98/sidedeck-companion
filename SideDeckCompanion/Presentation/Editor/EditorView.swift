import AppKit
import SideDeckProtocol
import SwiftUI
import UniformTypeIdentifiers

struct EditorView: View {
    @Bindable var viewModel: EditorViewModel
    @State private var targetedSlot: Int?
    @State private var appearanceSheet: AppearanceSheet?
    @State private var logoDialogKind: LogoDialogKind = .icon

    var body: some View {
        HStack(spacing: 0) {
            canvas
                .frame(minWidth: 520, maxWidth: .infinity, maxHeight: .infinity)
            if viewModel.inspectorVisible {
                Divider().overlay(CompanionTheme.hairline)
                library
                    .frame(width: 300)
            }
        }
        .background(CompanionTheme.canvas)
        .preferredColorScheme(.dark)
        .frame(minWidth: viewModel.inspectorVisible ? 980 : 560, minHeight: 720)
        .onAppear { viewModel.appear() }
        .onDisappear { viewModel.stopRecordingShortcut() }
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Button(viewModel.inspectorVisible ? "Hide Library" : "Show Library") {
                    viewModel.toggleInspector()
                }
                Button("Reload") { viewModel.reload() }
                Button("Clear Slot", role: .destructive) { viewModel.clearSelectedSlot() }
                Button("Save") { viewModel.save() }
                    .keyboardShortcut("s", modifiers: .command)
            }
        }
    }

    private var canvas: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                deckGrid

                if viewModel.actionType == "openApp" {
                    appPicker
                } else if showsActionFields {
                    actionFields
                }

                if viewModel.showsAppearance {
                    appearanceSection
                }
            }
            .padding(20)
        }
        .background(CompanionTheme.canvas)
    }

    private var deckGrid: some View {
        VStack(spacing: 12) {
            ForEach(0..<DeckGrid.rows, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(0..<DeckGrid.columns, id: \.self) { column in
                        let slot = row * DeckGrid.columns + column
                        slotButton(slot)
                    }
                }
            }
        }
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
    }

    private func slotButton(_ slot: Int) -> some View {
        let button = viewModel.deck.button(at: slot)
        let selected = viewModel.selectedSlot == slot
        let targeted = targetedSlot == slot
        return slotFace(button: button, selected: selected, targeted: targeted)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .onTapGesture {
                viewModel.select(slot: slot)
            }
            .modifier(SlotDragSource(slot: slot, enabled: button != nil) {
                slotFace(button: button, selected: true, targeted: false)
                    .frame(width: 92, height: 92)
            })
            .dropDestination(for: DeckEditorDrag.self) { items, _ in
                targetedSlot = nil
                guard let item = items.first else { return false }
                switch item {
                case .slot(let source):
                    return viewModel.moveButton(from: source, to: slot)
                case .action(let type):
                    return viewModel.assignAction(type, to: slot)
                }
            } isTargeted: { hovering in
                if hovering {
                    targetedSlot = slot
                } else if targetedSlot == slot {
                    targetedSlot = nil
                }
            }
            .help(button == nil ? "Empty slot \(slot + 1)" : "Drag \(button?.label ?? "button") to another slot")
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(button.map { "Slot \(slot + 1), \($0.label)" } ?? "Slot \(slot + 1), empty")
            .accessibilityHint(button == nil ? "Select this slot to add a button." : "Select this slot, or drag the button to another slot.")
            .accessibilityAction {
                viewModel.select(slot: slot)
            }
    }

    private func slotFace(button: DeckButton?, selected: Bool, targeted: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(CompanionTheme.keyBezel)
            if let button {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(hex: button.color))
                    .padding(5)
                VStack(spacing: 6) {
                    iconView(button.icon, size: 22)
                        .foregroundStyle(.white)
                    Text(button.label)
                        .font(.caption.weight(.semibold))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                }
                .padding(10)
                .opacity(button.resolvedOpacity)
                if button.onAppearance != nil {
                    VStack {
                        HStack {
                            Spacer()
                            Text("2")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(.black.opacity(0.35), in: Capsule())
                                .foregroundStyle(.white)
                        }
                        Spacer()
                    }
                    .padding(8)
                }
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.title3)
                    Text("Empty")
                        .font(.caption)
                }
                .foregroundStyle(CompanionTheme.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 92, maxHeight: 92)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(
                    targeted || selected ? CompanionTheme.accent : Color.white.opacity(0.08),
                    lineWidth: targeted || selected ? 2 : 1
                )
        )
        .scaleEffect(targeted ? 1.03 : 1)
        .animation(.easeOut(duration: 0.12), value: targeted)
    }

    private var library: some View {
        VStack(alignment: .leading, spacing: 12) {
            CompanionSearchField(placeholder: "Search", text: $viewModel.actionQuery)

            categoryGrid

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(viewModel.visibleActions) { choice in
                        libraryActionRow(choice)
                    }
                }
                .padding(.bottom, 12)
            }
        }
        .padding(14)
        .background(CompanionTheme.sidebar)
    }

    private var categoryGrid: some View {
        let columns = [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)]
        return LazyVGrid(columns: columns, alignment: .leading, spacing: 4) {
            categoryRow(title: "All Actions", icon: "square.grid.2x2", tint: "#8E8E93", selected: viewModel.selectedCategory == nil) {
                viewModel.chooseCategory(nil)
            }
            ForEach(viewModel.visibleCategories) { category in
                categoryRow(
                    title: category.title,
                    icon: category.icon,
                    tint: category.tint,
                    selected: viewModel.selectedCategory == category
                ) {
                    viewModel.chooseCategory(category)
                }
            }
        }
    }

    private func categoryRow(title: String, icon: String, tint: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(hex: tint))
                    .frame(width: 16)
                Text(title)
                    .font(.system(size: 12))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? CompanionTheme.cardSelected : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    private func libraryActionRow(_ choice: DeckActionChoice) -> some View {
        CompanionCard(selected: viewModel.actionType == choice.type) {
            HStack(spacing: 10) {
                Image(systemName: choice.icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 22, height: 22)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color(hex: choice.color))
                    )
                Text(choice.title)
                    .foregroundStyle(.white)
                Spacer()
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onTapGesture {
            viewModel.chooseAction(choice)
        }
        .draggable(DeckEditorDrag.action(choice.type)) {
            CompanionCard {
                HStack(spacing: 10) {
                    Image(systemName: choice.icon)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color(hex: choice.color))
                        )
                    Text(choice.title)
                        .foregroundStyle(.white)
                }
                .frame(width: 220)
            }
        }
        .help("Click to assign \(choice.title), or drag it onto a slot")
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(choice.title)
        .accessibilityHint("Assign this action to the selected slot, or drag it onto a slot.")
        .accessibilityAction {
            viewModel.chooseAction(choice)
        }
    }

    private var appPicker: some View {
        VStack(alignment: .leading, spacing: 0) {
            CompanionSearchField(placeholder: "Search", text: $viewModel.appQuery, focused: true)
                .padding(10)
            Divider().overlay(CompanionTheme.hairline)
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.filteredApps) { app in
                        Button {
                            viewModel.chooseApp(app)
                        } label: {
                            HStack(spacing: 10) {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: app.path))
                                    .resizable()
                                    .frame(width: 22, height: 22)
                                Text(app.name)
                                    .foregroundStyle(.white)
                                Spacer()
                                if viewModel.bundleId == app.bundleId {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(CompanionTheme.accent)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(viewModel.bundleId == app.bundleId ? CompanionTheme.cardSelected : Color.clear)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(minHeight: 220, maxHeight: 280)
        }
        .background(CompanionTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(CompanionTheme.hairline, lineWidth: 1)
        )
    }

    @ViewBuilder
    private var actionFields: some View {
        CompanionCard {
            VStack(alignment: .leading, spacing: 10) {
                switch viewModel.actionType {
                case "setVolume":
                    Slider(value: volumeBinding, in: 0...1)
                    Text("Volume \(Int(viewModel.volume * 100))%")
                        .foregroundStyle(CompanionTheme.secondaryText)
                case "setMute":
                    Toggle("Mute on", isOn: muteBinding)
                case "setBrightness":
                    Slider(value: brightnessBinding, in: 0...1)
                    Text("Brightness \(Int(viewModel.brightness * 100))%")
                        .foregroundStyle(CompanionTheme.secondaryText)
                case "openURL":
                    TextField("Website", text: urlBinding)
                        .textFieldStyle(.plain)
                        .padding(8)
                        .background(CompanionTheme.searchFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                case "keystroke":
                    Button(viewModel.isRecordingShortcut ? "Press keys… Esc to cancel" : "Record shortcut: \(viewModel.recordedShortcutLabel)") {
                        if viewModel.isRecordingShortcut {
                            viewModel.stopRecordingShortcut()
                        } else {
                            viewModel.startRecordingShortcut()
                        }
                    }
                    .buttonStyle(CompanionPillButtonStyle())
                    Text("Click the button, then press the physical keys.")
                        .foregroundStyle(CompanionTheme.secondaryText)
                case "shortcut":
                    if viewModel.shortcutNames.isEmpty {
                        TextField("Shortcut name", text: shortcutBinding)
                            .textFieldStyle(.plain)
                    } else {
                        Picker("Shortcut", selection: shortcutBinding) {
                            ForEach(viewModel.shortcutNames, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                    }
                case "selectWifi":
                    if viewModel.wifiNetworks.isEmpty {
                        Text("No Wi-Fi networks found. The button will open Wi-Fi settings.")
                            .foregroundStyle(CompanionTheme.secondaryText)
                    } else {
                        Picker("Network", selection: shortcutBinding) {
                            ForEach(viewModel.wifiNetworks, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                    }
                case "selectBluetooth":
                    if viewModel.bluetoothDevices.isEmpty {
                        Text("No paired Bluetooth devices found. The button will open Bluetooth settings.")
                            .foregroundStyle(CompanionTheme.secondaryText)
                    } else {
                        Picker("Device", selection: shortcutBinding) {
                            ForEach(viewModel.bluetoothDevices, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                    }
                case "openPlaylist":
                    if viewModel.playlists.isEmpty {
                        TextField("Playlist name", text: shortcutBinding)
                            .textFieldStyle(.plain)
                    } else {
                        Picker("Playlist", selection: shortcutBinding) {
                            ForEach(viewModel.playlists, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                    }
                default:
                    EmptyView()
                }
            }
        }
    }

    private var appearanceSection: some View {
        CompanionCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Appearance")
                    .font(.headline)
                    .foregroundStyle(.white)
                if viewModel.showsAppearance {
                    TextField("Name", text: nameBinding)
                        .textFieldStyle(.plain)
                        .padding(8)
                        .background(CompanionTheme.searchFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                Toggle("Different look when on", isOn: twoStatesBinding)
                if viewModel.usesTwoStates {
                    Picker("Editing", selection: $viewModel.editingOnState) {
                        Text("Off").tag(false)
                        Text("On").tag(true)
                    }
                    .pickerStyle(.segmented)
                    TextField(viewModel.editingOnState ? "Name when on" : "Name", text: editingNameBinding)
                        .textFieldStyle(.plain)
                        .padding(8)
                        .background(CompanionTheme.searchFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                appearanceRow(
                    title: "Logo",
                    detail: viewModel.previewIcon.kind == "image" ? "Custom image" : "Icon",
                    buttonTitle: "Change Logo"
                ) {
                    logoDialogKind = viewModel.previewIcon.kind == "image" || viewModel.previewIcon.kind == "avatar" ? .image : .icon
                    appearanceSheet = .logo
                } preview: {
                    iconView(viewModel.previewIcon, size: 18)
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(CompanionTheme.searchFill, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }

                appearanceRow(
                    title: "Background",
                    detail: "Color",
                    buttonTitle: "Change Background"
                ) {
                    appearanceSheet = .background
                } preview: {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(viewModel.previewColor)
                        .frame(width: 28, height: 28)
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .stroke(Color.white.opacity(0.16), lineWidth: 1)
                        )
                }

                appearanceRow(
                    title: "Opacity",
                    detail: "\(Int(viewModel.previewOpacity * 100))%",
                    buttonTitle: "Change Opacity"
                ) {
                    appearanceSheet = .opacity
                } preview: {
                    Text("\(Int(viewModel.previewOpacity * 100))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(CompanionTheme.searchFill, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
            }
        }
        .sheet(item: $appearanceSheet) { sheet in
            appearanceDialog(sheet)
        }
    }

    private func appearanceRow<Preview: View>(
        title: String,
        detail: String,
        buttonTitle: String,
        action: @escaping () -> Void,
        @ViewBuilder preview: () -> Preview
    ) -> some View {
        HStack(spacing: 10) {
            preview()
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(CompanionTheme.secondaryText)
            }
            Spacer()
            Button(buttonTitle) { action() }
                .buttonStyle(CompanionPillButtonStyle())
        }
    }

    @ViewBuilder
    private func appearanceDialog(_ sheet: AppearanceSheet) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(sheet.title)
                .font(.headline)
                .foregroundStyle(.white)
            switch sheet {
            case .logo:
                logoDialog
            case .background:
                ColorPicker("Background", selection: backgroundBinding, supportsOpacity: false)
                    .foregroundStyle(.white)
            case .opacity:
                HStack {
                    Slider(value: opacityBinding, in: 0.1...1)
                    Text("\(Int(viewModel.previewOpacity * 100))%")
                        .foregroundStyle(CompanionTheme.secondaryText)
                        .frame(width: 44, alignment: .trailing)
                }
            }
            HStack {
                Spacer()
                Button("Done") { appearanceSheet = nil }
                    .buttonStyle(CompanionPillButtonStyle(prominent: true))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(minWidth: 360, minHeight: sheet == .logo ? 420 : 160)
        .background(CompanionTheme.sidebar)
        .preferredColorScheme(.dark)
    }

    private var logoDialog: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Logo", selection: $logoDialogKind) {
                Text("Icon").tag(LogoDialogKind.icon)
                Text("Image").tag(LogoDialogKind.image)
            }
            .pickerStyle(.segmented)

            if logoDialogKind == .icon {
                CompanionSearchField(placeholder: "Search icons", text: $viewModel.iconQuery)
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                        ForEach(viewModel.filteredIcons, id: \.self) { icon in
                            Button {
                                viewModel.chooseSymbol(icon)
                            } label: {
                                Image(systemName: icon)
                                    .font(.body)
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity, minHeight: 28)
                                    .padding(4)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(currentSymbol == icon ? CompanionTheme.accent.opacity(0.28) : Color.clear)
                                    )
                            }
                            .buttonStyle(.plain)
                            .help(icon)
                        }
                    }
                }
                .frame(minHeight: 220, maxHeight: 260)
            } else {
                HStack(spacing: 12) {
                    iconView(viewModel.previewIcon, size: 28)
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(CompanionTheme.searchFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Choose an icon or image from this Mac.")
                            .foregroundStyle(CompanionTheme.secondaryText)
                        Button("Choose Image…") { viewModel.chooseImage() }
                            .buttonStyle(CompanionPillButtonStyle(prominent: true))
                    }
                    Spacer()
                }
            }
        }
    }

    private var showsActionFields: Bool {
        switch viewModel.actionType {
        case "setVolume", "setMute", "setBrightness", "openURL", "keystroke",
             "shortcut", "selectWifi", "selectBluetooth", "openPlaylist":
            return true
        default:
            return false
        }
    }

    private var currentSymbol: String {
        viewModel.previewIcon.kind == "symbol" ? viewModel.previewIcon.ref : ""
    }

    @ViewBuilder
    private func iconView(_ icon: DeckIcon, size: CGFloat) -> some View {
        if let image = EditorImage.nsImage(from: icon) {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: size + 8, height: size + 8)
        } else {
            Image(systemName: safeSymbol(icon.ref))
                .font(.system(size: size))
        }
    }

    private func safeSymbol(_ name: String) -> String {
        name.isEmpty ? "square.grid.3x3.fill" : name
    }

    private var nameBinding: Binding<String> {
        Binding(
            get: { viewModel.label },
            set: {
                viewModel.label = $0
                viewModel.applyLiveEdits()
            }
        )
    }

    private var editingNameBinding: Binding<String> {
        Binding(
            get: { viewModel.editingOnState ? viewModel.onLabel : viewModel.label },
            set: {
                if viewModel.editingOnState {
                    viewModel.onLabel = $0
                } else {
                    viewModel.label = $0
                }
                viewModel.applyLiveEdits()
            }
        )
    }

    private var twoStatesBinding: Binding<Bool> {
        Binding(
            get: { viewModel.usesTwoStates },
            set: { viewModel.setUsesTwoStates($0) }
        )
    }

    private var backgroundBinding: Binding<Color> {
        Binding(
            get: { viewModel.previewColor },
            set: {
                if viewModel.editingOnState && viewModel.usesTwoStates {
                    viewModel.onColor = $0
                } else {
                    viewModel.color = $0
                }
                viewModel.applyLiveEdits()
            }
        )
    }

    private var opacityBinding: Binding<Double> {
        Binding(
            get: { viewModel.previewOpacity },
            set: {
                if viewModel.editingOnState && viewModel.usesTwoStates {
                    viewModel.onOpacity = $0
                } else {
                    viewModel.opacity = $0
                }
                viewModel.applyLiveEdits()
            }
        )
    }

    private var shortcutBinding: Binding<String> {
        Binding(get: { viewModel.shortcutName }, set: { viewModel.shortcutName = $0; viewModel.applyLiveEdits() })
    }

    private var urlBinding: Binding<String> {
        Binding(get: { viewModel.url }, set: { viewModel.url = $0; viewModel.applyLiveEdits() })
    }

    private var volumeBinding: Binding<Double> {
        Binding(get: { viewModel.volume }, set: { viewModel.volume = $0; viewModel.applyLiveEdits() })
    }

    private var brightnessBinding: Binding<Double> {
        Binding(get: { viewModel.brightness }, set: { viewModel.brightness = $0; viewModel.applyLiveEdits() })
    }

    private var muteBinding: Binding<Bool> {
        Binding(get: { viewModel.muteOn }, set: { viewModel.muteOn = $0; viewModel.applyLiveEdits() })
    }
}

private enum AppearanceSheet: String, Identifiable {
    case logo
    case background
    case opacity

    var id: String { rawValue }

    var title: String {
        switch self {
        case .logo: return "Change Logo"
        case .background: return "Background"
        case .opacity: return "Opacity"
        }
    }
}

private enum LogoDialogKind: String, Hashable {
    case icon
    case image
}

private enum DeckEditorDrag: Codable, Hashable, Transferable {
    case slot(Int)
    case action(String)

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .json)
    }
}

private struct SlotDragSource<Preview: View>: ViewModifier {
    let slot: Int
    let enabled: Bool
    @ViewBuilder var preview: () -> Preview

    func body(content: Content) -> some View {
        if enabled {
            content.draggable(DeckEditorDrag.slot(slot), preview: preview)
        } else {
            content
        }
    }
}
