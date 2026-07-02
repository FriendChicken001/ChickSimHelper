import SwiftUI

struct NetworkThrottleView: View {
    @EnvironmentObject var active: ActiveDeviceManager
    @StateObject private var vm = NetworkThrottleViewModel()

    struct Profile: Identifiable {
        let id, label, icon: String
        let color: Color
        let config: NetworkSpeedConfig
    }

    let profiles: [Profile] = [
        Profile(id: "5g",  label: "5G",        icon: "antenna.radiowaves.left.and.right", color: .green,
                config: NetworkSpeedConfig(iosDataNetwork: "5g",   iosWifiMode: "active",    iosCellMode: "active",
                                           wifiBars: 3, cellBars: 4, adbProfile: "full",  androidDemoType: "nr")),
        Profile(id: "lte", label: "LTE",       icon: "antenna.radiowaves.left.and.right", color: .blue,
                config: NetworkSpeedConfig(iosDataNetwork: "lte",  iosWifiMode: "active",    iosCellMode: "active",
                                           wifiBars: 3, cellBars: 4, adbProfile: "lte",  androidDemoType: "lte")),
        Profile(id: "4g",  label: "4G",        icon: "antenna.radiowaves.left.and.right", color: .cyan,
                config: NetworkSpeedConfig(iosDataNetwork: "4g",   iosWifiMode: "active",    iosCellMode: "active",
                                           wifiBars: 2, cellBars: 3, adbProfile: "hsdpa", androidDemoType: "4g")),
        Profile(id: "3g",  label: "3G",        icon: "antenna.radiowaves.left.and.right", color: .orange,
                config: NetworkSpeedConfig(iosDataNetwork: "3g",   iosWifiMode: "active",    iosCellMode: "active",
                                           wifiBars: 1, cellBars: 2, adbProfile: "edge",  androidDemoType: "3g")),
        Profile(id: "wifi", label: "WiFi Only", icon: "wifi",                             color: .teal,
                config: NetworkSpeedConfig(iosDataNetwork: "wifi", iosWifiMode: "active",    iosCellMode: "notSupported",
                                           wifiBars: 3, cellBars: 0, adbProfile: "full",  androidDemoType: "hide")),
        Profile(id: "none", label: "No Signal", icon: "wifi.slash",                       color: .red,
                config: NetworkSpeedConfig(iosDataNetwork: "hide", iosWifiMode: "searching", iosCellMode: "searching",
                                           wifiBars: 0, cellBars: 0, adbProfile: "gprs",  androidDemoType: "hide")),
    ]

    private var current: Profile { profiles.first { $0.id == vm.selectedProfile } ?? profiles[0] }

    var body: some View {
        VStack(spacing: 16) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(profiles) { p in
                    VStack(spacing: 6) {
                        Image(systemName: p.icon)
                            .font(.title2)
                            .foregroundStyle(vm.selectedProfile == p.id ? .white : p.color)
                        Text(p.label)
                            .font(.caption.bold())
                            .foregroundStyle(vm.selectedProfile == p.id ? .white : .primary)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(vm.selectedProfile == p.id ? p.color : Color(NSColor.controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(p.color.opacity(0.4), lineWidth: 1))
                    .onTapGesture { vm.selectedProfile = p.id }
                }
            }
            .padding(.horizontal, 14).padding(.top, 14)

            Divider()

            if active.isAndroidPhysical {
                Label("Emulator only — adb emu network speed ไม่รองรับ physical device",
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.caption).foregroundStyle(.orange)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding(.horizontal, 14)
            }

            switch vm.status {
            case .success(let msg):
                Label(msg, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            case .failure(let msg):
                Label(msg, systemImage: "xmark.circle.fill").foregroundStyle(.red).font(.caption)
            case .idle:
                EmptyView()
            }

            HStack(spacing: 10) {
                Button {
                    Task { await vm.apply(config: current.config, repo: active.activeRepository) }
                } label: {
                    Group {
                        if vm.isApplying { ProgressView().scaleEffect(0.8) }
                        else { Label("Apply", systemImage: "checkmark").frame(maxWidth: .infinity) }
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(vm.isApplying || !active.hasDevice)

                Button("Reset") {
                    Task { await vm.reset(repo: active.activeRepository) }
                }
                .buttonStyle(.bordered)
                .disabled(!active.hasDevice)
            }
            .padding(.horizontal, 14)

            Spacer()
        }
        .navigationTitle("Network Speed")
    }
}
