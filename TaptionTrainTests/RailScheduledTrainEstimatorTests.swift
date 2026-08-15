import CoreLocation
import XCTest
@testable import TaptionTrain

final class RailScheduledTrainEstimatorTests: XCTestCase {
    func testExplicitMappingTableUsesStopTimesAndKeepsDwellAtStation() throws {
        let day = Date(timeIntervalSince1970: 1_786_665_200)
        let a = RailStation(id: "a", name: "A", line: "test", lat: 37.0, lon: 127.0)
        let b = RailStation(id: "b", name: "B", line: "test", lat: 37.01, lon: 127.0)
        let journey = RailScheduledTrainEstimator.TimetableJourney(
            trainID: "test-1", lineID: "test", direction: .up,
            stops: [
                .init(stationID: "a", arrivalAt: day, departureAt: day),
                .init(stationID: "b", arrivalAt: day.addingTimeInterval(100), departureAt: day.addingTimeInterval(130))
            ]
        )
        let table = try XCTUnwrap(
            RailScheduledTrainEstimator.compileMappingTable(
                journey: journey, stationsByID: ["a": a, "b": b]
            )
        )
        let moving = try XCTUnwrap(table.position(at: day.addingTimeInterval(50)))
        XCTAssertEqual(moving.previous.stationID, "a")
        XCTAssertEqual(moving.next.stationID, "b")
        XCTAssertEqual(moving.progress, 0.5, accuracy: 0.001)
        let dwell = try XCTUnwrap(table.position(at: day.addingTimeInterval(115)))
        XCTAssertEqual(dwell.previous.stationID, "b")
        XCTAssertEqual(dwell.next.stationID, "b")
        XCTAssertEqual(dwell.progress, 0)
    }

    func testRealtimeCorrectionRejectsDifferentStationPair() {
        let now = Date(timeIntervalSince1970: 1_786_665_200)
        let schedule = RailTrainObservation(
            train: .init(source: "TIMETABLE_ESTIMATE", value: "t"), lineID: "test", direction: .up,
            position: .init(previousStationID: "a", nextStationID: "b", segmentProgress: 0.2),
            observedAt: now, receivedAt: now, freshness: .fresh, status: .scheduleEstimate
        )
        let live = RailTrainObservation(
            train: .init(source: "TOPIS", value: "t"), lineID: "test", direction: .up,
            position: .init(previousStationID: "x", nextStationID: "y", segmentProgress: 0.8),
            observedAt: now, receivedAt: now, freshness: .fresh, status: .realTime
        )
        let result = RailRealtimeScheduleCorrector.corrected(schedule: schedule, realtime: live, stationByID: [:])
        XCTAssertEqual(result, schedule)
    }

    func testTimetableEstimateCarriesASafeStationPairAndClearlyNotRealtime() throws {
        let model = RailFeatureModel()
        let station = try XCTUnwrap(model.routeStations(for: "2호선").first)
        let departure = try XCTUnwrap(
            RailTimetableEngine.departures(
                for: station,
                direction: .up,
                date: Date(timeIntervalSince1970: 1_786_665_200)
            ).first
        )
        let at = departure.absoluteDate.addingTimeInterval(900)
        let estimate = try XCTUnwrap(
            RailScheduledTrainEstimator.estimate(
                departure: departure,
                lineID: "2호선",
                routeSegments: model.routeShapeSegments(for: "2호선"),
                at: at,
                orderedStations: model.routeStations(for: "2호선")
            )
        )
        let coordinate = try XCTUnwrap(estimate.position.coordinate)
        let snapped = try XCTUnwrap(
            RailRoutePathSnapper.snap(coordinate, onto: model.routeShapeSegments(for: "2호선"))
        )

        XCTAssertEqual(estimate.source, RailScheduledTrainEstimator.estimateSource)
        XCTAssertEqual(estimate.status, .scheduleEstimate)
        XCTAssertEqual(estimate.direction, .up)
        // The source station is intentionally snapped by the native bridge;
        // the estimator itself must not invent a coordinate through unrelated
        // OSM relation members.  It must nevertheless remain within the
        // bridge's same-line safety threshold.
        XCTAssertLessThan(snapped.distanceMeters, 250)
        XCTAssertEqual(estimate.status, .scheduleEstimate)
        let window = try XCTUnwrap(estimate.scheduleWindow)
        XCTAssertLessThanOrEqual(window.startAt, at)
        XCTAssertGreaterThanOrEqual(window.endAt, at)
        XCTAssertNotNil(estimate.position.previousStationID)
        XCTAssertNotNil(estimate.position.nextStationID)
        XCTAssertNotNil(estimate.nextUpdateAt)
    }

