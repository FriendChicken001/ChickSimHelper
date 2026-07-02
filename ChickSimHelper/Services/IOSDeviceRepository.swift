import Foundation

// MARK: - SimulatorManager conforms to DeviceRepository

extension SimulatorManager: DeviceRepository {

    var hasDevice: Bool { selectedSimulator != nil }

    func openURL(_ url: String) async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        _ = try await SimctlRunner.run(["openurl", sim.udid, url])
    }

    func screenshot() async throws -> URL {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        let dest = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ChickSimHelper_\(Int(Date().timeIntervalSince1970)).png")
        _ = try await SimctlRunner.run(["io", sim.udid, "screenshot", dest.path])
        return dest
    }

    func listApps() async throws -> [(id: String, name: String)] {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        let raw  = try await SimctlRunner.run(["listapps", sim.udid])
        let data = Data(raw.utf8)
        if let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: [String: Any]] {
            return dict.compactMap { (bundleId, info) -> (id: String, name: String)? in
                let name = (info["CFBundleDisplayName"] as? String)
                    ?? (info["CFBundleName"] as? String) ?? bundleId
                return (id: bundleId, name: name)
            }.sorted { $0.name < $1.name }
        }
        return []
    }

    func launchApp(_ id: String) async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        _ = try await SimctlRunner.run(["launch", sim.udid, id])
    }

    func terminateApp(_ id: String) async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        _ = try await SimctlRunner.run(["terminate", sim.udid, id])
    }

    func clearAppData(_ id: String) async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        let path = try await SimctlRunner.run(["get_app_container", sim.udid, id, "data"])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !path.isEmpty { try FileManager.default.removeItem(atPath: path) }
    }

    func setNetworkEnabled(_ on: Bool) async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        _ = try? await SimctlRunner.run(["spawn", sim.udid, "/sbin/ifconfig", "en0", on ? "up" : "down"])
        _ = try await SimctlRunner.run([
            "status_bar", sim.udid, "override",
            "--wifiMode",     on ? "active"    : "searching",
            "--wifiBars",     on ? "3"          : "0",
            "--cellularMode", on ? "active"    : "searching",
            "--cellularBars", on ? "4"          : "0",
            "--dataNetwork",  on ? "wifi"       : "hide",
        ])
    }

    func applyNetworkSpeed(_ config: NetworkSpeedConfig) async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        _ = try await SimctlRunner.run([
            "status_bar", sim.udid, "override",
            "--dataNetwork",  config.iosDataNetwork,
            "--wifiBars",     "\(config.wifiBars)",
            "--cellularBars", "\(config.cellBars)",
            "--wifiMode",     config.iosWifiMode,
            "--cellularMode", config.iosCellMode,
        ])
    }

    func resetNetworkSpeed() async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        _ = try await SimctlRunner.run(["status_bar", sim.udid, "clear"])
    }

    func applyStatusBar(time: String, batteryLevel: Int, batteryState: String,
                        operatorName: String, wifiBars: Int, cellBars: Int) async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        var args = ["status_bar", sim.udid, "override"]
        if !time.isEmpty         { args += ["--time", time] }
        args += ["--batteryLevel", "\(batteryLevel)", "--batteryState", batteryState]
        if !operatorName.isEmpty  { args += ["--operatorName", operatorName] }
        args += ["--wifiBars", "\(wifiBars)", "--cellularBars", "\(cellBars)"]
        _ = try await SimctlRunner.run(args)
    }

    func clearStatusBar() async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        _ = try await SimctlRunner.run(["status_bar", sim.udid, "clear"])
    }

    func sendPush(bundleId: String, payload: String) async throws {
        try await sendPushNotification(bundleId: bundleId, payload: payload)
    }

    func setLanguage(_ code: String, region: String) async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        _ = try await SimctlRunner.run([
            "spawn", sim.udid, "defaults", "write",
            "NSGlobalDomain", "AppleLanguages", "-array", code
        ])
        _ = try await SimctlRunner.run([
            "spawn", sim.udid, "defaults", "write",
            "NSGlobalDomain", "AppleLocale", "-string", "\(code)_\(region)"
        ])
    }
}
