import SwiftUI
import AppKit

struct ScreenshotView: View {
    @EnvironmentObject var active: ActiveDeviceManager
    @StateObject private var vm = ScreenshotViewModel()

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(NSColor.controlBackgroundColor)).frame(height: 220)
                if let img = vm.lastImage {
                    Image(nsImage: img).resizable().scaledToFit()
                        .frame(height: 210).clipShape(RoundedRectangle(cornerRadius: 8))
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 40)).foregroundStyle(.secondary)
                        Text("No screenshot yet").foregroundStyle(.secondary).font(.caption)
                    }
                }
            }
            .padding(.horizontal, 14)

            if let url = vm.savedURL {
                HStack {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text("Saved to Desktop").font(.caption)
                    Button("Show") {
                        NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: "")
                    }.buttonStyle(.plain).foregroundStyle(.blue).font(.caption)
                    Button("Copy") {
                        if let img = vm.lastImage {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.writeObjects([img])
                        }
                    }.buttonStyle(.plain).foregroundStyle(.blue).font(.caption)
                }
            }

            if let err = vm.error {
                Label(err, systemImage: "xmark.circle.fill")
                    .foregroundStyle(.red).font(.caption).padding(.horizontal)
            }

            Button {
                Task { await vm.capture(repo: active.activeRepository) }
            } label: {
                Group {
                    if vm.isCapturing { ProgressView().scaleEffect(0.8) }
                    else { Label("Take Screenshot", systemImage: "camera.fill").frame(maxWidth: .infinity) }
                }
            }
            .buttonStyle(.borderedProminent).padding(.horizontal, 14)
            .disabled(vm.isCapturing || !active.hasDevice)
            Spacer()
        }
        .padding(.top, 14)
        .navigationTitle("Screenshot")
    }
}
