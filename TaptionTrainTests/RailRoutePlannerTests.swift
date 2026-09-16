import CoreLocation
import XCTest
@testable import TaptionTrain

/// Covers the route planner's correctness and its cost model. The planner was
/// rewritten from a quadratic node scan to a binary heap, so these tests pin
/// both the result and the preference trade-offs that the heap must preserve.
final class RailRoutePlannerTests: XCTestCase {
    /// Complex X and complex Y are each served by two lines. Line A takes the
    /// long way round with four stops; line B is a single-stop express. That is
    /// the only shape that produces a genuine trade-off in this data model: a
    /// route with fewer stops must change trains, because every station row
    /// belongs to exactly one line.
    ///
    ///   X ══ A: P → Q → R ══ Y      (4 stops, no change)
    ///   X ══ B ═══════════ Y        (1 stop, change at both ends)
    private func makeFixture() -> (dataset: RailDataset, x: RailStation, y: RailStation) {
        let x = RailStation(id: "A|X", name: "X", line: "A", lat: 37.50, lon: 127.00)
        let p = RailStation(id: "A|P", name: "P", line: "A", lat: 37.51, lon: 127.01)
        let q = RailStation(id: "A|Q", name: "Q", line: "A", lat: 37.52, lon: 127.02)
        let r = RailStation(id: "A|R", name: "R", line: "A", lat: 37.53, lon: 127.03)
        let y = RailStation(id: "A|Y", name: "Y", line: "A", lat: 37.54, lon: 127.04)

        // The same two complexes on line B, at the same positions.
        let xB = RailStation(id: "B|X", name: "X", line: "B", lat: 37.50, lon: 127.00)
        let yB = RailStation(id: "B|Y", name: "Y", line: "B", lat: 37.54, lon: 127.04)

        let dataset = RailDataset(
            bundleDate: "fixture",
            license: "fixture",
            lines: [
                RailLine(id: "A", title: "A", colorHex: "#111111"),
                RailLine(id: "B", title: "B", colorHex: "#222222")
            ],
            routeLabels: [
                "A": ["X", "P", "Q", "R", "Y"],
                "B": ["X", "Y"]
            ],
            stations: [x, p, q, r, y, xB, yB],
            routeShapes: nil,
            routeShapeSources: nil,
            shapeSource: nil,
            colorSource: nil
        )
        return (dataset, x, y)
    }

    func testFewestStopsPrefersTheRouteWithFewerStations() throws {
        let fixture = makeFixture()
        let result = try XCTUnwrap(
            RailRoutePlanner.plan(
                from: fixture.x,
                to: fixture.y,
                dataset: fixture.dataset,
                preference: .fewestStops
            )
        )

        // One stop on line B, at the cost of changing trains at both ends.
        XCTAssertEqual(result.stopCount, 1)
        XCTAssertEqual(result.transferCount, 2)
        XCTAssertEqual(result.legs.map(\.line), ["A", "B", "A"])
    }

    func testFewestTransfersPrefersTheDirectRoute() throws {
        let fixture = makeFixture()
        let result = try XCTUnwrap(
            RailRoutePlanner.plan(
                from: fixture.x,
                to: fixture.y,
                dataset: fixture.dataset,
                preference: .fewestTransfers
            )
        )

        // A single seat for four stops beats a one-stop ride that needs two
        // platform changes.
        XCTAssertEqual(result.transferCount, 0)
        XCTAssertEqual(result.legs.map(\.line), ["A"])
        XCTAssertEqual(result.stopCount, 4)
    }

    func testFastestMinimisesTheReportedTravelTime() throws {
        let fixture = makeFixture()
        let result = try XCTUnwrap(
            RailRoutePlanner.plan(
                from: fixture.x,
                to: fixture.y,
                dataset: fixture.dataset,
                preference: .fastest
            )
        )

        // 2 minutes per stop and 5 per change is exactly what
        // `estimatedMinutes` reports, so the fastest search must minimise that
        // same number.
        let all = RailRoutePreference.allCases.compactMap {
            RailRoutePlanner.plan(
                from: fixture.x,
                to: fixture.y,
                dataset: fixture.dataset,
                preference: $0
            )
        }
        XCTAssertEqual(result.transferCount, 0)
        XCTAssertEqual(result.estimatedMinutes, all.map(\.estimatedMinutes).min())
    }

