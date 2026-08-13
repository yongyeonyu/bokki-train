import SwiftUI

struct HomeMapView: View {
    @ObservedObject var model: RailFeatureModel
    let showInfo: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            BoundaryMapView(model: model)
                .ignoresSafeArea(edges: .horizontal)

            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Image(systemName: "tram.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.indigo)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(model.stage.rawValue)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                        Text("\(model.dataset.stations.count)개 역 · \(model.bundleDateText)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 8)

                    Button(action: showInfo) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(.indigo)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("지도 정보")
                }
                .padding(.leading, 16)
                .padding(.trailing, 8)
                .padding(.vertical, 7)
                .background(.regularMaterial)

                searchPanel

                if let message = model.permissionMessage {
                    HStack(spacing: 10) {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("설정") {
                            model.openLocationSettings()
                        }
                        .font(.caption.weight(.bold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.regularMaterial)
                }

                Spacer()

                HStack(spacing: 8) {
                    LegendChip(title: "실시간 없음", color: .orange)
                    LegendChip(title: "선택 경로", color: .blue)
                    LegendChip(title: "비활성", color: .secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.regularMaterial, in: Capsule())
                .padding(.bottom, 12)
            }
        }
        .onAppear {
            model.startLocationFlow()
        }
        .sheet(item: $model.selectedStation) { station in
            StationScheduleView(model: model, station: station)
        }
    }

    private var searchPanel: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("역 검색", text: $model.query)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                    .accessibilityIdentifier("home.stationSearch")
                if !model.query.isEmpty {
                    Button {
                        model.query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 42)

            ForEach(model.filteredStations) { station in
                Button {
                    model.selectedStation = station
                    model.query = ""
                } label: {
                    HStack {
                        Text(station.displayName)
                            .foregroundStyle(.primary)
                        Spacer()
                    }
                    .frame(height: 38)
                    .padding(.horizontal, 12)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("home.searchResult.\(station.id)")
                Divider()
            }
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }
}

private struct LegendChip: View {
    let title: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(title)
                .font(.caption2.weight(.semibold))
        }
    }
}
