import SwiftUI
import UIKit
import CoreLocation

/// The only iOS surface allowed to own the Unity rail world. Networking and
/// provider normalization stay in RailFeatureModel; this bridge sends one
/// static dataset and snapshot-sized realtime updates to Unity.
struct UnityRailMapView: UIViewRepresentable {
    @ObservedObject var model: RailFeatureModel
    let onZoomRatioChanged: (Float) -> Void

    func makeUIView(context: Context) -> UnityRailContainerView {
        let view = UnityRailContainerView()
        view.backgroundColor = UIColor(red: 0.94, green: 0.97, blue: 1, alpha: 1)
        view.isMultipleTouchEnabled = true
        view.clipsToBounds = true
        // Matches the SceneKit surface so the HUD, VoiceOver and UI tests
        // describe the map identically whichever renderer is linked.
        view.accessibilityIdentifier = "home.railMap"
        view.accessibilityLabel = "수도권 철도 지도. 드래그와 핀치로 이동하고 확대할 수 있습니다."
        view.isAccessibilityElement = true
        view.runtime = .shared
        return view
    }

    func updateUIView(_ uiView: UnityRailContainerView, context: Context) {
        UnityRailWorldRuntime.shared.mount(
            in: uiView,
            model: model,
            onZoomRatioChanged: onZoomRatioChanged
        )
        UnityRailWorldRuntime.shared.update(from: model)
    }

    static func dismantleUIView(_ uiView: UnityRailContainerView, coordinator: ()) {
        UnityRailWorldRuntime.shared.unmount(from: uiView)
    }
}

final class UnityRailContainerView: UIView {
    weak var runtime: UnityRailWorldRuntime?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        runtime?.reattach(to: self)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        runtime?.reattach(to: self)
    }
}

@MainActor
final class UnityRailWorldRuntime: NSObject, RailWorldMapCommandTarget {
    static let shared = UnityRailWorldRuntime()

    private let host = TrainUnityFrameworkHost()
    private weak var mountedView: UnityRailContainerView?
    private weak var model: RailFeatureModel?
    private var datasetSignature: String?
    private var realtimeRevision: Int?
    private var selectedStationID: String?
    private var viewportSignature: String?
    /// A focus request that arrived before the bridge reported readiness is
    /// replayed once, so selecting a train during startup still centres it.
    private var pendingFocus: RailWorldMapCommand?
    /// SwiftUI may call updateUIView repeatedly while touch input is being
    /// coalesced by the host view. Keep a cheap model signature so an
    /// unchanged model does not re-run bridge bookkeeping on every callback.
    private var lastModelUpdateSignature: String?
    private var requestedDiagnosticCapture = false
    private var onZoomRatioChanged: ((Float) -> Void)?

