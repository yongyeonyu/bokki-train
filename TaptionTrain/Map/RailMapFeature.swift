import CoreLocation
import MapKit
import SwiftUI
import UIKit

struct RailLine: Decodable, Identifiable, Equatable {
    let id: String
    let title: String
    let colorHex: String
}

/// A visual vehicle profile used by the 3D game-style renderer. Car counts
/// are representative formations for the line family; individual operators
/// can mix series and formations, so the UI does not present these as a live
/// fleet inventory.
struct RailVehicleSpec: Identifiable, Equatable {
    let id: String
    let title: String
    let operatorName: String
    let lineIDs: [String]
    let carCount: Int
    let bodyHex: String
    let accentHex: String
    let designNote: String
    let sourceURL: String
    let isExpress: Bool
}

struct RailServiceVariant: Identifiable, Equatable {
    let id: String
    let title: String
    let lineID: String
    let stationNames: [String]
    let carCount: Int
    let bodyHex: String
    let accentHex: String
    let designNote: String
    let sourceURL: String
    let isExpress: Bool
}

struct RailStation: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let line: String
    let lat: Double
    let lon: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    var displayName: String {
        name.hasSuffix("역") ? name : "\(name)역"
    }
}

struct RailDataset: Decodable {
    let bundleDate: String
    let license: String
    let lines: [RailLine]
    let routeLabels: [String: [String]]
    let stations: [RailStation]
    let routeShapes: [String: [[[Double]]]]?
    let routeShapeSources: [String: [String]]?
    let shapeSource: String?
    let colorSource: String?

    var lineByID: [String: RailLine] {
        Dictionary(uniqueKeysWithValues: lines.map { ($0.id, $0) })
    }
}

private struct RailStationOverrideCatalog: Decodable {
    let stations: [RailStation]
}

