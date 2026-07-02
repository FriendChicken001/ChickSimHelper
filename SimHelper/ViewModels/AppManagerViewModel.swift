import Foundation

@MainActor
final class AppManagerViewModel: ObservableObject {
    @Published var apps:      [(id: String, name: String)] = []
    @Published var isLoading  = false
    @Published var searchText = ""
    @Published var status: ActionStatus = .idle

    var filtered: [(id: String, name: String)] {
        searchText.isEmpty ? apps : apps.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.id.localizedCaseInsensitiveContains(searchText)
        }
    }

    func load(repo: any DeviceRepository) async {
        guard repo.hasDevice else { return }
        isLoading = true; status = .idle
        do { apps = try await repo.listApps() }
        catch { status = .failure(error.localizedDescription) }
        isLoading = false
    }

    func launch(_ id: String, name: String, repo: any DeviceRepository) async {
        do {
            try await repo.launchApp(id)
            status = .success("Launched \(name)")
        } catch { status = .failure(error.localizedDescription) }
    }

    func terminate(_ id: String, name: String, repo: any DeviceRepository) async {
        do {
            try await repo.terminateApp(id)
            status = .success("Terminated \(name)")
        } catch { status = .failure(error.localizedDescription) }
    }

    func clearData(_ id: String, name: String, repo: any DeviceRepository) async {
        do {
            try await repo.clearAppData(id)
            status = .success("Cleared \(name)")
        } catch { status = .failure(error.localizedDescription) }
    }
}
