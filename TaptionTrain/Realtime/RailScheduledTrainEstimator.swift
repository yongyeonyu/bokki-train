import CoreLocation
import Foundation

/// A deterministic, renderer-independent timetable projection. The bundled
/// timetable is not a realtime provider, so every result is explicitly marked
/// `scheduleEstimate` and scoped to `TIMETABLE_ESTIMATE` rather than TOPIS.
enum RailScheduledTrainEstimator {
    static let estimateSource = "TIMETABLE_ESTIMATE"

    /// A normalized, operator-neutral timetable row.  Production adapters can
    /// populate these from an approved timetable feed without changing the
    /// renderer.  Unlike the old seed departure, every stop has an explicit
    /// arrival and departure instant.
    struct TimetableStopTime: Codable, Equatable, Hashable, Sendable {
        let stationID: String
        let arrivalAt: Date
        let departureAt: Date

        init(stationID: String, arrivalAt: Date, departureAt: Date? = nil) {
            self.stationID = stationID
            self.arrivalAt = min(arrivalAt, departureAt ?? arrivalAt)
            self.departureAt = max(arrivalAt, departureAt ?? arrivalAt)
        }
    }

    struct TimetableJourney: Codable, Equatable, Hashable, Sendable {
        let trainID: String
        let lineID: String
        let direction: RailTrainDirection
        let stops: [TimetableStopTime]

        init(trainID: String, lineID: String, direction: RailTrainDirection, stops: [TimetableStopTime]) {
            self.trainID = trainID
            self.lineID = lineID
            self.direction = direction
            self.stops = stops
        }
    }

    /// Immutable lookup table compiled once per service day.  `position(at:)`
    /// is pure and therefore cannot restart a train or make it teleport when
    /// the polling timer fires.
    struct MappingTable: Sendable {
        struct Segment: Sendable {
            let from: TimetableStopTime
            let to: TimetableStopTime
            let distanceMeters: CLLocationDistance
            let startDistanceMeters: CLLocationDistance
        }

        let journey: TimetableJourney
        let segments: [Segment]
        let totalDistanceMeters: CLLocationDistance

        var startAt: Date? { journey.stops.first?.departureAt }
        var endAt: Date? { journey.stops.last?.arrivalAt }

        func position(at date: Date) -> (previous: TimetableStopTime, next: TimetableStopTime, progress: Double, window: RailTrainScheduleWindow)? {
            guard segments.isEmpty == false else { return nil }
            for segment in segments {
                let start = segment.from.departureAt
                let end = segment.to.arrivalAt
                if date >= start && date <= end {
                    let duration = max(0.001, end.timeIntervalSince(start))
                    let progress = min(1, max(0, date.timeIntervalSince(start) / duration))
                    return (segment.from, segment.to, progress, .init(startAt: start, endAt: end))
                }
                // A dwell at a station is represented by a zero-distance
                // segment.  Keep the marker at that station until departure.
                if date >= segment.to.arrivalAt && date < segment.to.departureAt {
                    return (segment.to, segment.to, 0, .init(startAt: segment.to.arrivalAt, endAt: segment.to.departureAt))
                }
            }
            return nil
        }
    }

    static func compileMappingTable(
        journey: TimetableJourney,
        stationsByID: [String: RailStation]
    ) -> MappingTable? {
        guard journey.stops.count > 1 else { return nil }
        var cumulative: CLLocationDistance = 0
        var segments: [MappingTable.Segment] = []
        for pair in zip(journey.stops, journey.stops.dropFirst()) {
            guard let a = stationsByID[pair.0.stationID], let b = stationsByID[pair.1.stationID] else { return nil }
            let distance = CLLocation(latitude: a.lat, longitude: a.lon)
                .distance(from: CLLocation(latitude: b.lat, longitude: b.lon))
            guard distance.isFinite, distance > 0 else { return nil }
            segments.append(.init(from: pair.0, to: pair.1, distanceMeters: distance, startDistanceMeters: cumulative))
            cumulative += distance
        }
        return .init(journey: journey, segments: segments, totalDistanceMeters: cumulative)
    }