final class RailFeatureModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var dataset = RailDataLoader.load()
    /// The KRIC binary is loaded once and then queried by service day.  A
    /// missing/corrupt bundle stays visibly unavailable; it never falls back
    /// to the old generated departure pattern.
    private(set) lazy var timetableCatalog: RailTimetableCatalog? = RailTimetableCatalogLoader.loadBundledCatalog()
    @Published var selectedStation: RailStation?
    @Published var selectedDate = RailPlaybackClock.shared.now()
    @Published var query = ""
    @Published private(set) var currentLocation: CLLocationCoordinate2D?
    @Published private(set) var permissionMessage: String?
    @Published private(set) var lastDataRefresh = Date()
    @Published private(set) var locationVersion = UUID()
    /// A single immutable snapshot is published per provider update. The map
    /// consumes its ID diff; animation never mutates this value every frame.
    @Published private(set) var realtimeSnapshot: RailTrainFeedSnapshot?
    @Published private(set) var realtimeFeedState: RailRealtimeFeedState = .notConfigured
    @Published private(set) var realtimeRevision = 0
    @Published private(set) var mapViewportDescription = "확대 1.00, 이동 0 0"
    @Published private(set) var routeOrigin: RailStation?
    @Published private(set) var routeDestination: RailStation?
    @Published private(set) var routeOptions: [RailRouteOption] = []
    @Published private(set) var selectedRouteOptionID: String?
    @Published private(set) var routeResult: RailJourneyResult?
    /// Watch-mode line filter. An empty set means every line is shown, which
    /// keeps the normal home map unfiltered without a separate flag.
    @Published private(set) var watchedLineIDs: Set<String> = []

    private let manager = CLLocationManager()
    private let lastLocationKey = "TaptionTrain.lastLocation"
    private let zoomKey = "TaptionTrain.lastZoomDistance"
    private let calendar = RailTimetableServiceDay.koreanCalendar
    private var decodedRouteShapeCache: [String: [[CLLocationCoordinate2D]]] = [:]
    private var lastPersistedZoomDistance: CLLocationDistance?
    /// Built once at init. Route planning and realtime snapping both look up
    /// stations by ID on every pass, so this must not be a re-derived
    /// dictionary.
    private let stationByID: [String: RailStation]
    /// stationID -> interchange cluster, and cluster -> every line serving it.
    /// Both are built once so describing a station complex is a dictionary
    /// lookup rather than a scan over all 1,049 stations.
    private let clusterKeyByStationID: [String: String]
    private let lineIDsByClusterKey: [String: Set<String>]
    /// Stations that share a complex with at least one other line. Precomputed
    /// because the renderers ask this once per station on every rebuild.
    private let transferStationIDSet: Set<String>

    override init() {
        let dataset = RailDataLoader.load()
        stationByID = Dictionary(grouping: dataset.stations, by: \.id).compactMapValues(\.first)

        let index = RailStationComplex.index(for: dataset.stations)
        clusterKeyByStationID = index.keyByStationID
        lineIDsByClusterKey = index.lineIDsByCluster
        transferStationIDSet = index.transferStationIDs

        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.distanceFilter = 25
    }

    var initialCenter: CLLocationCoordinate2D {
        if isLocationDenied, let last = persistedLocation {
            return last
        }
        return CLLocationCoordinate2D(latitude: 37.5547, longitude: 126.9707)
    }

    var initialDistance: CLLocationDistance {
        let stored = UserDefaults.standard.double(forKey: zoomKey)
        return stored > 0 ? stored : 6_000
    }

    var bundleDateText: String {
        "기준일 \(dataset.bundleDate)"
    }

    var timetableSourceText: String {
        timetableCatalog?.source ?? "확정 시간표 원본 미확보"
    }

    var hasVerifiedTimetable: Bool {
        timetableCatalog != nil
    }

    var timetableCoveredLineIDs: Set<String> {
        Set(timetableCatalog?.journeys.map(\.lineID) ?? [])
    }

    var timetableCoverageText: String {
        "시간표 \(timetableCoveredLineIDs.count)/\(dataset.lines.count)노선"
    }

    var filteredStations: [RailStation] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return Array(
            dataset.stations
                .filter { $0.displayName.localizedCaseInsensitiveContains(trimmed) }
                .prefix(12)
        )
    }

    var selectedRouteLine: String? {
        selectedStation?.line
    }

    var activeRouteLineIDs: Set<String> {
        if let routeResult {
            return Set(routeResult.legs.map(\.line))
        }
        if let selectedRouteLine {
            return [selectedRouteLine]
        }
        return []
    }

    var activeRouteStationIDs: Set<String> {
        if let routeResult {
            return Set(routeResult.legs.flatMap { $0.stations.map(\.id) })
        }
        guard let selectedRouteLine else { return [] }
        return Set(dataset.stations.filter { $0.line == selectedRouteLine }.map(\.id))
    }

    var hasActiveRoute: Bool {
        !activeRouteLineIDs.isEmpty
    }

    func startLocationFlow() {
        guard !ProcessInfo.processInfo.arguments.contains("-UITestDisableLocation") else {
            currentLocation = initialCenter
            locationVersion = UUID()
            return
        }

        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            permissionMessage = nil
            manager.startUpdatingLocation()
        case .denied, .restricted:
            useDeniedLocationFallback()
        @unknown default:
            useDeniedLocationFallback()
        }
    }

    func recenterOnCurrentLocation() {
        locationVersion = UUID()
    }

    /// Applies one provider snapshot without rebuilding any static map layer.
    /// A partial snapshot keeps the provider's previous trains; a complete
    /// snapshot removes only trains belonging to that same provider.
    func applyRealtimeSnapshot(
        _ snapshot: RailTrainFeedSnapshot,
        receivedAt: Date = Date(),
        freshnessPolicy: RailTrainFreshnessPolicy = .default
    ) {
        let previous = Dictionary(
            grouping: realtimeSnapshot?.trains ?? [],
            by: \.train
        ).compactMapValues(\.first)
        let diff = RailTrainDeltaReconciler.reconcile(
            previous: previous,
            snapshot: snapshot,
            now: receivedAt,
            freshnessPolicy: freshnessPolicy
        )
        let current = diff.current.values.sorted { $0.train < $1.train }
        realtimeSnapshot = RailTrainFeedSnapshot(
            source: snapshot.source,
            generatedAt: snapshot.generatedAt,
            isComplete: snapshot.isComplete,
            trains: current
        )
        realtimeFeedState = Self.feedState(
            for: current,
            now: receivedAt,
            policy: RailRealtimePollingPolicy(
                foregroundInterval: freshnessPolicy.freshFor,
                backgroundInterval: 60,
                staleAfter: freshnessPolicy.staleAfter,
                unavailableAfter: max(freshnessPolicy.staleAfter, 120)
            )
        )
        realtimeRevision &+= 1
    }

    func setRealtimeFeedState(_ state: RailRealtimeFeedState) {
        realtimeFeedState = state
    }

    // MARK: - Watch-mode line filter

    /// True when the watch screen has narrowed the map to specific lines.
    var isFilteringTrains: Bool { !watchedLineIDs.isEmpty }

    /// Whether a train should be drawn on the rail world. Both renderers call
    /// this so the filter is applied once, in the model, rather than being
    /// reimplemented per surface.
    func isTrainVisible(_ observation: RailTrainObservation) -> Bool {
        watchedLineIDs.isEmpty || watchedLineIDs.contains(observation.lineID)
    }

    var visibleTrainObservations: [RailTrainObservation] {
        (realtimeSnapshot?.trains ?? []).filter(isTrainVisible)
    }

    func setWatchedLineIDs(_ lineIDs: Set<String>) {
        let known = lineIDs.intersection(Set(dataset.lines.map(\.id)))
        guard known != watchedLineIDs else { return }
        watchedLineIDs = known
    }

    func clearWatchedLines() {
        guard !watchedLineIDs.isEmpty else { return }
        watchedLineIDs = []
    }

    /// Lines that currently have at least one train, ordered by line ID. The
    /// watch screen uses this so it never offers a filter that would blank the
    /// map.
    var linesWithActiveTrains: [RailLine] {
        let active = Set((realtimeSnapshot?.trains ?? []).map(\.lineID))
        return dataset.lines.filter { active.contains($0.id) }
    }

    // MARK: - Route state

    /// Distinguishes "no endpoints chosen yet" from "endpoints chosen but no
    /// connection exists", so the route screen can explain the failure instead
    /// of showing an empty list.
    var hasRouteEndpoints: Bool { routeOrigin != nil && routeDestination != nil }

    var isRouteUnavailable: Bool {
        hasRouteEndpoints && routeOrigin?.id != routeDestination?.id && routeOptions.isEmpty
    }

    var isSameStationRoute: Bool {
        hasRouteEndpoints && routeOrigin?.id == routeDestination?.id
    }

    func setMapViewportDescription(_ description: String) {
        guard mapViewportDescription != description else { return }
        mapViewportDescription = description
    }

    func setRouteEndpoint(_ station: RailStation, endpoint: RailRouteEndpoint) {
        switch endpoint {
        case .origin:
            routeOrigin = station
        case .destination:
            routeDestination = station
        }
        routeOptions = makeRouteOptions()
        selectedRouteOptionID = nil
        routeResult = nil
        selectedStation = nil
    }

    func selectRouteOption(_ option: RailRouteOption) {
        guard routeOptions.contains(where: { $0.id == option.id }) else { return }
        selectedRouteOptionID = option.id
        routeResult = option.result
    }

    func clearRoute() {
        routeOrigin = nil
        routeDestination = nil
        routeOptions = []
        selectedRouteOptionID = nil
        routeResult = nil
    }

    private func makeRouteOptions() -> [RailRouteOption] {
        guard let routeOrigin, let routeDestination else { return [] }
        return RailRoutePlanner.options(
            from: routeOrigin,
            to: routeDestination,
            dataset: dataset
        )
    }

    var realtimeTrainCount: Int {
        realtimeSnapshot?.trains.count ?? 0
    }

    var realTimeTrainCount: Int {
        realtimeSnapshot?.trains.filter { $0.status == .realTime }.count ?? 0
    }

    var scheduleEstimateTrainCount: Int {
        realtimeSnapshot?.trains.filter { $0.status == .scheduleEstimate }.count ?? 0
    }

    var realtimeStatusText: String {
        let live = realTimeTrainCount
        let estimated = scheduleEstimateTrainCount
        if live > 0, estimated > 0 {
            return "실시간 \(live)대 · 시간표 운행 \(estimated)대 · \(timetableCoverageText)"
        }
        if live > 0 {
            return "실시간 \(live)대"
        }
        if estimated > 0 {
            return "시간표 운행 \(estimated)대 · \(timetableCoverageText)"
        }
        switch realtimeFeedState {
        case .notConfigured:
            return "실시간 연결 준비 중"
        case .connecting:
            return "실시간 확인 중"
        case .live:
            return "실시간 없음"
        case .stale:
            return "실시간 갱신 지연"
        case .unavailable:
            return "실시간 정보 없음"
        }
    }

    /// Converts provider station/segment progress to a map coordinate. A
    /// provider may send an exact coordinate; station interpolation is only a
    /// fallback and must remain labelled as an estimate by the UI.
    func coordinate(for observation: RailTrainObservation) -> CLLocationCoordinate2D? {
        // Timetable estimates already carry a position projected onto the
        // source-backed route vector.  Keep that coordinate when it can be
        // safely associated with this line; rebuilding a station-to-station
        // chord here can jump across a bend or onto the wrong branch.
        if observation.status == .scheduleEstimate,
           let supplied = observation.position.coordinate,
           let segments = routeShapeSegmentsIfAvailable(for: observation.lineID),
           RailRoutePathSnapper.snap(supplied, onto: segments, maximumDistance: 250) != nil {
            return supplied
        }

        // When an operation feed gives both endpoints and progress, prefer
        // those authoritative rail points over a station-only snapshot. This
        // is what lets the renderer animate between stations instead of
        // appearing frozen at the last reported station.
        if let previousID = observation.position.previousStationID,
           let nextID = observation.position.nextStationID,
           let previous = stationByID[previousID],
           let next = stationByID[nextID],
           let progress = observation.position.segmentProgress {
            return CLLocationCoordinate2D(
                latitude: previous.lat + (next.lat - previous.lat) * progress,
                longitude: previous.lon + (next.lon - previous.lon) * progress
            )
        }
        if let coordinate = observation.position.coordinate {
            return coordinate
        }
        if let stationID = observation.position.stationID {
            return stationByID[stationID]?.coordinate
        }
        return nil
    }

    private func routeShapeSegmentsIfAvailable(for lineID: String) -> [[CLLocationCoordinate2D]]? {
        let segments = routeShapeSegments(for: lineID)
        return segments.isEmpty ? nil : segments
    }

    /// Returns a renderer coordinate projected onto the bundled vector route.
    /// Provider GPS points can be a few metres off the track; the map must not
    /// draw those raw points outside the line, so the last step is always a
    /// nearest-point projection against that train's service line.
    func routeSnappedCoordinate(for observation: RailTrainObservation) -> CLLocationCoordinate2D? {
        guard let raw = coordinate(for: observation) else { return nil }
        let segments = routeShapeSegments(for: observation.lineID)
        return RailRouteGeometry.nearestPoint(to: raw, in: segments)
    }

    private static func feedState(
        for trains: [RailTrainObservation],
        now: Date,
        policy: RailRealtimePollingPolicy
    ) -> RailRealtimeFeedState {
        guard !trains.isEmpty else { return .live }
        let latest = trains.map(\.observedAt).max() ?? .distantPast
        let age = now.timeIntervalSince(latest)
        if age > policy.unavailableAfter { return .unavailable }
        if age > policy.staleAfter { return .stale }
        return .live
    }

    func persistZoomDistance(_ distance: CLLocationDistance) {
        guard distance.isFinite, distance > 0 else { return }
        if let lastPersistedZoomDistance,
           abs(distance - lastPersistedZoomDistance) / max(lastPersistedZoomDistance, 1) < 0.05 {
            return
        }
        lastPersistedZoomDistance = distance
        UserDefaults.standard.set(distance, forKey: zoomKey)
    }

    func openLocationSettings() {
        let url: URL?
        if CLLocationManager.locationServicesEnabled() {
            url = URL(string: UIApplication.openSettingsURLString)
        } else {
            url = URL(string: "App-Prefs:Privacy&path=LOCATION")
                ?? URL(string: UIApplication.openSettingsURLString)
        }

        if let url {
            UIApplication.shared.open(url)
        }
    }

    func isStationActive(_ station: RailStation) -> Bool {
        guard hasActiveRoute else { return false }
        return activeRouteStationIDs.contains(station.id)
    }

    func lineColor(_ lineID: String) -> UIColor {
        UIColor(hex: dataset.lineByID[lineID]?.colorHex ?? "#8b949e")
    }

    func routeStations(for lineID: String) -> [RailStation] {
        let labels = dataset.routeLabels[lineID] ?? []
        guard !labels.isEmpty else {
            return dataset.stations.filter { $0.line == lineID }
        }

        let rows = dataset.stations.filter { $0.line == lineID }
        let lookup = Dictionary(grouping: rows, by: { RailDataLoader.normalized($0.name) })
        return labels.compactMap { label in
            lookup[RailDataLoader.normalized(label)]?.first
                ?? lookup[RailDataLoader.normalized("\(label)역")]?.first
        }
    }

    func routeShapeSegments(for lineID: String) -> [[CLLocationCoordinate2D]] {
        if let cached = decodedRouteShapeCache[lineID] {
            return cached
        }

        let shapeSegments = dataset.routeShapes?[lineID] ?? []
        let decodedSegments = shapeSegments
            .map { segment in
                segment.compactMap { pair -> CLLocationCoordinate2D? in
                    guard pair.count == 2 else { return nil }
                    return CLLocationCoordinate2D(latitude: pair[0], longitude: pair[1])
                }
            }
            .filter { $0.count > 1 }

        if !decodedSegments.isEmpty {
            decodedRouteShapeCache[lineID] = decodedSegments
            return decodedSegments
        }

        let fallback = routeStations(for: lineID).map(\.coordinate)
        let result = fallback.count > 1 ? [fallback] : []
        decodedRouteShapeCache[lineID] = result
        return result
    }

    /// Resolves a station ID against the loaded dataset. Returns nil rather
    /// than a placeholder, so callers can distinguish "unknown ID" from a real
    /// station.
    func station(id: String) -> RailStation? {
        stationByID[id]
    }

    /// Walking-distance neighbours of a station, measured on the same
    /// equirectangular projection the route snapper uses. Tour content is
    /// built from real coordinates rather than a hand-maintained adjacency
    /// list, so it cannot drift from the bundled dataset.
    ///
    /// Rows belonging to the origin's own interchange complex are excluded.
    /// Each line of a complex carries its own station row — 서울역 alone has
    /// four — and they sit a few tens of metres apart, so without this filter
    /// the list showed "서울역" four times as a place you could walk to from
    /// 서울역. Those rows are the same station, not neighbours.
    func nearestStations(
        to station: RailStation,
        withinMeters limit: CLLocationDistance = 1_500,
        limit count: Int = 6
    ) -> [(station: RailStation, distanceMeters: CLLocationDistance)] {
        guard station.lat.isFinite, station.lon.isFinite else { return [] }
        let origin = CLLocation(latitude: station.lat, longitude: station.lon)
        let originComplex = complexKey(for: station)
        return dataset.stations
            .lazy
            .filter { $0.id != station.id && self.complexKey(for: $0) != originComplex }
            .compactMap { candidate -> (station: RailStation, distanceMeters: CLLocationDistance)? in
                guard candidate.lat.isFinite, candidate.lon.isFinite else { return nil }
                let distance = origin.distance(
                    from: CLLocation(latitude: candidate.lat, longitude: candidate.lon)
                )
                guard distance.isFinite, distance <= limit else { return nil }
                return (candidate, distance)
            }
            .sorted { $0.distanceMeters < $1.distanceMeters }
            .prefix(count)
            .map { $0 }
    }

    /// Every distinct line serving the station's name-and-position cluster.
    /// Used by the tour screen to describe a station complex without relying
    /// on a separate transfer table.
    func linesServing(_ station: RailStation) -> [RailLine] {
        guard let lineIDs = lineIDsByClusterKey[complexKey(for: station)] else { return [] }
        return dataset.lines.filter { lineIDs.contains($0.id) }
    }

    /// Number of distinct lines at the station's complex. O(1), so it is safe
    /// to call once per row while filtering a list.
    func servingLineCount(_ station: RailStation) -> Int {
        lineIDsByClusterKey[complexKey(for: station)]?.count ?? 0
    }

    /// The complex a station belongs to. Falls back to a name-and-ID key for a
    /// station that is not in the loaded dataset, which keeps the accessors
    /// total instead of crashing on unknown input.
    func complexKey(for station: RailStation) -> String {
        clusterKeyByStationID[station.id]
            ?? "\(RailDataLoader.normalized(station.name))#\(station.id)"
    }

    /// Whether the station shares a complex with at least one other line, i.e.
    /// whether it is drawn as a transfer marker. O(1).
    func isTransferStation(_ station: RailStation) -> Bool {
        transferStationIDSet.contains(station.id)
    }

    func routeEndLabels(for station: RailStation) -> (up: String, down: String) {        let rows = routeStations(for: station.line)
        guard let index = rows.firstIndex(where: { $0.id == station.id }),
              let first = rows.first,
              let last = rows.last else {
            return ("상행", "하행")
        }
        let up = index > rows.count / 2 ? first.displayName : last.displayName
        let down = index > rows.count / 2 ? last.displayName : first.displayName
        return ("상행 · \(up)행", "하행 · \(down)행")
    }

    func dayType(for date: Date) -> String {
        switch RailKoreanHolidayCalendar.serviceDay(for: date, calendar: calendar) {
        case .weekday: return "평일"
        case .saturday: return "토요일"
        case .sunday: return "일요일"
        case .holiday: return "공휴일"
        }
    }

    func timetableDepartures(
        for station: RailStation,
        direction: RailDirection,
        date: Date
    ) -> [RailDeparture] {
        guard let timetableCatalog else { return [] }
        let days = RailKoreanHolidayCalendar.dates(for: date, calendar: calendar)
        let acceptedDirections: Set<RailTrainDirection> = direction == .up
            ? [.up, .clockwise]
            : [.down, .counterclockwise]

        return timetableCatalog
            .journeys(for: station.line, on: date, calendar: calendar, holidays: days)
            .filter { acceptedDirections.contains($0.direction) }
            .compactMap { journey -> RailDeparture? in
                // The final stop is an arrival/termination, not a departure.
                guard let stop = journey.stops.dropLast().first(where: { $0.stationID == station.id }) else {
                    return nil
                }
                return RailDeparture(
                    id: "\(journey.lineID)|\(journey.serviceDay.rawValue)|\(journey.trainID)|\(station.id)|\(stop.stationSequence)",
                    direction: direction,
                    absoluteDate: stop.departure.date(on: date, calendar: calendar)
                )
            }
            .sorted { $0.absoluteDate < $1.absoluteDate }
    }

    func timetableServiceBoundaries(
        for station: RailStation,
        direction: RailDirection,
        date: Date
    ) -> [RailTimetableServiceBoundary] {
        guard let timetableCatalog else { return [] }
        let acceptedDirections: Set<RailTrainDirection> = direction == .up
            ? [.up, .clockwise]
            : [.down, .counterclockwise]
        return timetableCatalog.serviceBoundaries(
            for: station.line,
            on: date,
            calendar: calendar,
            holidays: RailKoreanHolidayCalendar.dates(for: date, calendar: calendar)
        )
        .filter { acceptedDirections.contains($0.direction) }
    }

    func timetableStation(for id: String) -> RailStation? {
        stationByID[id]
    }

    func timetableAvailabilityText(for station: RailStation, date: Date) -> String {
        guard hasVerifiedTimetable else { return "시간표 원본 미확보" }
        return timetableCatalog?.journeys(
            for: station.line,
            on: date,
            calendar: calendar,
            holidays: RailKoreanHolidayCalendar.dates(for: date, calendar: calendar)
        ).isEmpty == false
            ? "KRIC 확정 시간표"
            : "해당 노선 개별 시각 미제공"
    }

    func moveSelectedDate(days: Int) {
        guard let next = calendar.date(byAdding: .day, value: days, to: selectedDate),
              let lower = calendar.date(from: DateComponents(year: 2026, month: 8, day: 1)),
              let upper = calendar.date(from: DateComponents(year: 2026, month: 12, day: 31)),
              next >= lower,
              next <= upper else {
            return
        }
        selectedDate = next
    }

    func moveSelectedDateToToday() {
        selectedDate = RailPlaybackClock.shared.now()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        startLocationFlow()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.last?.coordinate else { return }
        currentLocation = coordinate
        persistedLocation = coordinate
        permissionMessage = nil
        locationVersion = UUID()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if currentLocation == nil {
            currentLocation = persistedLocation
        }
    }

    private var isLocationDenied: Bool {
        manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted
    }

    private func useDeniedLocationFallback() {
        permissionMessage = "위치 권한이 꺼져 있어 마지막 위치 기준으로 표시합니다."
        currentLocation = currentLocation ?? persistedLocation ?? initialCenter
        locationVersion = UUID()
    }

    private var persistedLocation: CLLocationCoordinate2D? {
        get {
            guard let values = UserDefaults.standard.array(forKey: lastLocationKey) as? [Double],
                  values.count == 2 else {
                return nil
            }
            return CLLocationCoordinate2D(latitude: values[0], longitude: values[1])
        }
        set {
            guard let newValue else { return }
            UserDefaults.standard.set([newValue.latitude, newValue.longitude], forKey: lastLocationKey)
        }
    }
}

