import XCTest

/// UI coverage for the app shell.
///
/// The rail world is hosted by whichever renderer the build linked — SceneKit
/// for a checkout without a Unity export, Unity once one is present — so every
/// assertion here targets identifiers both surfaces publish.
final class TaptionTrainUITests: XCTestCase {
    /// The simulator in CI is slow enough that a cold launch plus first render
    /// can exceed five seconds, which made these tests flaky rather than
    /// failing on a real defect. Every post-launch wait uses this.
    private let uiTimeout: TimeInterval = 15

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments.append("-UITestDisableAds")
        app.launchArguments.append("-UITestDisableLocation")
        app.launchArguments.append("-UITestHoldSplash")
        app.launchArguments.append("-UITestResetTourData")
    }

    func testLaunchShellShowsMapBannerAndFourTabs() {
        app.launch()

        XCTAssertTrue(
            app.descendants(matching: .any)["launch.trainLogo"]
                .waitForExistence(timeout: uiTimeout)
        )
        XCTAssertTrue(
            app.descendants(matching: .any)["home.railMap"].waitForExistence(timeout: uiTimeout)
        )
        XCTAssertTrue(app.descendants(matching: .any)["top.admobBanner"].exists)
        XCTAssertTrue(app.staticTexts["수도권 전체"].waitForExistence(timeout: uiTimeout))

        for tab in ["home", "route", "watch", "tour"] {
            XCTAssertTrue(app.buttons["bottomTab.\(tab)"].exists, "missing tab \(tab)")
        }
    }

    func testMapRespondsToDragPinchAndZoomControls() {
        app.launch()

        let map = app.descendants(matching: .any)["home.railMap"]
        XCTAssertTrue(map.waitForExistence(timeout: uiTimeout))

        let initialValue = map.value as? String
        XCTAssertNotNil(initialValue)

        let valueAfterPan = dragUntilValueChanges(map, from: initialValue)
        XCTAssertNotNil(valueAfterPan, "dragging did not move the map")

        map.pinch(withScale: 2.0, velocity: 1.0)
        let valueAfterPinch = waitForValueChange(of: map, from: valueAfterPan)
        XCTAssertNotNil(valueAfterPinch, "pinching did not change the zoom")

        let zoomIn = app.buttons["map.zoomIn"]
        XCTAssertTrue(zoomIn.waitForExistence(timeout: uiTimeout))
        zoomIn.tap()
        XCTAssertNotNil(
            waitForValueChange(of: map, from: valueAfterPinch),
            "the zoom-in control did not change the map"
        )

        XCTAssertTrue(app.buttons["map.zoomOut"].exists)
        XCTAssertTrue(app.buttons["map.reset"].exists)
    }

    func testStationSearchOpensScheduleSheet() {
        app.launch()

        let search = app.textFields["home.stationSearch"]
        XCTAssertTrue(search.waitForExistence(timeout: uiTimeout))
        search.tap()
        search.typeText("강남")

        let result = app.buttons["home.searchResult.2호선|강남"]
        XCTAssertTrue(result.waitForExistence(timeout: uiTimeout))
        result.tap()

        XCTAssertTrue(app.buttons["schedule.originButton"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.buttons["schedule.destinationButton"].exists)
        app.buttons["schedule.originButton"].tap()

        // Choosing an origin switches the shell to the route tab.
        XCTAssertTrue(app.buttons["route.originButton"].waitForExistence(timeout: uiTimeout))
    }

    func testWatchTabExposesTransportControls() {
        app.launch()
        XCTAssertTrue(app.buttons["bottomTab.watch"].waitForExistence(timeout: uiTimeout))
        app.buttons["bottomTab.watch"].tap()

        XCTAssertTrue(app.buttons["watch.playPause"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.buttons["watch.keepAwake"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["watch.statusBadge"].exists)
        XCTAssertTrue(app.buttons["watch.rate.1x"].exists)

        // Pausing must be reflected in the control's label.
        let playPause = app.buttons["watch.playPause"]
        XCTAssertEqual(playPause.label, "일시정지")
        playPause.tap()
        XCTAssertEqual(playPause.label, "재생")

        app.buttons["watch.lineFilter"].tap()
        XCTAssertTrue(app.buttons["모든 노선 표시"].waitForExistence(timeout: uiTimeout))
        app.buttons["완료"].tap()
    }

    func testTourTabListsThemesAndStations() {
        app.launch()
        XCTAssertTrue(app.buttons["bottomTab.tour"].waitForExistence(timeout: uiTimeout))
        app.buttons["bottomTab.tour"].tap()

        XCTAssertTrue(app.buttons["tour.theme.hubs"].waitForExistence(timeout: uiTimeout))
        app.buttons["tour.theme.hubs"].tap()

        let firstStation = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "tour.station.")
        ).firstMatch
        XCTAssertTrue(firstStation.waitForExistence(timeout: uiTimeout))
        firstStation.tap()

        let checkIn = app.buttons["tour.checkIn"]
        XCTAssertTrue(checkIn.waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(checkIn.label.contains("기록하기"))
        checkIn.tap()
        // The row reports the new state, which is the user-visible effect.
        XCTAssertTrue(app.buttons["tour.checkIn"].label.contains("지우기"))

        // "내 코스에 추가" is the last section of the list, so it is not in the
        // accessibility tree until it has been scrolled into view.
        XCTAssertTrue(
            scrollUntilVisible(app.buttons["tour.addToCourse"]),
            "the course action was never reachable"
        )

        // The check-in must survive into the courses screen, which is the only
        // place the stored record is read back.
        app.buttons["완료"].tap()
        XCTAssertTrue(app.buttons["tour.coursesButton"].waitForExistence(timeout: uiTimeout))
        app.buttons["tour.coursesButton"].tap()
        XCTAssertTrue(app.staticTexts["방문 기록"].waitForExistence(timeout: uiTimeout))
        XCTAssertFalse(app.staticTexts["방문 기록이 없습니다."].exists)
    }

    func testRouteTabShowsGuidanceWithoutEndpoints() {
        app.launch()
        XCTAssertTrue(app.buttons["bottomTab.route"].waitForExistence(timeout: uiTimeout))
        app.buttons["bottomTab.route"].tap()

        XCTAssertTrue(app.buttons["route.originButton"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.buttons["route.destinationButton"].exists)
        XCTAssertTrue(app.staticTexts["역 팝업의 출발·도착 버튼으로 경로를 시작하세요."].exists)
    }

    /// The camera presets are the only HUD control whose effect is visible
    /// solely in the 3D surface, so this is the one place the HUD-to-surface
    /// command channel is exercised end to end.
    ///
    /// It is also the regression test for the preset being sent before the
    /// surface attached: `onAppear` runs ahead of the representable's
    /// `didMoveToWindow`, and the command used to be dropped, leaving the watch
    /// map framed like the home map. Switching presets twice would still pass
    /// in that world only if the map reacted at all, so the assertion is that
    /// the camera actually moves — and by roughly the ratio of the two spans.
    func testWatchCameraPresetsDriveTheMap() {
        app.launch()
        XCTAssertTrue(app.buttons["bottomTab.watch"].waitForExistence(timeout: uiTimeout))
        app.buttons["bottomTab.watch"].tap()

        let map = app.descendants(matching: .any)["watch.railMap"]
        XCTAssertTrue(map.waitForExistence(timeout: uiTimeout))

        let wide = app.buttons["watch.preset.nationwide"]
        XCTAssertTrue(wide.waitForExistence(timeout: uiTimeout))
        let before = Self.zoomRatio(fromMapValue: map.value as? String)
        wide.tap()

        guard let wideZoom = waitForZoomChange(of: map, from: before) else {
            return XCTFail("the 광역 preset never reached the map")
        }

        app.buttons["watch.preset.seoul"].tap()
        guard let seoulZoom = waitForZoomChange(of: map, from: wideZoom) else {
            return XCTFail("the 서울 도심 preset never reached the map")
        }

        // 서울 도심 spans 14km against 광역's 420km, so the camera has to end up
        // far closer. A loose factor keeps this from asserting on exact framing
        // while still failing if the preset was ignored.
        XCTAssertGreaterThan(
            seoulZoom,
            wideZoom * 3,
            "서울 도심 (\(seoulZoom)x) should be much closer than 광역 (\(wideZoom)x)"
        )
    }

    /// Reads the zoom factor out of the map's published viewport value.
    ///
    /// Both surfaces report one, but with different wording — SceneKit writes
    /// "3D 확대 1.0배, …" and Unity mirrors "확대 1.00, …" — so the number is
    /// taken from the first run of digits and dots after "확대" rather than
    /// matched against either format.
    private static func zoomRatio(fromMapValue value: String?) -> Double? {
        guard let value, let marker = value.range(of: "확대") else { return nil }
        let digits = value[marker.upperBound...]
            .drop { !$0.isNumber && $0 != "." }
            .prefix { $0.isNumber || $0 == "." }
        return Double(digits)
    }

    /// Waits for the reported zoom to differ, rather than for any change to the
    /// value: the same string also carries live train counts, which move on
    /// their own and would otherwise satisfy the wait without the camera having
    /// budged.
    private func waitForZoomChange(
        of map: XCUIElement,
        from previous: Double?,
        timeout: TimeInterval? = nil
    ) -> Double? {
        let predicate = NSPredicate { evaluated, _ in
            guard let element = evaluated as? XCUIElement,
                  let zoom = TaptionTrainUITests.zoomRatio(fromMapValue: element.value as? String)
            else { return false }
            return zoom != previous
        }
        let expectation = expectation(for: predicate, evaluatedWith: map)
        guard XCTWaiter().wait(for: [expectation], timeout: timeout ?? uiTimeout) == .completed
        else { return nil }
        return Self.zoomRatio(fromMapValue: map.value as? String)
    }

    /// Swipes up until the element is realised. A `List` only builds the rows
    /// near the viewport, so an off-screen row does not exist yet.
    private func scrollUntilVisible(_ element: XCUIElement, maxSwipes: Int = 8) -> Bool {
        for _ in 0..<maxSwipes {
            if element.exists { return true }
            app.swipeUp()
        }
        return element.exists
    }

    /// Drags the map until its reported viewport actually changes.
    ///
    /// A single synthesized drag is occasionally swallowed by the simulator —
    /// the gesture is delivered but the map never pans — which is a harness
    /// limitation rather than an app defect. Retrying with alternating
    /// directions keeps the coverage without failing on one bad event.
    private func dragUntilValueChanges(
        _ map: XCUIElement,
        from previousValue: String?,
        attempts: Int = 4
    ) -> String? {
        let gestures: [(dx: CGFloat, dy: CGFloat, tx: CGFloat, ty: CGFloat)] = [
            (0.70, 0.55, 0.40, 0.55),
            (0.40, 0.55, 0.70, 0.55),
            (0.50, 0.40, 0.50, 0.62),
            (0.50, 0.62, 0.50, 0.40)
        ]
        for index in 0..<attempts {
            let gesture = gestures[index % gestures.count]
            map.coordinate(withNormalizedOffset: CGVector(dx: gesture.dx, dy: gesture.dy))
                .press(
                    forDuration: 0.1,
                    thenDragTo: map.coordinate(
                        withNormalizedOffset: CGVector(dx: gesture.tx, dy: gesture.ty)
                    )
                )
            if let value = waitForValueChange(of: map, from: previousValue, timeout: 6) {
                return value
            }
        }
        return nil
    }

    /// Waits for the element's value to change, returning nil instead of
    /// recording a failure so callers can retry the gesture that drives it.
    private func waitForValueChange(
        of element: XCUIElement,
        from previousValue: String?,
        timeout: TimeInterval? = nil
    ) -> String? {
        let predicate = NSPredicate { evaluated, _ in
            guard let element = evaluated as? XCUIElement,
                  let value = element.value as? String else {
                return false
            }
            return value != previousValue
        }
        let expectation = expectation(for: predicate, evaluatedWith: element)
        let result = XCTWaiter().wait(for: [expectation], timeout: timeout ?? uiTimeout)
        return result == .completed ? element.value as? String : nil
    }
}
