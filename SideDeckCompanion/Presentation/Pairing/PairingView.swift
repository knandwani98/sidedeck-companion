import SwiftUI

struct PairingView: View {
    @Bindable var viewModel: PairingViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Pair a phone")
                .font(.title2)

            if let payload = viewModel.qrPayload {
                QRCodeView(payload: payload)
                    .frame(maxWidth: .infinity)
                Text("Expires in \(viewModel.secondsRemaining)s")
                    .foregroundStyle(.secondary)
                Button("Copy pairing code") {
                    viewModel.copyPayload()
                }
            } else {
                Text("No active pairing code.")
                    .foregroundStyle(.secondary)
            }

            Button("New pairing code") {
                viewModel.beginPairing()
            }

            Divider()

            Text("Paired devices")
                .font(.headline)
            if viewModel.devices.isEmpty {
                Text("No phones paired yet.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(viewModel.devices) { device in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(device.name)
                            Text(device.pairedAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Remove") {
                            viewModel.remove(device)
                        }
                    }
                }
            }

            Text(viewModel.statusMessage)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(minWidth: 380, minHeight: 520)
        .onAppear { viewModel.appear() }
    }
}
