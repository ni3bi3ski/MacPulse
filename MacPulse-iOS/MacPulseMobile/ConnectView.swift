import SwiftUI

struct ConnectView: View {
    @Environment(RemoteClient.self) private var client

    private var pinBinding: Binding<String> {
        Binding(
            get: { client.pin },
            set: { client.pin = String($0.filter(\.isNumber).prefix(6)) }
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "waveform.path.ecg.rectangle.fill")
                    .font(.system(size: 54))
                    .foregroundStyle(.cyan)
                    .padding(.top, 40)

                Text("MacPulse")
                    .font(.largeTitle.bold())

                Text("Na Macu otwórz MacPulse → Ustawienia → Podgląd na iPhonie, włącz udostępnianie i wpisz tutaj wyświetlony PIN. Oba urządzenia muszą być w tej samej sieci Wi-Fi.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                TextField("PIN (6 cyfr)", text: pinBinding)
                    .keyboardType(.numberPad)
                    .font(.system(.title2, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                statusView

                if client.macs.isEmpty {
                    ProgressView("Szukam Maców w sieci…")
                        .padding(.top, 8)
                } else {
                    VStack(spacing: 10) {
                        ForEach(client.macs) { mac in
                            Button {
                                client.connect(to: mac)
                            } label: {
                                HStack {
                                    Image(systemName: "laptopcomputer")
                                    Text(mac.name)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var statusView: some View {
        switch client.status {
        case .failed(let message):
            Text(message)
                .font(.footnote)
                .foregroundStyle(.orange)
                .multilineTextAlignment(.center)
        case .connecting(let name):
            ProgressView("Łączenie z \(name)…")
        case .connected(let name):
            ProgressView("Czekam na dane z \(name)…")
        default:
            EmptyView()
        }
    }
}