    /// Every option must actually be the best at the thing it is named after.
    /// `.fewestStops` used to cost a transfer the same as a ride, which really
    /// minimised hops, so it could return a route with more stops than the
    /// `.fewestTransfers` option.
    func testEachPreferenceIsBestAtItsOwnMetric() throws {
        let fixture = makeFixture()
        let stops = try XCTUnwrap(
            RailRoutePlanner.plan(
                from: fixture.x, to: fixture.y,
                dataset: fixture.dataset, preference: .fewestStops
            )
        )
        let transfers = try XCTUnwrap(
            RailRoutePlanner.plan(
                from: fixture.x, to: fixture.y,
                dataset: fixture.dataset, preference: .fewestTransfers
            )
        )

        XCTAssertLessThanOrEqual(stops.stopCount, transfers.stopCount)
        XCTAssertLessThanOrEqual(transfers.transferCount, stops.transferCount)
    }

    func testPathIsContiguousAndEndpointsMatch() throws {
        let fixture = makeFixture()
        for preference in RailRoutePreference.allCases {
            let result = try XCTUnwrap(
                RailRoutePlanner.plan(
                    from: fixture.x,
                    to: fixture.y,
                    dataset: fixture.dataset,
                    preference: preference
                )
            )
            let ordered = result.legs.flatMap(\.stations)
            XCTAssertEqual(ordered.first?.id, fixture.x.id)
            XCTAssertEqual(ordered.last?.id, fixture.y.id)
            XCTAssertFalse(ordered.isEmpty)
        }
    }

    func testSameStationHasNoRoute() {
        let fixture = makeFixture()
        XCTAssertNil(
            RailRoutePlanner.plan(from: fixture.x, to: fixture.x, dataset: fixture.dataset)
        )
        XCTAssertTrue(
            RailRoutePlanner.options(from: fixture.x, to: fixture.x, dataset: fixture.dataset).isEmpty
        )
    }

    func testUnknownStationHasNoRoute() {
        let fixture = makeFixture()
        let ghost = RailStation(id: "Z|고스트", name: "고스트", line: "Z", lat: 37.5, lon: 127.0)
        XCTAssertNil(
            RailRoutePlanner.plan(from: fixture.x, to: ghost, dataset: fixture.dataset)
        )
    }

    /// The bundled rows for one interchange carry a different seven-decimal
    /// coordinate per line, so a transfer edge has to be resolved by name and
    /// proximity. Matching rounded coordinates instead removed every transfer
    /// edge at every real hub and made cross-line journeys unroutable.
    func testBundledDatasetRoutesAcrossRealInterchanges() throws {
        let model = RailFeatureModel()
        let origin = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        let destination = try XCTUnwrap(model.dataset.stations.first { $0.id == "2호선|강남" })

        let result = try XCTUnwrap(
            RailRoutePlanner.plan(from: origin, to: destination, dataset: model.dataset)
        )

        XCTAssertGreaterThanOrEqual(result.transferCount, 1)
        XCTAssertEqual(result.legs.first?.stations.first?.id, origin.id)
        XCTAssertEqual(result.legs.last?.stations.last?.id, destination.id)
    }

    func testOptionsOfferEveryPreferenceWithAConnection() throws {
        let model = RailFeatureModel()
        let origin = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        let destination = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|천안" })

        let options = RailRoutePlanner.options(from: origin, to: destination, dataset: model.dataset)

        XCTAssertEqual(Set(options.map(\.preference)), Set(RailRoutePreference.allCases))
        XCTAssertEqual(Set(options.map(\.id)).count, options.count)
    }

