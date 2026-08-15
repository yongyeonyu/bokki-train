import XCTest

final class TaptionTrainUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments.append("-UITestDisableAds")
        app.launchArguments.append("-UITestHoldSplash")
    }

    func testLaunchShellAndMapGestures() {
        app.launch()

        XCTAssertTrue(
            app.descendants(matching: .any)["launch.trainLogo"]
                .waitForExistence(timeout: 2)
        )

        let map = app.descendants(matching: .any)["home.boundaryMap"]
        XCTAssertTrue(map.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["top.admobBanner"].exists)

        for tab in ["home", "route", "watch", "tour"] {
            XCTAssertTrue(app.buttons["bottomTab.\(tab)"].exists)
        }

        let initialValue = map.value as? String
        XCTAssertNotNil(initialValue)

        map.coordinate(withNormalizedOffset: CGVector(dx: 0.70, dy: 0.55))
            .press(
                forDuration: 0.1,
                thenDragTo: map.coordinate(withNormalizedOffset: CGVector(dx: 0.40, dy: 0.55))
            )

        let valueAfterPan = waitForValueChange(of: map, from: initialValue)
        XCTAssertNotNil(valueAfterPan)

        map.pinch(withScale: 2.0, velocity: 1.0)
        let valueAfterPinch = waitForValueChange(of: map, from: valueAfterPan)
        XCTAssertNotNil(valueAfterPinch)

        let zoomIn = app.buttons["map.zoomIn"]
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 2))
        zoomIn.tap()
        XCTAssertNotNil(waitForValueChange(of: map, from: valueAfterPinch))
    }

    func testUnityRailSurfaceCapture() {
        app.launch()

        XCTAssertTrue(
            app.descendants(matching: .any)["launch.trainLogo"]
                .waitForExistence(timeout: 2)
        )
        let railWorld = app.descendants(matching: .any)["home.unityRailMap"]
        XCTAssertTrue(railWorld.waitForExistence(timeout: 8))

        // Verify the native host made it past the launch overlay before
        // treating a Unity surface as screen evidence. XCUIScreen can capture
        // the device's foreground after the test host tears down, while the
        // app-scoped screenshot below stays bound to Taption Train.
        XCTAssertTrue(app.staticTexts["수도권 전체"].waitForExistence(timeout: 8))
        RunLoop.current.run(until: Date().addingTimeInterval(2))

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "unity-rail-surface"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func waitForValueChange(
        of element: XCUIElement,
        from previousValue: String?
    ) -> String? {
        let predicate = NSPredicate { evaluated, _ in
            guard let element = evaluated as? XCUIElement,
                  let value = element.value as? String else {
                return false
            }
            return value != previousValue
        }
        let expectation = expectation(for: predicate, evaluatedWith: element)
        wait(for: [expectation], timeout: 3)
        return element.value as? String
    }
}
