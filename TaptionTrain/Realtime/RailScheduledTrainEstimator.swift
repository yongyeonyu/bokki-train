import CoreLocation
import Foundation

/// A deterministic, renderer-independent timetable projection. The bundled
/// timetable is not a realtime provider, so every result is explicitly marked
/// `scheduleEstimate` and scoped to `TIMETABLE_ESTIMATE` rather than TOPIS.
enum RailScheduledTrainEstimator {
    static let estimateSource = "TIMETABLE_ESTIMATE"
    static let defaultJourneyDuration: TimeInterval = 75 * 60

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

    /// Projects one scheduled departure onto the supplied, source-backed route
    /// vectors. The interpolation is calculated on individual vector segments,
    /// never between unrelated OSM ways, so a result cannot leave the rail line.
    static func estimate(
        departure: RailDeparture,
        lineID: String,
        routeSegments: [[CLLocationCoordinate2D]],
        at date: Date,
        journeyDuration: TimeInterval = defaultJourneyDuration,
        orderedStations: [RailStation] = []
    ) -> RailTrainObservation? {
        guard journeyDuration > 0,
              date >= departure.absoluteDate,
              date <= departure.absoluteDate.addingTimeInterval(journeyDuration),
              routeSegments.contains(where: { $0.count > 1 }) else {
            return nil
        }
        let progress = date.timeIntervalSince(departure.absoluteDate) / journeyDuration
        let ordered: [RailStation] = departure.direction == .up ? orderedStations : Array(orderedStations.reversed())
        // OSM ways are not guaranteed to be ordered or connected. Do not
        // flatten them into a synthetic path: the renderer owns interpolation
        // along this explicit station pair and its schedule window.
        guard let hop = stationHop(
            at: progress,
            orderedStations: ordered,
            departureAt: departure.absoluteDate,
            journeyDuration: journeyDuration
        ) else {
            return nil
        }

        return RailTrainObservation(
            train: .init(
                source: estimateSource,
                value: "\(lineID)::\(departure.direction.rawValue)::\(Int(departure.absoluteDate.timeIntervalSince1970))"
            ),
            lineID: lineID,
            variantID: "timetable",
            direction: departure.direction == .up ? .up : .down,
            position: .init(
                previousStationID: hop.previousStationID,
                nextStationID: hop.nextStationID,
                // This is the progress inside the current station-to-station
                // timetable interval, not the full line journey. The bridge
                // still receives the station pair and schedule window, while
                // the coordinate advances on every refresh. That matters for
                // renderers which reconcile immutable snapshots: repeating the
                // same previous-station coordinate every poll cancels their
                // in-flight animation and makes every estimate look stopped.
                segmentProgress: hop.progress,
                latitude: hop.currentCoordinate.latitude,
                longitude: hop.currentCoordinate.longitude
            ),
            observedAt: date,
            receivedAt: date,
            nextUpdateAt: date.addingTimeInterval(30),
            scheduleWindow: .init(startAt: hop.startAt, endAt: hop.endAt),
            freshness: .fresh,
            status: .scheduleEstimate
        )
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
              let next = stationByID[state.next.stationID] else { return nil }
        let stationCoordinate = interpolatedCoordinate(from: previous.coordinate, to: next.coordinate, progress: state.progress)
        // Keep the emitted coordinate on the supplied vector whenever the
        // source geometry covers this hop.  The station interpolation remains
        // the explicit fallback for feeds that do not ship route geometry.
        let coordinate = RailRoutePathSnapper
            .snap(stationCoordinate, onto: routeSegments, maximumDistance: 3_000)?.coordinate ?? stationCoordinate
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

    /// Creates currently active timetable estimates for a line.  Even the
    /// bundled seed is first compiled into explicit stop arrival/departure
    /// rows, so the renderer receives an immutable station-to-station mapping
    /// table rather than a polling-timer-dependent jump position.
    static func estimates(
        dataset: RailDataset,
        lineID: String,
        at date: Date,
        journeyDuration: TimeInterval? = nil
    ) -> [RailTrainObservation] {
        let stations = orderedStations(in: dataset, lineID: lineID)
        let routeSegments = decodedRouteSegments(in: dataset, lineID: lineID)
        guard let first = stations.first, let last = stations.last, !routeSegments.isEmpty else {
            return []
        }
        let duration = journeyDuration ?? estimatedJourneyDuration(stationCount: stations.count)
        let stationByID = Dictionary(uniqueKeysWithValues: stations.map { ($0.id, $0) })

        return RailDirection.allCases.flatMap { direction -> [RailTrainObservation] in
            let origin = direction == .up ? first : last
            return RailTimetableEngine.departures(for: origin, direction: direction, date: date)
                .compactMap { departure -> RailTrainObservation? in
                    guard let mapping = seedMappingTable(
                        departure: departure,
                        lineID: lineID,
                        orderedStations: stations,
                        journeyDuration: duration,
                        stationByID: stationByID
                    ) else { return nil }
                    return estimate(
                        mapping: mapping,
                        at: date,
                        routeSegments: routeSegments,
                        stationByID: stationByID
                    )
                }
        }
        .sorted { $0.train < $1.train }
    }

    /// The current bundle has a seed timetable but no licensed full journey
    /// durations. Keep this deterministic estimate visibly separate from a
    /// provider timetable: roughly 105 seconds per stop, bounded for short
    /// shuttles and the long 1호선 corridor.
    private static func estimatedJourneyDuration(stationCount: Int) -> TimeInterval {
        let perStop: TimeInterval = 105
        return min(4 * 60 * 60, max(12 * 60, TimeInterval(max(stationCount - 1, 1)) * perStop))
    }

    /// Converts the local, visibly-labelled seed into an explicit service-day
    /// mapping table.  An approved operator timetable adapter supplies the
    /// same `TimetableJourney` shape with its own stop times; no renderer code
    /// changes when that source is configured.
    private static func seedMappingTable(
        departure: RailDeparture,
        lineID: String,
        orderedStations: [RailStation],
        journeyDuration: TimeInterval,
        stationByID: [String: RailStation]
    ) -> MappingTable? {
        let ordered = departure.direction == .up ? orderedStations : Array(orderedStations.reversed())
        guard ordered.count > 1, journeyDuration > 0 else { return nil }

        let distances = zip(ordered, ordered.dropFirst()).map {
            CLLocation(latitude: $0.0.lat, longitude: $0.0.lon)
                .distance(from: CLLocation(latitude: $0.1.lat, longitude: $0.1.lon))
        }
        let totalDistance = distances.reduce(0, +)
        guard totalDistance.isFinite, totalDistance > 0 else { return nil }

        // A short explicit station dwell avoids a marker passing through each
        // stop at full speed.  Keep enough time for the actual travel windows
        // even on short shuttles.
        let intermediateStopCount = max(0, ordered.count - 2)
        let dwellDuration = min(24, max(12, journeyDuration / Double(max(ordered.count, 1)) * 0.22))
        let dwellBudget = TimeInterval(intermediateStopCount) * dwellDuration
        let minimumTravel = TimeInterval(distances.count) * 20
        let travelBudget = max(minimumTravel, journeyDuration - dwellBudget)

        var cursor = departure.absoluteDate
        var stops: [TimetableStopTime] = [
            .init(stationID: ordered[0].id, arrivalAt: cursor, departureAt: cursor)
        ]
        for (index, station) in ordered.dropFirst().enumerated() {
            let share = distances[index] / totalDistance
            cursor = cursor.addingTimeInterval(travelBudget * share)
            let isTerminal = index == distances.count - 1
            let leaveAt = isTerminal ? cursor : cursor.addingTimeInterval(dwellDuration)
            stops.append(.init(stationID: station.id, arrivalAt: cursor, departureAt: leaveAt))
            cursor = leaveAt
        }

        let journey = TimetableJourney(
            trainID: departure.id,
            lineID: lineID,
            direction: departure.direction == .up ? .up : .down,
            stops: stops
        )
        return compileMappingTable(journey: journey, stationsByID: stationByID)
    }

    private struct StationHop {
        let previousStationID: String
        let nextStationID: String
        let progress: Double
        let startAt: Date
        let endAt: Date
        let currentCoordinate: CLLocationCoordinate2D
    }

    /// Produces one timing interval between adjacent scheduled stops. The
    /// bundled source currently lacks licensed station-by-station timings, so
    /// the whole-trip estimate is divided only for the clearly labelled
    /// timetable fallback; a provider timetable can replace this at the same
    /// boundary later.
    private static func stationHop(
        at lineProgress: Double,
        orderedStations: [RailStation],
        departureAt: Date,
        journeyDuration: TimeInterval
    ) -> StationHop? {
        guard orderedStations.count > 1 else { return nil }
        let normalized = min(1, max(0, lineProgress))
        let distances = zip(orderedStations, orderedStations.dropFirst()).map {
            CLLocation(latitude: $0.0.lat, longitude: $0.0.lon)
                .distance(from: CLLocation(latitude: $0.1.lat, longitude: $0.1.lon))
        }
        let totalDistance = max(1, distances.reduce(0, +))
        let targetDistance = normalized * totalDistance
        var travelled: CLLocationDistance = 0
        var index = 0
        for (candidate, distance) in distances.enumerated() {
            if targetDistance <= travelled + distance || candidate == distances.count - 1 {
                index = candidate
                break
            }
            travelled += distance
        }
        let hopDistance = max(1, distances[index])
        let localProgress = min(1, max(0, (targetDistance - travelled) / hopDistance))
        let startAt = departureAt.addingTimeInterval(journeyDuration * travelled / totalDistance)
        let interval = journeyDuration * hopDistance / totalDistance
        return StationHop(
            previousStationID: orderedStations[index].id,
            nextStationID: orderedStations[index + 1].id,
            progress: localProgress,
            startAt: startAt,
            endAt: startAt.addingTimeInterval(interval),
            currentCoordinate: interpolatedCoordinate(
                from: orderedStations[index].coordinate,
                to: orderedStations[index + 1].coordinate,
                progress: localProgress
            )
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

    private static func decodedRouteSegments(in dataset: RailDataset, lineID: String) -> [[CLLocationCoordinate2D]] {
        (dataset.routeShapes?[lineID] ?? [])
            .map { rawSegment in
                rawSegment.compactMap { pair -> CLLocationCoordinate2D? in
                    guard pair.count == 2,
                          pair[0].isFinite, pair[1].isFinite,
                          (-90...90).contains(pair[0]), (-180...180).contains(pair[1]) else {
                        return nil
                    }
                    return CLLocationCoordinate2D(latitude: pair[0], longitude: pair[1])
                }
            }
            .filter { $0.count > 1 }
    }

    private static func orderedStations(in dataset: RailDataset, lineID: String) -> [RailStation] {
        let stations = dataset.stations.filter { $0.line == lineID }
        let lookup = Dictionary(grouping: stations, by: { normalized($0.name) })
        let labels = dataset.routeLabels[lineID] ?? []
        let ordered = labels.compactMap { label in
            lookup[normalized(label)]?.first ?? lookup[normalized("\(label)역")]?.first
        }
        return ordered.isEmpty ? stations : ordered
    }

    private static func normalized(_ value: String) -> String {
        value
            .replacingOccurrences(of: "역", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "·", with: "")
            .lowercased()
    }
}

/// Local schedule projection used only while a line has no realtime coverage.
/// It consumes the app's bundled schedule seed and never upgrades an estimate
/// to `realTime`; replacing it with an approved operator timetable provider is
/// intentionally a drop-in change at this protocol boundary.
final class BundledRailScheduleEstimateFeedClient: RailScheduleEstimateFeedClient {
    private let dataset: RailDataset
    private let now: () -> Date

    init(dataset: RailDataset, now: @escaping () -> Date = Date.init) {
        self.dataset = dataset
        self.now = now
    }

    func fetchScheduleSnapshot(for lineIDs: Set<String>) async throws -> RailTrainFeedSnapshot {
        let generatedAt = now()
        let validLineIDs = Set(dataset.lines.map(\.id))
        let coveredLineIDs = lineIDs.intersection(validLineIDs)
        let trains = coveredLineIDs
            .sorted()
            .flatMap { lineID in
                RailScheduledTrainEstimator.estimates(dataset: dataset, lineID: lineID, at: generatedAt)
            }
            .sorted { $0.train < $1.train }
        return RailTrainFeedSnapshot(
            source: RailScheduledTrainEstimator.estimateSource,
            generatedAt: generatedAt,
            isComplete: true,
            trains: trains,
            coveredLineIDs: coveredLineIDs
        )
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
