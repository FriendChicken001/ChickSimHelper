import AppKit
import CoreGraphics

struct SimulatorWindow: Identifiable, Equatable {
    let windowID: CGWindowID
    let bounds: CGRect
    let title: String

    var id: CGWindowID { windowID }
}

@MainActor
final class SimulatorWindowTracker: ObservableObject {
    @Published var windows: [SimulatorWindow] = []

    private var timer: Timer?

    func startTracking() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.refresh() }
        }
    }

    func stopTracking() {
        timer?.invalidate()
        timer = nil
    }

    private func refresh() {
        let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else { return }

        let found: [SimulatorWindow] = list.compactMap { info in
            guard
                (info[kCGWindowOwnerName as String] as? String) == "Simulator",
                let wid    = info[kCGWindowNumber as String]  as? CGWindowID,
                let bounds = info[kCGWindowBounds  as String] as? [String: CGFloat],
                let x = bounds["X"], let y = bounds["Y"],
                let w = bounds["Width"], let h = bounds["Height"],
                w > 100
            else { return nil }
            let title = (info[kCGWindowName as String] as? String) ?? "Simulator"
            return SimulatorWindow(windowID: wid,
                                   bounds: CGRect(x: x, y: y, width: w, height: h),
                                   title: title)
        }

        if found != windows { windows = found }
    }
}
