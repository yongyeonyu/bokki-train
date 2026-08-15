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

    func testInterpolationFollowsEveryIntermediateVectorVertex() throws {
        let shape = [[
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.0),
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.01),
            CLLocationCoordinate2D(latitude: 37.01, longitude: 127.01),
            CLLocationCoordinate2D(latitude: 37.01, longitude: 127.02)
        ]]
        let start = try XCTUnwrap(
            RailRoutePathSnapper.snap(
                CLLocationCoordinate2D(latitude: 37.0, longitude: 127.005),
                onto: shape,
                maximumDistance: 500
            )
        )
        let end = try XCTUnwrap(
            RailRoutePathSnapper.snap(
                CLLocationCoordinate2D(latitude: 37.01, longitude: 127.015),
                onto: shape,
                maximumDistance: 500
            )
        )

        let path = try XCTUnwrap(
            RailRoutePathSnapper.interpolationPath(from: start, to: end, in: shape)
        )
        XCTAssertEqual(path.count, 4)
        XCTAssertEqual(path[1].latitude, 37.0, accuracy: 0.000_001)
        XCTAssertEqual(path[1].longitude, 127.01, accuracy: 0.000_001)
        XCTAssertEqual(path[2].latitude, 37.01, accuracy: 0.000_001)
        XCTAssertEqual(path[2].longitude, 127.01, accuracy: 0.000_001)
    }

    func testInterpolationSupportsReverseTravelOnTheSameVector() throws {
        let shape = [[
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.0),
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.01),
            CLLocationCoordinate2D(latitude: 37.01, longitude: 127.01)
        ]]
        let start = RailRoutePathSnap(
            coordinate: CLLocationCoordinate2D(latitude: 37.005, longitude: 127.01),
            worldHeadingRadians: 0,
            distanceMeters: 0,
            segmentIndex: 0,
            pointIndex: 1,
            segmentProgress: 0.5
        )
        let end = RailRoutePathSnap(
            coordinate: CLLocationCoordinate2D(latitude: 37.0, longitude: 127.005),
            worldHeadingRadians: 0,
            distanceMeters: 0,
            segmentIndex: 0,
            pointIndex: 0,
            segmentProgress: 0.5
        )

        let path = try XCTUnwrap(
            RailRoutePathSnapper.interpolationPath(from: start, to: end, in: shape)
        )
        XCTAssertEqual(path.count, 3)
        XCTAssertEqual(path[0].latitude, 37.005, accuracy: 0.000_001)
        XCTAssertEqual(path[0].longitude, 127.01, accuracy: 0.000_001)
        XCTAssertEqual(path[1].latitude, 37.0, accuracy: 0.000_001)
        XCTAssertEqual(path[1].longitude, 127.01, accuracy: 0.000_001)
        XCTAssertEqual(path[2].latitude, 37.0, accuracy: 0.000_001)
        XCTAssertEqual(path[2].longitude, 127.005, accuracy: 0.000_001)
    }

    func testInterpolationRejectsDifferentOSMSegmentsInsteadOfDrawingChord() {
        let segments = [[
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.0),
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.01)
        ], [
            CLLocationCoordinate2D(latitude: 37.1, longitude: 127.1),
            CLLocationCoordinate2D(latitude: 37.1, longitude: 127.11)
        ]]
        let start = RailRoutePathSnap(
            coordinate: segments[0][0],
            worldHeadingRadians: 0,
            distanceMeters: 0,
            segmentIndex: 0,
            pointIndex: 0,
            segmentProgress: 0.5
        )
        let end = RailRoutePathSnap(
            coordinate: segments[1][0],
            worldHeadingRadians: 0,
            distanceMeters: 0,
            segmentIndex: 1,
            pointIndex: 0,
            segmentProgress: 0.5
        )

        XCTAssertNil(
            RailRoutePathSnapper.interpolationPath(from: start, to: end, in: segments)
        )
    }

    func testInterpolationRejectsInvalidSnapProgress() {
        let shape = [[
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.0),
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.01)
        ]]
        let valid = RailRoutePathSnap(
            coordinate: shape[0][0],
            worldHeadingRadians: 0,
            distanceMeters: 0,
            segmentIndex: 0,
            pointIndex: 0,
            segmentProgress: 0.25
        )
        let invalid = RailRoutePathSnap(
            coordinate: shape[0][1],
            worldHeadingRadians: 0,
            distanceMeters: 0,
            segmentIndex: 0,
            pointIndex: 0,
            segmentProgress: 1.25
        )

        XCTAssertNil(
            RailRoutePathSnapper.interpolationPath(from: valid, to: invalid, in: shape)
        )
    }

    func testInterpolationCanonicalizesFirstAndLastFrameToSourceVector() throws {
        let shape = [[
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.0),
            CLLocationCoordinate2D(latitude: 37.0, longitude: 127.01)
        ]]
        let start = RailRoutePathSnap(
            coordinate: CLLocationCoordinate2D(latitude: 38.0, longitude: 128.0),
            worldHeadingRadians: 0,
            distanceMeters: 0,
            segmentIndex: 0,
            pointIndex: 0,
            segmentProgress: 0.25
        )
        let end = RailRoutePathSnap(
            coordinate: CLLocationCoordinate2D(latitude: 39.0, longitude: 129.0),
            worldHeadingRadians: 0,
            distanceMeters: 0,
            segmentIndex: 0,
            pointIndex: 0,
            segmentProgress: 0.75
        )

        let path = try XCTUnwrap(
            RailRoutePathSnapper.interpolationPath(from: start, to: end, in: shape)
        )
        XCTAssertEqual(path[0].latitude, 37.0, accuracy: 0.000_001)
        XCTAssertEqual(path[0].longitude, 127.0025, accuracy: 0.000_001)
        XCTAssertEqual(path[1].latitude, 37.0, accuracy: 0.000_001)
        XCTAssertEqual(path[1].longitude, 127.0075, accuracy: 0.000_001)
    }
}
