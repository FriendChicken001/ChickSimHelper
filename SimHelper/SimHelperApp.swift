import SwiftUI

@main
struct SimHelperApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    private let active = ActiveDeviceManager.shared

    var body: some Scene {
        MenuBarExtra("ChickSimHelper", systemImage: "iphone") {
            ContentView()
                .environmentObject(active)
                .environmentObject(active.ios)
                .environmentObject(active.android)
        }
        .menuBarExtraStyle(.window)

    }
}
