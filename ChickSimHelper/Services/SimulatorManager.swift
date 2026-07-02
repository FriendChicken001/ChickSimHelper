import Foundation

enum AppError: Error, LocalizedError {
    case noSimulatorSelected
    case invalidPayload

    var errorDescription: String? {
        switch self {
        case .noSimulatorSelected: return "No simulator selected"
        case .invalidPayload:      return "Invalid push notification payload"
        }
    }
}

@MainActor
final class SimulatorManager: ObservableObject {
    static let shared = SimulatorManager()

    @Published var simulators: [Simulator] = []
    @Published var selectedSimulator: Simulator?
    @Published var isLoading = false

    private init() {}

    func refresh() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let json  = try await SimctlRunner.run(["list", "devices", "--json"])
            let data  = Data(json.utf8)
            let resp  = try JSONDecoder().decode(SimulatorListResponse.self, from: data)
            let all   = resp.devices.values.flatMap { $0 }.filter { $0.isBooted }
            simulators = all.sorted { $0.name < $1.name }
            if selectedSimulator == nil || !simulators.contains(where: { $0.id == selectedSimulator?.id }) {
                selectedSimulator = simulators.first
            }
        } catch {
            print("SimulatorManager.refresh error: \(error)")
        }
    }

    func sendPushNotification(bundleId: String, payload: String) async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + ".apns")
        try payload.write(to: tmp, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: tmp) }
        _ = try await SimctlRunner.run(["push", sim.udid, bundleId, tmp.path])
    }

    func setLocation(latitude: Double, longitude: Double) async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        _ = try await SimctlRunner.run(["location", sim.udid, "set", "\(latitude),\(longitude)"])
    }

    func clearLocation() async throws {
        guard let sim = selectedSimulator else { throw AppError.noSimulatorSelected }
        _ = try await SimctlRunner.run(["location", sim.udid, "clear"])
    }
}
