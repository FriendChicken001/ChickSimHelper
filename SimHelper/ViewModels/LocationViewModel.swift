import Foundation

@MainActor
final class LocationViewModel: ObservableObject {
    @Published var latStr  = "37.3318"
    @Published var lonStr  = "-122.0312"
    @Published var isWorking = false
    @Published var status: ActionStatus = .idle

    var coordinate: (lat: Double, lon: Double)? {
        guard let lat = Double(latStr), let lon = Double(lonStr) else { return nil }
        return (lat, lon)
    }

    func setLocation(repo: any DeviceRepository) async {
        guard let c = coordinate else { return }
        isWorking = true; status = .idle
        do {
            try await repo.setLocation(latitude: c.lat, longitude: c.lon)
            status = .success("Location set")
        } catch { status = .failure(error.localizedDescription) }
        isWorking = false
    }

    func clearLocation(repo: any DeviceRepository) async {
        do {
            try await repo.clearLocation()
            status = .success("Location cleared")
        } catch { status = .failure(error.localizedDescription) }
    }
}
