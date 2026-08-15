import Foundation
import XCTest
@testable import TaptionTrain

final class RailTimetableCatalogTests: XCTestCase {
    private let day = RailTimetableServiceDay.koreanCalendar.date(from: DateComponents(year: 2026, month: 8, day: 18))!

    func testLoaderNormalizesRawRowsAndKeepsAllServiceDayBuckets() throws {
        let data = Data(
            """
            {"source":"operator-file","rows":[
              {"trainNo":"W-1","line":"1호선","direction":"상행","dayType":"평일","station":"A","sequence":1,"arrival":"05:10","departure":"05:10"},
              {"trainNo":"W-1","line":"1호선","direction":"상행","dayType":"평일","station":"B","sequence":2,"arrival":"05:22","departure":"05:23"},
              {"trainNo":"S-1","line":"1호선","direction":"상행","dayType":"토요일","station":"A","sequence":1,"arrival":"05:30","departure":"05:30"},
              {"trainNo":"S-1","line":"1호선","direction":"상행","dayType":"토요일","station":"B","sequence":2,"arrival":"05:45","departure":"05:46"},
              {"trainNo":"H-1","line":"1호선","direction":"하행","dayType":"공휴일","station":"B","sequence":1,"arrival":"06:00","departure":"06:00"},
              {"trainNo":"H-1","line":"1호선","direction":"하행","dayType":"공휴일","station":"A","sequence":2,"arrival":"06:14","departure":"06:15"}
            ]}
            """.utf8
        )
        let catalog = try RailTimetableCatalogLoader.load(data: data)
        XCTAssertEqual(catalog.journeys.count, 3)
        XCTAssertEqual(catalog.journeys(for: "1호선", on: day).count, 1)
        XCTAssertEqual(catalog.journeys(for: "1호선", on: day.addingTimeInterval(86400 * 5)).count, 1)
        let holiday = day.addingTimeInterval(86400 * 7)
        XCTAssertEqual(catalog.journeys(for: "1호선", on: holiday, holidays: [holiday]).count, 1)
    }

    func testServiceBoundariesFindFirstOriginAndLastTerminalPerDirection() throws {
        let rows = [
            raw(train: "early", direction: .up, day: .weekday, station: "A", sequence: 1, arrival: "05:00"),
            raw(train: "early", direction: .up, day: .weekday, station: "B", sequence: 2, arrival: "05:12"),
            raw(train: "late", direction: .up, day: .weekday, station: "A", sequence: 1, arrival: "23:10"),
            raw(train: "late", direction: .up, day: .weekday, station: "B", sequence: 2, arrival: "24:08"),
            raw(train: "down", direction: .down, day: .weekday, station: "B", sequence: 1, arrival: "05:20"),
            raw(train: "down", direction: .down, day: .weekday, station: "A", sequence: 2, arrival: "05:34")
        ]
        let catalog = try RailTimetableCatalogCompiler.compile(.init(rows: rows))
        let boundaries = catalog.serviceBoundaries(for: "1호선", on: day)
        let up = try XCTUnwrap(boundaries.first { $0.direction == .up })
        XCTAssertEqual(up.firstDepartureStationID, "A")
        XCTAssertEqual(up.firstDeparture.text, "05:00")
        XCTAssertEqual(up.lastArrivalStationID, "B")
        XCTAssertEqual(up.lastArrival.text, "24:08")
    }

    func testHolidayFallsBackToSundayRowsWhenNoHolidayRowsExist() throws {
        let rows = [
            raw(train: "sun", direction: .up, day: .sunday, station: "A", sequence: 1, arrival: "06:00"),
            raw(train: "sun", direction: .up, day: .sunday, station: "B", sequence: 2, arrival: "06:20")
        ]
        let catalog = try RailTimetableCatalogCompiler.compile(.init(rows: rows))
        let holiday = day.addingTimeInterval(86400 * 7)
        XCTAssertEqual(catalog.journeys(for: "1호선", on: holiday, holidays: [holiday]).map(\.trainID), ["sun"])
        XCTAssertEqual(catalog.serviceBoundaries(for: "1호선", on: holiday, holidays: [holiday]).first?.serviceDay, .sunday)
    }

    func testScheduledJourneyUsesServiceDayClockAndPositionStopsAtStation() throws {
        let rows = [
            raw(train: "t", direction: .up, day: .weekday, station: "A", sequence: 1, arrival: "23:50", departure: "23:51"),
            raw(train: "t", direction: .up, day: .weekday, station: "B", sequence: 2, arrival: "25:10", departure: "25:12"),
            raw(train: "t", direction: .up, day: .weekday, station: "C", sequence: 3, arrival: "25:25", departure: "25:25")
        ]
        let catalog = try RailTimetableCatalogCompiler.compile(.init(rows: rows))
        let journey = try XCTUnwrap(catalog.scheduledJourneys(for: "1호선", on: day).first)
        let before = try XCTUnwrap(RailTimetablePositionCalculator.position(for: journey, at: day.addingTimeInterval(23 * 60 * 60 - 1)))
        XCTAssertEqual(before.state, .beforeStart)
        let moving = try XCTUnwrap(RailTimetablePositionCalculator.position(for: journey, at: day.addingTimeInterval(86400 + 30 * 60 + 30)))
        XCTAssertEqual(moving.state, .enRoute)
        XCTAssertEqual(moving.previousStationID, "A")
        XCTAssertEqual(moving.nextStationID, "B")
        XCTAssertEqual(moving.progress, 0.5, accuracy: 0.001)
        let dwell = try XCTUnwrap(RailTimetablePositionCalculator.position(for: journey, at: day.addingTimeInterval(86400 + 60 * 60 + 10 * 60 + 30)))
        XCTAssertEqual(dwell.state, .atStation)
        XCTAssertEqual(dwell.previousStationID, "B")
        XCTAssertEqual(dwell.nextStationID, "B")
        XCTAssertEqual(dwell.progress, 0)
        let after = try XCTUnwrap(RailTimetablePositionCalculator.position(for: journey, at: day.addingTimeInterval(86400 * 2)))
        XCTAssertEqual(after.state, .completed)
        XCTAssertEqual(after.previousStationID, "C")
    }

    func testCompilerRejectsDuplicateStationsAndNonMonotonicTimes() {
        let duplicate = [
            raw(train: "bad", direction: .up, day: .weekday, station: "A", sequence: 1, arrival: "05:00"),
            raw(train: "bad", direction: .up, day: .weekday, station: "B", sequence: 1, arrival: "05:10")
        ]
        XCTAssertThrowsError(try RailTimetableCatalogCompiler.compile(.init(rows: duplicate)))

        let invalid = [
            raw(train: "bad-time", direction: .up, day: .weekday, station: "A", sequence: 1, arrival: "05:20"),
            raw(train: "bad-time", direction: .up, day: .weekday, station: "B", sequence: 2, arrival: "05:10")
        ]
        XCTAssertThrowsError(try RailTimetableCatalogCompiler.compile(.init(rows: invalid)))
    }

    private func raw(
        train: String,
        direction: RailTrainDirection,
        day: RailTimetableServiceDay,
        station: String,
        sequence: Int,
        arrival: String,
        departure: String? = nil
    ) -> RailTimetableRawStopTime {
        try! .init(
            trainID: train, lineID: "1호선", direction: direction, serviceDay: day,
            stationID: station, stationSequence: sequence,
            arrival: RailTimetableClockTime(arrival),
            departure: departure.flatMap { try? RailTimetableClockTime($0) }
        )
    }
}
