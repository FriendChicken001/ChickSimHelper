import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let opts = ["AXTrustedCheckOptionPrompt": kCFBooleanTrue as Any] as CFDictionary
        AXIsProcessTrustedWithOptions(opts)
    }
}
