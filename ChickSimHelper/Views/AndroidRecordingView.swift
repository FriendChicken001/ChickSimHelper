import SwiftUI

struct AndroidRecordingView: View {
    @EnvironmentObject var active:  ActiveDeviceManager
    @EnvironmentObject var android: AndroidDeviceManager
    @StateObject private var vm = AndroidRecordingViewModel()

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            ZStack {
                Circle()
                    .fill(vm.isRecording ? Color.red.opacity(0.15) : Color(NSColor.controlBackgroundColor))
                    .frame(width: 110, height: 110)
                Image(systemName: vm.isRecording ? "stop.circle.fill" : "record.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(vm.isRecording ? .red : .secondary)
                    .symbolEffect(.pulse, isActive: vm.isRecording)
            }

            if vm.isRecording {
                Text(vm.elapsedFormatted)
                    .font(.system(.title2, design: .monospaced))
                    .foregroundStyle(.red)
            } else {
                Text("Ready to record")
                    .foregroundStyle(.secondary)
            }

            if let url = vm.savedURL {
                VStack(spacing: 4) {
                    Label("Saved to Desktop", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green).font(.caption)
                    Button("Show in Finder") {
                        NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: "")
                    }
                    .font(.caption).buttonStyle(.plain).foregroundStyle(.blue)
                }
            }

            if let err = vm.error {
                Label(err, systemImage: "xmark.circle.fill")
                    .foregroundStyle(.red).font(.caption).multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            Button {
                if vm.isRecording {
                    Task { await vm.stop(repo: active.activeRepository) }
                } else {
                    Task { await vm.start(repo: active.activeRepository) }
                }
            } label: {
                Label(vm.isRecording ? "Stop Recording" : "Start Recording",
                      systemImage: vm.isRecording ? "stop.fill" : "record.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(vm.isRecording ? .red : .accentColor)
            .padding(.horizontal, 20)
            .disabled(!(android.selectedDevice?.isOnline ?? false))

            Text("Records via adb screenrecord — emulator & physical device")
                .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .padding(.horizontal)

            Spacer()
        }
        .navigationTitle("Screen Record")
        .onDisappear {
            if vm.isRecording {
                Task { await vm.stop(repo: active.activeRepository) }
            }
        }
    }
}
