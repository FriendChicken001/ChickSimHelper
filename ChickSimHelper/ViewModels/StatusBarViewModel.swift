import Foundation

@MainActor
final class StatusBarViewModel: ObservableObject {
    @Published var time         = "9:41"
    @Published var batteryLevel = 100
    @Published var batteryState = "charged"
    @Published var operatorName = ""
    @Published var wifiBars     = 3
    @Published var cellBars     = 4
    @Published var isApplying   = false
    @Published var status: ActionStatus = .idle

    func apply(repo: any DeviceRepository) async {
        isApplying = true; status = .idle
        do {
            try await repo.applyStatusBar(
                time: time, batteryLevel: batteryLevel,
                batteryState: batteryState, operatorName: operatorName,
                wifiBars: wifiBars, cellBars: cellBars
            )
            status = .success("Applied")
        } catch { status = .failure(error.localizedDescription) }
        isApplying = false
    }

    func reset(repo: any DeviceRepository) async {
        status = .idle
        do {
            try await repo.clearStatusBar()
            status = .success("Reset")
        } catch { status = .failure(error.localizedDescription) }
    }
}