    func testEstimateRefusesInactiveDepartureOrMissingRouteVector() throws {
        let model = RailFeatureModel()
        let station = try XCTUnwrap(model.routeStations(for: "2호선").first)
        let departure = try XCTUnwrap(
            RailTimetableEngine.departures(for: station, direction: .down, date: Date()).first
        )

        XCTAssertNil(
            RailScheduledTrainEstimator.estimate(
                departure: departure,
                lineID: "2호선",
                routeSegments: model.routeShapeSegments(for: "2호선"),
                at: departure.absoluteDate.addingTimeInterval(-1)
            )
        )
        XCTAssertNil(
            RailScheduledTrainEstimator.estimate(
                departure: departure,
                lineID: "2호선",
                routeSegments: [],
                at: departure.absoluteDate
            )
        )
    }

    func testEstimateCarriesTheCurrentAdjacentStationWindow() throws {
        let model = RailFeatureModel()
        let stations = Array(model.routeStations(for: "2호선").prefix(4))
        let departure = RailDeparture(
            id: "test",
            direction: .up,
            absoluteDate: Date(timeIntervalSince1970: 1_786_665_200)
        )
        let journeyDuration: TimeInterval = 400
        let at = departure.absoluteDate.addingTimeInterval(150)

        let estimate = try XCTUnwrap(
            RailScheduledTrainEstimator.estimate(
                departure: departure,
                lineID: "2호선",
                routeSegments: model.routeShapeSegments(for: "2호선"),
                at: at,
                journeyDuration: journeyDuration,
                orderedStations: stations
            )
        )

        // The line position uses cumulative geographic vector length, not a
        // station-count fraction, so the local hop can differ from 0.125.
        let distances = zip(stations, stations.dropFirst()).map {
            CLLocation(latitude: $0.0.lat, longitude: $0.0.lon)
                .distance(from: CLLocation(latitude: $0.1.lat, longitude: $0.1.lon))
        }
        let target = 150.0 / 400.0 * distances.reduce(0, +)
        var travelled = 0.0
        var expectedIndex = 0
        for (index, distance) in distances.enumerated() {
            if target <= travelled + distance || index == distances.count - 1 {
                expectedIndex = index
                break
            }
            travelled += distance
        }
        XCTAssertEqual(estimate.position.previousStationID, stations[expectedIndex].id)
        XCTAssertEqual(estimate.position.nextStationID, stations[expectedIndex + 1].id)
        XCTAssertEqual(estimate.position.segmentProgress ?? -1, (target - travelled) / distances[expectedIndex], accuracy: 0.000_1)
        XCTAssertEqual(
            try XCTUnwrap(estimate.scheduleWindow?.startAt).timeIntervalSince1970,
            departure.absoluteDate.addingTimeInterval(400 * travelled / distances.reduce(0, +)).timeIntervalSince1970,
            accuracy: 0.01,
            "Unity must receive the local previous-to-next station timing window."
        )
        XCTAssertEqual(
            try XCTUnwrap(estimate.scheduleWindow?.endAt).timeIntervalSince1970,
            departure.absoluteDate.addingTimeInterval(400 * (travelled + distances[expectedIndex]) / distances.reduce(0, +)).timeIntervalSince1970,
            accuracy: 0.01
        )
    }

