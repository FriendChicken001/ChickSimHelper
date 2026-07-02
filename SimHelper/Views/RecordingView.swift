import SwiftUI
import AppKit

struct RecordingView: View {
    @ObservedObject var tracker:  SimulatorWindowTracker
    @ObservedObject var recorder: ScreenRecorder

    @State private var selectedID: CGWindowID?

    var body: some View {
        VStack(spacing: 12) {
            windowList
            Divider()
            recordingControls
            Spacer()
        }
        .padding(12)
        .onChange(of: tracker.windows) {
            let wins = tracker.windows
            if selectedID == nil || !wins.map(\.id).contains(selectedID ?? 0) {
                selectedID = wins.first?.id
            }
        }
    }

    private var windowList: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Simulator Windows").font(.caption).foregroundStyle(.secondary)

            if tracker.windows.isEmpty {
                Text("No Simulator windows detected.\nOpen Simulator.app first.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding()
            } else {
                ForEach(tracker.windows) { win in
                    HStack {
                        Image(systemName: "iphone").foregroundStyle(.secondary)
                        Text(win.title).lineLimit(1)
                        Spacer()
                        if selectedID == win.id {
                            Image(systemName: "checkmark").foregroundStyle(.blue)
                        }
                    }
                    .padding(.vertical, 5)
                    .padding(.horizontal, 8)
                    .background(selectedID == win.id ? Color.accentColor.opacity(0.12) : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .contentShape(Rectangle())
                    .onTapGesture { selectedID = win.id }
                }
            }
        }
        .padding(8)
        .background(Color(NSColor.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var recordingControls: some View {
        Group {
            if recorder.isRecording {
                VStack(spacing: 8) {
                    HStack {
                        Circle().fill(.red).frame(width: 8, height: 8).opacity(0.9)
                        Text("Recording…").foregroundStyle(.red).bold()
                    }
                    Button {
                        Task { await recorder.stopRecording() }
                    } label: {
                        Label("Stop Recording", systemImage: "stop.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                }
            } else {
                VStack(spacing: 8) {
                    if let url = recorder.lastSavedURL {
                        HStack {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            Text("Saved to Desktop").font(.caption)
                            Button("Show in Finder") {
                                NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: "")
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.blue)
                            .font(.caption)
                        }
                    }
                    Button {
                        guard let wid = selectedID else { return }
                        Task { await recorder.startRecording(windowID: wid) }
                    } label: {
                        Label("Start Recording", systemImage: "record.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(selectedID == nil)
                }
            }

            if let err = recorder.errorMessage {
                Text(err).foregroundStyle(.red).font(.caption).multilineTextAlignment(.center)
            }
        }
    }
}
