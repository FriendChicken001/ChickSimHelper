import Foundation

enum Platform: String, CaseIterable {
    case ios     = "iOS"
    case android = "Android"
}

@MainActor
final class ActiveDeviceManager: ObservableObject {
    static let shared = ActiveDeviceManager()
    @Published var platform: Platform = .ios

    let ios     = SimulatorManager.shared
    let android = AndroidDeviceManager.shared

    private init() {}

    var hasDevice: Bool {
        platform == .ios
            ? ios.selectedSimulator != nil
            : android.selectedDevice != nil
    }

    var isLoading: Bool {
        platform == .ios ? ios.isLoading : android.isLoading
    }

    var activeRepository: any DeviceRepository {
        platform == .ios ? ios : android
    }

    // true when Android physical device (not emulator)
    var isAndroidPhysical: Bool {
        platform == .android && !(android.selectedDevice?.isEmulator ?? false)
    }

    func refresh() async {
        if platform == .ios { await ios.refresh() }
        else                { await android.refresh() }
    }

    // MARK: Location
    func setLocation(latitude: Double, longitude: Double) async throws {
        if platform == .ios {
            try await ios.setLocation(latitude: latitude, longitude: longitude)
        } else {
            try await android.setLocation(latitude: latitude, longitude: longitude)
        }
    }
    func clearLocation() async throws {
        if platform == .ios {
            try await ios.clearLocation()
        }
        // Android: no direct clear — set to 0,0 or ignore
    }

    // MARK: Network
    func setNetworkEnabled(_ on: Bool) async throws {
        if platform == .ios {
            if let sim = ios.selectedSimulator {
                _ = try? await SimctlRunner.run(
                    ["spawn", sim.udid, "/sbin/ifconfig", "en0", on ? "up" : "down"]
                )
                _ = try await SimctlRunner.run(
                    ["status_bar", sim.udid, "override",
                     "--wifiMode",     on ? "active" : "searching",
                     "--wifiBars",     on ? "3" : "0",
                     "--cellularMode", on ? "active" : "searching",
                     "--cellularBars", on ? "4" : "0",
                     "--dataNetwork",  on ? "wifi" : "hide",
                    ]
                )
            }
        } else {
            try await android.setWifi(on)
            try await android.setData(on)
        }
    }

    // MARK: Push
    func sendPushNotification(bundleId: String, payload: String) async throws {
        guard platform == .ios else {
            throw PlatformError.notSupported("Push notifications require FCM on Android. Use Firebase Console instead.")
        }
        try await ios.sendPushNotification(bundleId: bundleId, payload: payload)
    }

    // MARK: Deep Link
    func openURL(_ url: String) async throws {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            _ = try await SimctlRunner.run(["openurl", sim.udid, url])
        } else {
            try await android.openURL(url)
        }
    }

    // MARK: Screenshot
    func screenshot() async throws -> URL {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            let dest = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("ChickSimHelper_\(Int(Date().timeIntervalSince1970)).png")
            _ = try await SimctlRunner.run(["io", sim.udid, "screenshot", dest.path])
            return dest
        } else {
            return try await android.screenshot()
        }
    }

    // MARK: Status bar
    func applyStatusBar(time: String, batteryLevel: Int, batteryState: String,
                        operatorName: String, wifiBars: Int, cellBars: Int) async throws {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            var args = ["status_bar", sim.udid, "override"]
            if !time.isEmpty        { args += ["--time", time] }
            args += ["--batteryLevel", "\(batteryLevel)", "--batteryState", batteryState]
            if !operatorName.isEmpty { args += ["--operatorName", operatorName] }
            args += ["--wifiBars", "\(wifiBars)", "--cellularBars", "\(cellBars)"]
            _ = try await SimctlRunner.run(args)
        } else {
            try await android.setDemoMode(batteryLevel: batteryLevel, wifiBars: wifiBars, time: time)
        }
    }

    func clearStatusBar() async throws {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            _ = try await SimctlRunner.run(["status_bar", sim.udid, "clear"])
        } else {
            try await android.clearDemoMode()
        }
    }

    // MARK: Network speed
    func applyNetworkSpeed(iosProfile: String, androidProfile: String,
                           androidDemoType: String = "lte",
                           wifiBars: Int, cellBars: Int,
                           wifiMode: String, cellMode: String, dataNetwork: String) async throws {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            _ = try await SimctlRunner.run([
                "status_bar", sim.udid, "override",
                "--dataNetwork",  dataNetwork,
                "--wifiBars",     "\(wifiBars)",
                "--cellularBars", "\(cellBars)",
                "--wifiMode",     wifiMode,
                "--cellularMode", cellMode,
            ])
        } else {
            try await android.setNetworkSpeed(androidProfile, demoType: androidDemoType)
        }
    }

    func resetNetworkSpeed() async throws {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            _ = try await SimctlRunner.run(["status_bar", sim.udid, "clear"])
        } else {
            try await android.resetNetworkSpeed()
        }
    }

    // MARK: App Manager
    func listApps() async throws -> [(id: String, name: String)] {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            let raw = try await SimctlRunner.run(["listapps", sim.udid])
            let data = Data(raw.utf8)
            // Output is ASCII/old-style plist, not JSON — use PropertyListSerialization
            if let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: [String: Any]] {
                return dict.compactMap { (bundleId, info) -> (id: String, name: String)? in
                    let name = (info["CFBundleDisplayName"] as? String)
                        ?? (info["CFBundleName"] as? String) ?? bundleId
                    return (id: bundleId, name: name)
                }.sorted { $0.name < $1.name }
            }
            return []
        } else {
            return try await android.listApps()
        }
    }

    func launchApp(_ bundleId: String) async throws {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            _ = try await SimctlRunner.run(["launch", sim.udid, bundleId])
        } else {
            try await android.launchApp(bundleId)
        }
    }

    func terminateApp(_ bundleId: String) async throws {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            _ = try await SimctlRunner.run(["terminate", sim.udid, bundleId])
        } else {
            try await android.terminateApp(bundleId)
        }
    }

    func clearAppData(_ bundleId: String) async throws {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            let path = try await SimctlRunner.run(
                ["get_app_container", sim.udid, bundleId, "data"]
            ).trimmingCharacters(in: .whitespacesAndNewlines)
            if !path.isEmpty { try FileManager.default.removeItem(atPath: path) }
        } else {
            try await android.clearAppData(bundleId)
        }
    }

    // MARK: Language
    func setLanguage(_ langCode: String, region: String) async throws {
        if platform == .ios {
            guard let sim = ios.selectedSimulator else { throw AppError.noSimulatorSelected }
            _ = try await SimctlRunner.run([
                "spawn", sim.udid, "defaults", "write",
                "NSGlobalDomain", "AppleLanguages", "-array", langCode
            ])
            _ = try await SimctlRunner.run([
                "spawn", sim.udid, "defaults", "write",
                "NSGlobalDomain", "AppleLocale", "-string", "\(langCode)_\(region)"
            ])
        } else {
            try await android.setLanguage(langCode, region: region)
        }
    }
}

enum PlatformError: Error, LocalizedError {
    case notSupported(String)
    var errorDescription: String? {
        if case .notSupported(let msg) = self { return msg }
        return nil
    }
}
