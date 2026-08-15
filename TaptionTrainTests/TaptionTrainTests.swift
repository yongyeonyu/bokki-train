import MapKit
import XCTest
@testable import TaptionTrain

final class TaptionTrainTests: XCTestCase {
    func testBottomNavigationHasFourUniqueMenus() {
        XCTAssertEqual(TrainRootTab.allCases.count, 4)
        XCTAssertEqual(Set(TrainRootTab.allCases.map(\.title)).count, 4)
        XCTAssertEqual(TrainRootTab.allCases.first, .home)
    }

    func testDevelopmentAdMobIDsUseGoogleTestAccount() {
        XCTAssertEqual(
            AdMobConfiguration.developmentAppID,
            "ca-app-pub-3940256099942544~1458002511"
        )
        XCTAssertEqual(
            AdMobConfiguration.developmentBannerUnitID,
            "ca-app-pub-3940256099942544/2435281174"
        )
    }

    func testEveryBoundaryResourceDecodesIntoPolygons() throws {
        XCTAssertEqual(BoundaryResourceDescriptor.all.count, 3)

        for descriptor in BoundaryResourceDescriptor.all {
            let overlays = try BoundaryResourceLoader.load(descriptor)
            XCTAssertFalse(overlays.isEmpty, "\(descriptor.fileName) should contain polygons")
            XCTAssertTrue(overlays.allSatisfy { $0 is MKPolygon })
        }
    }

    func testMetropolitanRailBundleCoversExpectedMVPSeed() {
        let model = RailFeatureModel()

        XCTAssertGreaterThanOrEqual(model.dataset.stations.count, 900)
        XCTAssertEqual(model.dataset.lines.count, 24)
        XCTAssertTrue(model.dataset.stations.contains { $0.line == "1호선" && $0.name.contains("천안") })
        XCTAssertTrue(model.dataset.stations.contains { $0.line == "공항철도" && $0.name.contains("서울역") })
    }

    func testMetropolitanRailBundleUsesActualRouteShapeSegments() {
        let model = RailFeatureModel()
        let shapedLines = model.dataset.lines.filter {
            !(model.dataset.routeShapes?[$0.id] ?? []).isEmpty
        }

        XCTAssertEqual(shapedLines.count, model.dataset.lines.count)
        XCTAssertTrue(model.dataset.shapeSource?.contains("OpenStreetMap") == true)
        XCTAssertGreaterThan(model.routeShapeSegments(for: "1호선").count, 100)
        XCTAssertGreaterThan(model.routeShapeSegments(for: "2호선").count, 10)
        XCTAssertGreaterThan(model.routeShapeSegments(for: "수인분당선").count, 100)
    }

    func testEveryBundledLineHasSourceBackedSnappableRouteVectors() throws {
        let model = RailFeatureModel()
        let sources = try XCTUnwrap(model.dataset.routeShapeSources)

        for line in model.dataset.lines {
            let segments = model.routeShapeSegments(for: line.id)
            XCTAssertFalse(segments.isEmpty, "\(line.id) is missing route geometry")
            XCTAssertFalse(sources[line.id, default: []].isEmpty, "\(line.id) is missing an OSM relation source")
            let first = try XCTUnwrap(segments.first?.first)
            let snap = try XCTUnwrap(RailRoutePathSnapper.snap(first, onto: segments))
            XCTAssertLessThan(snap.distanceMeters, 0.01, "\(line.id) source point should remain on its vector")
        }
    }

    func testRailVectorBundleKeepsAuditableCoverageAndLicenseContracts() throws {
        let model = RailFeatureModel()
        let shapes = try XCTUnwrap(model.dataset.routeShapes)
        let sources = try XCTUnwrap(model.dataset.routeShapeSources)

        XCTAssertEqual(model.dataset.lines.count, 24)
        XCTAssertEqual(Set(shapes.keys), Set(model.dataset.lines.map(\.id)))
        XCTAssertEqual(Set(sources.keys), Set(model.dataset.lines.map(\.id)))
        XCTAssertTrue(model.dataset.shapeSource?.contains("OpenStreetMap") == true)
        XCTAssertTrue(model.dataset.license.contains("ODbL"))
        // The bundle explicitly preserves the release gate instead of
        // misrepresenting locally adapted route labels as official order data.
        XCTAssertTrue(model.dataset.license.contains("requires official verification"))

        for line in model.dataset.lines {
            let segments = try XCTUnwrap(shapes[line.id])
            XCTAssertFalse(segments.isEmpty, "\(line.id) has no OSM shape segments")
            XCTAssertFalse(sources[line.id, default: []].isEmpty, "\(line.id) has no OSM relation source")
            for point in segments.flatMap({ $0 }) {
                XCTAssertEqual(point.count, 2, "\(line.id) malformed coordinate")
                guard point.count == 2 else { continue }
                XCTAssertTrue((33...40).contains(point[0]), "\(line.id) latitude outside Korea")
                XCTAssertTrue((124...132).contains(point[1]), "\(line.id) longitude outside Korea")
            }
        }
    }

