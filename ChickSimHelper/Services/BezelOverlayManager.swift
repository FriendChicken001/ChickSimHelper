import AppKit
import SwiftUI

@MainActor
final class BezelOverlayManager {
    static let shared = BezelOverlayManager()

    private var overlays: [CGWindowID: NSWindow] = [:]

    private init() {}

    func sync(to simWindows: [SimulatorWindow]) {
        let live = Set(simWindows.map(\.windowID))

        for id in overlays.keys where !live.contains(id) {
            overlays[id]?.close()
            overlays.removeValue(forKey: id)
        }

        for sw in simWindows {
            if let w = overlays[sw.windowID] {
                move(w, to: sw)
            } else {
                overlays[sw.windowID] = makeOverlay(for: sw)
            }
        }
    }

    func removeAll() {
        overlays.values.forEach { $0.close() }
        overlays.removeAll()
    }

    private func makeOverlay(for sw: SimulatorWindow) -> NSWindow {
        let frame = bezelFrame(for: sw)
        let win   = NSWindow(contentRect: frame,
                             styleMask: .borderless,
                             backing: .buffered,
                             defer: false)
        win.isOpaque           = false
        win.backgroundColor    = .clear
        win.level              = .floating
        win.ignoresMouseEvents = true
        win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        win.contentView        = NSHostingView(rootView: BezelView())
        win.orderFront(nil)
        return win
    }

    private func move(_ win: NSWindow, to sw: SimulatorWindow) {
        win.setFrame(bezelFrame(for: sw), display: true)
    }

    private func bezelFrame(for sw: SimulatorWindow) -> CGRect {
        let pad: CGFloat     = 18
        let screenH: CGFloat = NSScreen.main?.frame.height ?? 0
        return CGRect(
            x: sw.bounds.minX - pad,
            y: screenH - sw.bounds.maxY - pad,
            width:  sw.bounds.width  + pad * 2,
            height: sw.bounds.height + pad * 2
        )
    }
}
