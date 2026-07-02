import Foundation

struct AndroidDevice: Identifiable, Hashable {
    let serial: String
    let state:  String      // "device", "emulator", "offline"
    let model:  String

    var id: String { serial }
    var isEmulator: Bool { serial.hasPrefix("emulator-") }
    var displayName: String { model.isEmpty ? serial : "\(model) (\(serial))" }
    var isOnline: Bool { state == "device" }
}
