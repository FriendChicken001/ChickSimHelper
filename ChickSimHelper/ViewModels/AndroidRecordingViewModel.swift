import Foundation

@MainActor
final class AndroidRecordingViewModel: ObservableObject {
    @Published var isRecording    = false
    @Published var elapsedSeconds = 0
    @Published var savedURL: URL?
    @Published var error: String?

    private var timer: Timer?

    func start(repo: any DeviceRepository) async {
        error = nil; savedURL = nil
        do {
            try await repo.startRecording()
            isRecording    = true
            elapsedSeconds = 0
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in self?.elapsedSeconds += 1 }
            }
        } catch { self.error = error.localizedDescription }
    }

    func stop(repo: any DeviceRepository) async {
        timer?.invalidate(); timer = nil
        do {
            savedURL    = try await repo.stopRecording()
        } catch { self.error = error.localizedDescription }
        isRecording = false
    }

    var elapsedFormatted: String {
        let m = elapsedSeconds / 60
        let s = elapsedSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }
}
