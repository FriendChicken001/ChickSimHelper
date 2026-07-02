import SwiftUI
import MapKit
import CoreLocation

struct LocationSimulatorView: View {
    @EnvironmentObject var active: ActiveDeviceManager
    @StateObject private var vm = LocationViewModel()

    @State private var position = MapCameraPosition.region(
        MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 37.3318, longitude: -122.0312),
                           span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04))
    )

    private var coord: CLLocationCoordinate2D? {
        guard let lat = Double(vm.latStr), let lon = Double(vm.lonStr) else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if active.isAndroidPhysical {
                    Label("Emulator only — adb emu geo fix ไม่รองรับ physical device",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.caption).foregroundStyle(.orange)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .padding(.horizontal, 12).padding(.top, 10)
                }

                GeometryReader { geo in
                    Map(position: $position) {
                        if let c = coord {
                            Annotation("", coordinate: c) {
                                Image(systemName: "mappin.circle.fill")
                                    .font(.title2).foregroundStyle(.red)
                            }
                        }
                    }
                    .frame(width: geo.size.width, height: 185)
                }
                .frame(height: 185)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .padding(.horizontal, 12)
                .padding(.top, 10)

                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        coordField("Latitude",  text: $vm.latStr)
                        coordField("Longitude", text: $vm.lonStr)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(presets, id: \.name) { p in
                                Button(p.name) {
                                    vm.latStr = String(format: "%.4f", p.lat)
                                    vm.lonStr = String(format: "%.4f", p.lon)
                                    updateCamera()
                                }
                                .buttonStyle(.bordered).font(.caption)
                            }
                        }
                    }

                    switch vm.status {
                    case .success(let m):
                        Label(m, systemImage: "checkmark.circle.fill").foregroundStyle(.green).font(.caption)
                    case .failure(let m):
                        Label(m, systemImage: "xmark.circle.fill").foregroundStyle(.red).font(.caption)
                    case .idle:
                        EmptyView()
                    }

                    HStack {
                        Button {
                            updateCamera()
                            Task { await vm.setLocation(repo: active.activeRepository) }
                        } label: {
                            Group {
                                if vm.isWorking { ProgressView().scaleEffect(0.8) }
                                else { Label("Set Location", systemImage: "location.fill") }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(coord == nil || vm.isWorking || !active.hasDevice)

                        Button("Clear") {
                            Task { await vm.clearLocation(repo: active.activeRepository) }
                        }
                        .buttonStyle(.bordered)
                        .disabled(!active.hasDevice)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 12)
            }
        }
        .navigationTitle("Location")
    }

    @ViewBuilder
    private func coordField(_ label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            TextField(label, text: text)
                .textFieldStyle(.roundedBorder)
                .onChange(of: text.wrappedValue) { updateCamera() }
        }
    }

    private let presets: [(name: String, lat: Double, lon: Double)] = [
        ("Apple Park", 37.3318, -122.0312), ("New York", 40.7128, -74.0060),
        ("London", 51.5074, -0.1278),       ("Tokyo", 35.6762, 139.6503),
    ]

    private func updateCamera() {
        guard let c = coord else { return }
        position = .region(MKCoordinateRegion(center: c,
                           span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)))
    }
}