/// Small, allocation-free geometry helper used only at realtime snapshot
/// cadence. It works in a local equirectangular projection, which is accurate
/// enough for nearest-track selection over the 수도권/천안 extent and keeps
/// provider coordinates intact in the decoder/model layer.
enum RailRouteGeometry {
    static func nearestPoint(
        to coordinate: CLLocationCoordinate2D,
        in segments: [[CLLocationCoordinate2D]]
    ) -> CLLocationCoordinate2D? {
        guard coordinate.latitude.isFinite, coordinate.longitude.isFinite else {
            return nil
        }

        let latitudeScale = cos(coordinate.latitude * .pi / 180)
        guard latitudeScale.isFinite, latitudeScale > 0 else { return nil }

        func project(_ value: CLLocationCoordinate2D) -> (x: Double, y: Double) {
            (value.longitude * latitudeScale, value.latitude)
        }

        let target = project(coordinate)
        var bestDistance = Double.greatestFiniteMagnitude
        var best: CLLocationCoordinate2D?

        for segment in segments where segment.count > 1 {
            for (first, second) in zip(segment, segment.dropFirst()) {
                let a = project(first)
                let b = project(second)
                let dx = b.x - a.x
                let dy = b.y - a.y
                let lengthSquared = dx * dx + dy * dy
                let t: Double
                if lengthSquared > 0 {
                    t = min(1, max(0, ((target.x - a.x) * dx + (target.y - a.y) * dy) / lengthSquared))
                } else {
                    t = 0
                }

                let projectedX = a.x + dx * t
                let projectedY = a.y + dy * t
                let distance = (target.x - projectedX) * (target.x - projectedX)
                    + (target.y - projectedY) * (target.y - projectedY)
                guard distance < bestDistance else { continue }
                bestDistance = distance
                best = CLLocationCoordinate2D(
                    latitude: projectedY,
                    longitude: projectedX / latitudeScale
                )
            }
        }
        return best
    }
}

