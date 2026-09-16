import CoreLocation
import MapKit
import SceneKit
import SwiftUI
import UIKit

/// A lightweight 3D rail-world surface. It intentionally keeps the existing
/// timetable, route and realtime model as its data source while rendering a
/// game-like scene locally. It is the always-available renderer; a Unity
/// export can replace it without changing the map model or route contracts.
struct Metro3DMapView: UIViewRepresentable {
    @ObservedObject var model: RailFeatureModel
    let onZoomRatioChanged: (Float) -> Void

    func makeUIView(context: Context) -> Metro3DSceneView {
        let view = Metro3DSceneView(frame: .zero)
        bindZoomRatio(to: view)
        view.configure(model: model)
        return view
    }

    func updateUIView(_ uiView: Metro3DSceneView, context: Context) {
        bindZoomRatio(to: uiView)
        uiView.configure(model: model)
    }

    private func bindZoomRatio(to view: Metro3DSceneView) {
        view.onZoomRatioChange = onZoomRatioChanged
    }
}

final class Metro3DSceneView: SCNView, UIGestureRecognizerDelegate, RailWorldMapCommandTarget {
    private enum StationLOD: Equatable {
        case overview
        case standard
        case detail
    }

    private struct StationPresentation {
        let isMajor: Bool
        let isTransfer: Bool
        let isActive: Bool
        let isHighlighted: Bool
        let radius: CGFloat
    }

    private weak var model: RailFeatureModel?
    private let sceneRoot = SCNNode()
    private let boundaryRoot = SCNNode()
    private let boundaryLabelRoot = SCNNode()
    private let routeRoot = SCNNode()
    private let activeRouteRoot = SCNNode()
    private let stationRoot = SCNNode()
    private let selectionRoot = SCNNode()
    private let trainRoot = SCNNode()
    private let cameraNode = SCNNode()
    private let cameraTarget = SCNNode()

    private var geometryKey = ""
    private var visualKey = ""
    private var routeNodes: [String: SCNNode] = [:]
    private var stationNodes: [String: SCNNode] = [:]
    private var stationLabelNodes: [String: SCNNode] = [:]
    private var boundaryLabelNodes: [String: (node: SCNNode, layer: BoundaryLayer)] = [:]
    private var visibleStationLabelCells = Set<String>()
    private var stationPresentations: [String: StationPresentation] = [:]
    private var stationLOD: StationLOD = .overview
    private var routeStrokeBucket = -1
    private var lastScreenMetricsScale: Float = -1
    private var lastAppliedTrainCameraScale: Float = -1
    private var lastInteractiveMetricScale: Float = -1
    private var cameraDisplayLink: CADisplayLink?
    private var hasPendingCameraPresentation = false
    private var pendingScreenMetricsUpdate = false
    private var pendingForcedScreenMetricsUpdate = false
    private var pendingLabelLayoutUpdate = false
    private var hasAppliedInitialLayout = false
    private var lastAccessibilityValue = ""
    private var trainNodesByID: [String: SCNNode] = [:]
    private var trainLinesByID: [String: String] = [:]
    private var trainBaseScales: [ObjectIdentifier: Float] = [:]
    private var trainHaloImageCache: [String: UIImage] = [:]
    private var trainSilhouetteImageCache: [String: UIImage] = [:]
    private var liveObservationsByID: [String: RailTrainObservation] = [:]
    private var liveRouteSnapsByID: [String: RailRoutePathSnap] = [:]
    private var previewTrainNodes: [String: SCNNode] = [:]
    private var lastRealtimeRevision = -1
    private var mapCenter = SCNVector3Zero
    private var cameraScale: Float = 1_200
    private let minimumCameraScale: Float = 12
    private let maximumCameraScale: Float = 20_000
    private let worldUnitsPerDegree: Float = 1_000
    private let referenceLatitude: Float = 37.5
    private let referenceLongitude: Float = 127.0
    private let panSensitivity: Float = 1.45
    private let stationLabelScaleMultiplier: CGFloat = 3
    private let defaultCameraScale: Float = 1_200
    private let trainTokenModelSpan: Float = 29.2 // 15pt car pitch + 14.2pt widest car stripe
    private let trainTokenMinimumPointSpan: CGFloat = 24
    // Keep the token just above the route ribbon. A large Y offset projects
    // away from the line under the intentionally tilted orthographic camera.
    private let trainTrackHeight: Float = 2.05
    private let labelCellSize = CGSize(width: 132, height: 54)
    private var lastReportedZoomRatio: Float = -1
    var onZoomRatioChange: ((Float) -> Void)?

    override init(frame: CGRect = .zero, options: [String : Any]? = nil) {
        super.init(frame: frame, options: options)
        configureScene()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureScene()
    }

    func configure(model: RailFeatureModel) {
        if self.model !== model {
            self.model = model
            geometryKey = ""
            visualKey = ""
            lastRealtimeRevision = -1
        }

        let nextGeometryKey = "\(model.dataset.bundleDate)|\(model.dataset.stations.count)|\(model.dataset.lines.count)"
        if nextGeometryKey != geometryKey {
            geometryKey = nextGeometryKey
            rebuildStaticScene(from: model)
        }

        let nextVisualKey = [
            model.routeResult?.id ?? "none",
            model.selectedStation?.line ?? "none",
            model.selectedStation?.id ?? "none",
            model.routeOrigin?.id ?? "none",
            model.routeDestination?.id ?? "none",
            model.activeRouteLineIDs.sorted().joined(separator: ","),
            model.activeRouteStationIDs.count.description
        ].joined(separator: "|")
        if nextVisualKey != visualKey {
            visualKey = nextVisualKey
            updateRouteMaterials(from: model)
            rebuildStations(from: model)
            rebuildActiveRoute(from: model)
            rebuildSelectionEffects(from: model)
            updateTrainVisibility(from: model)
            updateStationLOD()
        }

        if model.realtimeRevision != lastRealtimeRevision {
            lastRealtimeRevision = model.realtimeRevision
            rebuildTrains(from: model)
        }
        updateAccessibilityValue()
    }

