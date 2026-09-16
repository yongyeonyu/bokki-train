import SwiftUI

/// 관전 (watch) mode.
///
/// The screen deliberately shows very little: the rail world, a transport, and
/// the smallest possible status badge. Any data problem is reported in that
/// badge instead of covering the map, which is what the concept calls for.
struct RailWatchView: View {
    @ObservedObject var model: RailFeatureModel
    @StateObject private var session = RailWatchSession()
    /// Observed only so the camera preset can be re-sent when this screen's own
    /// surface attaches; see the `mountGeneration` documentation.
    @ObservedObject private var router = RailWorldCommandRouter.shared
    @State private var isLineFilterPresented = false
    @State private var isTrainPickerPresented = false

    var body: some View {
        ZStack(alignment: .top) {
            RailWorldMapView(model: model) { _ in }
                .accessibilityIdentifier("watch.railMap")
                .ignoresSafeArea(edges: .horizontal)

            topBar
                .frame(maxWidth: .infinity, alignment: .top)
                .zIndex(1)

            VStack(spacing: 8) {
                Spacer(minLength: 0)
                if session.isFollowing {
                    followChip
                }
                transportBar
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
            .zIndex(1)
        }
        .onAppear {
            session.applyPreset(session.preset)
        }
        .onChange(of: router.mountGeneration) { _, _ in
            // A surface just attached. If it is this screen's, the preset is
            // applied for real; if it belongs to the screen being torn down,
            // re-sending is harmless because the outgoing map is going away.
            // Either way the watch camera ends up framed as the preset asks,
            // regardless of which tab's surface attached first.
            session.applyPreset(session.preset)
        }
        .onDisappear {
            session.end()
            // Leaving before the surface attached would otherwise leave this
            // screen's camera preset queued for the next screen's map.
            RailWorldCommandRouter.shared.cancelPendingCommand()
        }
        .task {
            // Re-centres the camera while a train is being followed. Tied to
            // the view's lifetime, so leaving the tab stops the loop.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(RailWatchSession.followRefreshInterval))
                guard !Task.isCancelled, session.isFollowing else { continue }
                if session.updateFollow(in: model) == nil {
                    // The followed train left the feed; release the camera
                    // rather than pinning it to a stale position.
                    session.stopFollowing()
                }
            }
        }
        .sheet(isPresented: $isLineFilterPresented) {
            lineFilterSheet
        }
        .sheet(isPresented: $isTrainPickerPresented) {
            trainPickerSheet
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 8) {
            statusBadge

            Spacer(minLength: 6)

            controlChip(
                systemImage: model.isFilteringTrains
                    ? "line.3.horizontal.decrease.circle.fill"
                    : "line.3.horizontal.decrease.circle",
                title: model.isFilteringTrains ? "노선 \(model.watchedLineIDs.count)개" : "노선",
                identifier: "watch.lineFilter"
            ) {
                isLineFilterPresented = true
            }

            controlChip(
                systemImage: "tram.fill",
                title: "열차",
                identifier: "watch.trainPicker"
            ) {
                isTrainPickerPresented = true
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    /// A small badge instead of a blocking overlay: a data problem must never
    /// interrupt the ambient view.
    private var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(statusColor)
                .frame(width: 7, height: 7)
            VStack(alignment: .leading, spacing: 0) {
                Text("관전")
                    .font(.caption2.weight(.black))
                    .tracking(1.1)
                    .foregroundStyle(WatchPalette.text)
                Text(model.realtimeStatusText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(WatchPalette.muted)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(WatchPalette.panel, in: Capsule())
        .overlay(Capsule().stroke(WatchPalette.border, lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("watch.statusBadge")
        .accessibilityLabel("관전 상태")
        .accessibilityValue("\(session.statusText). \(model.realtimeStatusText)")
    }

    private func controlChip(
        systemImage: String,
        title: String,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .bold))
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(WatchPalette.text)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(WatchPalette.panel, in: Capsule())
            .overlay(Capsule().stroke(WatchPalette.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(title)
    }

    // MARK: - Transport

    private var transportBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    session.togglePlayback()
                } label: {
                    Image(systemName: session.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(WatchPalette.text)
                        .frame(width: 46, height: 46)
                        .background(WatchPalette.panel, in: Circle())
                        .overlay(Circle().stroke(WatchPalette.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("watch.playPause")
                .accessibilityLabel(session.isPlaying ? "일시정지" : "재생")

                speedSelector

                Spacer(minLength: 0)

                Button {
                    session.keepsScreenAwake.toggle()
                } label: {
                    Image(systemName: session.keepsScreenAwake ? "lock.open.fill" : "lock.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(session.keepsScreenAwake ? WatchPalette.cyan : WatchPalette.muted)
                        .frame(width: 40, height: 40)
                        .background(WatchPalette.panel, in: Circle())
                        .overlay(Circle().stroke(WatchPalette.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("watch.keepAwake")
                .accessibilityLabel("화면 잠금 방지")
                .accessibilityValue(session.keepsScreenAwake ? "켜짐" : "꺼짐")
            }

            presetSelector
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(WatchPalette.panel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(WatchPalette.border, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.12), radius: 12, y: 5)
    }

    private var speedSelector: some View {
        HStack(spacing: 4) {
            ForEach(session.availableRates) { rate in
                Button {
                    session.setRate(rate)
                } label: {
                    Text(rate.label)
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(session.rate == rate ? .white : WatchPalette.text)
                        .frame(minWidth: 38, minHeight: 32)
                        .background(
                            session.rate == rate ? WatchPalette.cyan : Color.clear,
                            in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("watch.rate.\(rate.label)")
                .accessibilityLabel("재생 속도 \(rate.label)")
                .accessibilityAddTraits(session.rate == rate ? .isSelected : [])
            }
        }
        .padding(3)
        .background(WatchPalette.track, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("재생 속도")
    }

    private var presetSelector: some View {
        HStack(spacing: 6) {
            ForEach(RailWatchCameraPreset.allCases) { preset in
                Button {
                    session.applyPreset(preset)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: preset.systemImage)
                            .font(.system(size: 11, weight: .semibold))
                        Text(preset.title)
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(session.preset == preset ? WatchPalette.cyan : WatchPalette.muted)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(
                        session.preset == preset ? WatchPalette.cyan.opacity(0.14) : Color.clear,
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("watch.preset.\(preset.rawValue)")
                .accessibilityLabel("카메라 \(preset.title)")
                .accessibilityAddTraits(session.preset == preset ? .isSelected : [])
            }
            Spacer(minLength: 0)
        }
    }

    private var followChip: some View {
        HStack(spacing: 8) {
            Image(systemName: "video.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(WatchPalette.cyan)
            VStack(alignment: .leading, spacing: 1) {
                Text("따라가는 중")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(WatchPalette.text)
                Text(session.followedTrainSummary(in: model) ?? "열차 정보 확인 중")
                    .font(.caption2)
                    .foregroundStyle(WatchPalette.muted)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Button("해제") { session.stopFollowing() }
                .font(.caption2.weight(.bold))
                .buttonStyle(.plain)
                .foregroundStyle(WatchPalette.cyan)
                .accessibilityIdentifier("watch.unfollow")
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
        .background(WatchPalette.panel, in: Capsule())
        .overlay(Capsule().stroke(WatchPalette.border, lineWidth: 1))
        .frame(maxWidth: 320)
    }

    // MARK: - Sheets

    private var lineFilterSheet: some View {
        NavigationStack {
            List {
                Section {
                    Button("모든 노선 표시") {
                        model.clearWatchedLines()
                    }
                    .disabled(!model.isFilteringTrains)
                } footer: {
                    Text("선택한 노선의 열차만 지도에 표시합니다. 아무것도 고르지 않으면 모든 노선을 보여 줍니다.")
                }

                Section("운행 중인 노선") {
                    let lines = model.linesWithActiveTrains
                    if lines.isEmpty {
                        Text("현재 표시할 열차가 없습니다.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(lines) { line in
                            Button {
                                toggleLine(line.id)
                            } label: {
                                HStack(spacing: 10) {
                                    Circle()
                                        .fill(Color(uiColor: model.lineColor(line.id)))
                                        .frame(width: 10, height: 10)
                                    Text(line.title)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text("\(trainCount(for: line.id))대")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                    Image(systemName: model.watchedLineIDs.contains(line.id)
                                        ? "checkmark.circle.fill"
                                        : "circle")
                                        .foregroundStyle(model.watchedLineIDs.contains(line.id) ? WatchPalette.cyan : .secondary)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("watch.line.\(line.id)")
                        }
                    }
                }
            }
            .navigationTitle("노선 선택")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { isLineFilterPresented = false }
                }
            }
        }
    }

    private var trainPickerSheet: some View {
        NavigationStack {
            List {
                let trains = model.visibleTrainObservations
                if trains.isEmpty {
                    Text("따라갈 열차가 없습니다. 노선 필터를 확인해 주세요.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(trains, id: \.train) { observation in
                        Button {
                            session.follow(observation.train)
                            _ = session.updateFollow(in: model)
                            isTrainPickerPresented = false
                        } label: {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(Color(uiColor: model.lineColor(observation.lineID)))
                                    .frame(width: 10, height: 10)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(observation.lineID) · \(observation.trainID)")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(statusText(for: observation))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if session.followedTrainID == observation.train {
                                    Image(systemName: "video.fill")
                                        .foregroundStyle(WatchPalette.cyan)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("watch.train.\(observation.train.stableValue)")
                    }
                }
            }
            .navigationTitle("따라갈 열차")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { isTrainPickerPresented = false }
                }
            }
        }
    }

    private func toggleLine(_ lineID: String) {
        var selection = model.watchedLineIDs
        if selection.contains(lineID) {
            selection.remove(lineID)
        } else {
            selection.insert(lineID)
        }
        model.setWatchedLineIDs(selection)
    }

    private func trainCount(for lineID: String) -> Int {
        (model.realtimeSnapshot?.trains ?? []).filter { $0.lineID == lineID }.count
    }

    private func statusText(for observation: RailTrainObservation) -> String {
        let status = switch observation.status {
        case .realTime: "실시간"
        case .scheduleEstimate: "시간표 운행"
        case .stale: "마지막 확인"
        case .unavailable: "정보 없음"
        }
        let direction = switch observation.direction {
        case .up: "상행"
        case .down: "하행"
        case .clockwise: "내선"
        case .counterclockwise: "외선"
        case .unknown: "방향 미상"
        }
        return "\(status) · \(direction)"
    }

    private var statusColor: Color {
        if model.realTimeTrainCount > 0 { return .green }
        if model.scheduleEstimateTrainCount > 0 { return .orange }
        switch model.realtimeFeedState {
        case .live: return .green
        case .connecting, .stale: return .orange
        case .unavailable, .notConfigured: return .secondary
        }
    }
}

private enum WatchPalette {
    static let panel = Color.white.opacity(0.96)
    static let track = Color(red: 0.92, green: 0.93, blue: 0.95)
    static let text = Color(red: 0.12, green: 0.13, blue: 0.16)
    static let muted = Color(red: 0.45, green: 0.47, blue: 0.52)
    static let border = Color(red: 0.87, green: 0.88, blue: 0.91).opacity(0.92)
    static let cyan = Color(red: 0.40, green: 0.33, blue: 0.95)
}