    func testMetropolitanRailBundleUsesSignatureLineColors() {
        let model = RailFeatureModel()
        let colors = Dictionary(uniqueKeysWithValues: model.dataset.lines.map { ($0.id, $0.colorHex) })

        XCTAssertEqual(colors["1호선"], "#0052A4")
        XCTAssertEqual(colors["2호선"], "#00A84D")
        XCTAssertEqual(colors["9호선"], "#BDB092")
        XCTAssertEqual(colors["공항철도"], "#0090D2")
        XCTAssertEqual(colors["수인분당선"], "#FABE00")
        XCTAssertEqual(colors["신림선"], "#6789CA")
        XCTAssertEqual(colors["GTX-A"], "#9A6292")
        XCTAssertTrue(model.dataset.colorSource?.contains("line color") == true)
    }

    func testHTMLRailProjectionMatchesReferenceCanvas() {
        let seoul = HTMLRailProjection.point(
            for: CLLocationCoordinate2D(latitude: 37.57, longitude: 126.98)
        )

        XCTAssertEqual(seoul.x, 428.444444, accuracy: 0.001)
        XCTAssertEqual(seoul.y, 394.64, accuracy: 0.001)
        let roundTrip = HTMLRailProjection.coordinate(for: seoul)
        XCTAssertEqual(roundTrip.latitude, 37.57, accuracy: 0.000001)
        XCTAssertEqual(roundTrip.longitude, 126.98, accuracy: 0.000001)
    }

    func testHTMLRailProjectionIncludesCheonanExtension() {
        let cheonan = HTMLRailProjection.point(
            for: CLLocationCoordinate2D(latitude: 36.81, longitude: 127.1468)
        )

        XCTAssertGreaterThan(cheonan.y, 760)
        XCTAssertLessThan(cheonan.y, HTMLRailProjection.logicalSize.height)
    }

    func testStationDatasetRemainsUnrestrictedByMapDistance() {
        let model = RailFeatureModel()

        XCTAssertEqual(model.dataset.stations.count, 967)
        XCTAssertTrue(model.dataset.stations.contains { $0.name.contains("천안") })
    }

    func testRailRoutePlannerFindsLineOneToCheonan() throws {
        let model = RailFeatureModel()
        let origin = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        let destination = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|천안" })

        let result = RailRoutePlanner.plan(from: origin, to: destination, dataset: model.dataset)

        XCTAssertNotNil(result)
        XCTAssertEqual(result?.origin.id, origin.id)
        XCTAssertEqual(result?.destination.id, destination.id)
        XCTAssertTrue(result?.legs.contains(where: { $0.line == "1호선" }) == true)
    }

    func testRouteEndpointSelectionIsIndependentFromStationSheetSelection() throws {
        let model = RailFeatureModel()
        let station = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        model.selectedStation = station

        model.setRouteEndpoint(station, endpoint: .origin)

        XCTAssertEqual(model.routeOrigin?.id, station.id)
        XCTAssertNil(model.selectedStation)
        XCTAssertNil(model.routeResult)
    }

    func testMapStartsDimAndActivatesOnlySelectedLineStations() throws {
        let model = RailFeatureModel()
        let selected = try XCTUnwrap(model.dataset.stations.first { $0.line == "1호선" })
        let otherLine = try XCTUnwrap(model.dataset.stations.first { $0.line != selected.line })

        XCTAssertTrue(model.activeRouteLineIDs.isEmpty)
        XCTAssertFalse(model.isStationActive(selected))
        XCTAssertFalse(model.isStationActive(otherLine))

        model.selectedStation = selected

        XCTAssertEqual(model.activeRouteLineIDs, [selected.line])
        XCTAssertTrue(model.isStationActive(selected))
        XCTAssertFalse(model.isStationActive(otherLine))
    }