    private func configureScene() {
        backgroundColor = UIColor(red: 0.91, green: 0.94, blue: 0.98, alpha: 1)
        scene = SCNScene()
        scene?.rootNode.addChildNode(sceneRoot)
        sceneRoot.addChildNode(boundaryRoot)
        sceneRoot.addChildNode(boundaryLabelRoot)
        sceneRoot.addChildNode(routeRoot)
        sceneRoot.addChildNode(activeRouteRoot)
        sceneRoot.addChildNode(stationRoot)
        sceneRoot.addChildNode(selectionRoot)
        sceneRoot.addChildNode(trainRoot)

        let camera = SCNCamera()
        camera.usesOrthographicProjection = true
        camera.orthographicScale = CGFloat(cameraScale)
        camera.zNear = 0.1
        camera.zFar = 30_000
        cameraNode.camera = camera
        sceneRoot.addChildNode(cameraTarget)
        sceneRoot.addChildNode(cameraNode)
        resetCamera(animated: false)

        allowsCameraControl = false
        isPlaying = true
        rendersContinuously = true
        // SceneKit cannot render a useful 240 fps stream on iOS. Use the
        // device's high-refresh path (capped at 120) and coalesce map work at
        // input-frame granularity instead of rebuilding static geometry.
        let maximumRefresh = UIScreen.main.maximumFramesPerSecond
        preferredFramesPerSecond = min(maximumRefresh, 120)
        antialiasingMode = maximumRefresh >= 120 ? .none : .multisampling2X
        configureCameraDisplayLink(maximumRefresh: maximumRefresh)
        // Both rail-world surfaces publish this identifier so UI tests and
        // VoiceOver describe the map the same way whichever renderer is linked.
        accessibilityIdentifier = "home.railMap"
        accessibilityLabel = "3D 수도권 철도 지도. 드래그와 핀치로 이동하고 크게 확대할 수 있습니다."

        addGestureRecognizer(makeGesture(UIPanGestureRecognizer(target: self, action: #selector(handlePan))))
        addGestureRecognizer(makeGesture(UIPinchGestureRecognizer(target: self, action: #selector(handlePinch))))

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tap.delegate = self
        addGestureRecognizer(tap)

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        doubleTap.delegate = self
        addGestureRecognizer(doubleTap)
        tap.require(toFail: doubleTap)

        isAccessibilityElement = true
    }

    // MARK: - Window attachment

    /// The rail world registers itself as the HUD's command target only while
    /// it is actually on screen, so the home map and the watch screen cannot
    /// both answer a zoom command.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            RailWorldCommandRouter.shared.unregister(self)
        } else {
            RailWorldCommandRouter.shared.register(self)
        }
    }

    // MARK: - RailWorldMapCommandTarget

    func handle(_ command: RailWorldMapCommand) {
        switch command {
        case .zoomIn:
            zoomIn()
        case .zoomOut:
            zoomOut()
        case .reset:
            resetViewport()
        case let .focus(coordinate, spanMeters):
            focus(on: coordinate, spanMeters: spanMeters)
        }
    }

    /// Recentres the orthographic camera. `spanMeters` is clamped to the same
    /// 12...20,000 world-unit band the pinch gesture uses so a caller cannot
    /// drive the camera outside the range the label LOD was tuned for.
    func focus(on coordinate: CLLocationCoordinate2D, spanMeters: CLLocationDistance) {
        guard coordinate.latitude.isFinite, coordinate.longitude.isFinite,
              spanMeters.isFinite, spanMeters > 0 else {
            return
        }
        let metersPerWorldUnit = 111_132.0 / Double(worldUnitsPerDegree)
        let requested = Float(spanMeters / metersPerWorldUnit)
        cameraScale = min(maximumCameraScale, max(minimumCameraScale, requested))
        let target = worldPoint(for: coordinate)
        mapCenter = SCNVector3(target.x, mapCenter.y, target.z)
        updateCamera(animated: true, forceScreenMetrics: true)
        if let model { refreshRouteStrokeWidthIfNeeded(from: model, force: true) }
    }

    deinit {
        cameraDisplayLink?.invalidate()
    }

    private func configureCameraDisplayLink(maximumRefresh: Int) {
        let displayRate = min(maximumRefresh, 120)
        let link = CADisplayLink(target: self, selector: #selector(presentPendingCameraUpdate))
        if #available(iOS 15.0, *) {
            link.preferredFrameRateRange = CAFrameRateRange(
                minimum: 30,
                maximum: Float(displayRate),
                preferred: Float(displayRate)
            )
        } else {
            link.preferredFramesPerSecond = displayRate
        }
        link.add(to: .main, forMode: .common)
        link.isPaused = true
        cameraDisplayLink = link
    }

    private func makeGesture<T: UIGestureRecognizer>(_ gesture: T) -> T {
        gesture.delegate = self
        gesture.cancelsTouchesInView = false
        return gesture
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        // The SwiftUI representable is first configured with a zero frame.
        // Re-apply the inverse camera scale once the real viewport exists so
        // the first rendered frame already has true screen-fixed vectors.
        guard !hasAppliedInitialLayout, bounds.height > 0 else { return }
        hasAppliedInitialLayout = true
        updateCamera(animated: false)
        if let model {
            refreshRouteStrokeWidthIfNeeded(from: model, force: true)
            rebuildActiveRoute(from: model)
        }
    }

    private func rebuildStaticScene(from model: RailFeatureModel) {
        clearChildren(of: routeRoot)
        clearChildren(of: boundaryRoot)
        clearChildren(of: boundaryLabelRoot)
        clearChildren(of: activeRouteRoot)
        clearChildren(of: stationRoot)
        clearChildren(of: selectionRoot)
        clearChildren(of: trainRoot)
        routeNodes.removeAll(keepingCapacity: true)
        boundaryLabelNodes.removeAll(keepingCapacity: true)
        visibleStationLabelCells.removeAll(keepingCapacity: true)
        stationNodes.removeAll(keepingCapacity: true)
        stationLabelNodes.removeAll(keepingCapacity: true)
        stationPresentations.removeAll(keepingCapacity: true)
        stationLOD = .overview
        trainNodesByID.removeAll(keepingCapacity: true)
        trainLinesByID.removeAll(keepingCapacity: true)
        trainBaseScales.removeAll(keepingCapacity: true)
        liveObservationsByID.removeAll(keepingCapacity: true)
        liveRouteSnapsByID.removeAll(keepingCapacity: true)
        previewTrainNodes.removeAll(keepingCapacity: true)

        addGameFloor()
        addBundledBoundaryMap()
        for line in model.dataset.lines {
            let node = makeRouteNode(lineID: line.id, model: model)
            routeRoot.addChildNode(node)
            routeNodes[line.id] = node
        }
        rebuildStations(from: model)
        rebuildTrains(from: model)
        rebuildActiveRoute(from: model)
        updateRouteMaterials(from: model)
        rebuildSelectionEffects(from: model)
    }

    private func addGameFloor() {
        sceneRoot.childNodes
            .filter { $0.name == "game-floor" || $0.name == "game-grid" }
            .forEach { $0.removeFromParentNode() }
        let floor = SCNNode(geometry: SCNPlane(width: 5_000, height: 5_000))
        floor.name = "game-floor"
        floor.eulerAngles.x = -.pi / 2
        floor.position.y = -8
        let floorMaterial = SCNMaterial()
        floorMaterial.diffuse.contents = UIColor(red: 0.96, green: 0.975, blue: 0.99, alpha: 1)
        floorMaterial.lightingModel = SCNMaterial.LightingModel.constant
        floor.geometry?.materials = [floorMaterial]
        sceneRoot.addChildNode(floor)

        let grid = SCNNode()
        grid.name = "game-grid"
        var vertices: [SCNVector3] = []
        var indices: [Int32] = []
        let extent: Float = 2_500
        stride(from: -extent, through: extent, by: 100).forEach { value in
            let index = Int32(vertices.count)
            vertices.append(SCNVector3(-extent, -6, value))
            vertices.append(SCNVector3(extent, -6, value))
            indices.append(index)
            indices.append(index + 1)
            let verticalIndex = Int32(vertices.count)
            vertices.append(SCNVector3(value, -6, -extent))
            vertices.append(SCNVector3(value, -6, extent))
            indices.append(verticalIndex)
            indices.append(verticalIndex + 1)
        }
        let source = SCNGeometrySource(vertices: vertices)
        let element = SCNGeometryElement(indices: indices, primitiveType: .line)
        let geometry = SCNGeometry(sources: [source], elements: [element])
        let gridMaterial = SCNMaterial()
        gridMaterial.diffuse.contents = UIColor(red: 0.74, green: 0.82, blue: 0.91, alpha: 0.28)
        gridMaterial.lightingModel = SCNMaterial.LightingModel.constant
        gridMaterial.transparency = 0.28
        geometry.materials = [gridMaterial]
        grid.geometry = geometry
        sceneRoot.addChildNode(grid)
    }

    /// Uses the same bundled GeoJSON boundaries as the 2D map, projected with
    /// `worldPoint` so real administrative outlines and OSM rail geometry share
    /// one coordinate system. No online basemap or generated coordinate data is
    /// involved.
    private func addBundledBoundaryMap() {
        for descriptor in BoundaryResourceDescriptor.all {
            guard let overlays = try? BoundaryResourceLoader.load(descriptor),
                  let node = makeBoundaryNode(overlays: overlays, layer: descriptor.layer) else {
                continue
            }
            boundaryRoot.addChildNode(node)
            addBoundaryLabels(overlays: overlays, layer: descriptor.layer)
        }
        updateBoundaryLabelVisibility()
    }

    /// Adds a small, LOD-aware name layer above the real administrative
    /// boundaries.  The geometry remains vector-based, but only one label is
    /// created for the largest polygon of each named feature so detail does
    /// not turn into hundreds of duplicate text meshes.
    private func addBoundaryLabels(overlays: [MKOverlay], layer: BoundaryLayer) {
        var candidates: [String: (name: String, coordinate: CLLocationCoordinate2D, area: Double)] = [:]
        for polygon in overlays.compactMap({ $0 as? MKPolygon }) {
            guard let name = polygon.subtitle, !name.isEmpty else { continue }
            let rect = polygon.boundingMapRect
            let area = rect.size.width * rect.size.height
            let center = MKMapPoint(
                x: rect.origin.x + rect.size.width / 2,
                y: rect.origin.y + rect.size.height / 2
            ).coordinate
            let key = "\(layer.rawValue)|\(name)"
            if (candidates[key]?.area ?? 0) < area {
                candidates[key] = (name: name, coordinate: center, area: area)
            }
        }

        for (key, candidate) in candidates {
            let text = SCNText(string: candidate.name, extrusionDepth: 0.04)
            text.font = UIFont.systemFont(
                ofSize: stationLabelPointSize * 0.82,
                weight: .semibold
            )
            text.flatness = 0.7
            text.firstMaterial = makeMaterial(color: .darkGray, alpha: 0.72)
            let node = SCNNode(geometry: text)
            node.name = "boundary-label::\(key)"
            node.position = worldPoint(for: candidate.coordinate, y: 4)
            node.scale = SCNVector3(labelWorldScale, labelWorldScale, labelWorldScale)
            node.constraints = [SCNBillboardConstraint()]
            boundaryLabelRoot.addChildNode(node)
            boundaryLabelNodes[key] = (node: node, layer: layer)
        }
    }

    private func updateBoundaryLabelVisibility() {
        var occupiedCells = visibleStationLabelCells
        let orderedEntries = boundaryLabelNodes.values.sorted { lhs, rhs in
            let leftPriority = boundaryLabelPriority(lhs.layer)
            let rightPriority = boundaryLabelPriority(rhs.layer)
            if leftPriority != rightPriority { return leftPriority > rightPriority }
            return (lhs.node.name ?? "") < (rhs.node.name ?? "")
        }
        for entry in orderedEntries {
            let isEligible: Bool
            switch entry.layer {
            case .province:
                isEligible = true
            case .municipality:
                isEligible = cameraScale <= 760
            case .seoulNeighborhood:
                // Neighborhood names remain a close-up layer; the vector
                // boundaries are visible before their labels are admitted.
                isEligible = cameraScale <= 220
            }
            let cells = labelCells(for: labelScreenRect(for: entry.node))
            let canShow = isEligible && !cells.isEmpty && cells.allSatisfy { !occupiedCells.contains($0) }
            entry.node.isHidden = !canShow
            if canShow { occupiedCells.formUnion(cells) }
            entry.node.scale = SCNVector3(labelWorldScale, labelWorldScale, labelWorldScale)
        }
    }

    private func boundaryLabelPriority(_ layer: BoundaryLayer) -> Int {
        switch layer {
        case .province: return 1
        case .municipality: return 0
        case .seoulNeighborhood: return 0
        }
    }

    private func makeBoundaryNode(
        overlays: [MKOverlay],
        layer: BoundaryLayer
    ) -> SCNNode? {
        var vertices: [SCNVector3] = []
        var indices: [Int32] = []

        func appendOutline(_ polygon: MKPolygon) {
            guard polygon.pointCount > 1 else { return }
            var coordinates = Array(
                repeating: CLLocationCoordinate2D(),
                count: polygon.pointCount
            )
            polygon.getCoordinates(
                &coordinates,
                range: NSRange(location: 0, length: polygon.pointCount)
            )
            for index in coordinates.indices {
                let nextIndex = coordinates.index(after: index) == coordinates.endIndex
                    ? coordinates.startIndex
                    : coordinates.index(after: index)
                let pair = (coordinates[index], coordinates[nextIndex])
                let base = Int32(vertices.count)
                vertices.append(worldPoint(for: pair.0, y: -4))
                vertices.append(worldPoint(for: pair.1, y: -4))
                indices.append(contentsOf: [base, base + 1])
            }
            polygon.interiorPolygons?.forEach(appendOutline)
        }

        overlays.compactMap { $0 as? MKPolygon }.forEach(appendOutline)
        guard !vertices.isEmpty else { return nil }

        let source = SCNGeometrySource(vertices: vertices)
        let element = SCNGeometryElement(indices: indices, primitiveType: .line)
        let geometry = SCNGeometry(sources: [source], elements: [element])
        let material: SCNMaterial
        switch layer {
        case .province:
            material = makeMaterial(color: UIColor(red: 0.19, green: 0.31, blue: 0.45, alpha: 1), alpha: 0.42)
        case .municipality:
            material = makeMaterial(color: UIColor(red: 0.32, green: 0.43, blue: 0.55, alpha: 1), alpha: 0.16)
        case .seoulNeighborhood:
            material = makeMaterial(color: UIColor(red: 0.19, green: 0.31, blue: 0.45, alpha: 1), alpha: 0.31)
        }
        geometry.materials = [material]
        let node = SCNNode(geometry: geometry)
        node.name = "boundary::\(layer.rawValue)"
        return node
    }

    private func makeRouteNode(
        lineID: String,
        model: RailFeatureModel,
        halfWidth: Float? = nil
    ) -> SCNNode {
        var vertices: [SCNVector3] = []
        var indices: [Int32] = []
        // Half-width is derived from the viewport so the full ribbon is about
        // two screen pixels, while retaining a solid continuous route.
        let width = halfWidth ?? routeHalfWidthWorld
        for segment in model.routeShapeSegments(for: lineID) {
            for pair in zip(segment, segment.dropFirst()) {
                let first = worldPoint(for: pair.0)
                let second = worldPoint(for: pair.1)
                let dx = second.x - first.x
                let dz = second.z - first.z
                let length = max(0.001, sqrt(dx * dx + dz * dz))
                let nx = -dz / length * width
                let nz = dx / length * width
                let base = Int32(vertices.count)
                vertices.append(SCNVector3(first.x + nx, 2, first.z + nz))
                vertices.append(SCNVector3(first.x - nx, 2, first.z - nz))
                vertices.append(SCNVector3(second.x + nx, 2, second.z + nz))
                vertices.append(SCNVector3(second.x - nx, 2, second.z - nz))
                indices.append(contentsOf: [base, base + 1, base + 2, base + 2, base + 1, base + 3])
            }
        }

        let node = SCNNode()
        guard !vertices.isEmpty else { return node }
        let source = SCNGeometrySource(vertices: vertices)
        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)
        let geometry = SCNGeometry(sources: [source], elements: [element])
        geometry.firstMaterial = makeMaterial(color: model.lineColor(lineID), alpha: 0.2)
        node.geometry = geometry
        node.name = "route::\(lineID)"
        return node
    }

    private func updateRouteMaterials(from model: RailFeatureModel) {
        let hasJourney = model.routeResult != nil
        for (lineID, node) in routeNodes {
            let active = model.activeRouteLineIDs.contains(lineID)
            let alpha: CGFloat = hasJourney ? 0.16 : (active ? 0.95 : (model.hasActiveRoute ? 0.12 : 0.34))
            node.geometry?.firstMaterial = makeMaterial(color: model.lineColor(lineID), alpha: alpha)
        }
    }

    private func rebuildStations(from model: RailFeatureModel) {
        clearChildren(of: stationRoot)
        stationNodes.removeAll(keepingCapacity: true)
        stationLabelNodes.removeAll(keepingCapacity: true)
        stationPresentations.removeAll(keepingCapacity: true)
        let majorNames = Set(["서울역", "강남역", "홍대입구역", "잠실역", "김포공항역", "인천공항1터미널역"].map(RailDataLoader.normalized))

        for station in model.dataset.stations where station.lat >= 36.7 && station.lat <= 38.2 {
            let isActive = model.isStationActive(station)
            // The model resolves interchange complexes once at init. Rebuilding
            // the grouping here on every render was both slow and wrong: the
            // per-line coordinates in the bundle never match exactly, so no
            // station was ever recognised as a transfer.
            let isTransfer = model.isTransferStation(station)
            let isMajor = majorNames.contains(RailDataLoader.normalized(station.name))
            // The prior 2.8-world-unit regular marker rendered at only about
            // five points on an iPad overview. Use a readable game-token
            // footprint; the parent still applies the inverse camera scale.
            let radius: CGFloat = isTransfer ? 8.0 : isMajor ? 6.0 : 4.4
            let highlighted = station.id == model.selectedStation?.id
                || station.id == model.routeOrigin?.id
                || station.id == model.routeDestination?.id
            // A selected route may dim context, but it must not erase the
            // tappable station layer from the native SceneKit world.
            let iconAlpha: CGFloat = model.hasActiveRoute ? (isActive ? 1 : 0.36) : 0.78
            let node = makeStationIcon(
                radius: radius,
                color: model.lineColor(station.line),
                alpha: iconAlpha,
                isTransfer: isTransfer
            )
            // The station geometry is authored in map-world units, but its
            // icon must remain a fixed-size vector token on screen as the
            // orthographic camera zooms.
            node.scale = SCNVector3(labelWorldScale, labelWorldScale, labelWorldScale)
            node.position = worldPoint(for: station.coordinate, y: 8)
            node.name = "station::\(station.id)"
            stationRoot.addChildNode(node)
            stationNodes[station.id] = node
            stationPresentations[station.id] = StationPresentation(
                isMajor: isMajor,
                isTransfer: isTransfer,
                isActive: isActive,
                isHighlighted: highlighted,
                radius: radius
            )

            // Build labels once and toggle visibility by zoom level. The
            // geometry stays screen-fixed; only which names are shown changes.
            addStationLabel(for: station, to: node, radius: radius)
        }
    }

    private func makeStationIcon(
        radius: CGFloat,
        color: UIColor,
        alpha: CGFloat,
        isTransfer: Bool
    ) -> SCNNode {
        let node = SCNNode()

        let outerRadius = radius + (isTransfer ? 3.8 : 1.2)
        let outer = SCNCylinder(radius: outerRadius, height: isTransfer ? 2.8 : 3)
        outer.firstMaterial = makeMaterial(color: .white, alpha: alpha * 0.96)
        outer.firstMaterial?.emission.contents = UIColor.white.withAlphaComponent(alpha * 0.18)
        let outerNode = SCNNode(geometry: outer)
        outerNode.position.y = -0.4
        node.addChildNode(outerNode)

        if isTransfer {
            // A double-ring hub reads as a transfer station at overview zoom,
            // while its white centre keeps the line colour legible up close.
            let hubBorder = SCNCylinder(radius: radius + 2.9, height: 3.4)
            hubBorder.firstMaterial = makeMaterial(color: .darkGray, alpha: alpha * 0.9)
            let hubBorderNode = SCNNode(geometry: hubBorder)
            hubBorderNode.position.y = 0.1
            node.addChildNode(hubBorderNode)

            let hubCenter = SCNCylinder(radius: radius + 1.7, height: 4.1)
            hubCenter.firstMaterial = makeMaterial(color: .white, alpha: alpha)
            let hubCenterNode = SCNNode(geometry: hubCenter)
            hubCenterNode.position.y = 0.45
            node.addChildNode(hubCenterNode)
        }

        let inner = SCNCylinder(radius: radius, height: 4.5)
        inner.firstMaterial = makeMaterial(color: color, alpha: alpha)
        inner.firstMaterial?.emission.contents = color.withAlphaComponent(alpha * 0.28)
        let innerNode = SCNNode(geometry: inner)
        innerNode.position.y = isTransfer ? 0.8 : 0
        node.addChildNode(innerNode)

        if isTransfer {
            let ring = SCNTorus(ringRadius: radius + 2.8, pipeRadius: 0.65)
            ring.firstMaterial = makeMaterial(color: .white, alpha: alpha * 0.98)
            ring.firstMaterial?.emission.contents = UIColor.white.withAlphaComponent(alpha * 0.22)
            let ringNode = SCNNode(geometry: ring)
            ringNode.position.y = 2.05
            node.addChildNode(ringNode)

            let transferMark = SCNText(string: "↔", extrusionDepth: 0.05)
            transferMark.font = UIFont.systemFont(ofSize: 10, weight: .black)
            transferMark.firstMaterial = makeMaterial(color: .darkGray, alpha: alpha * 0.96)
            let transferNode = SCNNode(geometry: transferMark)
            transferNode.position = SCNVector3(-4, 3.1, 0)
            transferNode.scale = SCNVector3(0.72, 0.72, 0.72)
            transferNode.constraints = [SCNBillboardConstraint()]
            node.addChildNode(transferNode)
        }
        return node
    }

    private func addStationLabel(for station: RailStation, to stationNode: SCNNode, radius: CGFloat) {
        guard stationLabelNodes[station.id] == nil else { return }
        let label = SCNText(
            string: station.name.replacingOccurrences(of: "역", with: ""),
            extrusionDepth: 0.1
        )
        // Match the legend's "실시간 없음" caption: the text geometry is
        // authored in points and its parent applies the inverse camera scale.
        label.font = UIFont.systemFont(
            ofSize: stationLabelPointSize,
            weight: .semibold
        )
        label.flatness = 0.5
        label.firstMaterial = makeMaterial(color: .darkGray, alpha: 0.95)
        let labelNode = SCNNode(geometry: label)
        // The station parent supplies the inverse camera scale. A local scale
        // of one therefore keeps this 9pt label fixed in screen space.
        labelNode.scale = SCNVector3(1, 1, 1)
        labelNode.position = SCNVector3(
            -Float(radius),
            max(Float(radius + 2), stationLabelOffset),
            0
        )
        labelNode.constraints = [SCNBillboardConstraint()]
        if let presentation = stationPresentations[station.id] {
            labelNode.isHidden = !shouldShowLabel(for: presentation)
        }
        stationNode.addChildNode(labelNode)
        stationLabelNodes[station.id] = labelNode
    }

    private var stationLabelPointSize: CGFloat {
        UIFont.preferredFont(forTextStyle: .caption2).pointSize * stationLabelScaleMultiplier
    }

    private var stationLabelOffset: Float {
        Float(stationLabelPointSize + 6)
    }

    private func stationLOD(for scale: Float) -> StationLOD {
        if scale > 1_100 { return .overview }
        if scale > 350 { return .standard }
        return .detail
    }

    private func shouldShowLabel(for presentation: StationPresentation) -> Bool {
        // The caption size is fixed in screen space at every zoom. Visibility
        // follows the map's LOD so the overview remains legible while detail
        // zoom reveals every station name.
        switch stationLOD {
        case .overview:
            return presentation.isMajor || presentation.isHighlighted
        case .standard:
            return presentation.isMajor || presentation.isTransfer
                || presentation.isActive || presentation.isHighlighted
        case .detail:
            return true
        }
    }

    private func updateStationLOD(recomputeLabelLayout: Bool = true) {
        let next = stationLOD(for: cameraScale)
        let lodChanged = next != stationLOD
        stationLOD = next
        // Collision projection across every label is intentionally deferred
        // while a high-rate pinch is in progress. It runs when the LOD changes
        // or on the final gesture frame, never for every input sample.
        guard recomputeLabelLayout || lodChanged else { return }
        updateStationLabelVisibility()
        updateBoundaryLabelVisibility()
    }

    /// Labels are large by design, so LOD alone is not enough. A stable
    /// priority order reserves screen cells for selected/major/transfer names
    /// first, then omits candidates whose rendered rectangles would overlap.
    private func updateStationLabelVisibility() {
        visibleStationLabelCells.removeAll(keepingCapacity: true)
        let candidates = stationLabelNodes.compactMap { id, node -> (String, SCNNode, StationPresentation)? in
            guard let presentation = stationPresentations[id] else { return nil }
            return (id, node, presentation)
        }.sorted { lhs, rhs in
            let leftPriority = stationLabelPriority(lhs.2)
            let rightPriority = stationLabelPriority(rhs.2)
            return leftPriority == rightPriority ? lhs.0 < rhs.0 : leftPriority > rightPriority
        }
        for (_, labelNode, presentation) in candidates {
            guard shouldShowLabel(for: presentation) else {
                labelNode.isHidden = true
                continue
            }
            let cells = labelCells(for: labelScreenRect(for: labelNode))
            let canShow = !cells.isEmpty && cells.allSatisfy { !visibleStationLabelCells.contains($0) }
            labelNode.isHidden = !canShow
            if canShow { visibleStationLabelCells.formUnion(cells) }
        }
    }

    private func stationLabelPriority(_ presentation: StationPresentation) -> Int {
        if presentation.isHighlighted { return 4 }
        if presentation.isMajor { return 3 }
        if presentation.isTransfer { return 2 }
        if presentation.isActive { return 1 }
        return 0
    }

    private func labelScreenRect(for node: SCNNode) -> CGRect {
        let text = ((node.geometry as? SCNText)?.string as? String) ?? ""
        let width = max(stationLabelPointSize * 2, CGFloat(text.count) * stationLabelPointSize * 0.86)
        let height = stationLabelPointSize * 1.35
        let point = projectPoint(node.presentation.worldPosition)
        return CGRect(
            x: CGFloat(point.x) - width / 2 - 6,
            y: CGFloat(point.y) - height - 12,
            width: width + 12,
            height: height + 16
        )
    }

    private func labelCells(for rect: CGRect) -> Set<String> {
        let visibleRect = rect.intersection(bounds)
        guard !visibleRect.isNull, !visibleRect.isEmpty else { return [] }
        let minX = Int(floor(visibleRect.minX / labelCellSize.width))
        let maxX = Int(floor((visibleRect.maxX - 0.01) / labelCellSize.width))
        let minY = Int(floor(visibleRect.minY / labelCellSize.height))
        let maxY = Int(floor((visibleRect.maxY - 0.01) / labelCellSize.height))
        var cells = Set<String>()
        for x in minX...maxX {
            for y in minY...maxY {
                cells.insert("\(x)|\(y)")
            }
        }
        return cells
    }

    private var labelWorldScale: Float {
        let viewportHeight = Float(max(bounds.height, 800))
        // SCNText uses font points as world units. In an orthographic camera,
        // multiplying by cameraScale/viewportHeight keeps the glyph at 9pt
        // on screen while the map itself zooms.
        return max(0.001, cameraScale / viewportHeight)
    }

    private var trainWorldScale: Float {
        // Unlike labels, trains must use the map's actual on-screen height.
        // The old shared 800pt floor shrank an 18pt token to roughly 12–14pt
        // inside the shorter iPhone map viewport, which made it look like a
        // station dot. Orthographic scale / view height is the exact
        // world-unit-to-screen-point conversion.
        let viewportHeight = Float(bounds.height > 1 ? bounds.height : 800)
        return max(0.001, cameraScale / viewportHeight)
    }

    private func updateStationLabelScale() {
        let scale = labelWorldScale
        // Keep station icons at a constant screen radius while their world
        // positions continue to follow the vector map.
        for node in stationNodes.values {
            node.scale = SCNVector3(scale, scale, scale)
        }
        for (id, node) in stationLabelNodes {
            node.scale = SCNVector3(1, 1, 1)
            if let presentation = stationPresentations[id] {
                node.position = SCNVector3(
                    -Float(presentation.radius),
                    max(Float(presentation.radius + 2), stationLabelOffset),
                    0
                )
            }
        }
        for entry in boundaryLabelNodes.values {
            entry.node.scale = SCNVector3(scale, scale, scale)
        }
        // Selection rings live outside station nodes, so they need the same
        // inverse camera scale explicitly.
        for node in selectionRoot.childNodes {
            node.scale = SCNVector3(scale, scale, scale)
        }
    }

    private func updateTrainTokenScale() {
        // Trains are few and need to stay truly screen-fixed during every
        // pinch frame, unlike the larger text/label pass which is coalesced.
        for node in trainNodesByID.values {
            applyScreenFixedTrainScale(to: node)
        }
        for node in previewTrainNodes.values {
            applyScreenFixedTrainScale(to: node)
        }
    }

    private func rebuildActiveRoute(from model: RailFeatureModel) {
        clearChildren(of: activeRouteRoot)
        guard let result = model.routeResult else { return }
        // Reuse the bundled route vector. Direct station-to-station chords
        // are visually wrong at bends and no longer match the live train path.
        for lineID in Set(result.legs.map(\.line)) {
            let node = makeRouteNode(
                lineID: lineID,
                model: model,
                halfWidth: routeHalfWidthWorld * 1.7
            )
            node.geometry?.firstMaterial = makeMaterial(color: model.lineColor(lineID), alpha: 1)
            node.name = "active-line-\(lineID)"
            activeRouteRoot.addChildNode(node)
        }
    }

    private func rebuildSelectionEffects(from model: RailFeatureModel) {
        clearChildren(of: selectionRoot)

        var selections: [(RailStation, UIColor)] = []
        if let origin = model.routeOrigin {
            selections.append((origin, .systemGreen))
        }
        if let destination = model.routeDestination {
            selections.append((destination, .systemRed))
        }
        if let selected = model.selectedStation,
           !selections.contains(where: { $0.0.id == selected.id }) {
            selections.append((selected, model.lineColor(selected.line)))
        }

        for (station, color) in selections {
            let ring = SCNTorus(ringRadius: 11, pipeRadius: 2.2)
            ring.firstMaterial = makeMaterial(color: color, alpha: 0.95)
            let ringNode = SCNNode(geometry: ring)
            ringNode.name = "selection::\(station.id)"
            ringNode.scale = SCNVector3(labelWorldScale, labelWorldScale, labelWorldScale)
            ringNode.position = worldPoint(for: station.coordinate, y: 15)
            selectionRoot.addChildNode(ringNode)

            let pulseUp = SCNAction.group([
                .scale(to: 1.24, duration: 0.42),
                .fadeOpacity(to: 0.52, duration: 0.42)
            ])
            let pulseDown = SCNAction.group([
                .scale(to: 1.0, duration: 0.42),
                .fadeOpacity(to: 1.0, duration: 0.42)
            ])
            ringNode.runAction(.repeatForever(.sequence([pulseUp, pulseDown])), forKey: "selection-pulse")
        }
    }

    private func makePolylineRibbon(points: [SCNVector3], width: Float, color: UIColor, alpha: CGFloat) -> SCNNode {
        var vertices: [SCNVector3] = []
        var indices: [Int32] = []
        for pair in zip(points, points.dropFirst()) {
            let first = pair.0
            let second = pair.1
            let dx = second.x - first.x
            let dz = second.z - first.z
            let length = max(0.001, sqrt(dx * dx + dz * dz))
            let nx = -dz / length * width
            let nz = dx / length * width
            let base = Int32(vertices.count)
            vertices.append(SCNVector3(first.x + nx, first.y, first.z + nz))
            vertices.append(SCNVector3(first.x - nx, first.y, first.z - nz))
            vertices.append(SCNVector3(second.x + nx, second.y, second.z + nz))
            vertices.append(SCNVector3(second.x - nx, second.y, second.z - nz))
            indices.append(contentsOf: [base, base + 1, base + 2, base + 2, base + 1, base + 3])
        }
        let node = SCNNode()
        guard !vertices.isEmpty else { return node }
        let source = SCNGeometrySource(vertices: vertices)
        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)
        let geometry = SCNGeometry(sources: [source], elements: [element])
        geometry.firstMaterial = makeMaterial(color: color, alpha: alpha)
        node.geometry = geometry
        return node
    }

    private func rebuildTrains(from model: RailFeatureModel) {
        // The watch screen can narrow the map to specific lines. Filtering
        // here — before reconciliation — means both additions and removals go
        // through the same stable-ID diff instead of leaving orphan nodes.
        let observations = model.visibleTrainObservations
        guard !observations.isEmpty else {
            for node in previewTrainNodes.values {
                node.removeFromParentNode()
                trainBaseScales.removeValue(forKey: ObjectIdentifier(node))
            }
            previewTrainNodes.removeAll(keepingCapacity: true)
            reconcileLiveTrains([], model: model)
            // A deliberate line filter must be allowed to produce an empty
            // map; only an unfiltered feed falls back to the preview consists.
            if !model.isFilteringTrains {
                showPreviewTrains(from: model)
            }
            updateTrainTokenScale()
            return
        }

        // A live feed replaces the demo consists, but existing train nodes are
        // retained by stable provider ID. Only their target position/material
        // changes, so a 15-second poll never rebuilds the static map.
        for node in previewTrainNodes.values {
            node.removeFromParentNode()
            trainBaseScales.removeValue(forKey: ObjectIdentifier(node))
        }
        previewTrainNodes.removeAll(keepingCapacity: true)
        reconcileLiveTrains(observations, model: model)
        // A configured feed can temporarily contain only unavailable or
        // unsnappable rows. Keep a clearly labelled vector-bound preview in
        // that case instead of presenting an empty rail world.
        if !model.isFilteringTrains,
           !trainNodesByID.values.contains(where: { !$0.isHidden && $0.opacity > 0.01 }) {
            showPreviewTrains(from: model)
        }
        updateTrainTokenScale()
    }

    private func reconcileLiveTrains(_ observations: [RailTrainObservation], model: RailFeatureModel) {
        let expectedIDs = Set(observations.map { $0.train.stableValue })
        let removedIDs = trainNodesByID.keys.filter { !expectedIDs.contains($0) }
        for id in removedIDs {
            guard let node = trainNodesByID[id] else { continue }
            node.removeFromParentNode()
            trainNodesByID.removeValue(forKey: id)
            trainLinesByID.removeValue(forKey: id)
            trainBaseScales.removeValue(forKey: ObjectIdentifier(node))
            liveObservationsByID.removeValue(forKey: id)
            liveRouteSnapsByID.removeValue(forKey: id)
        }

        for observation in observations {
            let id = observation.train.stableValue
            let node: SCNNode
            if let existing = trainNodesByID[id], trainLinesByID[id] == observation.lineID {
                node = existing
            } else {
                if let replaced = trainNodesByID[id] {
                    replaced.removeFromParentNode()
                    trainBaseScales.removeValue(forKey: ObjectIdentifier(replaced))
                }
                let spec = RailVehicleCatalog.spec(for: observation.lineID)
                node = makeTrainNode(
                    spec: spec,
                    color: model.lineColor(observation.lineID),
                    lineID: observation.lineID
                )
                node.name = "live-train-\(id)"
                trainRoot.addChildNode(node)
                trainNodesByID[id] = node
                trainLinesByID[id] = observation.lineID
                liveRouteSnapsByID.removeValue(forKey: id)
            }

            liveObservationsByID[id] = observation
            applyTrainStatus(observation, to: node, model: model)
            guard observation.status != .unavailable,
                  let routePosition = routePosition(for: observation, model: model) else {
                node.isHidden = true
                liveRouteSnapsByID.removeValue(forKey: id)
                continue
            }
            node.isHidden = false
            moveLiveTrain(
                node,
                id: id,
                to: routePosition.snap,
                heading: routePosition.heading,
                lineSegments: model.routeShapeSegments(for: observation.lineID),
                duration: observation.status == .scheduleEstimate ? 7.5 : 1.2
            )
        }
    }

    /// Uses the same bundled route vectors as the line renderer. A provider
    /// coordinate that cannot be projected onto that line is intentionally
    /// hidden instead of being drawn at a raw off-track location.
    private func routePosition(
        for observation: RailTrainObservation,
        model: RailFeatureModel
    ) -> (snap: RailRoutePathSnap, heading: Float?)? {
        let lineID = observation.lineID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !lineID.isEmpty,
              model.dataset.lineByID[lineID] != nil,
              let coordinate = model.coordinate(for: observation) else { return nil }
        let segments = model.routeShapeSegments(for: lineID)
        guard !segments.isEmpty else { return nil }
        guard let snapped = RailRoutePathSnapper.snap(
            coordinate,
            onto: segments,
            maximumDistance: 3_000
        ) else {
            return nil
        }
        let directionOffset: Float
        switch observation.direction {
        case .down, .counterclockwise:
            directionOffset = .pi
        case .up, .clockwise, .unknown:
            directionOffset = 0
        }
        return (
            snapped,
            snapped.worldHeadingRadians + directionOffset
        )
    }

    private func moveLiveTrain(
        _ node: SCNNode,
        id: String,
        to target: RailRoutePathSnap,
        heading: Float?,
        lineSegments: [[CLLocationCoordinate2D]],
        duration: TimeInterval
    ) {
        let previous = liveRouteSnapsByID[id]
        liveRouteSnapsByID[id] = target
        node.removeAction(forKey: "live-move")

        guard let previous,
              let coordinates = RailRoutePathSnapper.interpolationPath(
                from: previous,
                to: target,
                in: lineSegments
              ),
              let points = liveRoutePoints(from: coordinates),
              points.count > 1 else {
            if let heading {
                node.eulerAngles.y = heading
            }
            node.position = worldPoint(for: target.coordinate, y: trainTrackHeight)
            return
        }

        // Every sampled frame sits on a bundled vector edge. The action's
        // interpolation follows those edges (including intermediate bends),
        // never a direct chord between provider coordinates.
        node.position = points[0]
        let headingOffset = (heading ?? target.worldHeadingRadians) - target.worldHeadingRadians
        let lengths = zip(points, points.dropFirst()).map { first, second in
            sqrt(pow(second.x - first.x, 2) + pow(second.z - first.z, 2))
        }
        let total = lengths.reduce(0, +)
        guard total > 0.001 else {
            node.position = points[points.count - 1]
            if let heading { node.eulerAngles.y = heading }
            return
        }
        let motionDuration = max(0.2, duration)
        let action = SCNAction.customAction(duration: motionDuration) { node, elapsed in
            let distance = total * Float(elapsed / CGFloat(motionDuration))
            var consumed: Float = 0
            for (index, length) in lengths.enumerated() {
                if distance <= consumed + length || index == lengths.count - 1 {
                    let local = max(0, min(1, (distance - consumed) / length))
                    let first = points[index]
                    let second = points[index + 1]
                    node.position = SCNVector3(
                        first.x + (second.x - first.x) * local,
                        first.y + (second.y - first.y) * local,
                        first.z + (second.z - first.z) * local
                    )
                    let dx = second.x - first.x
                    let dz = second.z - first.z
                    node.eulerAngles.y = atan2(-dz, dx) + headingOffset
                    return
                }
                consumed += length
            }
        }
        node.runAction(action, forKey: "live-move")
    }

    private func liveRoutePoints(from coordinates: [CLLocationCoordinate2D]) -> [SCNVector3]? {
        let points = coordinates.map { worldPoint(for: $0, y: trainTrackHeight) }
        guard points.allSatisfy({ $0.x.isFinite && $0.y.isFinite && $0.z.isFinite }) else { return nil }
        return points
    }

    private func applyTrainStatus(
        _ observation: RailTrainObservation,
        to node: SCNNode,
        model: RailFeatureModel
    ) {
        let alpha: CGFloat
        switch observation.status {
        case .realTime:
            alpha = 1
        case .scheduleEstimate:
            alpha = 0.88
        case .stale:
            alpha = 0.34
        case .unavailable:
            alpha = 0
        }
        let routeAlpha: CGFloat = model.hasActiveRoute && !model.activeRouteLineIDs.contains(observation.lineID)
            ? 0.22
            : 1
        node.opacity = alpha * routeAlpha

        // Keep the two-car sprite at its deliberately compact size, while
        // making the feed state unmistakable in dense station clusters.
        // This does not move or scale the validated rail coordinate.
        let haloColor: UIColor
        switch observation.status {
        case .realTime:
            haloColor = model.lineColor(observation.lineID)
        case .scheduleEstimate:
            haloColor = .systemOrange
        case .stale:
            haloColor = .systemGray
        case .unavailable:
            haloColor = .systemGray3
        }
        if let material = node.childNode(withName: "train-halo", recursively: false)?.geometry?.firstMaterial {
            let texture = trainHaloImage(color: haloColor)
            material.diffuse.contents = texture
            material.emission.contents = texture
        }
    }

    private func showPreviewTrains(from model: RailFeatureModel) {
        for node in trainNodesByID.values {
            node.removeFromParentNode()
            trainBaseScales.removeValue(forKey: ObjectIdentifier(node))
        }
        trainNodesByID.removeAll(keepingCapacity: true)
        trainLinesByID.removeAll(keepingCapacity: true)
        liveObservationsByID.removeAll(keepingCapacity: true)
        liveRouteSnapsByID.removeAll(keepingCapacity: true)

        for line in model.dataset.lines {
            let id = line.id
            if let existing = previewTrainNodes[id] {
                existing.isHidden = false
                existing.opacity = previewAlpha(for: id, model: model)
                continue
            }
            // A station coordinate can be near, but not necessarily on, the
            // rail geometry. Preview tokens are admitted only after an actual
            // bundled vector path is found, so their first rendered frame is
            // on the same route as the ribbon and live-train snapper.
            guard let points = previewRoutePoints(for: id, model: model, y: trainTrackHeight) else { continue }
            let spec = RailVehicleCatalog.spec(for: id)
            let train = makeTrainNode(spec: spec, color: model.lineColor(id), lineID: id)
            train.position = points[0]
            train.name = "preview-train-\(id)"
            train.isHidden = false
            train.opacity = previewAlpha(for: id, model: model)
            addPreviewBadge(to: train)
            trainRoot.addChildNode(train)
            previewTrainNodes[id] = train
            animatePreviewTrain(train, along: points)
        }

        let directID = "공항철도-직통"
        if previewTrainNodes[directID] == nil,
           let points = previewRoutePoints(for: "공항철도", model: model, y: trainTrackHeight) {
            let direct = makeTrainNode(
                spec: RailVehicleCatalog.airportDirectVehicle,
                color: UIColor.metroHex(RailVehicleCatalog.airportDirect.accentHex),
                lineID: "공항철도"
            )
            direct.position = points[0]
            direct.name = "preview-train-arex-direct"
            direct.isHidden = false
            direct.opacity = previewAlpha(for: "공항철도", model: model)
            addPreviewBadge(to: direct)
            trainRoot.addChildNode(direct)
            previewTrainNodes[directID] = direct
            animatePreviewTrain(direct, along: points)
        }
    }

    private func previewAlpha(for lineID: String, model: RailFeatureModel) -> CGFloat {
        guard model.hasActiveRoute else { return 0.7 }
        // A chosen route is prominent, but every two-car preview stays
        // discoverable rather than disappearing into the dimmed network.
        return model.activeRouteLineIDs.contains(lineID) ? 0.96 : 0.42
    }

    private func updateTrainVisibility(from model: RailFeatureModel) {
        for (id, node) in trainNodesByID {
            if let observation = liveObservationsByID[id] {
                applyTrainStatus(observation, to: node, model: model)
            }
        }
        for (id, node) in previewTrainNodes {
            let lineID = id == "공항철도-직통" ? "공항철도" : id
            node.opacity = previewAlpha(for: lineID, model: model)
        }
    }

    private func previewRoutePoints(
        for lineID: String,
        model: RailFeatureModel,
        y: Float
    ) -> [SCNVector3]? {
        let segments = model.routeShapeSegments(for: lineID)
        // OSM relation members are independent rail ways, not a guaranteed
        // ordered polyline. Joining distant members would draw a fictitious
        // straight movement, so each preview remains on one actual vector way.
        let sourceSegment = segments.max { routeLength($0) < routeLength($1) } ?? []
        let points = sourceSegment.map { worldPoint(for: $0, y: y) }
        return points.count > 1 ? points : nil
    }

    private func animatePreviewTrain(_ train: SCNNode, along points: [SCNVector3]) {
        train.position = points[0]
        let lengths = points.dropFirst().enumerated().map { index, point in
            let previous = points[index]
            let deltaX = point.x - previous.x
            let deltaZ = point.z - previous.z
            return sqrt(deltaX * deltaX + deltaZ * deltaZ)
        }
        let cumulative = lengths.reduce(into: [Float](arrayLiteral: 0)) { values, length in
            values.append(values.last! + length)
        }
        guard let totalLength = cumulative.last, totalLength > 0 else { return }
        let duration = max(18, min(120, Double(points.count) * 0.08))
        let action = SCNAction.customAction(duration: duration) { node, elapsed in
            let fraction = Float(max(0, min(1, elapsed / CGFloat(duration))))
            let distance = totalLength * fraction
            var upper = cumulative.firstIndex { $0 >= distance } ?? cumulative.count - 1
            upper = min(max(1, upper), points.count - 1)
            let lower = upper - 1
            let span = max(0.0001, cumulative[upper] - cumulative[lower])
            let local = (distance - cumulative[lower]) / span
            let start = points[lower]
            let end = points[upper]
            node.position = SCNVector3(
                start.x + (end.x - start.x) * local,
                start.y + (end.y - start.y) * local,
                start.z + (end.z - start.z) * local
            )
            node.eulerAngles.y = atan2(end.z - start.z, end.x - start.x)
        }
        train.runAction(.repeatForever(action), forKey: "preview-route")
    }

    private func routeLength(_ segment: [CLLocationCoordinate2D]) -> Float {
        zip(segment, segment.dropFirst()).reduce(0) { length, pair in
            let first = worldPoint(for: pair.0)
            let second = worldPoint(for: pair.1)
            let dx = second.x - first.x
            let dz = second.z - first.z
            return length + sqrt(dx * dx + dz * dz)
        }
    }

    private func addPreviewBadge(to train: SCNNode) {
        let text = SCNText(string: "예상", extrusionDepth: 0.05)
        text.font = UIFont.systemFont(ofSize: 6, weight: .bold)
        text.firstMaterial = makeMaterial(color: .darkGray, alpha: 0.8)
        let badge = SCNNode(geometry: text)
        badge.scale = SCNVector3(0.28, 0.28, 0.28)
        badge.position = SCNVector3(-5, 10, 0)
        badge.constraints = [SCNBillboardConstraint()]
        train.addChildNode(badge)
    }

    private lazy var trainTokenBaseScale: Float = {
        // A 10–18pt token was indistinguishable from a station on iPhone.
        // Keep the entire two-car silhouette at 24pt on screen at
        // every zoom level; halo is a separate, slightly larger status cue.
        Float(trainTokenMinimumPointSpan) / trainTokenModelSpan
    }()

    private func makeTrainNode(spec: RailVehicleSpec, color: UIColor, lineID _: String) -> SCNNode {
        let root = SCNNode()
        // Live, preview, and AREX direct all share this one measured base
        // span; `labelWorldScale` then makes it zoom invariant.
        trainBaseScales[ObjectIdentifier(root)] = trainTokenBaseScale
        applyScreenFixedTrainScale(to: root)
        // A camera-facing, high-contrast silhouette remains readable under the
        // tilted orthographic camera. The texture contains exactly two cars;
        // unlike tiny 3D roofs, its outline cannot disappear into the map.
        let sprite = SCNPlane(width: CGFloat(trainTokenModelSpan), height: 13)
        let spriteMaterial = SCNMaterial()
        let spriteTexture = trainSilhouetteImage(spec: spec, lineColor: color)
        spriteMaterial.diffuse.contents = spriteTexture
        spriteMaterial.emission.contents = spriteTexture
        spriteMaterial.lightingModel = .constant
        spriteMaterial.isDoubleSided = true
        spriteMaterial.blendMode = .alpha
        spriteMaterial.transparency = 1
        spriteMaterial.readsFromDepthBuffer = false
        spriteMaterial.writesToDepthBuffer = false
        spriteMaterial.diffuse.minificationFilter = .nearest
        spriteMaterial.diffuse.magnificationFilter = .nearest
        spriteMaterial.diffuse.mipFilter = .none
        sprite.materials = [spriteMaterial]
        let spriteNode = SCNNode(geometry: sprite)
        // The token is an overlay, but its x/z position is still the snapped
        // route coordinate and its y is only 2 world units above the ribbon.
        spriteNode.renderingOrder = 100
        spriteNode.constraints = [SCNBillboardConstraint()]
        root.addChildNode(spriteNode)

        // The two-car sprite itself stays at the requested minimum size. This
        // larger halo is only a status indicator so dense station clusters do
        // not bury the train underneath an identically colored station.
        let halo = SCNPlane(width: 36, height: 36)
        let haloMaterial = SCNMaterial()
        let haloTexture = trainHaloImage(color: color)
        haloMaterial.diffuse.contents = haloTexture
        haloMaterial.emission.contents = haloTexture
        haloMaterial.lightingModel = .constant
        haloMaterial.isDoubleSided = true
        haloMaterial.blendMode = .alpha
        haloMaterial.readsFromDepthBuffer = false
        haloMaterial.writesToDepthBuffer = false
        halo.materials = [haloMaterial]
        let haloNode = SCNNode(geometry: halo)
        haloNode.name = "train-halo"
        haloNode.renderingOrder = 90
        haloNode.constraints = [SCNBillboardConstraint()]
        root.addChildNode(haloNode)
        return root
    }

    private func trainSilhouetteImage(spec: RailVehicleSpec, lineColor: UIColor) -> UIImage {
        let lineHex = pixelHex(lineColor)
        let key = "\(spec.id)|\(lineHex)"
        if let cached = trainSilhouetteImageCache[key] { return cached }

        let size = CGSize(width: 116, height: 52)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let body = UIColor.metroHex(spec.bodyHex)
        let dark = UIColor(red: 0.035, green: 0.055, blue: 0.10, alpha: 1)
        let front = spec.isExpress
            ? UIColor(red: 0.94, green: 0.49, blue: 0.20, alpha: 1)
            : lineColor
        let image = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let context = renderer.cgContext
            context.setShouldAntialias(false)
            for origin in [CGFloat(7), 65] {
                dark.setFill()
                context.fill(CGRect(x: origin - 4, y: 11, width: 52, height: 30))
                body.setFill()
                context.fill(CGRect(x: origin, y: 8, width: 44, height: 34))
                lineColor.setFill()
                context.fill(CGRect(x: origin, y: 8, width: 44, height: 5))
                context.fill(CGRect(x: origin, y: 34, width: 44, height: 6))
                dark.setFill()
                for window in [6, 18, 30] {
                    context.fill(CGRect(x: origin + CGFloat(window), y: 17, width: 8, height: 9))
                }
                front.setFill()
                context.fill(CGRect(x: origin + (origin < 60 ? 44 : -5), y: 14, width: 5, height: 20))
                dark.setFill()
                context.fill(CGRect(x: origin + 2, y: 43, width: 18, height: 3))
                context.fill(CGRect(x: origin + 26, y: 43, width: 18, height: 3))
            }
        }
        trainSilhouetteImageCache[key] = image
        return image
    }

    private func make3DTrainCar(
        bodyColor: UIColor,
        lineColor: UIColor,
        isExpress: Bool,
        facesOutward: Float
    ) -> SCNNode {
        let car = SCNNode()
        let body = SCNBox(width: 14, height: 6.6, length: 9.6, chamferRadius: 1.4)
        body.firstMaterial = makeMaterial(color: bodyColor, alpha: 1)
        body.firstMaterial?.emission.contents = bodyColor.withAlphaComponent(0.12)
        let bodyNode = SCNNode(geometry: body)
        bodyNode.renderingOrder = 20
        car.addChildNode(bodyNode)

        // Top-mounted elements stay visible under the mostly top-down camera
        // while retaining depth and the exact two-car silhouette.
        let roof = SCNBox(width: 13.2, height: 0.72, length: 8.8, chamferRadius: 0.25)
        roof.firstMaterial = makeMaterial(color: lineColor, alpha: 1)
        roof.firstMaterial?.emission.contents = lineColor.withAlphaComponent(0.46)
        let roofNode = SCNNode(geometry: roof)
        roofNode.position.y = 3.55
        roofNode.renderingOrder = 21
        car.addChildNode(roofNode)

        let glass = SCNBox(width: 9.8, height: 0.35, length: 7.5, chamferRadius: 0.15)
        glass.firstMaterial = makeMaterial(
            color: UIColor(red: 0.07, green: 0.13, blue: 0.21, alpha: 1),
            alpha: 0.96
        )
        let glassNode = SCNNode(geometry: glass)
        glassNode.position.y = 3.98
        glassNode.renderingOrder = 22
        car.addChildNode(glassNode)

        let cab = SCNBox(width: 0.85, height: 3.4, length: 7.8, chamferRadius: 0.25)
        let cabColor = isExpress
            ? UIColor(red: 0.94, green: 0.49, blue: 0.2, alpha: 1)
            : lineColor
        cab.firstMaterial = makeMaterial(color: cabColor, alpha: 1)
        cab.firstMaterial?.emission.contents = cabColor.withAlphaComponent(0.55)
        let cabNode = SCNNode(geometry: cab)
        cabNode.position = SCNVector3(facesOutward * 6.55, 0.2, 0)
        cabNode.renderingOrder = 22
        car.addChildNode(cabNode)
        return car
    }

    private func trainHaloImage(color: UIColor) -> UIImage {
        let key = pixelHex(color)
        if let cached = trainHaloImageCache[key] { return cached }
        let size = CGSize(width: 64, height: 64)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let context = renderer.cgContext
            let outer = CGRect(x: 3, y: 3, width: 58, height: 58)
            context.setFillColor(color.withAlphaComponent(0.22).cgColor)
            context.fillEllipse(in: outer)
            context.setStrokeColor(UIColor.white.withAlphaComponent(0.92).cgColor)
            context.setLineWidth(3)
            context.strokeEllipse(in: outer.insetBy(dx: 3, dy: 3))
            context.setStrokeColor(color.withAlphaComponent(0.9).cgColor)
            context.setLineWidth(3)
            context.strokeEllipse(in: outer.insetBy(dx: 9, dy: 9))
        }
        trainHaloImageCache[key] = image
        return image
    }