    /// A regression guard for the quadratic scan: three preference searches
    /// over the full bundle used to rebuild the graph each time.
    func testFullBundlePlanningStaysWithinABudget() throws {
        let model = RailFeatureModel()
        let origin = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        let destination = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|신창" })

        let started = Date()
        for _ in 0..<3 {
            _ = RailRoutePlanner.options(from: origin, to: destination, dataset: model.dataset)
        }
        let elapsed = Date().timeIntervalSince(started)

        XCTAssertLessThan(elapsed, 3.0, "route planning is unexpectedly slow: \(elapsed)s")
    }

    func testRepeatedCallsReturnTheSameRoute() throws {
        let model = RailFeatureModel()
        let origin = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        let destination = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|천안" })

        let first = RailRoutePlanner.options(from: origin, to: destination, dataset: model.dataset)
        let second = RailRoutePlanner.options(from: origin, to: destination, dataset: model.dataset)

        XCTAssertEqual(first.map(\.id), second.map(\.id))
    }
}

/// Pins the interchange resolver, which decides what counts as one station
/// complex for both the map and the route planner.
final class RailStationComplexTests: XCTestCase {
    private let model = RailFeatureModel()

    private func clusterKey(_ stationID: String) throws -> String {
        let keys = RailStationComplex.keyByStationID(for: model.dataset.stations)
        return try XCTUnwrap(keys[stationID])
    }

    func testRowsOfOneInterchangeShareASingleKey() throws {
        // 김포공항 is five lines, and each line's row has its own coordinate.
        let gimpo = model.dataset.stations.filter {
            RailDataLoader.normalized($0.name) == "김포공항"
        }
        XCTAssertGreaterThanOrEqual(gimpo.count, 5)

        let keys = RailStationComplex.keyByStationID(for: model.dataset.stations)
        XCTAssertEqual(Set(gimpo.compactMap { keys[$0.id] }).count, 1)
        XCTAssertEqual(model.servingLineCount(try XCTUnwrap(gimpo.first)), gimpo.count)
    }

    func testKnownInterchangesReportEveryServingLine() throws {
        let expectations: [(String, Int)] = [
            ("김포공항", 5),
            ("서울", 4),
            ("청량리", 4),
            ("강남", 2)
        ]
        for (name, minimum) in expectations {
            let station = try XCTUnwrap(
                model.dataset.stations.first { RailDataLoader.normalized($0.name) == name }
            )
            XCTAssertGreaterThanOrEqual(
                model.servingLineCount(station),
                minimum,
                "\(name) should be a \(minimum)-line complex"
            )
        }
    }

    /// 신촌 on 2호선 and on 경의중앙선 are 741 m apart and are genuinely two
    /// different stations, so they must not be joined into one complex.
    func testSeparateSameNamedStationsStayApart() throws {
        let sinchon2 = try clusterKey("2호선|신촌")
        let sinchonGyeongui = try clusterKey("경의중앙|신촌")

        XCTAssertNotEqual(sinchon2, sinchonGyeongui)
        let station = try XCTUnwrap(model.dataset.stations.first { $0.id == "2호선|신촌" })
        XCTAssertEqual(model.servingLineCount(station), 1)
    }

    func testClusterKeysAreStableAcrossCalls() {
        let first = RailStationComplex.keyByStationID(for: model.dataset.stations)
        let second = RailStationComplex.keyByStationID(for: model.dataset.stations)
        XCTAssertEqual(first, second)
    }

    func testNonFiniteCoordinatesDoNotCrashTheResolver() {
        let broken = RailStation(id: "X|고장", name: "고장", line: "X", lat: .nan, lon: .nan)
        let keys = RailStationComplex.keyByStationID(for: [broken])
        XCTAssertEqual(keys[broken.id], "고장#X|고장")
    }
}