    /// Resolves an explicitly compiled timetable row.  The coordinate is
    /// interpolated only between the two timetable stations; callers can snap
    /// that coordinate to the bundled vector before rendering.  The mapping
    /// table remains the authority for stop/dwell timing.
    static func estimate(
        mapping: MappingTable,
        at date: Date,
        routeSegments: [[CLLocationCoordinate2D]],
        stationByID: [String: RailStation]
    ) -> RailTrainObservation? {
        guard let state = mapping.position(at: date),
              let previous = stationByID[state.previous.stationID],
              let next = stationByID[state.next.stationID],
              routeSegments.contains(where: { $0.count > 1 }) else { return nil }
        let stationCoordinate = interpolatedCoordinate(from: previous.coordinate, to: next.coordinate, progress: state.progress)
        // A timetable marker is never allowed to fall back to its station
        // chord. If the exact line vector cannot cover the current hop, the
        // row is withheld until its geometry has been verified.
        guard let coordinate = RailRoutePathSnapper
            .snap(stationCoordinate, onto: routeSegments, maximumDistance: 3_000)?.coordinate else {
            return nil
        }
        let direction: RailTrainDirection = mapping.journey.direction
        return RailTrainObservation(
            train: .init(source: estimateSource, value: mapping.journey.trainID),
            lineID: mapping.journey.lineID,
            variantID: "timetable",
            direction: direction,
            position: .init(
                previousStationID: state.previous.stationID,
                nextStationID: state.next.stationID == state.previous.stationID ? nil : state.next.stationID,
                segmentProgress: state.progress,
                latitude: coordinate.latitude,
                longitude: coordinate.longitude
            ),
            observedAt: date,
            receivedAt: date,
            nextUpdateAt: date.addingTimeInterval(15),
            scheduleWindow: state.window,
            freshness: .fresh,
            status: .scheduleEstimate
        )
    }

    private static func interpolatedCoordinate(
        from previous: CLLocationCoordinate2D,
        to next: CLLocationCoordinate2D,
        progress: Double
    ) -> CLLocationCoordinate2D {
        let clamped = min(1, max(0, progress))
        return CLLocationCoordinate2D(
            latitude: previous.latitude + (next.latitude - previous.latitude) * clamped,
            longitude: previous.longitude + (next.longitude - previous.longitude) * clamped
        )
    }

}

/// Local schedule projection used while live lookup is deliberately disabled.
/// It consumes only explicit station-by-station KRIC rows. A line with
/// headway-only, incomplete, or absent source rows is omitted rather than
/// receiving a generated departure pattern.
final class BundledRailScheduleEstimateFeedClient: RailScheduleEstimateFeedClient, @unchecked Sendable {
    private let dataset: RailDataset
    private let timetableCatalog: RailTimetableCatalog?
    private let now: () -> Date
    private let calendar = RailTimetableServiceDay.koreanCalendar
    private let stationByID: [String: RailStation]
    private let routeSegmentsByLine: [String: [[CLLocationCoordinate2D]]]
    /// Compiling the first daily mapping touches every published stop.  Keep
    /// that one-time task off the main actor so splash, pinch, and Unity's
    /// render loop remain responsive while the timetable becomes available.
    private let workQueue = DispatchQueue(
        label: "com.taption.train.timetable",
        qos: .userInitiated
    )
    private var cachedServiceDate: Date?
    private var cachedMappingsByLine: [String: [RailScheduledTrainEstimator.MappingTable]] = [:]
    private var unavailableLineIDs: Set<String> = []

    init(
        dataset: RailDataset,
        timetableCatalog: RailTimetableCatalog? = nil,
        now: @escaping () -> Date = Date.init
    ) {
        self.dataset = dataset
        self.timetableCatalog = timetableCatalog
        self.now = now
        self.stationByID = Dictionary(grouping: dataset.stations, by: \.id).compactMapValues(\.first)
        self.routeSegmentsByLine = Dictionary(
            uniqueKeysWithValues: dataset.lines.map { line in
                let segments = (dataset.routeShapes?[line.id] ?? [])
                    .map { segment in
                        segment.compactMap { point -> CLLocationCoordinate2D? in
                            guard point.count == 2,
                                  point[0].isFinite,
                                  point[1].isFinite,
                                  (-90...90).contains(point[0]),
                                  (-180...180).contains(point[1]) else {
                                return nil
                            }
                            return CLLocationCoordinate2D(latitude: point[0], longitude: point[1])
                        }
                    }
                    .filter { $0.count > 1 }
                return (line.id, segments)
            }
        )
    }

    func fetchScheduleSnapshot(for lineIDs: Set<String>) async throws -> RailTrainFeedSnapshot {
        await withCheckedContinuation { continuation in
            workQueue.async { [weak self] in
                guard let self else {
                    continuation.resume(returning: .init(
                        source: RailScheduledTrainEstimator.estimateSource,
                        generatedAt: Date(),
                        isComplete: true,
                        trains: [],
                        coveredLineIDs: []
                    ))
                    return
                }
                continuation.resume(returning: self.makeScheduleSnapshot(for: lineIDs))
            }
        }
    }

