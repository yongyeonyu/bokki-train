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
