import Foundation

@MainActor
final class NetworkViewModel: ObservableObject {
    @Published var isEnabled  = true
    @Published var isWorking  = false
    @Published var status: ActionStatus = .idle

    func toggle(repo: any DeviceRepository) async {
        isWorking = true; status = .idle
        do {
            try await repo.setNetworkEnabled(isEnabled)
            status = .success(isEnabled ? "Network enabled" : "Network disabled")
        } catch { status = .failure(error.localizedDescription) }
        isWorking = false
    }

    func setEnabled(_ on: Bool, repo: any DeviceRepository) async {
        isEnabled = on
        await toggle(repo: repo)
    }
}