    override private init() {
        super.init()
        host.stateHandler = { [weak self] state in
            // A Unity unload/crash creates a new bridge object.  Its static
            // rail dataset must be resent even when the Swift model itself
            // did not change while the renderer was unavailable.
            guard state != .running else { return }
            self?.datasetSignature = nil
            self?.realtimeRevision = nil
            self?.selectedStationID = nil
            self?.viewportSignature = nil
            self?.lastModelUpdateSignature = nil
        }
        host.stationSelectionHandler = { [weak self] stationID in
            guard let self, let model = self.model,
                  let station = model.dataset.stations.first(where: { $0.id == stationID }) else {
                return
            }
            model.selectedStation = station
        }
        host.zoomRatioHandler = { [weak self] ratio in
            self?.onZoomRatioChanged?(ratio)
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(didBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(willResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )
    }

    func mount(
        in view: UnityRailContainerView,
        model: RailFeatureModel,
        onZoomRatioChanged: @escaping (Float) -> Void
    ) {
        self.model = model
        self.onZoomRatioChanged = onZoomRatioChanged
        mountedView = view
        RailWorldCommandRouter.shared.register(self)
        guard view.window != nil else { return }
        _ = host.startEmbedded(in: view, launchOptions: [:])
    }

    func reattach(to view: UnityRailContainerView) {
        guard mountedView === view, view.window != nil else { return }
        if host.state == .running {
            host.attach(to: view)
        } else if let model {
            mount(in: view, model: model, onZoomRatioChanged: onZoomRatioChanged ?? { _ in })
            update(from: model)
        }
    }

    func unmount(from view: UnityRailContainerView) {
        guard mountedView === view else { return }
        host.leaveEmbeddedView()
        mountedView = nil
        onZoomRatioChanged = nil
        pendingFocus = nil
        RailWorldCommandRouter.shared.unregister(self)
    }

    // MARK: - RailWorldMapCommandTarget

    func handle(_ command: RailWorldMapCommand) {
        switch command {
        case .zoomIn:
            zoomIn()
        case .zoomOut:
            zoomOut()
        case .reset:
            resetMap()
        case let .focus(coordinate, spanMeters):
            focus(on: coordinate, spanMeters: spanMeters)
        }
    }

    /// Sends one viewport frame to the renderer.
    ///
    /// This is a focus, not a baseline: the launch viewport is what the home
    /// screen's reset returns to, so a preset chosen on the watch screen must
    /// move the camera without redefining it. Unity therefore gets a separate
    /// entry point from the one the surface uses when it attaches.
    func focus(on coordinate: CLLocationCoordinate2D, spanMeters: CLLocationDistance) {
        guard coordinate.latitude.isFinite, coordinate.longitude.isFinite,
              spanMeters.isFinite, spanMeters > 0 else {
            return
        }
        // Unity's orthographic size is the half-height of the visible area in
        // its own world units, matching the launch viewport contract.
        let orthographicSize = Float(max(0.05, spanMeters / 2 / 111_132))
        guard let json = Self.viewportJSON(center: coordinate, orthographicSize: orthographicSize) else {
            return
        }
        viewportSignature = String(
            format: "focus|%.5f|%.5f|%.3f",
            coordinate.latitude,
            coordinate.longitude,
            orthographicSize
        )
        host.sendFocusJSON(json)
    }

    func zoomIn() {
        host.sendMapCommand("zoomIn")
    }

    func zoomOut() {
        host.sendMapCommand("zoomOut")
    }

    func resetMap() {
        host.sendMapCommand("reset")
    }

    func update(from model: RailFeatureModel) {
        self.model = model
        let updateSignature = [
            model.dataset.bundleDate,
            String(model.dataset.lines.count),
            String(model.dataset.stations.count),
            String(model.realtimeRevision),
            model.watchedLineIDs.sorted().joined(separator: ","),
            model.selectedStation?.id ?? "none",
            model.routeOrigin?.id ?? "none",
            model.routeDestination?.id ?? "none",
            model.routeResult?.id ?? "none"
        ].joined(separator: "|")
        guard lastModelUpdateSignature != updateSignature else { return }
        lastModelUpdateSignature = updateSignature
        let signature = "\(model.dataset.bundleDate)|\(model.dataset.lines.count)|\(model.dataset.stations.count)|\(model.dataset.routeShapes?.count ?? 0)"
        if datasetSignature != signature, let json = Self.datasetJSON(from: model.dataset) {
            datasetSignature = signature
            host.sendDatasetJSON(json)
            realtimeRevision = nil
            viewportSignature = nil
        }

        let requestedViewport = Self.diagnosticReferenceViewport
        let center = requestedViewport?.center ?? model.currentLocation ?? model.initialCenter
        let orthographicSize = requestedViewport?.orthographicSize ?? 3.5
        let viewportKey = String(
            format: "%.5f|%.5f|%.3f",
            center.latitude,
            center.longitude,
            orthographicSize
        )
        if viewportSignature == nil,
           let viewportJSON = Self.viewportJSON(
               center: center,
               orthographicSize: orthographicSize
           ) {
            viewportSignature = viewportKey
            host.sendViewportJSON(viewportJSON)
        }

        if realtimeRevision != model.realtimeRevision,
           let json = Self.realtimeJSON(from: model) {
            realtimeRevision = model.realtimeRevision
            host.sendRealtimeJSON(json)
            if let progressJSON = Self.trainProgressJSON(from: model) {
                host.sendTrainProgressJSON(progressJSON)
            }
        }

        let stationID = model.selectedStation?.id
        if selectedStationID != stationID {
            selectedStationID = stationID
            if let stationID {
                host.selectStationID(stationID)
            }
        }

        // Mirror the viewport into the host view's accessibility value so the
        // same assertion works for both renderers.
        mountedView?.accessibilityValue = model.mapViewportDescription

        requestDiagnosticCaptureIfNeeded()
    }

    @objc private func didBecomeActive() {
        guard let mountedView else { return }
        host.setPaused(false)
        reattach(to: mountedView)
    }

    @objc private func willResignActive() {
        host.setPaused(true)
    }

    private static func datasetJSON(from dataset: RailDataset) -> String? {
        UnityRailDatasetBridge.json(from: dataset)
    }

    private static func viewportJSON(
        center: CLLocationCoordinate2D,
        orthographicSize: Float
    ) -> String? {
        jsonString([
            "lat": center.latitude,
            "lon": center.longitude,
            "orthographicSize": orthographicSize
        ])
    }

    /// A capture-only Seoul viewport used to compare the Unity result against
    /// the selected visual reference.  It is compiled out of release builds
    /// and never alters the normal current/last-location launch behaviour.
    private static var diagnosticReferenceViewport: (center: CLLocationCoordinate2D, orthographicSize: Float)? {
#if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-RailDesignViewport") else {
            return nil
        }
        return (
            center: CLLocationCoordinate2D(latitude: 37.5434, longitude: 126.9898),
            // Matches the selected reference's displayed ZOOM x21.3 state.
            // This is debug-capture-only; production still launches from the
            // user's current/last position at its normal map scale.
            orthographicSize: 1.04
        )
#else
        return nil
#endif
    }

    private func requestDiagnosticCaptureIfNeeded() {
        guard !requestedDiagnosticCapture,
              ProcessInfo.processInfo.arguments.contains("-UnityDiagnosticCapture") else {
            return
        }
        requestedDiagnosticCapture = true
        if ProcessInfo.processInfo.arguments.contains("-UnityDiagnosticDetail") {
            host.setDetailLevel("detail")
        }
        // Give the first bundled timetable snapshot enough time to reach the
        // Unity bridge.  This hook is diagnostic-only; normal map rendering
        // still applies snapshots as soon as they arrive.
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            self?.host.captureDiagnosticScreenshotNamed("unity-rail-diagnostic-choice3-v2.png")
        }
    }