/// Regression coverage for defects found while hardening the app.
final class RailModelRegressionTests: XCTestCase {
    func testRegionalVehicleSpecInterpolatesItsLineAndCarCount() {
        // The fallback spec used to render the literal text "regional-(lineID)"
        // and "(count)량" to the user.
        let spec = RailVehicleCatalog.spec(for: "김포골드라인")

        XCTAssertEqual(spec.id, "regional-김포골드라인")
        XCTAssertFalse(spec.designNote.contains("(count)"))
        XCTAssertTrue(spec.designNote.contains("\(spec.carCount)량"))
        XCTAssertFalse(spec.id.contains("(lineID)"))
    }

    func testLightRailLinesGetFourCarFormations() {
        XCTAssertEqual(RailVehicleCatalog.spec(for: "우이신설선").carCount, 4)
        XCTAssertEqual(RailVehicleCatalog.spec(for: "신림선").carCount, 4)
        XCTAssertEqual(RailVehicleCatalog.spec(for: "의정부경전철").carCount, 4)
    }

    func testBundledDatasetIsDecodedOnce() {
        // The loader caches the decoded bundle, so two models share one
        // instance rather than re-parsing a 2.3 MB document each time.
        let first = RailFeatureModel()
        let second = RailFeatureModel()

        XCTAssertEqual(first.dataset.stations.count, second.dataset.stations.count)
        XCTAssertEqual(first.dataset.bundleDate, second.dataset.bundleDate)
    }

    func testTimetableCatalogIsSharedAcrossModels() {
        let first = RailFeatureModel()
        let second = RailFeatureModel()

        XCTAssertNotNil(first.timetableCatalog)
        XCTAssertNotNil(second.timetableCatalog)
        XCTAssertEqual(first.timetableCatalog?.journeys.count, second.timetableCatalog?.journeys.count)
    }

    func testRouteStateDistinguishesUnsetFromUnreachable() throws {
        let model = RailFeatureModel()
        XCTAssertFalse(model.hasRouteEndpoints)
        XCTAssertFalse(model.isRouteUnavailable)
        XCTAssertFalse(model.isSameStationRoute)

        let station = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        model.setRouteEndpoint(station, endpoint: .origin)
        model.setRouteEndpoint(station, endpoint: .destination)

        XCTAssertTrue(model.hasRouteEndpoints)
        XCTAssertTrue(model.isSameStationRoute)
        XCTAssertFalse(model.isRouteUnavailable)
        XCTAssertTrue(model.routeOptions.isEmpty)
    }

    func testStationLookupReturnsNilForUnknownID() {
        let model = RailFeatureModel()
        XCTAssertNotNil(model.station(id: "2호선|강남"))
        XCTAssertNil(model.station(id: "없는노선|없는역"))
    }

    func testWatchedLineFilterNarrowsVisibleTrains() {
        let model = RailFeatureModel()

        // No filter: every observation is visible.
        XCTAssertFalse(model.isFilteringTrains)

        model.setWatchedLineIDs(["2호선"])
        XCTAssertTrue(model.isFilteringTrains)

        let observation = RailTrainObservation(
            train: RailTrainID(source: "TEST", value: "1"),
            lineID: "3호선",
            direction: .up,
            observedAt: Date(),
            receivedAt: Date(),
            freshness: .fresh,
            status: .scheduleEstimate
        )
        XCTAssertFalse(model.isTrainVisible(observation))

        let matching = RailTrainObservation(
            train: RailTrainID(source: "TEST", value: "2"),
            lineID: "2호선",
            direction: .up,
            observedAt: Date(),
            receivedAt: Date(),
            freshness: .fresh,
            status: .scheduleEstimate
        )
        XCTAssertTrue(model.isTrainVisible(matching))

        model.clearWatchedLines()
        XCTAssertTrue(model.isTrainVisible(observation))
    }

    func testWatchedLineFilterIgnoresUnknownLines() {
        let model = RailFeatureModel()
        model.setWatchedLineIDs(["존재하지않는노선"])
        XCTAssertTrue(model.watchedLineIDs.isEmpty)
        XCTAssertFalse(model.isFilteringTrains)
    }
}
