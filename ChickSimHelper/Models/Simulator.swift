import Foundation

struct Simulator: Identifiable, Codable, Hashable {
    let udid: String
    let name: String
    let state: String
    let deviceTypeIdentifier: String

    var id: String { udid }
    var isBooted: Bool { state == "Booted" }

    var displayName: String { name }
}

struct SimulatorListResponse: Codable {
    let devices: [String: [Simulator]]
}