    static func realtimeJSON(from model: RailFeatureModel) -> String? {
        let stationsByID = Dictionary(uniqueKeysWithValues: model.dataset.stations.map { ($0.id, $0) })
        // The renderer must use the exact same service clock as the native
        // timetable calculator.  In diagnostic runs this is a chosen test
        // epoch; in production it is the current KST service instant.
        let simulationEpoch = (model.realtimeSnapshot?.generatedAt ?? Date()).timeIntervalSince1970
        let trains: [[String: Any]] = (model.realtimeSnapshot?.trains ?? []).compactMap { observation in
            guard model.isTrainVisible(observation),
                  observation.status != .unavailable,
                  observation.status != .stale,
                  observation.freshness != .stale,
                  let coordinate = model.routeSnappedCoordinate(for: observation),
                  coordinate.latitude.isFinite,
                  coordinate.longitude.isFinite else {
                return nil
            }
            var payload: [String: Any] = [
                "stableID": observation.train.stableValue,
                "lineID": observation.lineID,
                "lat": coordinate.latitude,
                "lon": coordinate.longitude,
                "direction": observation.direction.rawValue,
                "status": observation.status.rawValue,
                "source": observation.source,
                "freshness": observation.freshness.rawValue,
                "observedAt": observation.observedAt.timeIntervalSince1970,
                "receivedAt": observation.receivedAt.timeIntervalSince1970
            ]
            if let stationID = observation.position.stationID {
                payload["stationID"] = stationID
            }
            if let previousID = observation.position.previousStationID {
                payload["previousStationID"] = previousID
            }
            if let nextID = observation.position.nextStationID {
                payload["nextStationID"] = nextID
            }
            if let nextUpdateAt = observation.nextUpdateAt {
                payload["nextUpdateAt"] = nextUpdateAt.timeIntervalSince1970
            }
            if let progress = observation.position.segmentProgress {
                payload["segmentProgress"] = progress
            }
            if let window = observation.scheduleWindow {
                payload["scheduleWindow"] = [
                    "startAt": window.startAt.timeIntervalSince1970,
                    "endAt": window.endAt.timeIntervalSince1970
                ]
                payload["previousStationTime"] = window.startAt.timeIntervalSince1970
                payload["nextStationTime"] = window.endAt.timeIntervalSince1970
            } else if let nextUpdateAt = observation.nextUpdateAt,
                      observation.position.nextStationID != nil {
                // TOPIS identifies the observed station and operational state
                // but does not expose an arrival timestamp for the next stop.
                // Its next expected refresh is the only live timing boundary
                // available here, so Unity uses it only as a short bridge
                // until a newer real-time observation arrives.
                payload["nextStationTime"] = nextUpdateAt.timeIntervalSince1970
            }
            func stationPayload(_ id: String?) -> [String: Any]? {
                guard let id, let station = stationsByID[id] else { return nil }
                return ["id": station.id, "lat": station.lat, "lon": station.lon]
            }
            if let previous = stationPayload(observation.position.previousStationID) {
                payload["previousStationLat"] = previous["lat"]
                payload["previousStationLon"] = previous["lon"]
            }
            if let next = stationPayload(observation.position.nextStationID) {
                payload["nextStationLat"] = next["lat"]
                payload["nextStationLon"] = next["lon"]
            }
            return payload
        }
        return jsonString([
            "simulationEpoch": simulationEpoch,
            "trains": trains
        ])
    }