    func testRouteActivationStopsAtDestinationInsteadOfWholeLine() throws {
        let model = RailFeatureModel()
        let origin = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        let destination = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|천안" })
        let beyondDestination = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|신창" })

        model.setRouteEndpoint(origin, endpoint: .origin)
        model.setRouteEndpoint(destination, endpoint: .destination)
        let option = try XCTUnwrap(model.routeOptions.first)
        model.selectRouteOption(option)

        XCTAssertNotNil(model.routeResult)
        XCTAssertTrue(model.isStationActive(origin))
        XCTAssertTrue(model.isStationActive(destination))
        XCTAssertFalse(model.isStationActive(beyondDestination))
    }

    func testRouteOffersMultiplePreferencesAndSelectionActivatesResult() throws {
        let model = RailFeatureModel()
        let origin = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|서울" })
        let destination = try XCTUnwrap(model.dataset.stations.first { $0.id == "1호선|천안" })

        model.setRouteEndpoint(origin, endpoint: .origin)
        model.setRouteEndpoint(destination, endpoint: .destination)

        XCTAssertEqual(
            Set(model.routeOptions.map(\.preference)),
            Set(RailRoutePreference.allCases)
        )
        XCTAssertNil(model.routeResult)

        let fastest = try XCTUnwrap(model.routeOptions.first { $0.preference == .fastest })
        model.selectRouteOption(fastest)

        XCTAssertEqual(model.selectedRouteOptionID, fastest.id)
        XCTAssertEqual(model.routeResult?.id, fastest.result.id)
    }

    func testVehicleCatalogUsesRepresentativeAndAirportFormations() {
        XCTAssertEqual(RailVehicleCatalog.spec(for: "1호선").carCount, 10)
        XCTAssertEqual(RailVehicleCatalog.spec(for: "5호선").carCount, 8)
        XCTAssertEqual(RailVehicleCatalog.spec(for: "8호선").carCount, 6)
        XCTAssertEqual(RailVehicleCatalog.spec(for: "9호선").carCount, 8)
        XCTAssertEqual(RailVehicleCatalog.spec(for: "공항철도").carCount, 6)
        XCTAssertEqual(RailVehicleCatalog.airportDirect.carCount, 6)
        XCTAssertTrue(RailVehicleCatalog.airportDirect.isExpress)
    }

    func testAirportDirectOptionUsesSixCarExpressVariant() throws {
        let model = RailFeatureModel()
        let origin = try XCTUnwrap(
            model.dataset.stations.first { $0.line == "1호선" && $0.name.contains("서울역") }
        )
        let destination = try XCTUnwrap(
            model.dataset.stations.first { $0.line == "공항철도" && $0.name.contains("인천공항1터미널") }
        )

        model.setRouteEndpoint(origin, endpoint: .origin)
        model.setRouteEndpoint(destination, endpoint: .destination)

        let direct = try XCTUnwrap(
            model.routeOptions.first { $0.serviceVariantID == RailVehicleCatalog.airportDirect.id }
        )
        XCTAssertEqual(direct.title, "공항철도 직통열차")
        XCTAssertEqual(direct.result.estimatedMinutes, 43)
        XCTAssertEqual(direct.result.legs.first?.line, "공항철도")

        model.selectRouteOption(direct)
        XCTAssertEqual(model.routeResult?.serviceVariantID, RailVehicleCatalog.airportDirect.id)
    }

    func testTimetableIsStableAndUsesTwentyFourHourRows() throws {
        let model = RailFeatureModel()
        let station = try XCTUnwrap(
            model.dataset.stations.first { $0.line == "1호선" && $0.name.contains("서울역") }
        )
        let date = try XCTUnwrap(
            Calendar(identifier: .gregorian)
                .date(from: DateComponents(year: 2026, month: 8, day: 14))
        )

        let first = RailTimetableEngine.departures(for: station, direction: .up, date: date)
        let second = RailTimetableEngine.departures(for: station, direction: .up, date: date)

        XCTAssertFalse(first.isEmpty)
        XCTAssertEqual(first.map(\.timeText), second.map(\.timeText))
        XCTAssertTrue(first.allSatisfy { $0.timeText.range(of: #"^\d{2}:\d{2}$"#, options: .regularExpression) != nil })
    }

    func testSelectedDateMovementIsClampedToBundleRange() {
        let model = RailFeatureModel()
        let calendar = Calendar(identifier: .gregorian)
        model.selectedDate = calendar.date(from: DateComponents(year: 2026, month: 8, day: 1))!
        model.moveSelectedDate(days: -1)

        XCTAssertEqual(
            calendar.component(.day, from: model.selectedDate),
            1
        )

        model.moveSelectedDate(days: 1)
        XCTAssertEqual(
            calendar.component(.day, from: model.selectedDate),
            2
        )
    }
}
