import Foundation

// MARK: - AndroidDeviceManager conforms to DeviceRepository

extension AndroidDeviceManager: DeviceRepository {

    var hasDevice: Bool { selectedDevice != nil }
    var isPhysicalAndroid: Bool { !(selectedDevice?.isEmulator ?? false) }

    func setNetworkEnabled(_ on: Bool) async throws {
        try await setWifi(on)
        try await setData(on)
    }

    func startRecording() async throws {
        try await startScreenRecord()
    }

    func stopRecording() async throws -> URL {
        try await stopScreenRecord()
    }

    func applyNetworkSpeed(_ config: NetworkSpeedConfig) async throws {
        try await setNetworkSpeed(config.adbProfile, demoType: config.androidDemoType)
    }

    func applyStatusBar(time: String, batteryLevel: Int, batteryState: String,
                        operatorName: String, wifiBars: Int, cellBars: Int) async throws {
        try await setDemoMode(batteryLevel: batteryLevel, wifiBars: wifiBars, time: time)
    }

    func clearStatusBar() async throws {
        try await clearDemoMode()
    }

    func clearLocation() async throws {
        throw DeviceError.notSupported("Clear Location (Android emulator — set to 0,0 instead)")
    }

    func sendPush(bundleId: String, payload: String) async throws {
        throw DeviceError.notSupported("Push Notifications require FCM — use Firebase Console")
    }
}
