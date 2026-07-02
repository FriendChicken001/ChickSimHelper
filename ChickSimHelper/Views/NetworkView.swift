import SwiftUI

struct NetworkView: View {
    @EnvironmentObject var active: ActiveDeviceManager
    @StateObject private var vm = NetworkViewModel()

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(!vm.isEnabled ? Color.red.opacity(0.15) : Color.green.opacity(0.15))
                        .frame(width: 100, height: 100)
                    Image(systemName: !vm.isEnabled ? "wifi.slash" : "wifi")
                        .font(.system(size: 44))
                        .foregroundStyle(!vm.isEnabled ? .red : .green)
                        .symbolEffect(.bounce, value: vm.isEnabled)
                }
                Text(!vm.isEnabled ? "Disconnected" : "Connected")
                    .font(.title2.bold())
                    .foregroundStyle(!vm.isEnabled ? .red : .primary)
                Text(!vm.isEnabled ? "Network is offline" : "Network is online")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Button {
                Task { await vm.setEnabled(!vm.isEnabled, repo: active.activeRepository) }
            } label: {
                Group {
                    if vm.isWorking { ProgressView().scaleEffect(0.9) }
                    else {
                        Label(!vm.isEnabled ? "Reconnect" : "Disconnect",
                              systemImage: !vm.isEnabled ? "wifi" : "wifi.slash")
                        .frame(minWidth: 160)
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(!vm.isEnabled ? .green : .red)
            .controlSize(.large)
            .disabled(vm.isWorking || !active.hasDevice)

            if case .failure(let msg) = vm.status {
                Label(msg, systemImage: "exclamationmark.triangle")
                    .font(.caption).foregroundStyle(.orange)
                    .multilineTextAlignment(.center).padding(.horizontal)
            }

            if active.isAndroidPhysical {
                Label("Physical device ต้องการ root — ใช้ได้แน่นอนบน emulator เท่านั้น",
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.caption).foregroundStyle(.orange)
                    .multilineTextAlignment(.center).padding(.horizontal)
            } else if !active.hasDevice {
                Text("Select a device first").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding()
        .navigationTitle("Network")
    }
}
