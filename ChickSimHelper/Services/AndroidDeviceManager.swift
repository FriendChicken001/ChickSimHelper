import Foundation

@MainActor
final class AndroidDeviceManager: ObservableObject {
    static let shared = AndroidDeviceManager()
    @Published var devices:           [AndroidDevice] = []
    @Published var selectedDevice:    AndroidDevice?
    @Published var isLoading          = false
    @Published var isRecording        = false
    @Published var currentRemotePath: String?
private init() {}

    var udid: String? { selectedDevice?.serial }

    func refresh() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let output = try await ADBRunner.run(["devices", "-l"])
            let lines  = output.components(separatedBy: "\n").dropFirst()
            var found: [AndroidDevice] = []
            for line in lines {
                let parts = line.split(separator: " ", omittingEmptySubsequences: true)
                guard parts.count >= 2 else { continue }
                let serial = String(parts[0])
                let state  = String(parts[1])
                guard state == "device" || state == "offline" else { continue }
                let model  = parts.first(where: { $0.hasPrefix("model:") })
                    .map { String($0.dropFirst("model:".count))
                        .replacingOccurrences(of: "_", with: " ") } ?? ""
                found.append(AndroidDevice(serial: serial, state: state, model: model))
            }
            devices = found
            if selectedDevice == nil || !devices.contains(where: { $0.id == selectedDevice?.id }) {
                selectedDevice = devices.first
            }
        } catch {
            print("AndroidDeviceManager.refresh: \(error)")
        }
    }

    // MARK: - Features

    func openURL(_ url: String) async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        _ = try await ADBRunner.run(["shell", "am", "start", "-a",
                                     "android.intent.action.VIEW", "-d", url], serial: s)
    }

    func setLocation(latitude: Double, longitude: Double) async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        // Emulator console geo fix: lon lat
        _ = try await ADBRunner.run(["emu", "geo", "fix",
                                     "\(longitude)", "\(latitude)"], serial: s)
    }

    func setWifi(_ on: Bool) async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        _ = try await ADBRunner.run(["shell", "svc", "wifi", on ? "enable" : "disable"], serial: s)
    }

    func setData(_ on: Bool) async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        _ = try await ADBRunner.run(["shell", "svc", "data", on ? "enable" : "disable"], serial: s)
    }

    func screenshot() async throws -> URL {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        let remote = "/sdcard/simhelper_screen.png"
        let local  = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ChickSimHelper_\(Int(Date().timeIntervalSince1970)).png")
        _ = try await ADBRunner.run(["shell", "screencap", "-p", remote], serial: s)
        _ = try await ADBRunner.run(["pull", remote, local.path], serial: s)
        _ = try? await ADBRunner.run(["shell", "rm", remote], serial: s)
        return local
    }

    func startScreenRecord() async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        let remote = "/sdcard/simhelper_\(Int(Date().timeIntervalSince1970)).mp4"
        currentRemotePath = remote
        isRecording = true
        Task.detached {
            _ = try? await ADBRunner.run(["shell", "screenrecord", remote], serial: s)
        }
    }

    func stopScreenRecord() async throws -> URL {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        guard let remote = currentRemotePath else { throw AppError.noSimulatorSelected }
        _ = try? await ADBRunner.run(["shell", "pkill", "-SIGINT", "screenrecord"], serial: s)
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        let local = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(URL(fileURLWithPath: remote).lastPathComponent)
        _ = try await ADBRunner.run(["pull", remote, local.path], serial: s)
        _ = try? await ADBRunner.run(["shell", "rm", remote], serial: s)
        isRecording = false
        currentRemotePath = nil
        return local
    }

    func listApps() async throws -> [(id: String, name: String)] {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        let output = try await ADBRunner.run(["shell", "pm", "list", "packages", "-3"], serial: s)
        return output.components(separatedBy: "\n")
            .compactMap { line -> (id: String, name: String)? in
                let pkg = line.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "package:", with: "")
                guard !pkg.isEmpty else { return nil }
                return (id: pkg, name: pkg)
            }
    }

    func launchApp(_ bundleId: String) async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        _ = try await ADBRunner.run([
            "shell", "monkey", "-p", bundleId,
            "-c", "android.intent.category.LAUNCHER", "1"
        ], serial: s)
    }

    func terminateApp(_ bundleId: String) async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        _ = try await ADBRunner.run(["shell", "am", "force-stop", bundleId], serial: s)
    }

    func clearAppData(_ bundleId: String) async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        _ = try await ADBRunner.run(["shell", "pm", "clear", bundleId], serial: s)
    }

    func setDemoMode(batteryLevel: Int, wifiBars: Int, time: String) async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        _ = try? await ADBRunner.run(["shell", "settings", "put", "global",
                                      "sysui_demo_allowed", "1"], serial: s)
        _ = try await ADBRunner.run(["shell", "am", "broadcast", "-a",
                                     "com.android.systemui.demo", "-e", "command", "enter"], serial: s)
        _ = try await ADBRunner.run(["shell", "am", "broadcast", "-a",
                                     "com.android.systemui.demo", "-e", "command", "battery",
                                     "-e", "level", "\(batteryLevel)", "-e", "plugged", "false"], serial: s)
        if !time.isEmpty {
            let hhmm = time.replacingOccurrences(of: ":", with: "")
            _ = try await ADBRunner.run(["shell", "am", "broadcast", "-a",
                                         "com.android.systemui.demo", "-e", "command", "clock",
                                         "-e", "hhmm", hhmm], serial: s)
        }
        _ = try await ADBRunner.run(["shell", "am", "broadcast", "-a",
                                     "com.android.systemui.demo", "-e", "command", "network",
                                     "-e", "wifi", "show", "-e", "level", "\(wifiBars)"], serial: s)
    }

    func clearDemoMode() async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        _ = try await ADBRunner.run(["shell", "am", "broadcast", "-a",
                                     "com.android.systemui.demo", "-e", "command", "exit"], serial: s)
    }

    func setNetworkSpeed(_ profile: String, demoType: String = "lte") async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        _ = try await ADBRunner.run(["emu", "network", "speed", profile], serial: s)
        // Also update status bar via demo mode so the change is visible
        _ = try? await ADBRunner.run(["shell", "settings", "put", "global", "sysui_demo_allowed", "1"], serial: s)
        _ = try? await ADBRunner.run(["shell", "am", "broadcast", "-a", "com.android.systemui.demo", "-e", "command", "enter"], serial: s)
        _ = try? await ADBRunner.run(["shell", "am", "broadcast", "-a", "com.android.systemui.demo",
                                       "-e", "command", "network",
                                       "-e", "mobile", "show",
                                       "-e", "datatype", demoType], serial: s)
    }

    func resetNetworkSpeed() async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        _ = try await ADBRunner.run(["emu", "network", "speed", "full"], serial: s)
        _ = try? await ADBRunner.run(["shell", "am", "broadcast", "-a", "com.android.systemui.demo", "-e", "command", "exit"], serial: s)
    }

    func setLanguage(_ langCode: String, region: String) async throws {
        guard let s = udid else { throw AppError.noSimulatorSelected }
        // Open Language Settings — ADB cannot change locale directly without system permission
        _ = try await ADBRunner.run([
            "shell", "am", "start",
            "-a", "android.settings.LOCALE_SETTINGS"
        ], serial: s)
    }
}