    /// Sends a bounded correction after Unity has established the exact
    /// station-to-station vector path.  The renderer uses this only to phase
    /// an existing path; it never accepts it as permission to move a train
    /// off the bundled route geometry.
    static func trainProgressJSON(from model: RailFeatureModel) -> String? {
        let trains: [[String: Any]] = (model.realtimeSnapshot?.trains ?? []).compactMap { observation in
            // Timetable estimates already carry an authoritative
            // departure-to-arrival window in realtimeJSON. Re-applying their
            // sampled progress through ReceiveTrainProgressJson would reset
            // the Unity motion clock on every schedule refresh and can look
            // like a brief stop. Continuous correction is only needed for a
            // live provider sample.
            guard observation.status == .realTime,
                  observation.freshness != .stale,
                  let progress = observation.position.segmentProgress,
                  progress.isFinite else {
                return nil
            }
            return [
                "stableID": observation.train.stableValue,
                "sampledAt": observation.observedAt.timeIntervalSince1970,
                "progress": min(1, max(0, progress))
            ]
        }
        return jsonString(["trains": trains])
    }

    private static func jsonString(_ object: Any) -> String? {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object),
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }
        return string
    }
}

/// Builds the native-to-Unity dataset contract. Station `lat`/`lon` remain
/// the source coordinates; alignment is an additional, same-line projection
/// onto bundled OSM vectors and never a line-to-line or station-to-station
/// straight-line interpolation.
enum UnityRailDatasetBridge {
    /// The source seed includes nationwide systems that reuse metropolitan
    /// line names. A marker may enter this map only when it is named by this
    /// line's bundled route order and projects close enough to that same
    /// source-backed OSM vector. 100–250 m is retained as a review match for
    /// stations with parallel tracks or large station complexes; farther rows
    /// are hidden instead of silently moved onto a wrong branch.
    private static let maximumRenderableAlignmentDistance: CLLocationDistance = 250

