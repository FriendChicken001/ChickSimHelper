import SwiftUI

struct StatusBarView: View {
    @EnvironmentObject var active: ActiveDeviceManager
    @StateObject private var vm = StatusBarViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Group {
                    row(label: "Time") {
                        TextField("9:41", text: $vm.time)
                            .textFieldStyle(.roundedBorder).frame(width: 80)
                    }
                    row(label: "Battery \(vm.batteryLevel)%") {
                        Slider(value: Binding(
                            get: { Double(vm.batteryLevel) },
                            set: { vm.batteryLevel = Int($0) }
                        ), in: 0...100, step: 1)
                    }
                    row(label: "Battery State") {
                        Picker("", selection: $vm.batteryState) {
                            ForEach(["charging", "discharging", "full", "charged"], id: \.self) { Text($0) }
                        }
                        .labelsHidden().frame(width: 130)
                    }
                    if active.platform == .ios {
                        row(label: "Operator") {
                            TextField("Carrier", text: $vm.operatorName)
                                .textFieldStyle(.roundedBorder)
                        }
                    }
                    row(label: "WiFi Bars") {
                        Picker("", selection: $vm.wifiBars) {
                            ForEach(0...3, id: \.self) { Text("\($0)") }
                        }
                        .labelsHidden().pickerStyle(.segmented).frame(width: 130)
                    }
                    if active.platform == .ios {
                        row(label: "Cell Bars") {
                            Picker("", selection: $vm.cellBars) {
                                ForEach(0...4, id: \.self) { Text("\($0)") }
                            }
                            .labelsHidden().pickerStyle(.segmented).frame(width: 160)
                        }
                    }
                }

                switch vm.status {
                case .success(let msg):
                    Label(msg, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                case .failure(let msg):
                    Label(msg, systemImage: "xmark.circle.fill").foregroundStyle(.red).font(.caption)
                case .idle:
                    EmptyView()
                }

                HStack {
                    Button {
                        Task { await vm.apply(repo: active.activeRepository) }
                    } label: {
                        Group {
                            if vm.isApplying { ProgressView().scaleEffect(0.8) }
                            else { Label("Apply", systemImage: "checkmark").frame(maxWidth: .infinity) }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.isApplying || !active.hasDevice)

                    Button("Clear All") {
                        Task { await vm.reset(repo: active.activeRepository) }
                    }
                    .buttonStyle(.bordered).disabled(!active.hasDevice)
                }
            }
            .padding(14)
        }
        .navigationTitle("Status Bar")
    }

    @ViewBuilder
    private func row<C: View>(label: String, @ViewBuilder content: () -> C) -> some View {
        HStack {
            Text(label).frame(width: 110, alignment: .leading)
            content()
            Spacer()
        }
    }
}
