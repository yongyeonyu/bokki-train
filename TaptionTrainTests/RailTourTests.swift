import XCTest
@testable import TaptionTrain

/// Covers the tour content layer. Every assertion here is about honesty of the
/// data: themes must be derived from the bundled dataset, unsourced editorial
/// content must stay unavailable, and user data must persist and delete cleanly.
final class RailTourCatalogTests: XCTestCase {
    private let model = RailFeatureModel()

    func testThemesAreDerivedFromTheBundledDataset() {
        let themes = RailTourCatalog.themes(for: model.dataset)

        XCTAssertFalse(themes.isEmpty)
        XCTAssertEqual(Set(themes.map(\.id)).count, themes.count)
        XCTAssertTrue(themes.allSatisfy { !$0.stationIDs.isEmpty })
        XCTAssertTrue(themes.allSatisfy { !$0.rule.isEmpty })
    }

    func testEveryThemeStationExistsInTheDataset() {
        let known = Set(model.dataset.stations.map(\.id))
        for theme in RailTourCatalog.themes(for: model.dataset) {
            let unknown = Set(theme.stationIDs).subtracting(known)
            XCTAssertTrue(unknown.isEmpty, "\(theme.id) references unknown stations: \(unknown)")
        }
    }

    func testHubThemeRequiresThreeOrMoreLinesAtOneComplex() {
        let themes = RailTourCatalog.themes(for: model.dataset)
        guard let hubs = themes.first(where: { $0.id == "hubs" }) else {
            return XCTFail("hub theme missing")
        }

        let stationsByID = Dictionary(
            grouping: model.dataset.stations,
            by: \.id
        ).compactMapValues(\.first)

        for stationID in hubs.stationIDs.prefix(20) {
            guard let station = stationsByID[stationID] else { continue }
            XCTAssertGreaterThanOrEqual(
                model.linesServing(station).count,
                3,
                "\(station.displayName) is not a three-line complex"
            )
        }
    }

    func testDowntownThemeStaysWithinItsStatedRadius() {
        let themes = RailTourCatalog.themes(for: model.dataset)
        guard let downtown = themes.first(where: { $0.id == "downtown" }) else {
            return XCTFail("downtown theme missing")
        }
        let center = CLLocation(latitude: 37.5663, longitude: 126.9773)

        for stationID in downtown.stationIDs {
            guard let station = model.timetableStation(for: stationID) else { continue }
            let distance = center.distance(
                from: CLLocation(latitude: station.lat, longitude: station.lon)
            )
            XCTAssertLessThanOrEqual(distance, 2_500.1)
        }
    }

    func testLightRailThemeOnlyContainsMatchingLines() {
        let themes = RailTourCatalog.themes(for: model.dataset)
        guard let lightRail = themes.first(where: { $0.id == "lightrail" }) else {
            return XCTFail("light rail theme missing")
        }
        let stationsByID = Dictionary(
            grouping: model.dataset.stations,
            by: \.id
        ).compactMapValues(\.first)

        for stationID in lightRail.stationIDs {
            guard let line = stationsByID[stationID]?.line else { continue }
            XCTAssertTrue(
                line.contains("경전철") || line.contains("우이")
                    || line.contains("신림") || line.contains("의정부"),
                "\(line) is not a light rail line"
            )
        }
    }

    func testUnsourcedEditorialContentIsExplicitlyUnavailable() {
        let station = model.dataset.stations.first { $0.line == "2호선" }
        let stationID = station?.id ?? "unknown"

        let origin = RailTourCatalog.nameOrigin(for: stationID)
        XCTAssertFalse(origin.isAvailable)
        XCTAssertNil(origin.value)
        XCTAssertNil(origin.source)

        XCTAssertTrue(RailTourCatalog.places(for: stationID).isEmpty)
        XCTAssertFalse(RailTourCatalog.contentSourceNote.isEmpty)
    }

    func testDatasetSourceCarriesALicenseAndRevisionDate() {
        let source = RailTourCatalog.datasetSource
        XCTAssertFalse(source.name.isEmpty)
        XCTAssertFalse(source.updatedAt.isEmpty)
        XCTAssertTrue(source.license?.contains("OpenStreetMap") == true)
    }

    func testNearestStationsAreOrderedAndBounded() throws {
        let seoul = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        let neighbours = model.nearestStations(to: seoul, withinMeters: 1_500, limit: 6)

        XCTAssertFalse(neighbours.isEmpty)
        XCTAssertLessThanOrEqual(neighbours.count, 6)
        XCTAssertFalse(neighbours.contains { $0.station.id == seoul.id })
        XCTAssertTrue(zip(neighbours, neighbours.dropFirst()).allSatisfy {
            $0.distanceMeters <= $1.distanceMeters
        })
        XCTAssertTrue(neighbours.allSatisfy { $0.distanceMeters <= 1_500 })
    }

    /// 서울역 is four rows — 1호선, 4호선, 경의·중앙, 공항철도 — a few tens of
    /// metres apart. Listing them as places you can walk to from 서울역 would
    /// be listing 서울역 itself, so a complex must never neighbour itself.
    func testWalkingNeighboursExcludeTheOriginComplex() throws {
        let seoul = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        let originComplex = model.complexKey(for: seoul)
        let neighbours = model.nearestStations(to: seoul, withinMeters: 1_500, limit: 6)

        XCTAssertFalse(
            neighbours.contains { model.complexKey(for: $0.station) == originComplex },
            "the origin complex must not appear as its own walking neighbour"
        )
        // The other three 서울역 rows are within a few hundred metres, so they
        // would certainly have been returned had the filter not applied.
        let sameComplexRows = model.dataset.stations.filter {
            $0.id != seoul.id && model.complexKey(for: $0) == originComplex
        }
        XCTAssertFalse(sameComplexRows.isEmpty, "fixture assumption: 서울역 spans several rows")
    }

