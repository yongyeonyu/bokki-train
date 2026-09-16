import XCTest
@testable import TaptionTrain

/// Covers the watch-mode transport. The clock is the single time source for
/// timetable projection, so its pause and rate behaviour has to be exact.
final class RailPlaybackClockTests: XCTestCase {
    func testFreshClockRunsAtWallClockRate() {
        let clock = RailPlaybackClock()
        let before = clock.now()
        Thread.sleep(forTimeInterval: 0.2)
        let after = clock.now()

        XCTAssertGreaterThan(after, before)
        // At 1x the service clock must not outrun real elapsed time.
        XCTAssertLessThan(after.timeIntervalSince(before), 1.0)
        XCTAssertEqual(clock.currentRate, .normal)
        XCTAssertFalse(clock.isPaused)
    }

    func testPausedClockDoesNotAdvance() {
        let clock = RailPlaybackClock()
        clock.set(rate: .normal, paused: true)

        let frozen = clock.now()
        Thread.sleep(forTimeInterval: 0.25)

        XCTAssertTrue(clock.isPaused)
        XCTAssertEqual(clock.now(), frozen)
    }

    func testRateChangeDoesNotJumpTheCurrentInstant() {
        let clock = RailPlaybackClock()
        let before = clock.now()
        clock.set(rate: .quad, paused: false)

        // Re-anchoring means the instant immediately after a speed change is
        // the same one the caller was already showing.
        XCTAssertLessThan(abs(clock.now().timeIntervalSince(before)), 0.2)
        XCTAssertEqual(clock.currentRate, .quad)
    }

    func testHighSpeedAdvancesFasterThanWallClock() {
        let clock = RailPlaybackClock()
        clock.set(rate: .quad, paused: false)

        let before = clock.now()
        Thread.sleep(forTimeInterval: 0.25)
        let elapsed = clock.now().timeIntervalSince(before)

        // 4x over ~0.25s is ~1.0s. The bound is wide because the simulator
        // clock is not a real-time system.
        XCTAssertGreaterThan(elapsed, 0.4)
    }

    func testResetRestoresNormalPlayback() {
        let clock = RailPlaybackClock()
        clock.set(rate: .half, paused: true)
        clock.reset()

        XCTAssertEqual(clock.currentRate, .normal)
        XCTAssertFalse(clock.isPaused)

        let before = clock.now()
        Thread.sleep(forTimeInterval: 0.15)
        XCTAssertGreaterThan(clock.now(), before)
    }

    func testRateLabelsAreStable() {
        XCTAssertEqual(RailPlaybackClock.Rate.half.label, "0.5x")
        XCTAssertEqual(RailPlaybackClock.Rate.normal.label, "1x")
        XCTAssertEqual(RailPlaybackClock.Rate.double.label, "2x")
        XCTAssertEqual(RailPlaybackClock.Rate.quad.label, "4x")
        XCTAssertTrue(RailPlaybackClock.Rate.quad.isHighSpeed)
        XCTAssertFalse(RailPlaybackClock.Rate.double.isHighSpeed)
    }
}

@MainActor
final class RailWatchSessionTests: XCTestCase {
    override func tearDown() {
        RailPlaybackClock.shared.reset()
        UIApplication.shared.isIdleTimerDisabled = false
        super.tearDown()
    }

    func testTogglePlaybackPausesTheSharedClock() {
        let session = RailWatchSession(reduceMotion: false)

        session.setPlaying(false)
        XCTAssertTrue(RailPlaybackClock.shared.isPaused)

        session.setPlaying(true)
        XCTAssertFalse(RailPlaybackClock.shared.isPaused)
    }

    func testSetRateDrivesTheSharedClock() {
        let session = RailWatchSession(reduceMotion: false)
        session.setRate(.double)
        XCTAssertEqual(RailPlaybackClock.shared.currentRate, .double)
    }

    func testReduceMotionOnlyOffersNormalSpeed() {
        let session = RailWatchSession(reduceMotion: true)
        XCTAssertEqual(session.availableRates, [.normal])

        // A rate outside the offered set must be rejected rather than applied.
        session.setRate(.quad)
        XCTAssertEqual(session.rate, .normal)
    }

