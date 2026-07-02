import Foundation

// MARK: - Errors

enum DeviceError: Error, LocalizedError {
    case noDevice
    case notSupported(String)

    var errorDescription: String? {
        switch self {
        case .noDevice:            return "No device selected"
        case .notSupported(let f): return "\(f) is not supported on this platform"
        }
    }
}

// MARK: - Network Speed Config

struct NetworkSpeedConfig {
    let iosDataNetwork:  String   // "5g" | "lte" | "4g" | "3g" | "wifi" | "hide"
    let iosWifiMode:     String   // "active" | "searching" | "notSupported"
    let iosCellMode:     String   // "active" | "searching" | "notSupported"
    let wifiBars:        Int
    let cellBars:        Int
    let adbProfile:      String   // "full" | "lte" | "hsdpa" | "edge" | "gprs"
    let androidDemoType: String   // "nr" | "lte" | "4g" | "3g" | "hide"
}

// MARK: - Device Repository Protocol

@MainActor
protocol DeviceRepository {
    var hasDevice:         Bool { get }
    var isPhysicalAndroid: Bool { get }

    func refresh() async
    func openURL(_ url: String) async throws
    func setLocation(latitude: Double, longitude: Double) async throws
    func clearLocation() async throws
    func screenshot() async throws -> URL
    func startRecording() async throws
    func stopRecording() async throws -> URL
    func listApps() async throws -> [(id: String, name: String)]
    func launchApp(_ id: String) async throws
    func terminateApp(_ id: String) async throws
    func clearAppData(_ id: String) async throws
    func setNetworkEnabled(_ on: Bool) async throws
    func applyNetworkSpeed(_ config: NetworkSpeedConfig) async throws
    func resetNetworkSpeed() async throws
    func applyStatusBar(time: String, batteryLevel: Int, batteryState: String,
                        operatorName: String, wifiBars: Int, cellBars: Int) async throws
    func clearStatusBar() async throws
    func sendPush(bundleId: String, payload: String) async throws
    func setLanguage(_ code: String, region: String) async throws
}

// MARK: - Default implementations (throw .notSupported for platform-specific ops)

extension DeviceRepository {
    var isPhysicalAndroid: Bool { false }

    func clearLocation() async throws {
        throw DeviceError.notSupported("Clear Location")
    }
    func startRecording() async throws {
        throw DeviceError.notSupported("Screen Recording")
    }
    func stopRecording() async throws -> URL {
        throw DeviceError.notSupported("Screen Recording")
    }
    func sendPush(bundleId: String, payload: String) async throws {
        throw DeviceError.notSupported("Push Notifications")
    }
    func setLanguage(_ code: String, region: String) async throws {
        throw DeviceError.notSupported("Language Change")
    }
}