enum RailDataLoader {
    /// The bundled dataset is immutable and identical for every model
    /// instance, so it is decoded once per process. Building it re-reads a
    /// 2.3 MB JSON document plus the KRIC station override catalog; doing that
    /// per `RailFeatureModel()` made unit tests and screen re-entry pay the
    /// full parse cost every time.
    private static let sharedDataset = loadUncached()

    static func load() -> RailDataset { sharedDataset }

    /// Test-only hook that forces a fresh decode, used to verify the fallback
    /// seed path without poisoning the process-wide cache.
    static func loadUncached() -> RailDataset {
        guard let url = Bundle.main.url(forResource: "metropolitan-rail", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let dataset = try? JSONDecoder().decode(RailDataset.self, from: data) else {
            return fallbackDataset
        }
        return applyingStationOverrides(to: dataset)
    }

    private static var fallbackDataset: RailDataset {
        RailDataset(
            bundleDate: "2026-08-01",
            license: "Fallback seed",
            lines: [RailLine(id: "1호선", title: "1호선", colorHex: "#17428c")],
            routeLabels: ["1호선": ["서울역"]],
            stations: [
                RailStation(
                    id: "1호선|서울",
                    name: "서울역",
                    line: "1호선",
                    lat: 37.5547,
                    lon: 126.9707
                )
            ],
            routeShapes: nil,
            routeShapeSources: nil,
            shapeSource: nil,
            colorSource: nil
        )
    }

    private static func applyingStationOverrides(to dataset: RailDataset) -> RailDataset {
        guard let url = Bundle.main.url(
            forResource: "metropolitan-kric-stations-20260630",
            withExtension: "json"
        ),
        let data = try? Data(contentsOf: url),
        let catalog = try? JSONDecoder().decode(RailStationOverrideCatalog.self, from: data),
        !catalog.stations.isEmpty else {
            return dataset
        }

        // Preserve an older row only when KRIC/OSM did not provide a station
        // with the same stable ID.  Timetable rows always use this merged
        // registry, so native and Unity renderers share the same coordinates.
        var byID = Dictionary(uniqueKeysWithValues: dataset.stations.map { ($0.id, $0) })
        for station in catalog.stations {
            byID[station.id] = station
        }
        let stations = byID.values.sorted {
            if $0.line != $1.line { return $0.line < $1.line }
            return $0.name < $1.name
        }
        return RailDataset(
            bundleDate: dataset.bundleDate,
            license: dataset.license,
            lines: dataset.lines,
            routeLabels: dataset.routeLabels,
            stations: stations,
            routeShapes: dataset.routeShapes,
            routeShapeSources: dataset.routeShapeSources,
            shapeSource: dataset.shapeSource,
            colorSource: dataset.colorSource
        )
    }

    static func normalized(_ value: String) -> String {
        value
            .replacingOccurrences(of: "역", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "·", with: "")
            .replacingOccurrences(of: "(", with: "")
            .replacingOccurrences(of: ")", with: "")
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: "-", with: "")
            .lowercased()
    }
}

/// Groups the rows that describe one physical interchange.
///
/// The bundle stores one row per line, and the KRIC override gives each row its
/// own seven-decimal coordinate, so two rows for the same complex never share
/// an exactly rounded position: 김포공항 appears five times at five slightly
/// different points. Matching on coordinates alone therefore failed to join
/// them, which silently removed the transfer edges at every major hub and left
/// the tour screen with no "환승 거점" theme at all.
///
/// Two rows are the same complex when their names match and they sit within
/// `mergeRadiusMeters` of each other.
///
/// The radius is measured against the bundled data rather than guessed: in the
/// current bundle the furthest-apart rows that really are one interchange are
/// 서울역 1호선 and 경의중앙선 at 531 m, and the closest pair that really is
/// two separate stations is 신촌 on 2호선 and 경의중앙선 at 741 m. 600 m sits in
/// the middle of that gap, and the cluster count is flat from 600 m to 700 m,
/// so the result does not hinge on the exact value.
enum RailStationComplex {
    static let mergeRadiusMeters: CLLocationDistance = 600

    /// stationID -> stable cluster key. The key is the normalized name plus the
    /// lowest station ID in the cluster, so it does not depend on input order.
    static func keyByStationID(for stations: [RailStation]) -> [String: String] {
        var result: [String: String] = [:]
        result.reserveCapacity(stations.count)

        let groups = Dictionary(grouping: stations) { RailDataLoader.normalized($0.name) }
        for (name, group) in groups {
            var clusters: [(key: String, members: [RailStation])] = []
            for station in group.sorted(by: { $0.id < $1.id }) {
                guard station.lat.isFinite, station.lon.isFinite else {
                    result[station.id] = "\(name)#\(station.id)"
                    continue
                }
                let location = CLLocation(latitude: station.lat, longitude: station.lon)
                let match = clusters.firstIndex { cluster in
                    cluster.members.contains { member in
                        guard member.lat.isFinite, member.lon.isFinite else { return false }
                        return location.distance(
                            from: CLLocation(latitude: member.lat, longitude: member.lon)
                        ) <= mergeRadiusMeters
                    }
                }
                if let match {
                    clusters[match].members.append(station)
                    result[station.id] = clusters[match].key
                } else {
                    let key = "\(name)#\(station.id)"
                    clusters.append((key: key, members: [station]))
                    result[station.id] = key
                }
            }
        }
        return result
    }

