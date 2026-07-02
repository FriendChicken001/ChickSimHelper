import AppKit

@MainActor
final class ScreenshotViewModel: ObservableObject {
    @Published var lastImage: NSImage?
    @Published var savedURL:  URL?
    @Published var isCapturing = false
    @Published var error: String?

    func capture(repo: any DeviceRepository) async {
        isCapturing = true; error = nil
        do {
            let url    = try await repo.screenshot()
            lastImage  = NSImage(contentsOf: url)
            savedURL   = url
        } catch { self.error = error.localizedDescription }
        isCapturing = false
    }
}
