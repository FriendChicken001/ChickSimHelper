import Foundation

@MainActor
final class DeepLinkViewModel: ObservableObject {
    @Published var urlText  = ""
    @Published var isSending = false
    @Published var status: ActionStatus = .idle

    func open(repo: any DeviceRepository) async {
        guard !urlText.isEmpty else { return }
        isSending = true; status = .idle
        do {
            try await repo.openURL(urlText)
            status = .success("Opened")
        } catch { status = .failure(error.localizedDescription) }
        isSending = false
    }
}

enum ActionStatus: Equatable {
    case idle
    case success(String)
    case failure(String)
}
