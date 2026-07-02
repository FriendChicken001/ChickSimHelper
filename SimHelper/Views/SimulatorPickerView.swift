import SwiftUI

struct SimulatorPickerView: View {
    @EnvironmentObject var active:  ActiveDeviceManager
    @EnvironmentObject var ios:     SimulatorManager
    @EnvironmentObject var android: AndroidDeviceManager

    var body: some View {
        VStack(spacing: 8) {
            Picker("", selection: $active.platform) {
                ForEach(Platform.allCases, id: \.self) { p in
                    Label(p.rawValue,
                          systemImage: p == .ios ? "iphone" : "smartphone")
                    .tag(p)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: active.platform) {
                Task { await active.refresh() }
            }

            HStack(spacing: 8) {
                if active.isLoading {
                    ProgressView().scaleEffect(0.7)
                    Spacer()
                } else if active.platform == .ios {
                    iosPicker
                } else {
                    androidPicker
                }
                Button { Task { await active.refresh() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.plain)
                .help("Refresh")
            }
        }
    }

    @ViewBuilder
    private var iosPicker: some View {
        let sims = ios.simulators
        if sims.isEmpty {
            Text("No booted simulators").foregroundStyle(.secondary).font(.subheadline)
            Spacer()
        } else {
            Picker("", selection: $ios.selectedSimulator) {
                Text("None").tag(Optional<Simulator>.none)
                ForEach(sims) { s in Text(s.displayName).tag(Optional(s)) }
            }
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var androidPicker: some View {
        let devs = android.devices
        if devs.isEmpty {
            Text("No Android devices/emulators").foregroundStyle(.secondary).font(.subheadline)
            Spacer()
        } else {
            Picker("", selection: $android.selectedDevice) {
                Text("None").tag(Optional<AndroidDevice>.none)
                ForEach(devs) { d in Text(d.displayName).tag(Optional(d)) }
            }
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
