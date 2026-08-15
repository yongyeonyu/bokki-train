import SwiftUI

struct HomeMapView: View {
    @ObservedObject var model: RailFeatureModel
    let showInfo: () -> Void
    let openRoute: () -> Void
    @State private var mapZoomRatio: Float = 1

    var body: some View {
        ZStack(alignment: .top) {
            Metro3DMapView(model: model, zoomRatio: $mapZoomRatio)
                .ignoresSafeArea(edges: .horizontal)

            topControls
                .frame(maxWidth: .infinity, alignment: .top)
                .zIndex(1)

            gameHUD
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .allowsHitTesting(false)
                .zIndex(1)

            legend
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .allowsHitTesting(false)
                .zIndex(1)

            // The 3D SceneKit surface owns map gestures; this transparent
            // accessibility proxy keeps VoiceOver's surrounding SwiftUI
            // layout stable without intercepting map touches.
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(false)
                .accessibilityElement()
                .accessibilityIdentifier("home.boundaryMap.proxy")
                .accessibilityLabel("수도권 철도 지도. 드래그와 핀치로 이동하고 확대할 수 있습니다.")
                .accessibilityValue(model.mapViewportDescription)
        }
        .onAppear {
            model.startLocationFlow()
        }
        .sheet(item: $model.selectedStation) { station in
            StationScheduleView(model: model, station: station, openRoute: openRoute)
        }
    }

    private var topControls: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "tram.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.primary)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 1) {
                    Text("수도권 전체")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    Text("\(model.dataset.stations.count)개 역 · \(model.bundleDateText)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(realtimeStatusColor)
                            .frame(width: 6, height: 6)
                        Text(model.realtimeStatusText)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 8)

                Button(action: showInfo) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.primary)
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

            if let origin = model.routeOrigin, model.routeDestination == nil {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.up.right")
                        .foregroundStyle(.indigo)
                    Text("출발 \(origin.displayName) · 도착역을 선택하세요")
                        .font(.caption.weight(.semibold))
                    Spacer(minLength: 4)
                    Button("경로") { openRoute() }
                        .font(.caption.weight(.bold))
                        .buttonStyle(.borderedProminent)
                        .tint(.indigo)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.regularMaterial)
            }
        }
    }

    private var legend: some View {
        HStack(spacing: 8) {
            LegendChip(title: "실시간 없음", color: .secondary)
            LegendChip(title: "선택 경로", color: .primary)
            LegendChip(title: "비활성", color: .secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: Capsule())
        .padding(.bottom, 12)
    }

    private var gameHUD: some View {
        HStack(spacing: 9) {
            Image(systemName: model.routeResult == nil ? "gamecontroller.fill" : "flag.checkered")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(model.routeResult == nil ? .indigo : .orange)
                .frame(width: 28, height: 28)
                .background(
                    (model.routeResult == nil ? Color.indigo : Color.orange).opacity(0.14),
                    in: Circle()
                )

            VStack(alignment: .leading, spacing: 1) {
                Text("RAIL WORLD")
                    .font(.caption2.weight(.black))
                    .tracking(1.1)
                Text(gameHUDMessage)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            Text("\(model.dataset.lines.count) 노선")
                .font(.caption2.weight(.bold).monospacedDigit())
                .foregroundStyle(.secondary)

            Text(String(format: "ZOOM ×%.1f", mapZoomRatio))
                .font(.caption2.weight(.black).monospacedDigit())
                .foregroundStyle(.indigo)
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(Color.indigo.opacity(0.12), in: Capsule())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: 250)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.7), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
        .padding(.leading, 14)
        .padding(.bottom, 58)
    }

    private var gameHUDMessage: String {
        if let result = model.routeResult {
            return "경로 운행 중 · \(result.stopCount)역 · 환승 \(result.transferCount)회"
        }
        if let selected = model.selectedStation {
            return "탐험 중 · \(selected.displayName)"
        }
        return "역을 눌러 철도 월드를 탐험하세요"
    }

    private var realtimeStatusColor: Color {
        switch model.realtimeFeedState {
        case .live: return .green
        case .connecting: return .orange
        case .stale: return .orange
        case .unavailable: return .secondary
        case .notConfigured: return .secondary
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
