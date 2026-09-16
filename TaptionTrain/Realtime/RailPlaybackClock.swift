import Foundation

/// The single service clock used by timetable projection, realtime freshness
/// and the watch-mode transport.
///
/// Normal browsing runs at 1x on the wall clock, which is exactly what
/// `RailTimetableSimulationClock.now()` returns. The watch screen can slow,
/// speed up or freeze that clock, and every consumer — the estimator, the
/// freshness policy, the schedule sheet countdown and the renderer payload —
/// observes the same instant. Nothing downstream needs a "playback" flag.
///
/// The clock is lock-protected rather than main-actor bound because timetable
/// compilation runs on a background queue and must read the same instant the
/// UI is showing.
final class RailPlaybackClock: @unchecked Sendable {
    /// The transports offered by the watch screen. `0.5x` is the slow,
    /// ambient setting; `4x` is a quick overview of a whole line's rhythm.
    enum Rate: Double, CaseIterable, Identifiable, Sendable {
        case half = 0.5
        case normal = 1
        case double = 2
        case quad = 4

        var id: Double { rawValue }

        var label: String {
            self == .normal ? "1x" : "\(rawValue.formatted(.number.precision(.fractionLength(0...1))))x"
        }

        /// Speeds beyond 2x make per-frame marker motion ambiguous on a
        /// phone-sized map, so they are offered but flagged for the caller.
        var isHighSpeed: Bool { rawValue > 2 }
    }

    static let shared = RailPlaybackClock()

    private let lock = NSLock()
    private var anchorWallClock: Date
    private var anchorServiceTime: Date
    private var rate: Rate = .normal
    private var isFrozen = false

    init() {
        let start = RailTimetableSimulationClock.now()
        anchorWallClock = start
        anchorServiceTime = start
    }

    /// The current service instant. Callers must treat this as the only
    /// authority for "now" so a paused watch session also pauses freshness
    /// transitions and countdowns.
    func now() -> Date {
        lock.lock()
        defer { lock.unlock() }
        return serviceTimeLocked(at: RailTimetableSimulationClock.now())
    }

    var currentRate: Rate {
        lock.lock()
        defer { lock.unlock() }
        return rate
    }

    var isPaused: Bool {
        lock.lock()
        defer { lock.unlock() }
        return isFrozen
    }

    /// Changes the transport without moving the current instant. Re-anchoring
    /// is what keeps a rate change from jumping every marker on screen.
    func set(rate newRate: Rate, paused: Bool) {
        lock.lock()
        defer { lock.unlock() }
        let wallClock = RailTimetableSimulationClock.now()
        anchorServiceTime = serviceTimeLocked(at: wallClock)
        anchorWallClock = wallClock
        rate = newRate
        isFrozen = paused
    }

    /// Restores 1x playback. Called when the watch screen goes away so a
    /// paused or accelerated session cannot leak into the home map.
    func reset() {
        set(rate: .normal, paused: false)
    }

    private func serviceTimeLocked(at wallClock: Date) -> Date {
        guard !isFrozen else { return anchorServiceTime }
        let elapsed = wallClock.timeIntervalSince(anchorWallClock)
        guard elapsed.isFinite, elapsed > 0 else { return anchorServiceTime }
        return anchorServiceTime.addingTimeInterval(elapsed * rate.rawValue)
    }
}