    static func json(from dataset: RailDataset) -> String? {
        // Resolved by name and proximity, not by matching rounded coordinates:
        // the per-line rows of one interchange never share a position, so the
        // coordinate comparison marked nothing as a transfer.
        let transferIDs = RailStationComplex.transferStationIDs(for: dataset.stations)
        let majorNames = Set(
            ["서울역", "강남역", "홍대입구역", "잠실역", "김포공항역", "인천공항1터미널역"]
                .map(RailDataLoader.normalized)
        )

        let lines: [[String: Any]] = dataset.lines.map {
            ["id": $0.id, "colorHex": $0.colorHex]
        }
        let alignedStations: [(station: RailStation, alignment: Alignment)] = dataset.stations.map { station in
            let alignment = stationAlignment(for: station, in: dataset)
            return (station, alignment)
        }
        let renderableStationIDs = Set(
            alignedStations
                .filter { $0.alignment.isRenderable }
                .map(\.station.id)
        )
        let stations: [[String: Any]] = alignedStations.map { item in
            let station = item.station
            let alignment = item.alignment
            return [
                "id": station.id,
                "name": station.displayName,
                "line": station.line,
                // Keep the source values in both the legacy fields and
                // explicit fields so consumers cannot mistake a projection
                // for the published station coordinate.
                "lat": station.lat,
                "lon": station.lon,
                "originalLat": station.lat,
                "originalLon": station.lon,
                "alignedLat": alignment.coordinate.latitude,
                "alignedLon": alignment.coordinate.longitude,
                "alignmentStatus": alignment.status,
                "alignmentSource": alignment.source,
                "alignmentDistanceMeters": alignment.distanceMeters as Any,
                "alignmentSegmentIndex": alignment.segmentIndex as Any,
                "alignmentPointIndex": alignment.pointIndex as Any,
                "alignmentSegmentProgress": alignment.segmentProgress as Any,
                "mapVisible": alignment.isRenderable,
                "isMajor": majorNames.contains(RailDataLoader.normalized(station.name)),
                "isTransfer": transferIDs.contains(station.id),
                "alignment": alignment.payload
            ]
        }
        let routeShapes: [[String: Any]] = dataset.lines.compactMap { line in
            guard let sourceSegments = dataset.routeShapes?[line.id] else { return nil }
            let segments: [[[String: Double]]] = sourceSegments.compactMap { segment in
                let coordinates = segment.compactMap { pair -> [String: Double]? in
                    guard pair.count == 2, pair[0].isFinite, pair[1].isFinite else { return nil }
                    return ["lat": pair[0], "lon": pair[1]]
                }
                return coordinates.count > 1 ? coordinates : nil
            }
            guard !segments.isEmpty else { return nil }
            return ["lineID": line.id, "segments": segments]
        }
        // Unity needs the verified station ordering only to continue a marker
        // after its current real-time/timetable hop. The actual travelled
        // geometry still comes exclusively from routeShapes and is re-snapped
        // for every leg, so this cannot create a straight shortcut.
        let stationOrders: [[String: Any]] = dataset.lines.map { line in
            let lineStations = dataset.stations.filter {
                $0.line == line.id && renderableStationIDs.contains($0.id)
            }
            var idByName: [String: String] = [:]
            for station in lineStations {
                let key = stationLabelKey(station.name)
                if idByName[key] == nil {
                    idByName[key] = station.id
                }
            }
            var seen = Set<String>()
            let labelIDs = (dataset.routeLabels[line.id] ?? []).compactMap { label -> String? in
                let id = idByName[stationLabelKey(label)]
                return id.flatMap { seen.insert($0).inserted ? $0 : nil }
            }
            let stationIDs = labelIDs.count > 1 ? labelIDs : lineStations.map(\.id)
            return ["lineID": line.id, "stationIDs": stationIDs]
        }

        return jsonString([
            "contractVersion": "station-alignment-v1",
            "bundleDate": dataset.bundleDate,
            "lines": lines,
            "stations": stations,
            "routeShapes": routeShapes,
            "stationOrders": stationOrders
        ])
    }

    private struct Alignment {
        let coordinate: CLLocationCoordinate2D
        let status: String
        let source: String
        let distanceMeters: Any
        let segmentIndex: Any
        let pointIndex: Any
        let segmentProgress: Any
        let payload: [String: Any]
        let isRenderable: Bool
    }