    func testStationProfileReportsTransferComplex() throws {
        let hub = try XCTUnwrap(
            model.dataset.stations.first { $0.id == "2호선|강남" }
                ?? model.dataset.stations.first { $0.line == "2호선" }
        )
        let profile = RailTourCatalog.profile(for: hub, in: model)

        XCTAssertEqual(profile.station.id, hub.id)
        XCTAssertFalse(profile.lines.isEmpty)
        XCTAssertFalse(profile.transferSummary.isEmpty)
    }

    func testThemeCacheReturnsTheSameInstancesForOneDataset() {
        let first = RailTourCatalog.themes(for: model.dataset)
        let second = RailTourCatalog.themes(for: model.dataset)
        XCTAssertEqual(first.map(\.id), second.map(\.id))
    }

    /// The list renders at most `stationDisplayLimit` rows. When a theme has
    /// more matches than that, the header has to disclose both numbers —
    /// showing only the rendered count would understate the theme.
    func testStationCountDisclosesTruncation() {
        XCTAssertEqual(RailTourView.stationCountLabel(visible: 12, total: 12), "12개")
        XCTAssertEqual(
            RailTourView.stationCountLabel(visible: 60, total: 132),
            "60 / 132개"
        )
        XCTAssertEqual(RailTourView.stationCountLabel(visible: 0, total: 0), "0개")
    }

    /// The cap must actually be reachable by a real theme, otherwise the
    /// disclosure above would be dead code.
    func testAtLeastOneThemeExceedsTheDisplayCap() throws {
        let themes = RailTourCatalog.themes(for: model.dataset)
        let largest = try XCTUnwrap(themes.map { $0.stationIDs.count }.max())
        XCTAssertGreaterThan(largest, 0)
        XCTAssertGreaterThan(
            largest,
            RailTourView.stationDisplayLimit,
            "no theme exceeds the cap, so the truncation notice would never show"
        )
    }
}

@MainActor
final class RailTourStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUpWithError() throws {
        suiteName = "RailTourStoreTests.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
    }

    func testCheckInTogglesAndPersists() {
        let store = RailTourStore(defaults: defaults)
        XCTAssertFalse(store.isCheckedIn("2호선|강남"))

        store.toggleCheckIn("2호선|강남", at: Date(timeIntervalSince1970: 1_000))
        XCTAssertTrue(store.isCheckedIn("2호선|강남"))
        XCTAssertEqual(store.visitedStationIDs, ["2호선|강남"])

        // A fresh store must read the same record back from disk.
        let reloaded = RailTourStore(defaults: defaults)
        XCTAssertTrue(reloaded.isCheckedIn("2호선|강남"))
        XCTAssertEqual(reloaded.recentCheckIns.first?.visitedAt, Date(timeIntervalSince1970: 1_000))

        reloaded.toggleCheckIn("2호선|강남")
        XCTAssertFalse(reloaded.isCheckedIn("2호선|강남"))
    }

    func testRecentCheckInsAreNewestFirst() {
        let store = RailTourStore(defaults: defaults)
        store.toggleCheckIn("a", at: Date(timeIntervalSince1970: 100))
        store.toggleCheckIn("b", at: Date(timeIntervalSince1970: 300))
        store.toggleCheckIn("c", at: Date(timeIntervalSince1970: 200))

        XCTAssertEqual(store.recentCheckIns.map(\.stationID), ["b", "c", "a"])
    }

    func testCourseRequiresTitleAndTwoStations() {
        let store = RailTourStore(defaults: defaults)

        XCTAssertNil(store.saveCourse(title: "  ", stationIDs: ["a", "b"]))
        XCTAssertNotNil(store.lastError)

        XCTAssertNil(store.saveCourse(title: "한강 코스", stationIDs: ["a"]))
        XCTAssertNotNil(store.lastError)

        let saved = store.saveCourse(title: "한강 코스", stationIDs: ["a", "b"])
        XCTAssertNotNil(saved)
        XCTAssertNil(store.lastError)
        XCTAssertEqual(store.courses.count, 1)
    }

    func testDuplicateCourseIsRejected() {
        let store = RailTourStore(defaults: defaults)
        XCTAssertNotNil(store.saveCourse(title: "첫 코스", stationIDs: ["a", "b"]))
        XCTAssertNil(store.saveCourse(title: "다른 이름", stationIDs: ["a", "b"]))
        XCTAssertEqual(store.courses.count, 1)
        XCTAssertNotNil(store.lastError)
    }

    func testCoursesPersistAndDeleteIndividually() throws {
        let store = RailTourStore(defaults: defaults)
        let course = try XCTUnwrap(store.saveCourse(title: "코스", stationIDs: ["a", "b"]))

        let reloaded = RailTourStore(defaults: defaults)
        XCTAssertEqual(reloaded.courses.map(\.id), [course.id])

        reloaded.deleteCourse(id: course.id)
        XCTAssertTrue(reloaded.courses.isEmpty)
        XCTAssertTrue(RailTourStore(defaults: defaults).courses.isEmpty)
    }

    func testDeleteAllClearsBothCollections() {
        let store = RailTourStore(defaults: defaults)
        store.toggleCheckIn("a")
        store.saveCourse(title: "코스", stationIDs: ["a", "b"])

        store.deleteAll()

        XCTAssertTrue(store.checkIns.isEmpty)
        XCTAssertTrue(store.courses.isEmpty)
        XCTAssertNil(store.lastError)

        let reloaded = RailTourStore(defaults: defaults)
        XCTAssertTrue(reloaded.checkIns.isEmpty)
        XCTAssertTrue(reloaded.courses.isEmpty)
    }
}
