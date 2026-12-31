import SideDeckProtocol
import SwiftUI

struct EditorView: View {
    @Bindable var viewModel: EditorViewModel

    var body: some View {
        HSplitView {
            grid
                .frame(minWidth: 420)
            inspector
                .frame(minWidth: 340, maxHeight: .infinity)
        }
        .padding(20)
        .frame(minWidth: 860, minHeight: 720)
        .onAppear { viewModel.appear() }
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button("Reload") { viewModel.reload() }
            }
            ToolbarItem(placement: .automatic) {
                Button("Clear Slot", role: .destructive) { viewModel.clearSelectedSlot() }
            }
            ToolbarItem(placement: .automatic) {
                Button("Save") { viewModel.save() }
                    .keyboardShortcut("s", modifiers: .command)
            }
        }
    }

    private var grid: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Deck editor")
                .font(.title2)
            Text("Click a slot, set the button, then save. The phone updates after save.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 10) {
                ForEach(0..<DeckGrid.rows, id: \.self) { row in
                    HStack(spacing: 10) {
                        ForEach(0..<DeckGrid.columns, id: \.self) { column in
                            let slot = row * DeckGrid.columns + column
                            slotButton(slot)
                        }
                    }
                }
            }

            Text(viewModel.statusMessage)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(.trailing, 12)
    }

    private func slotButton(_ slot: Int) -> some View {
        let button = viewModel.deck.button(at: slot)
        let selected = viewModel.selectedSlot == slot
        return Button {
            viewModel.select(slot: slot)
        } label: {
            ZStack {
                if let button {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(hex: button.color))
                    VStack(spacing: 8) {
                        iconView(button.icon, size: 22)
                            .foregroundStyle(.white)
                        Text(button.label)
                            .font(.caption)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white)
                    }
                    .padding(8)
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
                        .padding(6)
                    }
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                        Text("Empty")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 88, maxHeight: 88)
            .background(Color(nsColor: .controlBackgroundColor))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(selected ? Color.accentColor : Color.secondary.opacity(0.25), lineWidth: selected ? 2 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var inspector: some View {
        Form {
            Section("Button") {
                Text("Slot \(viewModel.selectedSlot + 1)")
                    .foregroundStyle(.secondary)
                TextField("Name", text: nameBinding)
                appearancePreview
            }

            Section("Appearance") {
                Toggle("Different look when on", isOn: twoStatesBinding)
                if viewModel.usesTwoStates {
                    Picker("Editing", selection: $viewModel.editingOnState) {
                        Text("Off").tag(false)
                        Text("On").tag(true)
                    }
                    .pickerStyle(.segmented)
                    TextField(viewModel.editingOnState ? "Name when on" : "Name", text: editingNameBinding)
                }

                Picker("Icon", selection: iconSourceBinding) {
                    ForEach(EditorIconSource.allCases) { source in
                        Text(source.title).tag(source)
                    }
                }
                .pickerStyle(.segmented)

                iconControls

                ColorPicker("Background", selection: backgroundBinding, supportsOpacity: false)
                HStack {
                    Text("Opacity")
                    Slider(value: opacityBinding, in: 0.1...1)
                    Text("\(Int(viewModel.previewOpacity * 100))%")
                        .foregroundStyle(.secondary)
                        .frame(width: 40, alignment: .trailing)
                }
            }

            Section("Action") {
                Picker("Does", selection: actionTypeBinding) {
                    ForEach(DeckAction.editableTypes, id: \.self) { type in
                        Text(DeckAction(type: type).typeLabel).tag(type)
                    }
                }
                actionFields
            }
        }
        .formStyle(.grouped)
    }

    private var appearancePreview: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(viewModel.previewColor)
                iconView(viewModel.previewIcon, size: 28)
                    .foregroundStyle(.white)
                    .opacity(viewModel.previewOpacity)
            }
            .frame(width: 72, height: 72)
            VStack(alignment: .leading, spacing: 4) {
                Text("Icon background")
                    .font(.headline)
                Text(viewModel.previewLabel)
                    .foregroundStyle(.secondary)
                Text(viewModel.usesTwoStates ? (viewModel.editingOnState ? "On state" : "Off state") : "Default look")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var iconControls: some View {
        switch viewModel.iconSource {
        case .symbol:
            TextField("Search icons", text: $viewModel.iconQuery)
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                    ForEach(viewModel.filteredIcons, id: \.self) { icon in
                        Button {
                            viewModel.chooseSymbol(icon)
                        } label: {
                            Image(systemName: icon)
                                .font(.body)
                                .frame(maxWidth: .infinity, minHeight: 28)
                                .padding(4)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(currentSymbol == icon ? Color.accentColor.opacity(0.22) : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                        .help(icon)
                    }
                }
            }
            .frame(minHeight: 108, maxHeight: 132)
        case .image:
            Button("Choose image or logo…") { viewModel.chooseImage() }
            if viewModel.previewIcon.kind == "image" {
                Text("Custom image selected.")
                    .foregroundStyle(.secondary)
            }
        case .app:
            Picker("App", selection: bundleIdBinding) {
                ForEach(viewModel.apps) { app in
                    Text(app.name).tag(app.bundleId)
                }
            }
            Button("Use this app icon") { viewModel.useAppIcon() }
        }
    }

    @ViewBuilder
    private var actionFields: some View {
        switch viewModel.actionType {
        case "setVolume":
            Slider(value: volumeBinding, in: 0...1)
            Text("Volume \(Int(viewModel.volume * 100))%")
                .foregroundStyle(.secondary)
        case "setMute":
            Toggle("Mute on", isOn: muteBinding)
        case "setBrightness":
            Slider(value: brightnessBinding, in: 0...1)
            Text("Brightness \(Int(viewModel.brightness * 100))%")
                .foregroundStyle(.secondary)
        case "openApp":
            Picker("App", selection: bundleIdBinding) {
                ForEach(viewModel.apps) { app in
                    Text(app.name).tag(app.bundleId)
                }
            }
            TextField("Bundle ID", text: bundleIdBinding)
        case "openURL":
            TextField("Website", text: urlBinding)
        case "keystroke":
            Picker("Key", selection: keyCodeBinding) {
                ForEach(viewModel.keys) { key in
                    Text(key.name).tag(key.keyCode)
                }
            }
            Toggle("Command", isOn: commandBinding)
            Toggle("Shift", isOn: shiftBinding)
            Toggle("Option", isOn: optionBinding)
            Toggle("Control", isOn: controlBinding)
        case "shortcut":
            if viewModel.shortcutNames.isEmpty {
                TextField("Shortcut name", text: shortcutBinding)
            } else {
                Picker("Shortcut", selection: shortcutBinding) {
                    ForEach(viewModel.shortcutNames, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
            }
        default:
            Text("Toggles Mac mute.")
                .foregroundStyle(.secondary)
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
            Image(systemName: icon.ref.isEmpty ? "square.grid.3x3.fill" : icon.ref)
                .font(.system(size: size))
        }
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

    private var iconSourceBinding: Binding<EditorIconSource> {
        Binding(
            get: { viewModel.iconSource },
            set: { viewModel.iconSource = $0 }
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

    private var actionTypeBinding: Binding<String> {
        Binding(
            get: { viewModel.actionType },
            set: {
                viewModel.actionType = $0
                if $0 == "toggleMute" || $0 == "setMute" {
                    viewModel.setUsesTwoStates(true)
                } else {
                    viewModel.applyLiveEdits()
                }
            }
        )
    }

    private var bundleIdBinding: Binding<String> {
        Binding(get: { viewModel.bundleId }, set: { viewModel.bundleId = $0; viewModel.applyLiveEdits() })
    }

    private var urlBinding: Binding<String> {
        Binding(get: { viewModel.url }, set: { viewModel.url = $0; viewModel.applyLiveEdits() })
    }

    private var shortcutBinding: Binding<String> {
        Binding(get: { viewModel.shortcutName }, set: { viewModel.shortcutName = $0; viewModel.applyLiveEdits() })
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

    private var keyCodeBinding: Binding<UInt16> {
        Binding(get: { viewModel.keyCode }, set: { viewModel.keyCode = $0; viewModel.applyLiveEdits() })
    }

    private var commandBinding: Binding<Bool> {
        Binding(get: { viewModel.command }, set: { viewModel.command = $0; viewModel.applyLiveEdits() })
    }

    private var shiftBinding: Binding<Bool> {
        Binding(get: { viewModel.shift }, set: { viewModel.shift = $0; viewModel.applyLiveEdits() })
    }

    private var optionBinding: Binding<Bool> {
        Binding(get: { viewModel.option }, set: { viewModel.option = $0; viewModel.applyLiveEdits() })
    }

    private var controlBinding: Binding<Bool> {
        Binding(get: { viewModel.control }, set: { viewModel.control = $0; viewModel.applyLiveEdits() })
    }
}
