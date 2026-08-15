import CoreLocation
import XCTest
@testable import TaptionTrain

final class RailScheduledTrainEstimatorTests: XCTestCase {
    private let calendar = RailTimetableServiceDay.koreanCalendar

    func testExplicitMappingTableUsesPublishedStopTimesAndKeepsDwellAtStation() throws {
        let day = serviceDate(hour: 5)
        let (stations, segments) = makeStationsAndVector()
        let journey = RailScheduledTrainEstimator.TimetableJourney(
            trainID: "published-1", lineID: "test", direction: .up,
            stops: [
                .init(stationID: "a", arrivalAt: day, departureAt: day),
                .init(stationID: "b", arrivalAt: day.addingTimeInterval(100), departureAt: day.addingTimeInterval(130)),
                .init(stationID: "c", arrivalAt: day.addingTimeInterval(250), departureAt: day.addingTimeInterval(250))
            ]
        )
        let table = try XCTUnwrap(
            RailScheduledTrainEstimator.compileMappingTable(journey: journey, stationsByID: stations)
        )

        let moving = try XCTUnwrap(table.position(at: day.addingTimeInterval(50)))
        XCTAssertEqual(moving.previous.stationID, "a")
        XCTAssertEqual(moving.next.stationID, "b")
        XCTAssertEqual(moving.progress, 0.5, accuracy: 0.001)

        let dwell = try XCTUnwrap(table.position(at: day.addingTimeInterval(115)))
        XCTAssertEqual(dwell.previous.stationID, "b")
        XCTAssertEqual(dwell.next.stationID, "b")
        XCTAssertEqual(dwell.progress, 0)

        let estimate = try XCTUnwrap(
            RailScheduledTrainEstimator.estimate(
                mapping: table,
                at: day.addingTimeInterval(50),
                routeSegments: segments,
                stationByID: stations
            )
        )
        let coordinate = try XCTUnwrap(estimate.position.coordinate)
        let snap = try XCTUnwrap(RailRoutePathSnapper.snap(coordinate, onto: segments, maximumDistance: 1))
        XCTAssertLessThan(snap.distanceMeters, 0.01)
        XCTAssertEqual(estimate.scheduleWindow?.startAt, day)
        XCTAssertEqual(estimate.scheduleWindow?.endAt, day.addingTimeInterval(100))
        XCTAssertEqual(estimate.status, .scheduleEstimate)
    }

    func testEstimateRejectsMissingOrOffRouteVector() throws {
        let day = serviceDate(hour: 5)
        let (stations, _) = makeStationsAndVector()
        let journey = RailScheduledTrainEstimator.TimetableJourney(
            trainID: "published-2", lineID: "test", direction: .up,
            stops: [
                .init(stationID: "a", arrivalAt: day, departureAt: day),
                .init(stationID: "b", arrivalAt: day.addingTimeInterval(100), departureAt: day.addingTimeInterval(100))
            ]
        )
        let table = try XCTUnwrap(
            RailScheduledTrainEstimator.compileMappingTable(journey: journey, stationsByID: stations)
        )

        XCTAssertNil(
            RailScheduledTrainEstimator.estimate(
                mapping: table,
                at: day.addingTimeInterval(50),
                routeSegments: [],
                stationByID: stations
            )
        )
        XCTAssertNil(
            RailScheduledTrainEstimator.estimate(
                mapping: table,
                at: day.addingTimeInterval(50),
                routeSegments: [[
                    .init(latitude: 35.0, longitude: 129.0),
                    .init(latitude: 35.01, longitude: 129.0)
                ]],
                stationByID: stations
            )
        )
    }

