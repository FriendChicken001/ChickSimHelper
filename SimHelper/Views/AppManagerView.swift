import SwiftUI

struct AppManagerView: View {
    @EnvironmentObject var active: ActiveDeviceManager
    @StateObject private var vm = AppManagerViewModel()

    var body: some View {
        VStack(spacing: 0) {
            TextField("Search apps…", text: $vm.searchText)
                .textFieldStyle(.roundedBorder).padding(10)
            Divider()

            if vm.isLoading {
                ProgressView("Loading apps…").padding(); Spacer()
            } else if vm.apps.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "square.grid.2x2")
                        .font(.largeTitle).foregroundStyle(.secondary)
                    Text("No apps found").foregroundStyle(.secondary)
                    Button("Load Apps") {
                        Task { await vm.load(repo: active.activeRepository) }
                    }.buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(vm.filtered, id: \.id) { app in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.name).font(.subheadline.bold())
                        Text(app.id).font(.caption).foregroundStyle(.secondary)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            Task { await vm.clearData(app.id, name: app.name, repo: active.activeRepository) }
                        } label: { Label("Clear", systemImage: "trash") }
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            Task { await vm.launch(app.id, name: app.name, repo: active.activeRepository) }
                        } label: { Label("Launch", systemImage: "play.fill") }.tint(.green)
                    }
                    .contextMenu {
                        Button {
                            Task { await vm.launch(app.id, name: app.name, repo: active.activeRepository) }
                        } label: { Label("Launch", systemImage: "play.fill") }
                        Button {
                            Task { await vm.terminate(app.id, name: app.name, repo: active.activeRepository) }
                        } label: { Label("Terminate", systemImage: "stop.fill") }
                        Divider()
                        Button(role: .destructive) {
                            Task { await vm.clearData(app.id, name: app.name, repo: active.activeRepository) }
                        } label: { Label("Clear App Data", systemImage: "trash") }
                    }
                }
                .listStyle(.plain)
            }

            if case .failure(let msg) = vm.status {
                Divider()
                Label(msg, systemImage: "xmark.circle.fill")
                    .foregroundStyle(.red).font(.caption).padding(8)
            } else if case .success(let msg) = vm.status {
                Divider()
                Label(msg, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green).font(.caption).padding(8)
            }
        }
        .navigationTitle("App Manager")
        .toolbar {
            ToolbarItem {
                Button { Task { await vm.load(repo: active.activeRepository) } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task { await vm.load(repo: active.activeRepository) }
        .onChange(of: active.platform) { Task { await vm.load(repo: active.activeRepository) } }
    }
}
