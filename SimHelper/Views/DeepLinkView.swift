import SwiftUI

struct DeepLinkView: View {
    @EnvironmentObject var active: ActiveDeviceManager
    @StateObject private var vm = DeepLinkViewModel()

    private let examples = ["https://www.apple.com", "maps://?q=Cupertino", "tel://1234567890"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("URL or Deep Link").font(.caption).foregroundStyle(.secondary)
                    HStack {
                        TextField("myapp://path or https://...", text: $vm.urlText)
                            .textFieldStyle(.roundedBorder)
                        Button {
                            if let clip = NSPasteboard.general.string(forType: .string) {
                                vm.urlText = clip
                            }
                        } label: { Image(systemName: "doc.on.clipboard") }
                        .help("Paste from clipboard")
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Examples").font(.caption).foregroundStyle(.secondary)
                    ForEach(examples, id: \.self) { url in
                        Button { vm.urlText = url } label: {
                            HStack {
                                Image(systemName: "link").foregroundStyle(.blue)
                                Text(url).font(.caption).lineLimit(1)
                                Spacer()
                            }
                            .padding(.vertical, 4).padding(.horizontal, 8)
                            .background(Color(NSColor.controlBackgroundColor))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }

                switch vm.status {
                case .success(let msg):
                    Label(msg, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                case .failure(let msg):
                    Label(msg, systemImage: "xmark.circle.fill").foregroundStyle(.red).font(.caption)
                case .idle:
                    EmptyView()
                }

                Button {
                    Task { await vm.open(repo: active.activeRepository) }
                } label: {
                    Group {
                        if vm.isSending { ProgressView().scaleEffect(0.8) }
                        else { Label("Open URL", systemImage: "link.badge.plus").frame(maxWidth: .infinity) }
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(vm.urlText.isEmpty || vm.isSending || !active.hasDevice)
            }
            .padding(14)
        }
        .navigationTitle("Deep Link")
    }
}