    func testEndReleasesTransportAndIdleTimer() {
        let session = RailWatchSession(reduceMotion: false)
        session.keepsScreenAwake = true
        session.setRate(.quad)
        session.setPlaying(false)

        session.end()

        XCTAssertFalse(session.isFollowing)
        XCTAssertFalse(session.keepsScreenAwake)
        XCTAssertEqual(session.rate, .normal)
        XCTAssertTrue(session.isPlaying)
        XCTAssertFalse(RailPlaybackClock.shared.isPaused)
        XCTAssertEqual(RailPlaybackClock.shared.currentRate, .normal)
        XCTAssertFalse(UIApplication.shared.isIdleTimerDisabled)
    }

    func testStatusTextReflectsTransport() {
        let session = RailWatchSession(reduceMotion: false)
        XCTAssertEqual(session.statusText, "재생 중")

        session.setRate(.half)
        XCTAssertEqual(session.statusText, "0.5x 재생 중")

        session.setPlaying(false)
        XCTAssertEqual(session.statusText, "일시정지")
    }

    func testCameraPresetsCoverDistinctFramings() {
        let spans = RailWatchCameraPreset.allCases.map(\.spanMeters)
        XCTAssertEqual(spans.count, 3)
        XCTAssertEqual(Set(spans).count, 3)
        XCTAssertTrue(zip(spans, spans.dropFirst()).allSatisfy { $0 < $1 })
    }
}

@MainActor
final class RailWorldCommandRouterTests: XCTestCase {
    private final class SpyTarget: RailWorldMapCommandTarget {
        private(set) var received: [RailWorldMapCommand] = []
        func handle(_ command: RailWorldMapCommand) {
            received.append(command)
        }
    }

    override func tearDown() {
        // Registering and unregistering a throwaway target clears both the
        // single-owner slot and any pending command, so one test cannot leak
        // state into the next.
        let cleanup = SpyTarget()
        RailWorldCommandRouter.shared.register(cleanup)
        RailWorldCommandRouter.shared.unregister(cleanup)
        super.tearDown()
    }

    func testCommandsReachTheRegisteredSurface() {
        let target = SpyTarget()
        RailWorldCommandRouter.shared.register(target)

        RailWorldCommandRouter.shared.send(.zoomIn)
        RailWorldCommandRouter.shared.send(.reset)

        XCTAssertEqual(target.received, [.zoomIn, .reset])
        RailWorldCommandRouter.shared.unregister(target)
    }

    /// SwiftUI calls `onAppear` before the representable's `didMoveToWindow`, so
    /// the watch screen's initial camera preset is sent while no surface is
    /// mounted. It must still arrive, otherwise the screen opens at whatever
    /// framing the previous screen left behind.
    func testCommandSentBeforeTheSurfaceMountsArrivesOnRegister() {
        RailWorldCommandRouter.shared.send(.zoomIn)

        let target = SpyTarget()
        RailWorldCommandRouter.shared.register(target)

        XCTAssertEqual(target.received, [.zoomIn])
        RailWorldCommandRouter.shared.unregister(target)
    }

    func testOnlyTheMostRecentPendingCommandArrives() {
        RailWorldCommandRouter.shared.send(.zoomIn)
        RailWorldCommandRouter.shared.send(.reset)

        let target = SpyTarget()
        RailWorldCommandRouter.shared.register(target)

        XCTAssertEqual(target.received, [.reset])
        RailWorldCommandRouter.shared.unregister(target)
    }

    func testCancellingAPendingCommandKeepsItFromTheNextSurface() {
        RailWorldCommandRouter.shared.send(.zoomIn)
        RailWorldCommandRouter.shared.cancelPendingCommand()

        let target = SpyTarget()
        RailWorldCommandRouter.shared.register(target)

        XCTAssertTrue(target.received.isEmpty)
        RailWorldCommandRouter.shared.unregister(target)
    }