    /// The cluster assignment, the lines serving each cluster, and the rows
    /// that should be drawn as transfer markers. Derived in one pass because
    /// the map, the route planner and the tour catalog all need it, and three
    /// separate derivations is how they drift apart.
    struct Index {
        let keyByStationID: [String: String]
        let lineIDsByCluster: [String: Set<String>]
        let transferStationIDs: Set<String>

        func lines(serving station: RailStation) -> Set<String> {
            guard let key = keyByStationID[station.id] else { return [] }
            return lineIDsByCluster[key] ?? []
        }
    }

    static func index(for stations: [RailStation]) -> Index {
        let keys = keyByStationID(for: stations)
        var linesByCluster: [String: Set<String>] = [:]
        for station in stations {
            guard let key = keys[station.id] else { continue }
            linesByCluster[key, default: []].insert(station.line)
        }
        let transferIDs = Set(
            stations.compactMap { station -> String? in
                guard let key = keys[station.id],
                      (linesByCluster[key]?.count ?? 0) > 1 else { return nil }
                return station.id
            }
        )
        return Index(
            keyByStationID: keys,
            lineIDsByCluster: linesByCluster,
            transferStationIDs: transferIDs
        )
    }

    /// Station IDs that share their complex with at least one other line, i.e.
    /// the rows a renderer should draw as a transfer marker.
    static func transferStationIDs(for stations: [RailStation]) -> Set<String> {
        index(for: stations).transferStationIDs
    }
}

enum RailVehicleCatalog {
    private static let seoulMetroSource = "https://news.seoul.go.kr/citybuild/archives/200617"
    private static let arexSource = "https://www.airportrailroad.com/train/express/guide"
    private static let arexPolicySource = "https://www.airportrailroad.com/policy/transport"

    static let representativeSpecs: [RailVehicleSpec] = [
        RailVehicleSpec(
            id: "seoul-1-4",
            title: "서울교통공사 대표 전동차",
            operatorName: "서울교통공사·수도권 공동운행",
            lineIDs: ["1호선", "2호선", "3호선", "4호선"],
            carCount: 10,
            bodyHex: "#edf1f5",
            accentHex: "#4b5563",
            designNote: "10량 대표 편성 · 은회색 차체와 노선색 띠",
            sourceURL: seoulMetroSource,
            isExpress: false
        ),
        RailVehicleSpec(
            id: "seoul-5-7",
            title: "서울교통공사 대표 전동차",
            operatorName: "서울교통공사",
            lineIDs: ["5호선", "6호선", "7호선"],
            carCount: 8,
            bodyHex: "#edf1f5",
            accentHex: "#4b5563",
            designNote: "8량 대표 편성 · 은회색 차체와 노선색 띠",
            sourceURL: seoulMetroSource,
            isExpress: false
        ),
        RailVehicleSpec(
            id: "seoul-8",
            title: "서울교통공사 대표 전동차",
            operatorName: "서울교통공사",
            lineIDs: ["8호선"],
            carCount: 6,
            bodyHex: "#edf1f5",
            accentHex: "#4b5563",
            designNote: "6량 대표 편성 · 은회색 차체와 노선색 띠",
            sourceURL: seoulMetroSource,
            isExpress: false
        ),
        RailVehicleSpec(
            id: "seoul-9",
            title: "서울교통공사 대표 전동차",
            operatorName: "서울교통공사",
            lineIDs: ["9호선"],
            carCount: 8,
            bodyHex: "#edf1f5",
            accentHex: "#4b5563",
            designNote: "8량 대표 편성 · 은회색 차체와 노선색 띠",
            sourceURL: seoulMetroSource,
            isExpress: false
        ),
        RailVehicleSpec(
            id: "regional-commuter",
            title: "수도권 광역전철 대표 전동차",
            operatorName: "운영기관별 상이",
            lineIDs: [],
            carCount: 8,
            bodyHex: "#edf1f5",
            accentHex: "#4b5563",
            designNote: "대표 8량 축약 모델 · 실제 편성은 운영기관·차종별 상이",
            sourceURL: "https://www.korail.com/file/cubedata/COMMON/jfile/202506/20/202506201978c644c7a160.pdf",
            isExpress: false
        )
    ]

    static let airportDirect = RailServiceVariant(
        id: "arex-direct",
        title: "공항철도 직통열차",
        lineID: "공항철도",
        stationNames: ["서울역", "인천공항1터미널역", "인천공항2터미널역"],
        carCount: 6,
        bodyHex: "#17324d",
        accentHex: "#ef7d32",
        designNote: "6량 고정 · 지정좌석 · 서울역·인천공항1·2터미널 정차",
        sourceURL: arexSource,
        isExpress: true
    )

    static let airportDirectVehicle = RailVehicleSpec(
        id: "arex-direct-vehicle",
        title: "공항철도 직통열차",
        operatorName: "공항철도㈜",
        lineIDs: ["공항철도"],
        carCount: 6,
        bodyHex: "#17324d",
        accentHex: "#ef7d32",
        designNote: "6량 고정 · 지정좌석 · 서울역·인천공항1·2터미널 정차",
        sourceURL: arexSource,
        isExpress: true
    )

    static func spec(for lineID: String) -> RailVehicleSpec {
        if lineID == "공항철도" {
            return RailVehicleSpec(
                id: "arex-local",
                title: "공항철도 일반열차",
                operatorName: "공항철도㈜",
                lineIDs: [lineID],
                carCount: 6,
                bodyHex: "#edf1f5",
                accentHex: "#ef7d32",
                designNote: "6량 전동차 · 공항철도 일반열차",
                sourceURL: arexPolicySource,
                isExpress: false
            )
        }
        if let exact = representativeSpecs.first(where: { $0.lineIDs.contains(lineID) }) {
            return exact
        }
        let count = lineID.contains("경전철") || lineID.contains("우이") || lineID.contains("신림") ? 4 : 8
        return RailVehicleSpec(
            id: "regional-\(lineID)",
            title: "수도권 광역전철 대표 전동차",
            operatorName: "운영기관별 상이",
            lineIDs: [lineID],
            carCount: count,
            bodyHex: "#edf1f5",
            accentHex: "#4b5563",
            designNote: "\(count)량 축약 모델 · 실제 편성은 운영기관·차종별 상이",
            sourceURL: representativeSpecs[3].sourceURL,
            isExpress: false
        )
    }

    static func isDirectEndpoint(_ station: RailStation) -> Bool {
        let name = RailDataLoader.normalized(station.name)
        return airportDirect.stationNames.contains {
            RailDataLoader.normalized($0) == name
        }
    }

    static func isDirectPair(_ origin: RailStation, _ destination: RailStation) -> Bool {
        guard isDirectEndpoint(origin), isDirectEndpoint(destination) else { return false }
        let originName = RailDataLoader.normalized(origin.name)
        let destinationName = RailDataLoader.normalized(destination.name)
        let seoul = RailDataLoader.normalized("서울역")
        let airportNames = Set(airportDirect.stationNames.dropFirst().map(RailDataLoader.normalized))
        return (originName == seoul && airportNames.contains(destinationName))
            || (destinationName == seoul && airportNames.contains(originName))
    }
}

enum RailRouteEndpoint: Equatable {
    case origin
    case destination
}

enum RailRoutePreference: String, CaseIterable, Identifiable {
    case fewestTransfers
    case fewestStops
    case fastest

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fewestTransfers: return "최단 환승"
        case .fewestStops: return "최단 경로"
        case .fastest: return "최단 시간"
        }
    }

    var subtitle: String {
        switch self {
        case .fewestTransfers: return "환승 횟수가 가장 적은 경로"
        case .fewestStops: return "지나는 역이 가장 적은 경로"
        case .fastest: return "예상 이동 시간이 가장 짧은 경로"
        }
    }

    var systemImage: String {
        switch self {
        case .fewestTransfers: return "arrow.triangle.branch"
        case .fewestStops: return "point.topleft.down.curvedto.point.bottomright.up"
        case .fastest: return "clock.fill"
        }
    }
}