    func testBundledClientUsesOnlyPublishedCatalogRowsForRequestedLine() async throws {
        let day = serviceDate(hour: 5)
        let (stations, segments) = makeStationsAndVector()
        let dataset = RailDataset(
            bundleDate: "2026-06-30",
            license: "test",
            lines: [
                .init(id: "test", title: "Test", colorHex: "#000000"),
                .init(id: "other", title: "Other", colorHex: "#FFFFFF")
            ],
            routeLabels: ["test": ["A", "B", "C"]],
            stations: Array(stations.values),
            routeShapes: ["test": segments.map { $0.map { [$0.latitude, $0.longitude] } }],
            routeShapeSources: nil,
            shapeSource: nil,
            colorSource: nil
        )
        let catalog = RailTimetableCatalog(
            source: "KRIC test",
            journeys: [
                catalogJourney(trainID: "published-test", lineID: "test", day: .weekday),
                catalogJourney(trainID: "other-line", lineID: "other", day: .weekday)
            ]
        )
        let client = BundledRailScheduleEstimateFeedClient(
            dataset: dataset,
            timetableCatalog: catalog,
            now: { day.addingTimeInterval(50) }
        )

        let snapshot = try await client.fetchScheduleSnapshot(for: ["test"])
        XCTAssertEqual(snapshot.source, RailScheduledTrainEstimator.estimateSource)
        XCTAssertEqual(snapshot.coveredLineIDs, Set(["test"]))
        XCTAssertEqual(snapshot.trains.map(\.trainID), ["published-test"])
        XCTAssertTrue(snapshot.trains.allSatisfy { $0.lineID == "test" && $0.status == .scheduleEstimate })
    }

    func testClientWithoutCatalogNeverCreatesSeedTrains() async throws {
        let day = serviceDate(hour: 5)
        let (stations, segments) = makeStationsAndVector()
        let dataset = RailDataset(
            bundleDate: "2026-06-30", license: "test",
            lines: [.init(id: "test", title: "Test", colorHex: "#000000")],
            routeLabels: ["test": ["A", "B", "C"]],
            stations: Array(stations.values),
            routeShapes: ["test": segments.map { $0.map { [$0.latitude, $0.longitude] } }],
            routeShapeSources: nil, shapeSource: nil, colorSource: nil
        )
        let client = BundledRailScheduleEstimateFeedClient(dataset: dataset, now: { day })
        let snapshot = try await client.fetchScheduleSnapshot(for: ["test"])
        XCTAssertTrue(snapshot.trains.isEmpty)
        XCTAssertEqual(snapshot.coveredLineIDs, [])
    }

    func testRealtimeCorrectionRejectsDifferentStationPair() {
        let now = serviceDate(hour: 5)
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
        XCTAssertEqual(
            RailRealtimeScheduleCorrector.corrected(schedule: schedule, realtime: live, stationByID: [:]),
            schedule
        )
    }

    private func serviceDate(hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 8, day: 18, hour: hour))!
    }

    private func makeStationsAndVector() -> ([String: RailStation], [[CLLocationCoordinate2D]]) {
        let stations = [
            "a": RailStation(id: "a", name: "A", line: "test", lat: 37.0, lon: 127.0),
            "b": RailStation(id: "b", name: "B", line: "test", lat: 37.01, lon: 127.0),
            "c": RailStation(id: "c", name: "C", line: "test", lat: 37.02, lon: 127.0)
        ]
        return (stations, [[
            .init(latitude: 37.0, longitude: 127.0),
            .init(latitude: 37.01, longitude: 127.0),
            .init(latitude: 37.02, longitude: 127.0)
        ]])
    }

    private func catalogJourney(
        trainID: String,
        lineID: String,
        day: RailTimetableServiceDay
    ) -> RailTimetableCatalogJourney {
        .init(
            trainID: trainID,
            lineID: lineID,
            direction: .up,
            serviceDay: day,
            stops: [
                .init(stationID: "a", stationSequence: 0, arrival: .init(secondsFromServiceDayStart: 5 * 3_600), departure: .init(secondsFromServiceDayStart: 5 * 3_600)),
                .init(stationID: "b", stationSequence: 1, arrival: .init(secondsFromServiceDayStart: 5 * 3_600 + 100), departure: .init(secondsFromServiceDayStart: 5 * 3_600 + 130)),
                .init(stationID: "c", stationSequence: 2, arrival: .init(secondsFromServiceDayStart: 5 * 3_600 + 250), departure: .init(secondsFromServiceDayStart: 5 * 3_600 + 250))
            ]
        )
    }
}
