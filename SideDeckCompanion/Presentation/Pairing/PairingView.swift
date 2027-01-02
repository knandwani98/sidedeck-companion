import SwiftUI

struct PairingView: View {
    @Bindable var viewModel: PairingViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Scan QR")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)

                CompanionCard {
                    VStack(spacing: 12) {
                        if let payload = viewModel.qrPayload {
                            QRCodeView(payload: payload)
                                .frame(maxWidth: .infinity)
                                .padding(12)
                                .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            Text("Expires in \(viewModel.secondsRemaining)s")
                                .foregroundStyle(CompanionTheme.secondaryText)
                            Button("Copy pairing code") {
                                viewModel.copyPayload()
                            }
                            .buttonStyle(CompanionPillButtonStyle())
                        } else {
                            Text("No active pairing code.")
                                .foregroundStyle(CompanionTheme.secondaryText)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                Button("New pairing code") {
                    viewModel.beginPairing()
                }
                .buttonStyle(CompanionPillButtonStyle(prominent: true))

                Text("Paired devices")
                    .font(.headline)
                    .foregroundStyle(.white)

                if viewModel.devices.isEmpty {
                    Text("No phones paired yet.")
                        .foregroundStyle(CompanionTheme.secondaryText)
                } else {
                    VStack(spacing: 8) {
                        ForEach(viewModel.devices) { device in
                            CompanionCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(device.name)
                                            .foregroundStyle(.white)
                                        Text(device.pairedAt.formatted(date: .abbreviated, time: .shortened))
                                            .font(.caption)
                                            .foregroundStyle(CompanionTheme.secondaryText)
                                    }
                                    Spacer()
                                    Button("Remove") {
                                        viewModel.remove(device)
                                    }
                                    .buttonStyle(CompanionPillButtonStyle(destructive: true))
                                }
                            }
                        }
                    }
                }

                Text(viewModel.statusMessage)
                    .foregroundStyle(CompanionTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
        }
        .background(CompanionTheme.canvas)
        .preferredColorScheme(.dark)
        .frame(minWidth: 380, minHeight: 520)
        .onAppear { viewModel.appear() }
    }
}
