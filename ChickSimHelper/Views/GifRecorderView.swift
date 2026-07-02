import SwiftUI
import ScreenCaptureKit
import ImageIO
import UniformTypeIdentifiers
import CoreMedia

@MainActor
final class GifCaptureEngine: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var frameCount  = 0
    @Published var savedURL:   URL?
    @Published var errorMsg:   String?

    private var stream:  SCStream?
    private var frames:  [CGImage] = []
    private let fps: Double = 10

    nonisolated(unsafe) private var captureStream: SCStream?
    nonisolated(unsafe) private var captureFrames: [CGImage] = []

    func start(windowID: CGWindowID) async {
        errorMsg = nil; frames = []; frameCount = 0; savedURL = nil
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let win = content.windows.first(where: { $0.windowID == windowID }) else {
                errorMsg = "Window not found"; return
            }
            let filter = SCContentFilter(desktopIndependentWindow: win)
            let cfg    = SCStreamConfiguration()
            cfg.width  = max(Int(win.frame.width), 2)
            cfg.height = max(Int(win.frame.height), 2)
            cfg.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(fps))
            cfg.captureResolution    = .nominal

            stream = SCStream(filter: filter, configuration: cfg, delegate: nil)
            captureStream = stream
            captureFrames = []
            try stream?.addStreamOutput(self, type: .screen, sampleHandlerQueue: .global(qos: .userInitiated))
            try await stream?.startCapture()
            isRecording = true
        } catch {
            errorMsg = error.localizedDescription
        }
    }

    func stop() async {
        do { try await stream?.stopCapture() } catch {}
        stream = nil
        frames = captureFrames
        frameCount = frames.count
        isRecording = false
        if !frames.isEmpty { await saveGIF() }
    }

    private func saveGIF() async {
        let dest = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ChickSimHelper_\(Int(Date().timeIntervalSince1970)).gif")
        guard let gifDest = CGImageDestinationCreateWithURL(
            dest as CFURL, UTType.gif.identifier as CFString, frames.count, nil
        ) else { errorMsg = "Failed to create GIF"; return }

        let delay = 1.0 / fps
        let props: [String: Any] = [kCGImagePropertyGIFDictionary as String:
            [kCGImagePropertyGIFDelayTime as String: delay,
             kCGImagePropertyGIFUnclampedDelayTime as String: delay]]

        for frame in frames {
            CGImageDestinationAddImage(gifDest, frame, props as CFDictionary)
        }

        let globalProps: [String: Any] = [kCGImagePropertyGIFDictionary as String:
            [kCGImagePropertyGIFLoopCount as String: 0]]
        CGImageDestinationSetProperties(gifDest, globalProps as CFDictionary)

        if CGImageDestinationFinalize(gifDest) {
            savedURL = dest
        } else {
            errorMsg = "Failed to write GIF"
        }
    }
}

extension GifCaptureEngine: SCStreamOutput {
    nonisolated func stream(_ stream: SCStream,
                            didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
                            of type: SCStreamOutputType) {
        guard type == .screen,
              CMSampleBufferDataIsReady(sampleBuffer),
              let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let ciImage = CIImage(cvImageBuffer: imageBuffer)
        let context = CIContext()
        if let cgImage = context.createCGImage(ciImage, from: ciImage.extent) {
            captureFrames.append(cgImage)
        }
    }
}

struct GifRecorderView: View {
    @ObservedObject var tracker: SimulatorWindowTracker
    @StateObject private var engine = GifCaptureEngine()
    @State private var selectedID: CGWindowID?

    var body: some View {
        VStack(spacing: 14) {
            // Window picker
            VStack(alignment: .leading, spacing: 6) {
                Text("Simulator Window").font(.caption).foregroundStyle(.secondary)
                if tracker.windows.isEmpty {
                    Text("No Simulator windows found").foregroundStyle(.secondary).font(.subheadline)
                } else {
                    Picker("", selection: $selectedID) {
                        Text("None").tag(Optional<CGWindowID>.none)
                        ForEach(tracker.windows) { win in
                            Text(win.title).tag(Optional(win.id))
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(10)
            .background(Color(NSColor.controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))

            // Info
            HStack {
                Label("10 fps · saves to Desktop", systemImage: "info.circle")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                if engine.isRecording {
                    Text("\(engine.frameCount) frames")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.red)
                }
            }

            // Status
            if let url = engine.savedURL {
                HStack {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text("GIF saved to Desktop").font(.caption)
                    Button("Show") {
                        NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: "")
                    }
                    .buttonStyle(.plain).foregroundStyle(.blue).font(.caption)
                }
            }
            if let err = engine.errorMsg {
                Label(err, systemImage: "xmark.circle.fill")
                    .foregroundStyle(.red).font(.caption)
            }

            Divider()

            if engine.isRecording {
                VStack(spacing: 8) {
                    HStack {
                        Circle().fill(.red).frame(width: 8, height: 8)
                        Text("Recording GIF…").foregroundStyle(.red).bold()
                    }
                    Button {
                        Task { await engine.stop() }
                    } label: {
                        Label("Stop & Save GIF", systemImage: "stop.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).tint(.red)
                }
            } else {
                Button {
                    guard let wid = selectedID else { return }
                    Task { await engine.start(windowID: wid) }
                } label: {
                    Label("Start GIF Recording", systemImage: "film.stack")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedID == nil)
            }

            Spacer()
        }
        .padding(14)
        .navigationTitle("GIF Recorder")
        .onAppear {
            if selectedID == nil { selectedID = tracker.windows.first?.id }
        }
        .onChange(of: tracker.windows) {
            if selectedID == nil { selectedID = tracker.windows.first?.id }
        }
    }
}
