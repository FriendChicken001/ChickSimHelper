import Foundation

@MainActor
final class PushNotificationViewModel: ObservableObject {
    @Published var bundleId = ""
    @Published var title    = ""
    @Published var body_    = ""
    @Published var badge    = ""
    @Published var isSending = false
    @Published var status: ActionStatus = .idle

    var payload: String {
        var aps: [String: Any] = [:]
        var alert: [String: Any] = [:]
        if !title.isEmpty  { alert["title"] = title }
        if !body_.isEmpty  { alert["body"]  = body_ }
        if !alert.isEmpty  { aps["alert"] = alert }
        if let b = Int(badge) { aps["badge"] = b }
        let top: [String: Any] = ["aps": aps, "Simulator Target Bundle": bundleId]
        guard let data = try? JSONSerialization.data(withJSONObject: top, options: .prettyPrinted),
              let str  = String(data: data, encoding: .utf8) else { return "{}" }
        return str
    }

    func send(repo: any DeviceRepository) async {
        guard !bundleId.isEmpty else { return }
        isSending = true; status = .idle
        do {
            try await repo.sendPush(bundleId: bundleId, payload: payload)
            status = .success("Sent!")
        } catch { status = .failure(error.localizedDescription) }
        isSending = false
    }
}