struct RailJourneyLeg: Identifiable, Equatable {
    let id: String
    let line: String
    let stations: [RailStation]
}

struct RailJourneyResult: Identifiable, Equatable {
    let id: String
    let origin: RailStation
    let destination: RailStation
    let legs: [RailJourneyLeg]
    let serviceVariantID: String?

    var stopCount: Int {
        max(0, legs.reduce(0) { $0 + max(0, $1.stations.count - 1) })
    }

    var transferCount: Int {
        max(0, legs.count - 1)
    }

    var estimatedMinutes: Int {
        if serviceVariantID == RailVehicleCatalog.airportDirect.id {
            return 43
        }
        return max(1, stopCount * 2 + transferCount * 5 + 2)
    }
}

struct RailRouteOption: Identifiable, Equatable {
    let preference: RailRoutePreference
    let result: RailJourneyResult
    let serviceVariantID: String?

    init(
        preference: RailRoutePreference,
        result: RailJourneyResult,
        serviceVariantID: String? = nil
    ) {
        self.preference = preference
        self.result = result
        self.serviceVariantID = serviceVariantID ?? result.serviceVariantID
    }

    var id: String {
        "\(preference.rawValue)|\(serviceVariantID ?? "metro")|\(result.id)"
    }

    var title: String {
        serviceVariantID == RailVehicleCatalog.airportDirect.id
            ? RailVehicleCatalog.airportDirect.title
            : preference.title
    }

    var subtitle: String {
        serviceVariantID == RailVehicleCatalog.airportDirect.id
            ? RailVehicleCatalog.airportDirect.designNote
            : preference.subtitle
    }

    var systemImage: String {
        serviceVariantID == RailVehicleCatalog.airportDirect.id
            ? "airplane"
            : preference.systemImage
    }

    var estimatedMinutes: Int { result.estimatedMinutes }
}

enum RailRoutePlanner {
    /// The route graph is preference-independent: only the weight of a
    /// transfer edge changes between "fewest transfers" and "fastest". Building
    /// the topology once per dataset and running the search three times is what
    /// keeps a route request cheap on a 967-station bundle.
    private struct Graph {
        struct Edge {
            let to: String
            let isTransfer: Bool
        }

        let adjacency: [String: [Edge]]
        let stationByID: [String: RailStation]

        init(dataset: RailDataset) {
            var adjacency = Dictionary(
                uniqueKeysWithValues: dataset.stations.map { ($0.id, [Edge]()) }
            )
            for line in dataset.lines {
                let ordered = RailRoutePlanner.orderedStations(for: line.id, dataset: dataset)
                for pair in zip(ordered, ordered.dropFirst()) {
                    adjacency[pair.0.id, default: []].append(Edge(to: pair.1.id, isTransfer: false))
                    adjacency[pair.1.id, default: []].append(Edge(to: pair.0.id, isTransfer: false))
                }
            }

            // Rows in the same interchange complex are joined by a transfer
            // walk. The complex is resolved by name and proximity: the per-line
            // coordinates in the bundle never match exactly, so comparing
            // rounded positions dropped the transfer edges at every real hub.
            let clusterKeys = RailStationComplex.keyByStationID(for: dataset.stations)
            let transferGroups = Dictionary(grouping: dataset.stations) { station in
                clusterKeys[station.id]
                    ?? "\(RailDataLoader.normalized(station.name))#\(station.id)"
            }
            for group in transferGroups.values where Set(group.map(\.line)).count > 1 {
                for first in group {
                    for second in group where first.id != second.id && first.line != second.line {
                        adjacency[first.id, default: []].append(Edge(to: second.id, isTransfer: true))
                    }
                }
            }

            self.adjacency = adjacency
            self.stationByID = Dictionary(
                grouping: dataset.stations,
                by: \.id
            ).compactMapValues(\.first)
        }
    }

    /// A single-slot cache keyed by a cheap content fingerprint. The bundled
    /// dataset never changes at runtime, so this removes the per-request graph
    /// rebuild without holding more than one topology in memory.
    private static let graphLock = NSLock()
    private static var cachedGraph: Graph?
    private static var cachedGraphKey: String?

    private static func graph(for dataset: RailDataset) -> Graph {
        let key = [
            dataset.bundleDate,
            dataset.lines.map(\.id).joined(separator: ","),
            String(dataset.stations.count),
            dataset.stations.first?.id ?? "",
            dataset.stations.last?.id ?? ""
        ].joined(separator: "|")

        graphLock.lock()
        if let cachedGraph, cachedGraphKey == key {
            graphLock.unlock()
            return cachedGraph
        }
        graphLock.unlock()

        let built = Graph(dataset: dataset)
        graphLock.lock()
        cachedGraph = built
        cachedGraphKey = key
        graphLock.unlock()
        return built
    }

    /// Edge weight for a preference.
    ///
    /// Each option's weight is chosen so that the search minimises the number
    /// the option is named after, with the other dimension as a tie-break:
    ///
    /// - `fewestTransfers` is lexicographic on (transfers, stops), because
    ///   1,000 per transfer outweighs any plausible ride count.
    /// - `fewestStops` is lexicographic on (stops, transfers). Costing a
    ///   transfer the same as a ride — as this used to — actually minimised
    ///   *hops*, so the option labelled "fewest stops" could return a route
    ///   with more stops than another option.
    /// - `fastest` uses 2 per stop and 5 per transfer, which is exactly the
    ///   formula `RailJourneyResult.estimatedMinutes` reports, so the search
    ///   minimises the number the user is shown.
    private static func cost(for preference: RailRoutePreference, isTransfer: Bool) -> Int {
        switch preference {
        case .fewestTransfers: return isTransfer ? 1_000 : 1
        case .fewestStops: return isTransfer ? 1 : 1_000
        case .fastest: return isTransfer ? 5 : 2
        }
    }

    static func plan(
        from origin: RailStation,
        to destination: RailStation,
        dataset: RailDataset,
        preference: RailRoutePreference = .fewestTransfers
    ) -> RailJourneyResult? {
        plan(
            from: origin,
            to: destination,
            graph: graph(for: dataset),
            preference: preference
        )
    }

    private static func plan(
        from origin: RailStation,
        to destination: RailStation,
        graph: Graph,
        preference: RailRoutePreference
    ) -> RailJourneyResult? {
        guard origin.id != destination.id,
              graph.adjacency[origin.id] != nil,
              graph.adjacency[destination.id] != nil else {
            return nil
        }

        var distances: [String: Int] = [origin.id: 0]
        var previous: [String: String] = [:]
        var settled = Set<String>()
        var heap = MinCostHeap()
        heap.push(origin.id, 0)

        while let current = heap.pop() {
            // Lazy deletion: a node can be pushed more than once while its
            // distance improves, so only the first (cheapest) pop is final.
            guard settled.insert(current.id).inserted else { continue }
            if current.id == destination.id { break }
            guard current.cost <= distances[current.id] ?? Int.max else { continue }

            for edge in graph.adjacency[current.id, default: []] where !settled.contains(edge.to) {
                let nextDistance = current.cost + cost(for: preference, isTransfer: edge.isTransfer)
                guard nextDistance < (distances[edge.to] ?? Int.max) else { continue }
                distances[edge.to] = nextDistance
                previous[edge.to] = current.id
                heap.push(edge.to, nextDistance)
            }
        }

        guard let total = distances[destination.id], total < Int.max else { return nil }

        var pathIDs = [destination.id]
        var cursor = destination.id
        while cursor != origin.id {
            guard let parent = previous[cursor], pathIDs.count <= graph.stationByID.count else {
                return nil
            }
            cursor = parent
            pathIDs.append(cursor)
        }
        let orderedIDs = Array(pathIDs.reversed())
        let path = orderedIDs.compactMap { graph.stationByID[$0] }
        guard path.count == orderedIDs.count, let firstStation = path.first else { return nil }

        var legs: [RailJourneyLeg] = []
        var currentLine = firstStation.line
        var currentStations = [firstStation]
        for station in path.dropFirst() {
            if station.line == currentLine {
                currentStations.append(station)
            } else {
                legs.append(
                    RailJourneyLeg(
                        id: "\(currentLine)-\(legs.count)",
                        line: currentLine,
                        stations: currentStations
                    )
                )
                currentLine = station.line
                currentStations = [station]
            }
        }
        legs.append(
            RailJourneyLeg(
                id: "\(currentLine)-\(legs.count)",
                line: currentLine,
                stations: currentStations
            )
        )

        return RailJourneyResult(
            id: "\(origin.id)->\(destination.id)|\(orderedIDs.joined(separator: ","))",
            origin: origin,
            destination: destination,
            legs: legs,
            serviceVariantID: nil
        )
    }

