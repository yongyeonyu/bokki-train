import Combine
import SwiftUI
import UIKit

/// The camera framings the watch screen offers. Each preset is a real
/// coordinate plus the width of the area it should show, so the same value
/// works for both rail-world renderers.
enum RailWatchCameraPreset: String, CaseIterable, Identifiable, Sendable {
    case seoul
    case capital
    case nationwide

    var id: String { rawValue }

    var title: String {
        switch self {
        case .seoul: return "서울 도심"
        case .capital: return "수도권"
        case .nationwide: return "광역"
        }
    }

    var systemImage: String {
        switch self {
        case .seoul: return "building.2.fill"
        case .capital: return "map.fill"
        case .nationwide: return "globe.asia.australia.fill"
        }
    }

    var coordinate: CLLocationCoordinate2D {
        switch self {
        case .seoul: return CLLocationCoordinate2D(latitude: 37.5547, longitude: 126.9707)
        case .capital: return CLLocationCoordinate2D(latitude: 37.4700, longitude: 126.9500)
        case .nationwide: return CLLocationCoordinate2D(latitude: 36.8000, longitude: 127.4000)
        }
    }

    var spanMeters: CLLocationDistance {
        switch self {
        case .seoul: return 14_000
        case .capital: return 70_000
        case .nationwide: return 420_000
        }
    }
}

/// The 관전 (watch) transport.
///
/// It owns playback intent only: `RailPlaybackClock` carries the time and
/// `RailFeatureModel` carries the data, so this type has no rendering or
/// networking responsibility. The screen stays a thin HUD over the shared rail
/// world, which is what keeps an ambient mode from growing its own map stack.
@MainActor
final class RailWatchSession: ObservableObject {
    /// How often the camera re-centres while following a train. One second is
    /// enough for a marker that the renderer already interpolates smoothly, and
    /// it keeps the follow loop off the render path.
    static let followRefreshInterval: TimeInterval = 1

    @Published private(set) var rate: RailPlaybackClock.Rate = .normal
    @Published private(set) var isPlaying = true
    @Published private(set) var preset: RailWatchCameraPreset = .seoul
    @Published private(set) var followedTrainID: RailTrainID?
    @Published var keepsScreenAwake = false {
        didSet { applyIdleTimerPolicy() }
    }

    private let reduceMotion: Bool

    init(reduceMotion: Bool = UIAccessibility.isReduceMotionEnabled) {
        self.reduceMotion = reduceMotion
    }

    /// Reduce Motion users get discrete position updates rather than a smooth
    /// chase, and are never offered an accelerated transport that would make
    /// the map harder to follow.
    var availableRates: [RailPlaybackClock.Rate] {
        reduceMotion ? [.normal] : RailPlaybackClock.Rate.allCases
    }

    var isFollowing: Bool { followedTrainID != nil }

    var statusText: String {
        if !isPlaying { return "일시정지" }
        if rate == .normal { return "재생 중" }
        return "\(rate.label) 재생 중"
    }

    // MARK: - Transport

    func setRate(_ newRate: RailPlaybackClock.Rate) {
        guard availableRates.contains(newRate), newRate != rate else { return }
        rate = newRate
        applyClock()
    }

    func setPlaying(_ playing: Bool) {
        guard playing != isPlaying else { return }
        isPlaying = playing
        applyClock()
    }

    func togglePlayback() {
        setPlaying(!isPlaying)
    }

    /// Restores 1x playback and releases the idle-timer override. Called when
    /// the watch screen disappears so an ambient session cannot leak into the
    /// rest of the app.
    func end() {
        followedTrainID = nil
        keepsScreenAwake = false
        rate = .normal
        isPlaying = true
        RailPlaybackClock.shared.reset()
    }

    // MARK: - Camera

    func applyPreset(_ preset: RailWatchCameraPreset) {
        self.preset = preset
        followedTrainID = nil
        focus(preset.coordinate, spanMeters: preset.spanMeters)
    }

    func follow(_ trainID: RailTrainID) {
        followedTrainID = trainID
    }

    func stopFollowing() {
        followedTrainID = nil
    }

    /// Re-centres on the followed train. Returns the coordinate that was used
    /// so the caller can report an unfollow when the train leaves the feed.
    @discardableResult
    func updateFollow(in model: RailFeatureModel) -> CLLocationCoordinate2D? {
        guard let followedTrainID,
              let observation = model.realtimeSnapshot?.trains.first(where: { $0.train == followedTrainID }),
              let coordinate = model.routeSnappedCoordinate(for: observation) else {
            return nil
        }
        // Following a specific train must keep it on screen, so the camera
        // adopts a closer framing than the ambient presets.
        focus(coordinate, spanMeters: min(preset.spanMeters, 9_000))
        return coordinate
    }

    func followedTrainSummary(in model: RailFeatureModel) -> String? {
        guard let followedTrainID,
              let observation = model.realtimeSnapshot?.trains.first(where: { $0.train == followedTrainID }) else {
            return nil
        }
        let destination = observation.position.nextStationID
            .flatMap { model.timetableStation(for: $0)?.displayName }
        let directionText = switch observation.direction {
        case .up: "상행"
        case .down: "하행"
        case .clockwise: "내선"
        case .counterclockwise: "외선"
        case .unknown: "방향 미상"
        }
        return [observation.lineID, directionText, destination.map { "다음 \($0)" }]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    // MARK: - Internals

    private func focus(_ coordinate: CLLocationCoordinate2D, spanMeters: CLLocationDistance) {
        RailWorldCommandRouter.shared.send(
            .focus(coordinate: coordinate, spanMeters: spanMeters)
        )
    }

    private func applyClock() {
        RailPlaybackClock.shared.set(rate: rate, paused: !isPlaying)
    }

    private func applyIdleTimerPolicy() {
        UIApplication.shared.isIdleTimerDisabled = keepsScreenAwake
    }
}