    private static func stationAlignment(for station: RailStation, in dataset: RailDataset) -> Alignment {
        let original = station.coordinate
        let expectedStationNames = Set((dataset.routeLabels[station.line] ?? []).map(stationLabelKey))
        guard expectedStationNames.contains(stationLabelKey(station.name)) else {
            return rejectedAlignment(
                original: original,
                reason: "notInBundledRouteOrder"
            )
        }
        let segments = (dataset.routeShapes?[station.line] ?? []).compactMap { rawSegment in
            let segment = rawSegment.compactMap { pair -> CLLocationCoordinate2D? in
                guard pair.count == 2, pair[0].isFinite, pair[1].isFinite else { return nil }
                return CLLocationCoordinate2D(latitude: pair[0], longitude: pair[1])
            }
            return segment.count > 1 ? segment : nil
        }
        guard let snap = RailRoutePathSnapper.snap(original, onto: segments) else {
            return rejectedAlignment(
                original: original,
                reason: "missingSameLineVector"
            )
        }
        guard snap.distanceMeters <= maximumRenderableAlignmentDistance else {
            return rejectedAlignment(
                original: original,
                distanceMeters: snap.distanceMeters,
                segmentIndex: snap.segmentIndex,
                pointIndex: snap.pointIndex,
                segmentProgress: snap.segmentProgress,
                reason: "sameLineVectorDistanceOver250m"
            )
        }
        let status = snap.distanceMeters <= 100 ? "verified" : "review"
        return Alignment(
            coordinate: snap.coordinate,
            status: status,
            source: "bundledOSMRouteShape",
            distanceMeters: snap.distanceMeters,
            segmentIndex: snap.segmentIndex,
            pointIndex: snap.pointIndex,
            segmentProgress: snap.segmentProgress,
            payload: alignmentPayload(
                status: status,
                source: "bundledOSMRouteShape",
                coordinate: snap.coordinate,
                distanceMeters: snap.distanceMeters,
                segmentIndex: snap.segmentIndex,
                pointIndex: snap.pointIndex,
                segmentProgress: snap.segmentProgress,
                reason: status == "verified" ? "sameLineVectorWithin100m" : "sameLineVectorWithin250m",
                isRenderable: true
            ),
            isRenderable: true
        )
    }

    private static func rejectedAlignment(
        original: CLLocationCoordinate2D,
        distanceMeters: Any = NSNull(),
        segmentIndex: Any = NSNull(),
        pointIndex: Any = NSNull(),
        segmentProgress: Any = NSNull(),
        reason: String
    ) -> Alignment {
        Alignment(
            coordinate: original,
            status: "rejected",
            source: "originalCoordinate",
            distanceMeters: distanceMeters,
            segmentIndex: segmentIndex,
            pointIndex: pointIndex,
            segmentProgress: segmentProgress,
            payload: alignmentPayload(
                status: "rejected",
                source: "originalCoordinate",
                coordinate: original,
                distanceMeters: distanceMeters,
                segmentIndex: segmentIndex,
                pointIndex: pointIndex,
                segmentProgress: segmentProgress,
                reason: reason,
                isRenderable: false
            ),
            isRenderable: false
        )
    }

    private static func stationLabelKey(_ value: String) -> String {
        RailDataLoader.normalized(value)
            .replacingOccurrences(of: "지하", with: "")
            .replacingOccurrences(of: "지선", with: "")
    }

    private static func alignmentPayload(
        status: String,
        source: String,
        coordinate: CLLocationCoordinate2D,
        distanceMeters: Any,
        segmentIndex: Any,
        pointIndex: Any,
        segmentProgress: Any,
        reason: String,
        isRenderable: Bool
    ) -> [String: Any] {
        [
            "status": status,
            "source": source,
            "lat": coordinate.latitude,
            "lon": coordinate.longitude,
            "distanceMeters": distanceMeters,
            "segmentIndex": segmentIndex,
            "pointIndex": pointIndex,
            "segmentProgress": segmentProgress,
            "reason": reason,
            "isRenderable": isRenderable
        ]
    }

    private static func jsonString(_ object: Any) -> String? {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object),
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }
        return string
    }
}