    static func options(
        from origin: RailStation,
        to destination: RailStation,
        dataset: RailDataset
    ) -> [RailRouteOption] {
        guard origin.id != destination.id else { return [] }
        let graph = graph(for: dataset)

        var options: [RailRouteOption] = RailRoutePreference.allCases.compactMap { preference in
            guard let result = plan(
                from: origin,
                to: destination,
                graph: graph,
                preference: preference
            ) else { return nil }
            return RailRouteOption(preference: preference, result: result)
        }

        if RailVehicleCatalog.isDirectPair(origin, destination) {
            let direct = RailJourneyResult(
                id: "\(origin.id)->\(destination.id)|arex-direct",
                origin: origin,
                destination: destination,
                legs: [
                    RailJourneyLeg(
                        id: "arex-direct-0",
                        line: RailVehicleCatalog.airportDirect.lineID,
                        stations: [origin, destination]
                    )
                ],
                serviceVariantID: RailVehicleCatalog.airportDirect.id
            )
            options.append(
                RailRouteOption(
                    preference: .fastest,
                    result: direct,
                    serviceVariantID: RailVehicleCatalog.airportDirect.id
                )
            )
        }
        return options
    }

    static func orderedStations(for lineID: String, dataset: RailDataset) -> [RailStation] {
        let rows = dataset.stations.filter { $0.line == lineID }
        let lookup = Dictionary(grouping: rows, by: { RailDataLoader.normalized($0.name) })
        let labels = dataset.routeLabels[lineID] ?? []
        let ordered = labels.compactMap { label in
            lookup[RailDataLoader.normalized(label)]?.first
                ?? lookup[RailDataLoader.normalized("\(label)역")]?.first
        }
        return ordered.count >= 2 ? ordered : rows
    }
}

/// A small binary min-heap. The previous planner rescanned every unvisited
/// station to find the next node, which is quadratic and made a route request
/// on the 967-station bundle noticeably slow.
private struct MinCostHeap {
    private var storage: [(id: String, cost: Int)] = []

    mutating func push(_ id: String, _ cost: Int) {
        storage.append((id, cost))
        var index = storage.count - 1
        while index > 0 {
            let parent = (index - 1) / 2
            guard storage[index].cost < storage[parent].cost else { break }
            storage.swapAt(index, parent)
            index = parent
        }
    }

    mutating func pop() -> (id: String, cost: Int)? {
        guard let first = storage.first else { return nil }
        let last = storage.removeLast()
        guard !storage.isEmpty else { return first }
        storage[0] = last
        var index = 0
        while true {
            let left = index * 2 + 1
            let right = left + 1
            var smallest = index
            if left < storage.count, storage[left].cost < storage[smallest].cost { smallest = left }
            if right < storage.count, storage[right].cost < storage[smallest].cost { smallest = right }
            guard smallest != index else { break }
            storage.swapAt(index, smallest)
            index = smallest
        }
        return first
    }
}

final class RailStationAnnotation: NSObject, MKAnnotation {
    let station: RailStation
    let active: Bool
    let showsLabel: Bool
    var coordinate: CLLocationCoordinate2D { station.coordinate }
    var title: String? { station.displayName }

    init(station: RailStation, active: Bool, showsLabel: Bool) {
        self.station = station
        self.active = active
        self.showsLabel = showsLabel
    }
}

final class RailCurrentLocationAnnotation: NSObject, MKAnnotation {
    dynamic var coordinate: CLLocationCoordinate2D
    var title: String? { "현재 위치" }

    init(coordinate: CLLocationCoordinate2D) {
        self.coordinate = coordinate
    }
}

final class RailStationAnnotationView: MKAnnotationView {
    static let reuseIdentifier = "RailStationAnnotationView"
    private let dot = UIView()
    private let label = UILabel()

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        frame = CGRect(x: 0, y: 0, width: 86, height: 34)
        centerOffset = CGPoint(x: 0, y: -4)
        dot.layer.cornerRadius = 5
        dot.layer.borderWidth = 2
        dot.layer.borderColor = UIColor.white.cgColor
        dot.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 10, weight: .semibold)
        label.textColor = .label
        label.backgroundColor = UIColor.white.withAlphaComponent(0.86)
        label.layer.cornerRadius = 5
        label.layer.masksToBounds = true
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(dot)
        addSubview(label)
        NSLayoutConstraint.activate([
            dot.leadingAnchor.constraint(equalTo: leadingAnchor),
            dot.centerYAnchor.constraint(equalTo: centerYAnchor),
            dot.widthAnchor.constraint(equalToConstant: 10),
            dot.heightAnchor.constraint(equalToConstant: 10),
            label.leadingAnchor.constraint(equalTo: dot.trailingAnchor, constant: 4),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    func configure(with annotation: RailStationAnnotation, color: UIColor) {
        self.annotation = annotation
        frame = annotation.showsLabel
            ? CGRect(x: 0, y: 0, width: 86, height: 34)
            : CGRect(x: 0, y: 0, width: 14, height: 14)
        dot.backgroundColor = annotation.active ? color : .systemGray3
        label.text = annotation.station.name.replacingOccurrences(of: "역", with: "")
        label.isHidden = !annotation.showsLabel
        alpha = annotation.active ? 1 : 0.38
        isEnabled = annotation.active
        accessibilityLabel = annotation.station.displayName
        accessibilityHint = annotation.active ? "시간표를 엽니다." : "선택한 경로 밖의 역입니다."
    }
}

final class RailCurrentLocationAnnotationView: MKAnnotationView {
    static let reuseIdentifier = "RailCurrentLocationAnnotationView"

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        frame = CGRect(x: 0, y: 0, width: 32, height: 32)
        layer.cornerRadius = 16
        layer.backgroundColor = UIColor.label.cgColor
        layer.borderColor = UIColor.white.cgColor
        layer.borderWidth = 4
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.2
        layer.shadowRadius = 5
        accessibilityLabel = "현재 위치"
        accessibilityHint = "누르면 현재 위치로 이동합니다."
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }
}

/// Persistent, renderer-only marker. Its identity survives snapshots so a
/// provider update changes coordinates in place instead of remove/add churn.
final class RailTrainAnnotation: NSObject, MKAnnotation {
    let train: RailTrainID
    private(set) var observation: RailTrainObservation
    dynamic var coordinate: CLLocationCoordinate2D

    var title: String? {
        "열차 \(observation.trainID)"
    }

    var subtitle: String? {
        switch observation.status {
        case .realTime: return "실시간"
        case .scheduleEstimate: return "시간표 운행"
        case .stale: return "마지막 확인"
        case .unavailable: return "정보 없음"
        }
    }

    init(train: RailTrainObservation, coordinate: CLLocationCoordinate2D) {
        self.train = train.train
        self.observation = train
        self.coordinate = coordinate
        super.init()
    }

    func update(
        with observation: RailTrainObservation,
        coordinate: CLLocationCoordinate2D
    ) {
        self.observation = observation
        self.coordinate = coordinate
    }
}

final class RailTrainAnnotationView: MKAnnotationView {
    static let reuseIdentifier = "RailTrainAnnotationView"

