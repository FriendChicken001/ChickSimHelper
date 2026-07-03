import SwiftUI

struct PushNotificationView: View {
    @EnvironmentObject var active: ActiveDeviceManager
    @StateObject private var vm = PushNotificationViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if active.platform == .android {
                    Label("Android push requires Firebase Cloud Messaging. Use the Firebase Console or FCM API to send test notifications.",
                          systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .padding(10)
                        .background(Color.orange.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                Group {
                    field("Bundle ID", placeholder: "com.example.app", text: $vm.bundleId)
                    field("Title",     placeholder: "Hello",            text: $vm.title)
                    field("Body",      placeholder: "World",            text: $vm.body_)
                    field("Badge",     placeholder: "1 (optional)",     text: $vm.badge)
                }
                .disabled(active.platform == .android)

                if active.platform == .ios {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Custom Data").font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Button {
                                vm.customFields.append(CustomDataField())
                            } label: {
                                Label("Add", systemImage: "plus.circle")
                            }
                            .font(.caption)
                            .buttonStyle(.plain)
                        }
                        ForEach($vm.customFields) { $field in
                            HStack {
                                TextField("key", text: $field.key).textFieldStyle(.roundedBorder)
                                TextField("value", text: $field.value).textFieldStyle(.roundedBorder)
                                Button {
                                    vm.customFields.removeAll { $0.id == field.id }
                                } label: {
                                    Image(systemName: "minus.circle").foregroundStyle(.red)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                if active.platform == .ios {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Payload").font(.caption).foregroundStyle(.secondary)
                        ScrollView {
                            Text(vm.payload)
                                .font(.system(.caption2, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(6)
                        }
                        .frame(height: 90)
                        .background(Color(NSColor.textBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.secondary.opacity(0.3)))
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

                if active.platform == .ios {
                    Button {
                        Task { await vm.send(repo: active.activeRepository) }
                    } label: {
                        Group {
                            if vm.isSending { ProgressView().scaleEffect(0.8) }
                            else { Label("Send Notification", systemImage: "bell.badge") }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.bundleId.isEmpty || vm.isSending || !active.hasDevice)
                }
            }
            .padding(12)
        }
        .navigationTitle("Push Notification")
    }

    @ViewBuilder
    private func field(_ label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            TextField(placeholder, text: text).textFieldStyle(.roundedBorder)
        }
    }
}
