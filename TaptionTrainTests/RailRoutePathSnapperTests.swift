import CoreLocation
import XCTest
@testable import TaptionTrain

final class RailRoutePathSnapperTests: XCTestCase {
    func testProjectsCoordinateOntoClosestVectorSegment() {
        let shape = [[
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.0),
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.02)
        ]]

        let result = RailRoutePathSnapper.snap(
            CLLocationCoordinate2D(latitude: 37.001, longitude: 127.01),
            onto: shape,
            maximumDistance: 500
        )

        guard let result else {
            return XCTFail("Expected a route-vector snap")
        }
        XCTAssertEqual(result.coordinate.latitude, 37.0, accuracy: 0.000_001)
        XCTAssertEqual(result.coordinate.longitude, 127.01, accuracy: 0.000_001)
        XCTAssertEqual(result.worldHeadingRadians, 0, accuracy: 0.000_001)
    }

    func testRejectsProviderCoordinateFarFromBundledRoute() {
        let shape = [[
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.0),
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.01)
        ]]

        XCTAssertNil(
            RailRoutePathSnapper.snap(
                CLLocationCoordinate2D(latitude: 37.1, longitude: 127.1),
                onto: shape,
                maximumDistance: 500
            )
        )
    }
}