    private let dot = UIView()
    private let direction = UIImageView()

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        frame = CGRect(x: 0, y: 0, width: 24, height: 24)
        centerOffset = CGPoint(x: 0, y: -2)
        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.layer.cornerRadius = 8
        dot.layer.borderWidth = 2
        dot.layer.borderColor = UIColor.white.cgColor
        direction.translatesAutoresizingMaskIntoConstraints = false
        direction.contentMode = .scaleAspectFit
        direction.tintColor = .white
        addSubview(dot)
        addSubview(direction)
        NSLayoutConstraint.activate([
            dot.centerXAnchor.constraint(equalTo: centerXAnchor),
            dot.centerYAnchor.constraint(equalTo: centerYAnchor),
            dot.widthAnchor.constraint(equalToConstant: 16),
            dot.heightAnchor.constraint(equalToConstant: 16),
            direction.centerXAnchor.constraint(equalTo: dot.centerXAnchor),
            direction.centerYAnchor.constraint(equalTo: dot.centerYAnchor),
            direction.widthAnchor.constraint(equalToConstant: 10),
            direction.heightAnchor.constraint(equalToConstant: 10)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    func configure(with annotation: RailTrainAnnotation, color: UIColor) {
        self.annotation = annotation
        let markerColor: UIColor
        switch annotation.observation.status {
        case .realTime:
            markerColor = color
        case .scheduleEstimate:
            markerColor = .systemOrange
        case .stale:
            markerColor = .systemGray
        case .unavailable:
            markerColor = .systemGray3
        }
        dot.backgroundColor = markerColor
        direction.image = UIImage(
            systemName: annotation.observation.direction == .down
                || annotation.observation.direction == .counterclockwise
                ? "chevron.down"
                : "chevron.up"
        )
        accessibilityLabel = annotation.title
        accessibilityValue = annotation.subtitle
        isEnabled = annotation.observation.status != .unavailable
        alpha = annotation.observation.status == .stale ? 0.62 : 1
    }
}

struct StationScheduleView: View {
    @ObservedObject var model: RailFeatureModel
    let station: RailStation
    let openRoute: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var now = RailPlaybackClock.shared.now()
    @State private var highlightedID: String?

    private let calendar = RailTimetableServiceDay.koreanCalendar

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                dateHeader
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        stationHeader
                        summarySection
                        let labels = model.routeEndLabels(for: station)
                        directionSection(title: labels.up, direction: .up)
                        directionSection(title: labels.down, direction: .down)
                    }
                    .padding(16)
                }
            }
            .navigationTitle(station.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button("출발") {
                        model.setRouteEndpoint(station, endpoint: .origin)
                        dismiss()
                        openRoute()
                    }
                    .accessibilityIdentifier("schedule.originButton")

                    Button("도착") {
                        model.setRouteEndpoint(station, endpoint: .destination)
                        dismiss()
                        openRoute()
                    }
                    .disabled(model.routeOrigin == nil || model.routeOrigin?.id == station.id)
                    .accessibilityIdentifier("schedule.destinationButton")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 40).onEnded { value in
                model.moveSelectedDate(days: value.translation.width < 0 ? 1 : -1)
            }
        )
        // A cancellable loop instead of a Combine timer: a stored
        // `Timer.publish(...)` is rebuilt on every body evaluation, and this
        // one is torn down for free when the sheet goes away.
        .task {
            while !Task.isCancelled {
                now = RailPlaybackClock.shared.now()
                try? await Task.sleep(for: .seconds(1))
            }
        }
        // Highlight the departure that just became next. This lives on the
        // sheet, not inside each row: attaching it per row registered the same
        // watcher dozens of times and let a stale timer clear a newer highlight.
        .onChange(of: nextDepartureID) { _, newValue in
            guard let newValue, highlightedID != newValue else { return }
            highlightedID = newValue
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                guard highlightedID == newValue else { return }
                withAnimation(.easeOut(duration: 0.5)) {
                    highlightedID = nil
                }
            }
        }
    }

    /// The identifier of the soonest departure in either direction, used only
    /// to drive the "just became next" highlight.
    private var nextDepartureID: String? {
        let up = visibleDepartures(direction: .up).first?.id
        let down = visibleDepartures(direction: .down).first?.id
        return [up, down].compactMap { $0 }.min()
    }

    private var dateHeader: some View {
        Button {
            model.moveSelectedDateToToday()
        } label: {
            HStack {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(dateText(model.selectedDate))
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                    Text(timeText(now))
                        .font(.system(size: 15, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("현재 시각 \(timeText(now))")
                }
                Spacer()
                Text(model.dayType(for: model.selectedDate))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.regularMaterial)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("schedule.dateHeader")
    }

    private var stationHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Circle()
                    .fill(Color(uiColor: model.lineColor(station.line)))
                    .frame(width: 10, height: 10)
                Text(station.line)
                    .font(.headline)
                Spacer()
                Text(model.bundleDateText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            statusRow
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var statusRow: some View {
        HStack(spacing: 8) {
            Text(model.hasVerifiedTimetable ? "확정" : "미확보")
                .font(.caption.weight(.bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background((model.hasVerifiedTimetable ? Color.blue : Color.gray).opacity(0.14), in: Capsule())
                .foregroundStyle(model.hasVerifiedTimetable ? .blue : .secondary)
            Text(model.timetableAvailabilityText(for: station, date: model.selectedDate))
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }

    private var summarySection: some View {
        let labels = model.routeEndLabels(for: station)
        let up = model.timetableServiceBoundaries(for: station, direction: .up, date: model.selectedDate)
        let down = model.timetableServiceBoundaries(for: station, direction: .down, date: model.selectedDate)
        return VStack(alignment: .leading, spacing: 8) {
            Text("첫차 · 막차")
                .font(.subheadline.weight(.bold))
            firstLastRow(title: labels.up, boundaries: up)
            firstLastRow(title: labels.down, boundaries: down)
        }
    }

    private func firstLastRow(title: String, boundaries: [RailTimetableServiceBoundary]) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
            if let boundary = boundaries.first {
                let firstStation = model.timetableStation(for: boundary.firstDepartureStationID)?.displayName
                    ?? boundary.firstDepartureStationID
                let lastStation = model.timetableStation(for: boundary.lastArrivalStationID)?.displayName
                    ?? boundary.lastArrivalStationID
                Text("첫차 \(firstStation) \(boundary.firstDeparture.text) · 막차 \(lastStation) \(boundary.lastArrival.text)")
                    .foregroundStyle(.secondary)
            } else {
                Text("개별 시각 정보 없음")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption)
    }

    private func directionSection(title: String, direction: RailDirection) -> some View {
        let departures = visibleDepartures(direction: direction)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.bold))
                Spacer()
                if isToday, let next = departures.first {
                    Text(countdownText(next))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.blue)
                }
            }

            if departures.isEmpty {
                Text(isToday ? "오늘 운행 종료" : "정보 없음")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
            } else {
                ForEach(departures.prefix(18)) { departure in
                    departureRow(departure)
                }
            }
        }
    }

    private func departureRow(_ departure: RailDeparture) -> some View {
        HStack {
            Text(departure.timeText)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
            Text("확정")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.blue)
            Spacer()
            if isToday {
                Text(countdownText(departure))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            (highlightedID == departure.id ? Color.yellow.opacity(0.22) : Color(.secondarySystemBackground)),
            in: RoundedRectangle(cornerRadius: 8)
        )
    }

    private var isToday: Bool {
        calendar.isDate(model.selectedDate, inSameDayAs: RailPlaybackClock.shared.now())
    }

    private func visibleDepartures(direction: RailDirection) -> [RailDeparture] {
        let rows = model.timetableDepartures(for: station, direction: direction, date: model.selectedDate)
        guard isToday else { return rows }
        return rows.filter { $0.absoluteDate >= now }
    }

    private func countdownText(_ departure: RailDeparture) -> String {
        let seconds = max(0, Int(departure.absoluteDate.timeIntervalSince(now)))
        if seconds < 60 { return "곧 도착" }
        return "\(seconds / 60)분"
    }

    private func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일 (E)"
        return formatter.string(from: date)
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

enum RailDirection: String {
    case up
    case down
}

struct RailDeparture: Identifiable {
    let id: String
    let direction: RailDirection
    let absoluteDate: Date

    var timeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: absoluteDate)
    }
}

private extension UIColor {
    convenience init(hex: String) {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")))
        var value: UInt64 = 0
        scanner.scanHexInt64(&value)
        let red = CGFloat((value >> 16) & 0xff) / 255
        let green = CGFloat((value >> 8) & 0xff) / 255
        let blue = CGFloat(value & 0xff) / 255
        self.init(red: red, green: green, blue: blue, alpha: 1)
    }
}
