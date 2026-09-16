import SwiftUI
import UIKit

struct HomeMapView: View {
    @ObservedObject var model: RailFeatureModel
    let showInfo: () -> Void
    let openRoute: () -> Void
    @State private var mapZoomRatio: Float = 1

    var body: some View {
        ZStack(alignment: .top) {
            RailWorldMapView(model: model) { ratio in
                mapZoomRatio = max(1, ratio)
            }
            .accessibilityIdentifier("home.railMap")
            .ignoresSafeArea(edges: .horizontal)

            topControls
                .frame(maxWidth: .infinity, alignment: .top)
                .zIndex(1)

            gameHUD
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .allowsHitTesting(false)
                .zIndex(1)

            mapControls
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .zIndex(1)

            legend
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .allowsHitTesting(false)
                .zIndex(1)

            // The renderer surface owns map gestures; this transparent
            // accessibility proxy keeps VoiceOver's surrounding SwiftUI
            // layout stable without intercepting map touches.
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(false)
                .accessibilityElement()
                .accessibilityIdentifier("home.boundaryMap.proxy")
                .accessibilityLabel("수도권 철도 지도. 드래그와 핀치로 이동하고 확대할 수 있습니다.")
                .accessibilityValue(model.mapViewportDescription)

            if ProcessInfo.processInfo.arguments.contains("-HomeDiagnosticCapture") {
                HomeMapDiagnosticSnapshotter()
                    .frame(width: 1, height: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .onAppear {
            model.startLocationFlow()
        }
        .sheet(item: $model.selectedStation) { station in
            StationScheduleView(model: model, station: station, openRoute: openRoute)
        }
    }

    private var topControls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "tram.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(HUDPalette.ink)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 1) {
                    Text("수도권 전체")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(HUDPalette.text)
                    Text("\(model.dataset.stations.count)개 역 · \(model.bundleDateText)")
                        .font(.caption)
                        .foregroundStyle(HUDPalette.muted)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(realtimeStatusColor)
                            .frame(width: 6, height: 6)
                        Text(model.realtimeStatusText)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(HUDPalette.muted)
                    }
                }

                Spacer(minLength: 8)

                Button(action: showInfo) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(HUDPalette.text)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("지도 정보")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(HUDPalette.panel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(HUDPalette.border, lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.10), radius: 12, y: 5)

            searchPanel

            if let message = model.permissionMessage {
                HStack(spacing: 10) {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(HUDPalette.muted)
                    Spacer()
                    Button("설정") {
                        model.openLocationSettings()
                    }
                    .font(.caption.weight(.bold))
                    .tint(HUDPalette.cyan)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(HUDPalette.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if let origin = model.routeOrigin, model.routeDestination == nil {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.up.right")
                        .foregroundStyle(.indigo)
                    Text("출발 \(origin.displayName) · 도착역을 선택하세요")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(HUDPalette.text)
                    Spacer(minLength: 4)
                    Button("경로") { openRoute() }
                        .font(.caption.weight(.bold))
                        .buttonStyle(.borderedProminent)
                        .tint(HUDPalette.cyan)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(HUDPalette.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    private var legend: some View {
        HStack(spacing: 8) {
            LegendChip(title: "실시간", color: .green)
            LegendChip(title: "시간표 운행", color: .orange)
            LegendChip(title: "선택 경로", color: .primary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(HUDPalette.panel.opacity(0.96), in: Capsule())
        .overlay(Capsule().stroke(HUDPalette.border, lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
        .padding(.bottom, 12)
    }

    private var gameHUD: some View {
        HStack(spacing: 9) {
            Image(systemName: model.routeResult == nil ? "gamecontroller.fill" : "flag.checkered")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(model.routeResult == nil ? HUDPalette.cyan : HUDPalette.amber)
                .frame(width: 28, height: 28)
                .background(
                    (model.routeResult == nil ? HUDPalette.cyan : HUDPalette.amber).opacity(0.16),
                    in: Circle()
                )

            VStack(alignment: .leading, spacing: 1) {
                Text("RAIL WORLD")
                    .font(.caption2.weight(.black))
                    .tracking(1.1)
                    .foregroundStyle(HUDPalette.text)
                Text(gameHUDMessage)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(HUDPalette.muted)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            Text("\(model.dataset.lines.count) 노선")
                .font(.caption2.weight(.bold).monospacedDigit())
                .foregroundStyle(HUDPalette.muted)

            Text(String(format: "ZOOM ×%.1f", mapZoomRatio))
                .font(.caption2.weight(.black).monospacedDigit())
                .foregroundStyle(HUDPalette.cyan)
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(HUDPalette.cyan.opacity(0.14), in: Capsule())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: 270)
        .background(HUDPalette.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(HUDPalette.border, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.12), radius: 12, y: 5)
        .padding(.leading, 14)
        .padding(.bottom, 58)
    }

    private var mapControls: some View {
        VStack(spacing: 10) {
            mapControlButton(systemImage: "location.fill", identifier: "map.currentLocation", label: "현재 위치로 이동") {
                recenterOnCurrentLocation()
            }
            mapControlButton(systemImage: "plus", identifier: "map.zoomIn", label: "지도 확대") {
                RailWorldCommandRouter.shared.send(.zoomIn)
            }
            mapControlButton(systemImage: "minus", identifier: "map.zoomOut", label: "지도 축소") {
                RailWorldCommandRouter.shared.send(.zoomOut)
            }
            mapControlButton(systemImage: "arrow.counterclockwise", identifier: "map.reset", label: "지도 위치 초기화") {
                RailWorldCommandRouter.shared.send(.reset)
            }
        }
        .padding(.trailing, 14)
        .padding(.bottom, 62)
    }

    /// Recentres on the user's position without changing the current zoom, so
    /// the button stays a pure "where am I" affordance.
    private func recenterOnCurrentLocation() {
        let coordinate = model.currentLocation ?? model.initialCenter
        RailWorldCommandRouter.shared.send(.focus(coordinate: coordinate, spanMeters: 3_500))
        model.recenterOnCurrentLocation()
    }

    private func mapControlButton(
        systemImage: String,
        identifier: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(HUDPalette.ink)
                .frame(width: 50, height: 50)
                .background(HUDPalette.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(HUDPalette.border, lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.12), radius: 9, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(label)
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
        if model.realTimeTrainCount > 0 { return .green }
        if model.scheduleEstimateTrainCount > 0 { return .orange }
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
                    .font(.system(size: 21, weight: .medium))
                    .foregroundStyle(HUDPalette.muted)
                TextField("역 검색", text: $model.query)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(HUDPalette.text)
                    .tint(HUDPalette.cyan)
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
            .padding(.horizontal, 18)
            .frame(height: 64)

            ForEach(model.filteredStations) { station in
                Button {
                    model.selectedStation = station
                    model.query = ""
                } label: {
                    HStack {
                        Text(station.displayName)
                            .foregroundStyle(HUDPalette.text)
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
        .background(HUDPalette.panel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(HUDPalette.border, lineWidth: 1))
        .shadow(color: .black.opacity(0.10), radius: 12, y: 5)
    }
}

private enum HUDPalette {
    static let panel = Color.white.opacity(0.96)
    static let ink = Color(red: 0.09, green: 0.10, blue: 0.13)
    static let text = Color(red: 0.12, green: 0.13, blue: 0.16)
    static let muted = Color(red: 0.45, green: 0.47, blue: 0.52)
    static let border = Color(red: 0.87, green: 0.88, blue: 0.91).opacity(0.92)
    static let cyan = Color(red: 0.40, green: 0.33, blue: 0.95)
    static let amber = Color(red: 0.94, green: 0.63, blue: 0.20)
}

/// Debug-only whole-screen capture used to compare the native HUD and the
/// embedded Unity map together on a physical device. It is inert unless the
/// process receives `-HomeDiagnosticCapture`, so it never records a normal
/// user's screen or affects map gestures.
private struct HomeMapDiagnosticSnapshotter: UIViewRepresentable {
    func makeUIView(context: Context) -> HomeMapDiagnosticProbe {
        HomeMapDiagnosticProbe()
    }

    func updateUIView(_ uiView: HomeMapDiagnosticProbe, context: Context) {}
}

private final class HomeMapDiagnosticProbe: UIView {
    private var didScheduleCapture = false

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil, !didScheduleCapture else { return }
        didScheduleCapture = true
        isUserInteractionEnabled = false
        backgroundColor = .clear
        DispatchQueue.main.asyncAfter(deadline: .now() + 11) { [weak self] in
            self?.captureWindow()
        }
    }

    private func captureWindow() {
        guard let window,
              let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return
        }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = window.screen.scale
        format.opaque = true
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let output = documents.appendingPathComponent("home-map-diagnostic-choice3-v1.png")
        try? image.pngData()?.write(to: output, options: .atomic)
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