    func testEstimateDoesNotTraverseDisconnectedOSMSegments() throws {
        let model = RailFeatureModel()
        let stations = Array(model.routeStations(for: "2호선").prefix(3))
        let departure = RailDeparture(
            id: "disconnected",
            direction: .up,
            absoluteDate: Date(timeIntervalSince1970: 1_786_665_200)
        )
        let disconnectedSegments = [
            [CLLocationCoordinate2D(latitude: 37.0, longitude: 127.0),
             CLLocationCoordinate2D(latitude: 37.001, longitude: 127.001)],
            [CLLocationCoordinate2D(latitude: 35.0, longitude: 129.0),
             CLLocationCoordinate2D(latitude: 35.001, longitude: 129.001)]
        ]

        let estimate = try XCTUnwrap(
            RailScheduledTrainEstimator.estimate(
                departure: departure,
                lineID: "2호선",
                routeSegments: disconnectedSegments,
                at: departure.absoluteDate.addingTimeInterval(100),
                journeyDuration: 300,
                orderedStations: stations
            )
        )

        XCTAssertEqual(estimate.position.previousStationID, stations.first?.id)
        XCTAssertEqual(estimate.position.nextStationID, stations[1].id)
        // The estimate advances its current coordinate on each refresh so a
        // renderer can keep animating between the same station pair.  The
        // route snapper, rather than this timetable layer, enforces the final
        // vector-bound position.
        let expectedProgress = try XCTUnwrap(estimate.position.segmentProgress)
        let stationByID = Dictionary(uniqueKeysWithValues: stations.map { ($0.id, $0) })
        let previous = try XCTUnwrap(stationByID[estimate.position.previousStationID ?? ""])
        let next = try XCTUnwrap(stationByID[estimate.position.nextStationID ?? ""])
        let expectedLatitude = previous.lat + (next.lat - previous.lat) * expectedProgress
        let expectedLongitude = previous.lon + (next.lon - previous.lon) * expectedProgress
        XCTAssertEqual(estimate.position.coordinate?.latitude ?? .nan, expectedLatitude, accuracy: 0.000_001)
        XCTAssertEqual(estimate.position.coordinate?.longitude ?? .nan, expectedLongitude, accuracy: 0.000_001)
        XCTAssertGreaterThanOrEqual(expectedProgress, 0)
        XCTAssertLessThanOrEqual(expectedProgress, 1)
        XCTAssertEqual(estimate.status, .scheduleEstimate)
    }

    func testEstimateReturnsNilWhenThereIsNoStationHop() throws {
        let model = RailFeatureModel()
        let station = try XCTUnwrap(model.routeStations(for: "2호선").first)
        let departure = RailDeparture(
            id: "no-hop",
            direction: .up,
            absoluteDate: Date(timeIntervalSince1970: 1_786_665_200)
        )

        XCTAssertNil(
            RailScheduledTrainEstimator.estimate(
                departure: departure,
                lineID: "2호선",
                routeSegments: model.routeShapeSegments(for: "2호선"),
                at: departure.absoluteDate,
                orderedStations: [station]
            )
        )
        XCTAssertNil(
            RailScheduledTrainEstimator.estimate(
                departure: departure,
                lineID: "2호선",
                routeSegments: model.routeShapeSegments(for: "2호선"),
                at: departure.absoluteDate
            )
        )
    }

    func testBundledScheduleClientReturnsOnlyRequestedLineEstimatesOnVectors() async throws {
        let model = RailFeatureModel()
        let station = try XCTUnwrap(model.routeStations(for: "2호선").first)
        let departure = try XCTUnwrap(
            RailTimetableEngine.departures(
                for: station,
                direction: .up,
                date: Date(timeIntervalSince1970: 1_786_665_200)
            ).first
        )
        let current = departure.absoluteDate.addingTimeInterval(900)
        let client = BundledRailScheduleEstimateFeedClient(dataset: model.dataset, now: { current })

        let snapshot = try await client.fetchScheduleSnapshot(for: ["2호선"])

        XCTAssertEqual(snapshot.source, RailScheduledTrainEstimator.estimateSource)
        XCTAssertEqual(snapshot.coveredLineIDs, Set(["2호선"]))
        XCTAssertFalse(snapshot.trains.isEmpty)
        XCTAssertTrue(snapshot.trains.allSatisfy {
            $0.lineID == "2호선" && $0.status == .scheduleEstimate
        })
        for observation in snapshot.trains {
            let coordinate = try XCTUnwrap(observation.position.coordinate)
            let snapped = try XCTUnwrap(
                RailRoutePathSnapper.snap(coordinate, onto: model.routeShapeSegments(for: observation.lineID))
            )
            XCTAssertLessThan(snapped.distanceMeters, 250)
        }
    }
}