    private func pixelHex(_ color: UIColor) -> String {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard color.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return "#4b5563" }
        return String(format: "#%02X%02X%02X", Int(red * 255), Int(green * 255), Int(blue * 255))
    }

    private func applyScreenFixedTrainScale(to train: SCNNode) {
        let base = trainBaseScales[ObjectIdentifier(train)] ?? 1
        let scale = base * trainWorldScale
        train.scale = SCNVector3(scale, scale, scale)
    }

    private func makeMaterial(color: UIColor, alpha: CGFloat) -> SCNMaterial {
        let material = SCNMaterial()
        // SceneKit applies `transparency` during blending; keeping the diffuse
        // color opaque avoids multiplying the requested inactive alpha twice.
        material.diffuse.contents = color
        material.lightingModel = .constant
        material.isDoubleSided = true
        material.transparency = alpha
        material.blendMode = .alpha
        return material
    }

    private func clearChildren(of node: SCNNode) {
        node.childNodes.forEach { $0.removeFromParentNode() }
    }

    private var routeHalfWidthWorld: Float {
        let viewportHeight = Float(max(bounds.height, 800))
        // Orthographic world-to-screen conversion: this value produces a
        // constant two-point vector stroke at every zoom. The old 0.8 floor
        // made the route balloon into a thick ribbon at high magnification.
        return max(0.0005, cameraScale / viewportHeight)
    }

    private func refreshRouteStrokeWidthIfNeeded(from model: RailFeatureModel, force: Bool = false) {
        let viewportHeight = Float(max(bounds.height, 800))
        let bucket = Int((cameraScale / viewportHeight * 10).rounded())
        guard force || bucket != routeStrokeBucket else { return }
        routeStrokeBucket = bucket

        clearChildren(of: routeRoot)
        routeNodes.removeAll(keepingCapacity: true)
        for line in model.dataset.lines {
            let node = makeRouteNode(lineID: line.id, model: model)
            routeRoot.addChildNode(node)
            routeNodes[line.id] = node
        }
        updateRouteMaterials(from: model)
        rebuildActiveRoute(from: model)
    }

    private func worldPoint(for coordinate: CLLocationCoordinate2D, y: Float = 0) -> SCNVector3 {
        SCNVector3(
            (Float(coordinate.longitude) - referenceLongitude) * worldUnitsPerDegree,
            y,
            (referenceLatitude - Float(coordinate.latitude)) * worldUnitsPerDegree
        )
    }

    private func resetCamera(animated: Bool) {
        mapCenter = SCNVector3Zero
        cameraScale = defaultCameraScale
        cameraNode.camera?.orthographicScale = CGFloat(cameraScale)
        updateCamera(animated: animated)
    }

    private func updateCamera(
        animated: Bool,
        updateScreenMetrics: Bool = true,
        forceScreenMetrics: Bool = false,
        recomputeLabelLayout: Bool = true
    ) {
        let offset = SCNVector3(0, 1_900, 900)
        let target = mapCenter
        cameraTarget.position = target
        let relativeScaleChange = lastScreenMetricsScale > 0
            ? abs(cameraScale - lastScreenMetricsScale) / lastScreenMetricsScale
            : 1
        let shouldUpdateScreenMetrics = updateScreenMetrics
            && (forceScreenMetrics || relativeScaleChange >= 0.02)
        let apply = {
            self.cameraNode.position = target + offset
            self.cameraNode.look(at: target, up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 0, -1))
            self.cameraNode.camera?.orthographicScale = CGFloat(self.cameraScale)
            // Panning does not change the inverse scale. Avoid walking every
            // train node for 240Hz pan input; scale changes are coalesced by
            // the display link below and rendered at most at 120Hz.
            if self.lastAppliedTrainCameraScale != self.cameraScale {
                self.lastAppliedTrainCameraScale = self.cameraScale
                self.updateTrainTokenScale()
            }
            if shouldUpdateScreenMetrics {
                self.lastScreenMetricsScale = self.cameraScale
                self.updateStationLabelScale()
                self.updateStationLOD(recomputeLabelLayout: recomputeLabelLayout)
            }
            self.updateAccessibilityValue()
        }
        if animated {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.18
            apply()
            SCNTransaction.commit()
        } else {
            SCNTransaction.disableActions = true
            apply()
            SCNTransaction.disableActions = false
        }
    }

    /// UIKit can deliver touch samples faster than SceneKit's 120Hz display.
    /// Store only the newest camera state and commit it once per display tick.
    private func enqueueCameraPresentation(
        updateScreenMetrics: Bool = false,
        forceScreenMetrics: Bool = false,
        recomputeLabelLayout: Bool = false
    ) {
        hasPendingCameraPresentation = true
        pendingScreenMetricsUpdate = pendingScreenMetricsUpdate || updateScreenMetrics
        pendingForcedScreenMetricsUpdate = pendingForcedScreenMetricsUpdate || forceScreenMetrics
        pendingLabelLayoutUpdate = pendingLabelLayoutUpdate || recomputeLabelLayout
        cameraDisplayLink?.isPaused = false
    }

    @objc private func presentPendingCameraUpdate() {
        guard hasPendingCameraPresentation else {
            cameraDisplayLink?.isPaused = true
            return
        }
        let updateMetrics = pendingScreenMetricsUpdate
        let forceMetrics = pendingForcedScreenMetricsUpdate
        let layout = pendingLabelLayoutUpdate
        hasPendingCameraPresentation = false
        pendingScreenMetricsUpdate = false
        pendingForcedScreenMetricsUpdate = false
        pendingLabelLayoutUpdate = false
        updateCamera(
            animated: false,
            updateScreenMetrics: updateMetrics,
            forceScreenMetrics: forceMetrics,
            recomputeLabelLayout: layout
        )
        cameraDisplayLink?.isPaused = !hasPendingCameraPresentation
    }

    private func flushCameraPresentation(
        updateScreenMetrics: Bool,
        forceScreenMetrics: Bool = false,
        recomputeLabelLayout: Bool = false
    ) {
        hasPendingCameraPresentation = false
        pendingScreenMetricsUpdate = false
        pendingForcedScreenMetricsUpdate = false
        pendingLabelLayoutUpdate = false
        cameraDisplayLink?.isPaused = true
        updateCamera(
            animated: false,
            updateScreenMetrics: updateScreenMetrics,
            forceScreenMetrics: forceScreenMetrics,
            recomputeLabelLayout: recomputeLabelLayout
        )
    }

    private func updateAccessibilityValue() {
        let zoomRatio = defaultCameraScale / cameraScale
        let liveCount = model?.realTimeTrainCount ?? 0
        let estimateCount = model?.scheduleEstimateTrainCount ?? 0
        let value = "3D 확대 \(String(format: "%.1f", zoomRatio))배, 이동 \(String(format: "%.0f", mapCenter.x)) \(String(format: "%.0f", mapCenter.z)), 실시간 열차 \(liveCount)대, 시간표 추정 열차 \(estimateCount)대"
        if value != lastAccessibilityValue {
            lastAccessibilityValue = value
            accessibilityValue = value
        }
        if abs(lastReportedZoomRatio - zoomRatio) > 0.001 {
            lastReportedZoomRatio = zoomRatio
            onZoomRatioChange?(zoomRatio)
        }
    }

    @objc private func zoomIn() {
        cameraScale = max(minimumCameraScale, cameraScale / 1.45)
        updateCamera(animated: true)
        if let model { refreshRouteStrokeWidthIfNeeded(from: model) }
    }

    @objc private func zoomOut() {
        cameraScale = min(maximumCameraScale, cameraScale * 1.45)
        updateCamera(animated: true)
        if let model { refreshRouteStrokeWidthIfNeeded(from: model) }
    }

    @objc private func resetViewport() {
        resetCamera(animated: true)
        if let model { refreshRouteStrokeWidthIfNeeded(from: model, force: true) }
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .changed:
            let translation = gesture.translation(in: self)
            gesture.setTranslation(.zero, in: self)
            let worldPerPoint = cameraScale / Float(max(bounds.height, 1))
            mapCenter.x -= Float(translation.x) * worldPerPoint * panSensitivity
            mapCenter.z -= Float(translation.y) * worldPerPoint * panSensitivity
            // Panning changes only the camera transform. No label layout or
            // route-mesh work is scheduled for individual touch samples.
            enqueueCameraPresentation()
        case .ended, .cancelled, .failed:
            flushCameraPresentation(updateScreenMetrics: false)
        default:
            break
        }
    }

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        if gesture.state == .began {
            lastInteractiveMetricScale = cameraScale
            return
        }
        guard gesture.state == .changed || gesture.state == .ended
            || gesture.state == .cancelled || gesture.state == .failed else { return }
        if gesture.state == .ended || gesture.state == .cancelled || gesture.state == .failed {
            flushCameraPresentation(
                updateScreenMetrics: true,
                forceScreenMetrics: true,
                recomputeLabelLayout: true
            )
            lastInteractiveMetricScale = -1
            if let model { refreshRouteStrokeWidthIfNeeded(from: model) }
            return
        }
        cameraScale = min(maximumCameraScale, max(minimumCameraScale, cameraScale / Float(gesture.scale)))
        gesture.scale = 1
        let shouldRefreshScales = lastInteractiveMetricScale <= 0
            || abs(cameraScale - lastInteractiveMetricScale) / max(lastInteractiveMetricScale, 1) >= 0.08
        if shouldRefreshScales { lastInteractiveMetricScale = cameraScale }
        // Input can arrive at 240Hz; present transforms at display rate and
        // refresh all station/boundary scales only after an 8% zoom change.
        enqueueCameraPresentation(updateScreenMetrics: shouldRefreshScales)
    }

    @objc private func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended else { return }
        cameraScale = max(minimumCameraScale, cameraScale / 2.0)
        updateCamera(animated: true)
        if let model { refreshRouteStrokeWidthIfNeeded(from: model) }
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended else { return }
        let hits = hitTest(gesture.location(in: self), options: [SCNHitTestOption.boundingBoxOnly: true])
        for hit in hits {
            var node: SCNNode? = hit.node
            while let current = node {
                if let name = current.name,
                   name.hasPrefix("station::"),
                   let station = model?.dataset.stations.first(where: {
                       $0.id == String(name.dropFirst("station::".count))
                   }) {
                    let feedback = UIImpactFeedbackGenerator(style: .light)
                    feedback.prepare()
                    feedback.impactOccurred()
                    model?.selectedStation = station
                    pulseStation(station)
                    return
                }
                if let name = current.name,
                   name.hasPrefix("selection::"),
                   let station = model?.dataset.stations.first(where: {
                       $0.id == String(name.dropFirst("selection::".count))
                   }) {
                    let feedback = UIImpactFeedbackGenerator(style: .light)
                    feedback.prepare()
                    feedback.impactOccurred()
                    model?.selectedStation = station
                    pulseStation(station)
                    return
                }
                node = current.parent
            }
        }
    }

    private func pulseStation(_ station: RailStation) {
        guard let node = stationNodes[station.id] else { return }
        node.removeAction(forKey: "station-select")
        let baseScale = labelWorldScale
        let pulse = SCNAction.sequence([
            .scale(to: CGFloat(baseScale * 1.32), duration: 0.12),
            .scale(to: CGFloat(baseScale), duration: 0.18)
        ])
        node.runAction(pulse, forKey: "station-select")
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        var view = touch.view
        while let current = view {
            if current is UIControl { return false }
            view = current.superview
        }
        return true
    }
}

private extension SCNVector3 {
    static func + (lhs: SCNVector3, rhs: SCNVector3) -> SCNVector3 {
        SCNVector3(lhs.x + rhs.x, lhs.y + rhs.y, lhs.z + rhs.z)
    }

    static func * (lhs: SCNVector3, rhs: Float) -> SCNVector3 {
        SCNVector3(lhs.x * rhs, lhs.y * rhs, lhs.z * rhs)
    }
}

private extension UIColor {
    static func metroHex(_ hex: String) -> UIColor {
        let value = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var integer: UInt64 = 0
        Scanner(string: value).scanHexInt64(&integer)
        let red = CGFloat((integer >> 16) & 0xff) / 255
        let green = CGFloat((integer >> 8) & 0xff) / 255
        let blue = CGFloat(integer & 0xff) / 255
        return UIColor(red: red, green: green, blue: blue, alpha: 1)
    }
}