    private func makeScheduleSnapshot(for lineIDs: Set<String>) -> RailTrainFeedSnapshot {
        let generatedAt = now()
        let requestedLineIDs = lineIDs.intersection(Set(dataset.lines.map(\.id)))
        let mappingsByLine = mappings(for: generatedAt, lineIDs: requestedLineIDs)
        var coveredLineIDs = Set<String>()
        var trains: [RailTrainObservation] = []

        for lineID in requestedLineIDs.sorted() {
            guard let mappings = mappingsByLine[lineID], !mappings.isEmpty,
                  let routeSegments = routeSegmentsByLine[lineID], !routeSegments.isEmpty else {
                continue
            }
            coveredLineIDs.insert(lineID)
            for mapping in mappings {
                guard let startAt = mapping.startAt,
                      let endAt = mapping.endAt,
                      generatedAt >= startAt,
                      generatedAt <= endAt,
                      let observation = RailScheduledTrainEstimator.estimate(
                        mapping: mapping,
                        at: generatedAt,
                        routeSegments: routeSegments,
                        stationByID: stationByID
                      ) else {
                    continue
                }
                trains.append(observation)
            }
        }

        return RailTrainFeedSnapshot(
            source: RailScheduledTrainEstimator.estimateSource,
            generatedAt: generatedAt,
            isComplete: true,
            trains: trains.sorted { $0.train < $1.train },
            coveredLineIDs: coveredLineIDs
        )
    }

    private func mappings(
        for date: Date,
        lineIDs: Set<String>
    ) -> [String: [RailScheduledTrainEstimator.MappingTable]] {
        let serviceDate = calendar.startOfDay(for: date)
        if cachedServiceDate != serviceDate {
            cachedServiceDate = serviceDate
            cachedMappingsByLine = [:]
            unavailableLineIDs = []
        }

        guard let timetableCatalog else { return [:] }
        let holidays = RailKoreanHolidayCalendar.dates(for: serviceDate, calendar: calendar)
        for line in dataset.lines where lineIDs.contains(line.id)
            && cachedMappingsByLine[line.id] == nil
            && !unavailableLineIDs.contains(line.id) {
            let rows = timetableCatalog.journeys(
                for: line.id,
                on: serviceDate,
                calendar: calendar,
                holidays: holidays
            )
            let mappings = rows.compactMap { row -> RailScheduledTrainEstimator.MappingTable? in
                let journey = row.scheduledJourney(on: serviceDate, calendar: calendar)
                return RailScheduledTrainEstimator.compileMappingTable(
                    journey: journey,
                    stationsByID: stationByID
                )
            }
            if !mappings.isEmpty {
                cachedMappingsByLine[line.id] = mappings
            } else {
                unavailableLineIDs.insert(line.id)
            }
        }
        return cachedMappingsByLine.filter { lineIDs.contains($0.key) }
    }
}

/// Applies a live sample as a bounded correction to the scheduled position.
/// A sample from another line, direction, or station pair is rejected; this
/// prevents a provider row from teleporting a train across a branch.
enum RailRealtimeScheduleCorrector {
    static func corrected(
        schedule: RailTrainObservation,
        realtime: RailTrainObservation,
        stationByID: [String: RailStation],
        maximumOffset: Double = 0.35
    ) -> RailTrainObservation {
        guard schedule.lineID == realtime.lineID,
              schedule.direction == realtime.direction,
              let scheduledPrevious = schedule.position.previousStationID,
              let scheduledNext = schedule.position.nextStationID,
              scheduledPrevious == realtime.position.previousStationID,
              scheduledNext == realtime.position.nextStationID,
              let liveProgress = realtime.position.segmentProgress,
              let previous = stationByID[scheduledPrevious],
              let next = stationByID[scheduledNext] else {
            return schedule
        }
        let baseline = schedule.position.segmentProgress ?? 0
        let delta = min(maximumOffset, max(-maximumOffset, liveProgress - baseline))
        let progress = min(1, max(0, baseline + delta))
        let coordinate = CLLocationCoordinate2D(
            latitude: previous.lat + (next.lat - previous.lat) * progress,
            longitude: previous.lon + (next.lon - previous.lon) * progress
        )
        return RailTrainObservation(
            train: realtime.train,
            lineID: schedule.lineID,
            variantID: realtime.variantID ?? schedule.variantID,
            direction: realtime.direction,
            position: .init(
                previousStationID: scheduledPrevious,
                nextStationID: scheduledNext,
                segmentID: realtime.position.segmentID ?? schedule.position.segmentID,
                segmentProgress: progress,
                latitude: coordinate.latitude,
                longitude: coordinate.longitude
            ),
            observedAt: realtime.observedAt,
            receivedAt: realtime.receivedAt,
            nextUpdateAt: realtime.nextUpdateAt,
            scheduleWindow: schedule.scheduleWindow,
            freshness: realtime.freshness,
            status: .realTime
        )
    }
}

private extension RailDirection {
    static let allCases: [RailDirection] = [.up, .down]
}