    func testPendingCommandIsConsumedOnce() {
        RailWorldCommandRouter.shared.send(.zoomIn)

        let first = SpyTarget()
        RailWorldCommandRouter.shared.register(first)
        RailWorldCommandRouter.shared.unregister(first)

        let second = SpyTarget()
        RailWorldCommandRouter.shared.register(second)

        XCTAssertEqual(first.received, [.zoomIn])
        XCTAssertTrue(second.received.isEmpty)
        RailWorldCommandRouter.shared.unregister(second)
    }

    func testUnregisteredSurfaceStopsReceiving() {
        let target = SpyTarget()
        RailWorldCommandRouter.shared.register(target)
        RailWorldCommandRouter.shared.unregister(target)

        RailWorldCommandRouter.shared.send(.zoomOut)

        XCTAssertTrue(target.received.isEmpty)
        XCTAssertFalse(RailWorldCommandRouter.shared.isSurfaceMounted)
    }

    /// The watch screen re-sends its camera preset whenever a surface attaches,
    /// so the generation must advance on every mount — including a remount of
    /// the same surface — or the preset would only ever be applied once.
    func testMountGenerationAdvancesOnEveryAttach() {
        let before = RailWorldCommandRouter.shared.mountGeneration

        let first = SpyTarget()
        RailWorldCommandRouter.shared.register(first)
        XCTAssertEqual(RailWorldCommandRouter.shared.mountGeneration, before &+ 1)

        RailWorldCommandRouter.shared.unregister(first)

        let second = SpyTarget()
        RailWorldCommandRouter.shared.register(second)
        XCTAssertEqual(RailWorldCommandRouter.shared.mountGeneration, before &+ 2)

        RailWorldCommandRouter.shared.unregister(second)
    }

    /// Unregistering a surface that is not the current one must not disturb the
    /// mounted surface or the generation counter: during a tab change the
    /// outgoing surface can be torn down after the incoming one has attached.
    func testStaleUnregisterLeavesTheCurrentSurfaceMounted() {
        let incoming = SpyTarget()
        RailWorldCommandRouter.shared.register(incoming)
        let afterMount = RailWorldCommandRouter.shared.mountGeneration

        let outgoing = SpyTarget()
        RailWorldCommandRouter.shared.unregister(outgoing)

        XCTAssertTrue(RailWorldCommandRouter.shared.isSurfaceMounted)
        XCTAssertEqual(RailWorldCommandRouter.shared.mountGeneration, afterMount)

        RailWorldCommandRouter.shared.send(.zoomIn)
        XCTAssertEqual(incoming.received, [.zoomIn])

        RailWorldCommandRouter.shared.unregister(incoming)
    }

    func testFocusCommandsCompareByCoordinateAndSpan() {
        let a = RailWorldMapCommand.focus(
            coordinate: CLLocationCoordinate2D(latitude: 37.5, longitude: 127.0),
            spanMeters: 1_000
        )
        let same = RailWorldMapCommand.focus(
            coordinate: CLLocationCoordinate2D(latitude: 37.5, longitude: 127.0),
            spanMeters: 1_000
        )
        let differentSpan = RailWorldMapCommand.focus(
            coordinate: CLLocationCoordinate2D(latitude: 37.5, longitude: 127.0),
            spanMeters: 2_000
        )

        XCTAssertEqual(a, same)
        XCTAssertNotEqual(a, differentSpan)
        XCTAssertNotEqual(a, .zoomIn)
    }

    func testOnlyOneSurfaceOwnsTheCommands() {
        let first = SpyTarget()
        let second = SpyTarget()
        RailWorldCommandRouter.shared.register(first)
        RailWorldCommandRouter.shared.register(second)

        RailWorldCommandRouter.shared.send(.zoomIn)

        XCTAssertTrue(first.received.isEmpty)
        XCTAssertEqual(second.received, [.zoomIn])

        // The stale surface must not be able to clear the newer registration.
        RailWorldCommandRouter.shared.unregister(first)
        XCTAssertTrue(RailWorldCommandRouter.shared.isSurfaceMounted)

        RailWorldCommandRouter.shared.unregister(second)
        XCTAssertFalse(RailWorldCommandRouter.shared.isSurfaceMounted)
    }
}
