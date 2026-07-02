import Foundation

@MainActor
final class LanguageViewModel: ObservableObject {
    @Published var selectedLang   = "en"
    @Published var selectedRegion = "US"
    @Published var isApplying     = false
    @Published var status: ActionStatus = .idle

    func apply(repo: any DeviceRepository) async {
        isApplying = true; status = .idle
        do {
            try await repo.setLanguage(selectedLang, region: selectedRegion)
            status = .success("Applied")
        } catch { status = .failure(error.localizedDescription) }
        isApplying = false
    }
}
