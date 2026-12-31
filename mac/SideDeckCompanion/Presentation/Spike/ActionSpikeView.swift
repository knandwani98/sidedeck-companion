import SwiftUI

struct ActionSpikeView: View {
    @Bindable var viewModel: ActionSpikeViewModel

    var body: some View {
        Form {
            Section("Volume") {
                Slider(
                    value: Binding(
                        get: { Double(viewModel.volume) },
                        set: { viewModel.volumeChanged(Float($0)) }
                    ),
                    in: 0...1
                )
                .disabled(!viewModel.canControlVolume)

                Toggle("Mute", isOn: Binding(
                    get: { viewModel.isMuted },
                    set: { viewModel.muteToggled($0) }
                ))
                .disabled(!viewModel.canControlVolume)
            }

            Section("Brightness") {
                Slider(
                    value: Binding(
                        get: { Double(viewModel.brightness) },
                        set: { viewModel.brightnessChanged(Float($0)) }
                    ),
                    in: 0...1
                )
                .disabled(!viewModel.canControlBrightness)

                if !viewModel.canControlBrightness {
                    Text("This display does not allow brightness control.")
                        .foregroundStyle(.secondary)
                }
            }

            Section("Open") {
                Button("Open TextEdit") {
                    Task { await viewModel.openTextEdit() }
                }
                Button("Open apple.com") {
                    Task { await viewModel.openAppleWebsite() }
                }
            }

            Section("Keyboard shortcut") {
                Text(viewModel.accessibilityTrusted ? "Accessibility is allowed." : "Accessibility is not allowed yet.")
                    .foregroundStyle(.secondary)
                Button("Request Accessibility") {
                    viewModel.requestAccessibility()
                }
                Button("Send test shortcut (F13)") {
                    viewModel.sendTestShortcut()
                }
            }

            Section("Apple Shortcut") {
                if viewModel.shortcutNames.isEmpty {
                    Text("No shortcuts found.")
                        .foregroundStyle(.secondary)
                } else {
                    Picker("Shortcut", selection: $viewModel.selectedShortcutName) {
                        ForEach(viewModel.shortcutNames, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                    Button("Run selected shortcut") {
                        Task { await viewModel.runSelectedShortcut() }
                    }
                }
            }

            Section("Last result") {
                Text(viewModel.statusMessage)
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(minWidth: 420, minHeight: 560)
        .onAppear { viewModel.start() }
        .onDisappear { viewModel.stop() }
    }
}
