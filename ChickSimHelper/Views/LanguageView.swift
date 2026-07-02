import SwiftUI

struct LanguageView: View {
    @EnvironmentObject var active: ActiveDeviceManager
    @StateObject private var vm = LanguageViewModel()

    let languages: [(code: String, name: String)] = [
        ("en","English"),("th","ภาษาไทย"),("zh-Hans","中文(简体)"),("zh-Hant","中文(繁體)"),
        ("ja","日本語"),("ko","한국어"),("fr","Français"),("de","Deutsch"),("es","Español"),
        ("it","Italiano"),("pt","Português"),("ru","Русский"),("ar","العربية"),("hi","हिन्दी"),
    ]
    let regions: [(code: String, name: String)] = [
        ("US","United States"),("TH","Thailand"),("GB","United Kingdom"),("JP","Japan"),
        ("KR","Korea"),("CN","China"),("DE","Germany"),("FR","France"),("AU","Australia"),
        ("IN","India"),("SG","Singapore"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Language").font(.caption).foregroundStyle(.secondary)
                    Picker("Language", selection: $vm.selectedLang) {
                        ForEach(languages, id: \.code) { Text("\($0.name) (\($0.code))").tag($0.code) }
                    }
                    .labelsHidden().frame(maxWidth: .infinity)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Region").font(.caption).foregroundStyle(.secondary)
                    Picker("Region", selection: $vm.selectedRegion) {
                        ForEach(regions, id: \.code) { Text("\($0.name) (\($0.code))").tag($0.code) }
                    }
                    .labelsHidden().frame(maxWidth: .infinity)
                }

                switch vm.status {
                case .success:
                    Label("Applied! Reboot simulator to see changes.", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green).font(.caption)
                case .failure(let m):
                    Label(m, systemImage: "xmark.circle.fill").foregroundStyle(.red).font(.caption)
                case .idle:
                    EmptyView()
                }

                if active.platform == .android {
                    Label("ADB ไม่สามารถเปลี่ยน locale โดยตรงได้ — จะเปิด Language Settings บนเครื่องแทน",
                          systemImage: "info.circle.fill")
                        .font(.caption).foregroundStyle(.blue)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.blue.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                Button {
                    Task { await vm.apply(repo: active.activeRepository) }
                } label: {
                    Group {
                        if vm.isApplying { ProgressView().scaleEffect(0.8) }
                        else {
                            let label = active.platform == .android ? "Open Language Settings" : "Apply Language"
                            Label(label, systemImage: "globe").frame(maxWidth: .infinity)
                        }
                    }
                }
                .buttonStyle(.borderedProminent).disabled(vm.isApplying || !active.hasDevice)

                if active.platform == .ios {
                    Text("The device needs to be rebooted after changing language.")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
            .padding(14)
        }
        .navigationTitle("Language & Region")
    }
}
