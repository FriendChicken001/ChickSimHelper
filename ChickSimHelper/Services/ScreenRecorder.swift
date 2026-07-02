import ScreenCaptureKit
import AVFoundation
import AppKit

@MainActor
final class ScreenRecorder: NSObject, ObservableObject {
    @Published var isRecording  = false
    @Published var lastSavedURL: URL?
    @Published var errorMessage: String?

    private var stream: SCStream?

    // Accessed from SCStreamOutput callback (non-isolated) — safe because
    // we only write these from @MainActor and read them after startCapture.
    nonisolated(unsafe) private var writer:     AVAssetWriter?
    nonisolated(unsafe) private var videoInput: AVAssetWriterInput?
    nonisolated(unsafe) private var startTime:  CMTime?

    func startRecording(windowID: CGWindowID) async {
        errorMessage = nil
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false,
                                                                               onScreenWindowsOnly: true)
            guard let scWin = content.windows.first(where: { $0.windowID == windowID }) else {
                errorMessage = "Simulator window not found"; return
            }

            let filter = SCContentFilter(desktopIndependentWindow: scWin)
            let cfg    = SCStreamConfiguration()
            cfg.width  = max(Int(scWin.frame.width  * 2), 2)
            cfg.height = max(Int(scWin.frame.height * 2), 2)
            cfg.minimumFrameInterval = CMTime(value: 1, timescale: 60)
            cfg.captureResolution    = .best

            let dest = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("ChickSimHelper_\(Int(Date().timeIntervalSince1970)).mp4")

            try setupWriter(url: dest, width: cfg.width, height: cfg.height)

            stream = SCStream(filter: filter, configuration: cfg, delegate: nil)
            try stream?.addStreamOutput(self, type: .screen,
                                        sampleHandlerQueue: .global(qos: .userInitiated))
            try await stream?.startCapture()
            lastSavedURL = dest
            isRecording  = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func stopRecording() async {
        do { try await stream?.stopCapture() } catch {
            errorMessage = error.localizedDescription
        }
        stream = nil
        videoInput?.markAsFinished()
        await writer?.finishWriting()
        writer     = nil
        videoInput = nil
        startTime  = nil
        isRecording = false
    }

    private func setupWriter(url: URL, width: Int, height: Int) throws {
        let w  = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let vi = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey:  AVVideoCodecType.h264,
            AVVideoWidthKey:  width,
            AVVideoHeightKey: height,
        ])
        vi.expectsMediaDataInRealTime = true
        w.add(vi)
        w.startWriting()
        writer     = w
        videoInput = vi
        startTime  = nil
    }
}

extension ScreenRecorder: SCStreamOutput {
    nonisolated func stream(_ stream: SCStream,
                            didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
                            of type: SCStreamOutputType) {
        guard type == .screen,
              CMSampleBufferDataIsReady(sampleBuffer),
              let vi = videoInput, vi.isReadyForMoreMediaData else { return }

        if startTime == nil {
            let pts   = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            startTime = pts
            writer?.startSession(atSourceTime: pts)
        }
        vi.append(sampleBuffer)
    }
}
