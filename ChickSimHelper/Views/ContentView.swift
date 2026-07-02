import SwiftUI

struct Feature: Identifiable {
    let id: String
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    var supportedPlatforms: Set<Platform> = [.ios, .android]
}

let allFeatures: [Feature] = [
    Feature(id: "push",       icon: "bell.badge",       color: .orange,  title: "Push Notification", subtitle: "Send simulated push",      supportedPlatforms: [.ios]),
    Feature(id: "deeplink",   icon: "link",              color: .blue,    title: "Deep Link",         subtitle: "Open URL in device"),
    Feature(id: "location",   icon: "location.fill",     color: .green,   title: "Location",          subtitle: "Simulate GPS position"),
    Feature(id: "network",    icon: "wifi.slash",        color: .red,     title: "Network",           subtitle: "Toggle connectivity"),
    Feature(id: "throttle",   icon: "gauge.with.dots.needle.bottom.50percent", color: .purple, title: "Network Speed", subtitle: "Simulate 3G / 4G / 5G"),
    Feature(id: "statusbar",  icon: "iphone.badge.play", color: .indigo,  title: "Status Bar",        subtitle: "Battery, time, signal"),
    Feature(id: "screenshot", icon: "camera.fill",       color: .cyan,    title: "Screenshot",        subtitle: "Capture to Desktop"),
    Feature(id: "record",     icon: "record.circle",     color: .red,     title: "Screen Record",     subtitle: "Record MP4 video"),
    Feature(id: "gif",        icon: "film.stack",        color: .pink,    title: "GIF Recorder",      subtitle: "Record animated GIF",      supportedPlatforms: [.ios]),
    Feature(id: "apps",       icon: "square.grid.2x2",   color: .teal,    title: "App Manager",       subtitle: "Launch & clear app data"),
    Feature(id: "language",   icon: "globe",             color: .mint,    title: "Language & Region", subtitle: "Change device locale",      supportedPlatforms: [.ios]),
]

struct ContentView: View {
    @EnvironmentObject var active:   ActiveDeviceManager
    @StateObject private var tracker  = SimulatorWindowTracker()
    @StateObject private var recorder = ScreenRecorder()
    @State private var path = NavigationPath()
private var visibleFeatures: [Feature] {
        allFeatures.filter { $0.supportedPlatforms.contains(active.platform) }
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                SimulatorPickerView()
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color(NSColor.windowBackgroundColor))

                Divider()

                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(visibleFeatures) { feature in
                            FeatureCard(feature: feature)
                                .onTapGesture { path.append(feature.id) }
                        }
                    }
                    .padding(12)
                }

                Divider()
                Button(role: .destructive) {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Label("Quit ChickSimHelper", systemImage: "power")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .navigationDestination(for: String.self) { id in
                destination(for: id)
            }
        }
        .frame(width: 380, height: 560)
        .task { await active.refresh() }
        .onAppear   { tracker.startTracking() }
        .onDisappear { tracker.stopTracking() }
        .onChange(of: active.platform) {
            path = NavigationPath()
        }
    }

    @ViewBuilder
    private func destination(for id: String) -> some View {
        switch id {
        case "push":       PushNotificationView()
        case "deeplink":   DeepLinkView()
        case "location":   LocationSimulatorView()
        case "network":    NetworkView()
        case "throttle":   NetworkThrottleView()
        case "statusbar":  StatusBarView()
        case "screenshot": ScreenshotView()
        case "record":
            if active.platform == .android { AndroidRecordingView() }
            else { RecordingView(tracker: tracker, recorder: recorder) }
        case "gif":        GifRecorderView(tracker: tracker)
        case "apps":       AppManagerView()
        case "language":   LanguageView()
        default:           EmptyView()
        }
    }
}

struct FeatureCard: View {
    let feature: Feature

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: feature.icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(feature.color.gradient)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(feature.title)
                    .font(.caption.bold())
                    .lineLimit(1)
                Text(feature.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(Color(NSColor.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .contentShape(Rectangle())
    }
}
