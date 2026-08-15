import XCTest

final class TaptionTrainUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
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
