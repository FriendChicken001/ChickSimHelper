import Foundation

@MainActor
final class NetworkThrottleViewModel: ObservableObject {
    @Published var selectedProfile = "5g"
    @Published var isApplying      = false
    @Published var status: ActionStatus = .idle

    func apply(config: NetworkSpeedConfig, repo: any DeviceRepository) async {
        isApplying = true; status = .idle
        do {
            try await repo.applyNetworkSpeed(config)
            status = .success("Applied")
        } catch { status = .failure(error.localizedDescription) }
        isApplying = false
    }

    func reset(repo: any DeviceRepository) async {
        status = .idle
        do {
            try await repo.resetNetworkSpeed()
            status = .success("Reset")
        } catch { status = .failure(error.localizedDescription) }
    }
}
