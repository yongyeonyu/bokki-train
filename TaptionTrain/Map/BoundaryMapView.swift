import CoreLocation
import Foundation
import SwiftUI
import UIKit

/// The affine projection used by metropolitan-subway-map-mvp.html.
/// It is intentionally not a geographic tile projection: keeping these
/// constants makes the iPhone canvas line up with the HTML reference.
struct HTMLRailProjection {
    // The HTML reference uses a 760pt canvas. The extra 200pt extension keeps
    // the same affine coordinates while making the 1호선 south branch through
    // 천안/신창 reachable on the iPhone canvas.
    static let logicalSize = CGSize(width: 1080, height: 960)
    static let minLongitude = 126.42
    static let maxLongitude = 127.86
    static let minLatitude = 37.08
    static let maxLatitude = 38.08

    static func point(for coordinate: CLLocationCoordinate2D) -> CGPoint {
        CGPoint(
            x: 38 + (coordinate.longitude - minLongitude)
                / (maxLongitude - minLongitude) * 1004,
            y: 720 - (coordinate.latitude - minLatitude)
                / (maxLatitude - minLatitude) * 664
        )
    }

    static func coordinate(for point: CGPoint) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(
            latitude: minLatitude + (720 - point.y) / 664
                * (maxLatitude - minLatitude),
            longitude: minLongitude + (point.x - 38) / 1004
                * (maxLongitude - minLongitude)
        )
    }
}

/// A MapKit-free map surface. SwiftUI owns the surrounding header/search/sheet;
/// this UIView owns only the high-frequency canvas and gestures.
struct BoundaryMapView: UIViewRepresentable {
    @ObservedObject var model: RailFeatureModel

    func makeUIView(context: Context) -> HTMLRailMapCanvas {
        let view = HTMLRailMapCanvas()
        view.configure(model: model)
        return view
    }

    func updateUIView(_ uiView: HTMLRailMapCanvas, context: Context) {
        uiView.configure(model: model)
    }
}

private struct HTMLRailRoutePath {
    let lineID: String
    let path: CGPath
    let bounds: CGRect
}

private struct HTMLRailShapeGraph {
    struct Edge {
        let node: Int
        let weight: CGFloat
    }

    let points: [CGPoint]
    let adjacency: [[Edge]]

    init(segments: [[CLLocationCoordinate2D]]) {
        var points: [CGPoint] = []
        var nodeByKey: [String: Int] = [:]
        var edges: [(Int, Int, CGFloat)] = []

        func nodeID(for coordinate: CLLocationCoordinate2D) -> Int {
            let point = HTMLRailProjection.point(for: coordinate)
            let key = "\(Int((coordinate.latitude * 100_000).rounded()))|\(Int((coordinate.longitude * 100_000).rounded()))"
            if let existing = nodeByKey[key] {
                return existing
            }
            let id = points.count
            nodeByKey[key] = id
            points.append(point)
            return id
        }

        for segment in segments {
            for pair in zip(segment, segment.dropFirst()) {
                let first = nodeID(for: pair.0)
                let second = nodeID(for: pair.1)
                let distance = hypot(points[first].x - points[second].x, points[first].y - points[second].y)
                guard distance > 0 else { continue }
                edges.append((first, second, distance))
            }
        }

        var adjacency = Array(repeating: [Edge](), count: points.count)
        for (first, second, weight) in edges {
            adjacency[first].append(Edge(node: second, weight: weight))
            adjacency[second].append(Edge(node: first, weight: weight))
        }
        self.points = points
        self.adjacency = adjacency
    }

    func shortestPath(
        from start: CLLocationCoordinate2D,
        to destination: CLLocationCoordinate2D
    ) -> [CGPoint]? {
        guard !points.isEmpty,
              let startNode = nearestNode(to: start),
              let destinationNode = nearestNode(to: destination),
              startNode != destinationNode else {
            return nil
        }

        var distances = Array(repeating: CGFloat.infinity, count: points.count)
        var previous = Array(repeating: -1, count: points.count)
        var queue = HTMLRailMinHeap()
        distances[startNode] = 0
        queue.push(distance: 0, node: startNode)

        while let current = queue.pop() {
            if current.node == destinationNode { break }
            guard current.distance <= distances[current.node] else { continue }
            for edge in adjacency[current.node] {
                let nextDistance = current.distance + edge.weight
                guard nextDistance < distances[edge.node] else { continue }
                distances[edge.node] = nextDistance
                previous[edge.node] = current.node
                queue.push(distance: nextDistance, node: edge.node)
            }
        }

        guard distances[destinationNode].isFinite else { return nil }
        var node = destinationNode
        var path = [points[node]]
        while node != startNode {
            node = previous[node]
            guard node >= 0 else { return nil }
            path.append(points[node])
        }
        return path.reversed()
    }

    private func nearestNode(to coordinate: CLLocationCoordinate2D) -> Int? {
        let target = HTMLRailProjection.point(for: coordinate)
        return points.indices.min { first, second in
            let firstDistance = hypot(points[first].x - target.x, points[first].y - target.y)
            let secondDistance = hypot(points[second].x - target.x, points[second].y - target.y)
            return firstDistance < secondDistance
        }
    }
}

private struct HTMLRailMinHeap {
    struct Element {
        let distance: CGFloat
        let node: Int
    }

    private var elements: [Element] = []

    var isEmpty: Bool { elements.isEmpty }

    mutating func push(distance: CGFloat, node: Int) {
        elements.append(Element(distance: distance, node: node))
        siftUp(from: elements.count - 1)
    }

    mutating func pop() -> Element? {
        guard !elements.isEmpty else { return nil }
        if elements.count == 1 { return elements.removeLast() }
        let result = elements[0]
        elements[0] = elements.removeLast()
        siftDown(from: 0)
        return result
    }

    private func isHigherPriority(_ lhs: Element, than rhs: Element) -> Bool {
        lhs.distance == rhs.distance ? lhs.node < rhs.node : lhs.distance < rhs.distance
    }

    private mutating func siftUp(from index: Int) {
        var child = index
        while child > 0 {
            let parent = (child - 1) / 2
            guard isHigherPriority(elements[child], than: elements[parent]) else { break }
            elements.swapAt(child, parent)
            child = parent
        }
    }

    private mutating func siftDown(from index: Int) {
        var parent = index
        while true {
            let left = parent * 2 + 1
            let right = left + 1
            var candidate = parent
            if left < elements.count && isHigherPriority(elements[left], than: elements[candidate]) {
                candidate = left
            }
            if right < elements.count && isHigherPriority(elements[right], than: elements[candidate]) {
                candidate = right
            }
            guard candidate != parent else { return }
            elements.swapAt(parent, candidate)
            parent = candidate
        }
    }
}

private struct HTMLRailStationEntry {
    let station: RailStation
    let point: CGPoint
    let groupKey: String
    let isMajor: Bool
}

private enum HTMLRailBoundaryLayer: Equatable {
    case province
    case municipality
    case neighborhood
}

private struct HTMLRailBoundaryPath {
    let path: CGPath
    let layer: HTMLRailBoundaryLayer
    let bounds: CGRect
}

private struct HTMLRailBoundaryLabel {
    let text: String
    let point: CGPoint
    let layer: HTMLRailBoundaryLayer
}

final class HTMLRailMapCanvas: UIView, UIGestureRecognizerDelegate {
    private weak var model: RailFeatureModel?
    private var geometryKey = ""
    private var routePaths: [HTMLRailRoutePath] = []
    private var activeRouteSegmentPaths: [HTMLRailRoutePath] = []
    private var activeRouteResultID: String?
    private var stationEntries: [HTMLRailStationEntry] = []
    private var transferGroups: [[HTMLRailStationEntry]] = []
    private var transferAnchorIDs = Set<String>()
    private var transferMemberIDs = Set<String>()
    private var prominentTransferAnchorIDs = Set<String>()
    private var boundaryPaths: [HTMLRailBoundaryPath] = []
    private var boundaryLabels: [(String, CGPoint)] = []
    private var boundaryDetailLabels: [HTMLRailBoundaryLabel] = []
    private var boundaryLoadStarted = false

    private let defaultZoom: CGFloat = 0.85
    private var zoom: CGFloat = 0.85
    private var translation = CGPoint.zero
    private var fitScale: CGFloat = 1
    private var baseOrigin = CGPoint.zero
    private var pinchStartZoom: CGFloat = 1
    private var pinchStartTranslation = CGPoint.zero
    private var pinchAnchorLogical = CGPoint.zero
    private var pinchBaseOrigin = CGPoint.zero

    private let zoomInButton = UIButton(type: .system)
    private let zoomOutButton = UIButton(type: .system)
    private let resetButton = UIButton(type: .system)
    private let minimumZoom: CGFloat = 0.65
    // Keep the custom canvas usable for station-level inspection. The old
    // ceiling stopped before a user could comfortably read local labels.
    private let maximumZoom: CGFloat = 20

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.969, green: 0.973, blue: 0.98, alpha: 1)
        clipsToBounds = true
        isMultipleTouchEnabled = true
        isAccessibilityElement = false

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.maximumNumberOfTouches = 2
        pan.delegate = self
        addGestureRecognizer(pan)

        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        pinch.delegate = self
        addGestureRecognizer(pinch)

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tap.delegate = self
        addGestureRecognizer(tap)

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        doubleTap.delegate = self
        addGestureRecognizer(doubleTap)
        tap.require(toFail: doubleTap)

        configureButton(zoomInButton, title: "+", action: #selector(zoomIn))
        configureButton(zoomOutButton, title: "−", action: #selector(zoomOut))
        configureButton(resetButton, title: "↺", action: #selector(resetViewport))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        fitScale = min(
            bounds.width / HTMLRailProjection.logicalSize.width,
            bounds.height / HTMLRailProjection.logicalSize.height
        )
        guard fitScale.isFinite, fitScale > 0 else { return }
        baseOrigin = CGPoint(
            x: (bounds.width - HTMLRailProjection.logicalSize.width * fitScale) / 2,
            y: (bounds.height - HTMLRailProjection.logicalSize.height * fitScale) / 2
        )

        let buttonSize: CGFloat = 38
        let right = bounds.width - 14 - buttonSize
        let top = max(92, bounds.height - 188)
        zoomInButton.frame = CGRect(x: right, y: top, width: buttonSize, height: buttonSize)
        zoomOutButton.frame = CGRect(x: right, y: top + 45, width: buttonSize, height: buttonSize)
        resetButton.frame = CGRect(x: right, y: top + 90, width: buttonSize, height: buttonSize)
        translation = clampedTranslation(translation, forZoom: zoom)
    }

    func configure(model: RailFeatureModel) {
        if self.model !== model {
            self.model = model
            geometryKey = ""
            activeRouteResultID = nil
            activeRouteSegmentPaths = []
        }

        let nextKey = "\(model.dataset.bundleDate)|\(model.dataset.stations.count)|\(model.dataset.lines.count)"
        if nextKey != geometryKey {
            geometryKey = nextKey
            rebuildGeometry(from: model)
        }
        let nextRouteResultID = model.routeResult?.id
        if nextRouteResultID != activeRouteResultID {
            activeRouteResultID = nextRouteResultID
            activeRouteSegmentPaths = makeActiveRouteSegmentPaths(from: model.routeResult, model: model)
        }
        updateAccessibilityValue()
        setNeedsDisplay()
    }

    private func configureButton(_ button: UIButton, title: String, action: Selector) {
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 20, weight: .medium)
        button.tintColor = .label
        button.backgroundColor = UIColor.white.withAlphaComponent(0.95)
        button.layer.cornerRadius = 11
        button.layer.borderColor = UIColor(red: 0.86, green: 0.88, blue: 0.91, alpha: 1).cgColor
        button.layer.borderWidth = 1
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.08
        button.layer.shadowRadius = 8
        button.layer.shadowOffset = CGSize(width: 0, height: 3)
        button.accessibilityTraits = .button
        button.accessibilityLabel = title == "+" ? "지도 확대" : title == "−" ? "지도 축소" : "지도 위치 초기화"
        button.accessibilityIdentifier = title == "+" ? "map.zoomIn" : title == "−" ? "map.zoomOut" : "map.reset"
        addSubview(button)
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func rebuildGeometry(from model: RailFeatureModel) {
        routePaths = model.dataset.lines.compactMap { line in
            let path = CGMutablePath()
            for segment in model.routeShapeSegments(for: line.id) {
                guard let first = segment.first else { continue }
                path.move(to: HTMLRailProjection.point(for: first))
                for coordinate in segment.dropFirst() {
                    path.addLine(to: HTMLRailProjection.point(for: coordinate))
                }
            }
            return path.isEmpty ? nil : HTMLRailRoutePath(lineID: line.id, path: path, bounds: path.boundingBoxOfPath)
        }
        activeRouteSegmentPaths = makeActiveRouteSegmentPaths(from: model.routeResult, model: model)

        let majorNames = Set([
            "서울역", "강남역", "홍대입구역", "잠실역", "인천시청역",
            "수원역", "판교역", "부평역", "김포공항역"
        ].map(RailDataLoader.normalized))
        stationEntries = model.dataset.stations
            .filter(isStationInDisplayedRegion)
            .map { station in
            // The model's complex key, so the labels collapsed into one
            // interchange marker match what the route planner treats as a
            // transfer. Deriving it from rounded coordinates left every
            // interchange drawn as separate stations with duplicate labels.
            let key = model.complexKey(for: station)
            return HTMLRailStationEntry(
                station: station,
                point: HTMLRailProjection.point(for: station.coordinate),
                groupKey: key,
                isMajor: majorNames.contains(RailDataLoader.normalized(station.name))
            )
            }
        let grouped = Dictionary(grouping: stationEntries, by: \.groupKey)
        transferGroups = grouped.values
            .filter { Set($0.map { $0.station.line }).count > 1 }
            .sorted { $0[0].groupKey < $1[0].groupKey }
        transferAnchorIDs = Set(transferGroups.compactMap { $0.first?.station.id })
        transferMemberIDs = Set(transferGroups.flatMap { group in
            group.dropFirst().map(\.station.id)
        })
        prominentTransferAnchorIDs = Set(transferGroups.compactMap { group in
            guard let first = group.first else { return nil }
            let lineCount = Set(group.map(\.station.line)).count
            return lineCount >= 3 || group.contains(where: { $0.isMajor }) ? first.station.id : nil
        })

        boundaryLabels = [
            ("서울", HTMLRailProjection.point(for: CLLocationCoordinate2D(latitude: 37.57, longitude: 126.98))),
            ("인천", HTMLRailProjection.point(for: CLLocationCoordinate2D(latitude: 37.48, longitude: 126.67))),
            ("경기", HTMLRailProjection.point(for: CLLocationCoordinate2D(latitude: 37.63, longitude: 127.18)))
        ]
        loadBoundaryPathsIfNeeded()
    }

    private func makeActiveRouteSegmentPaths(
        from result: RailJourneyResult?,
        model: RailFeatureModel
    ) -> [HTMLRailRoutePath] {
        guard let result else { return [] }
        var graphByLine: [String: HTMLRailShapeGraph] = [:]
        return result.legs.compactMap { leg in
            guard leg.stations.count >= 2 else { return nil }
            let path = CGMutablePath()
            let routePoints: [CGPoint]
            if let first = leg.stations.first,
               let last = leg.stations.last {
                if graphByLine[leg.line] == nil {
                    graphByLine[leg.line] = HTMLRailShapeGraph(
                        segments: model.routeShapeSegments(for: leg.line)
                    )
                }
                routePoints = graphByLine[leg.line]?.shortestPath(
                    from: first.coordinate,
                    to: last.coordinate
                ) ?? leg.stations.map { HTMLRailProjection.point(for: $0.coordinate) }
            } else {
                routePoints = []
            }
            for (index, point) in routePoints.enumerated() {
                if index == 0 { path.move(to: point) }
                else { path.addLine(to: point) }
            }
            guard !routePoints.isEmpty else { return nil }
            return HTMLRailRoutePath(
                lineID: leg.line,
                path: path,
                bounds: path.boundingBoxOfPath
            )
        }
    }

    private func isStationInDisplayedRegion(_ station: RailStation) -> Bool {
        // The bundle also contains same-named city-metro stations from outside
        // the 수도권 seed. Keep the 수도권 network and the 1호선 south branch
        // through 천안/신창, which are part of this map's requested extent.
        station.lat >= 36.7 && station.lat <= 38.2
            && station.lon >= 126.3 && station.lon <= 127.9
    }

    private func loadBoundaryPathsIfNeeded() {
        guard !boundaryLoadStarted else { return }
        boundaryLoadStarted = true

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = Self.decodeBoundaryPaths()
            DispatchQueue.main.async {
                guard let self else { return }
                self.boundaryPaths = result.paths
                self.boundaryDetailLabels = result.labels
                self.setNeedsDisplay()
            }
        }
    }

    private static func decodeBoundaryPaths() -> (paths: [HTMLRailBoundaryPath], labels: [HTMLRailBoundaryLabel]) {
        let resources: [(String, HTMLRailBoundaryLayer)] = [
            ("korea-provinces", .province),
            ("korea-municipalities", .municipality),
            ("seoul-neighborhoods", .neighborhood)
        ]
        let visibleBounds = CGRect(x: -180, y: -260, width: 1440, height: 1280)
        var result: [HTMLRailBoundaryPath] = []
        var labels: [HTMLRailBoundaryLabel] = []

        for (name, layer) in resources {
            guard let url = BoundaryResources.bundle.url(forResource: name, withExtension: "geojson"),
                  let data = try? Data(contentsOf: url),
                  let object = try? JSONSerialization.jsonObject(with: data),
                  let root = object as? [String: Any],
                  let features = root["features"] as? [[String: Any]] else {
                continue
            }

            for feature in features {
                guard let geometry = feature["geometry"] as? [String: Any],
                      let type = geometry["type"] as? String,
                      let coordinates = geometry["coordinates"] else {
                    continue
                }

                switch type {
                case "Polygon":
                    if let rings = coordinates as? [[[Any]]] {
                        appendBoundaryRings(
                            rings,
                            layer: layer,
                            name: boundaryName(from: feature),
                            visibleBounds: visibleBounds,
                            to: &result,
                            labels: &labels
                        )
                    }
                case "MultiPolygon":
                    if let polygons = coordinates as? [[[[Any]]]] {
                        for rings in polygons {
                            appendBoundaryRings(
                                rings,
                                layer: layer,
                                name: boundaryName(from: feature),
                                visibleBounds: visibleBounds,
                                to: &result,
                                labels: &labels
                            )
                        }
                    }
                default:
                    continue
                }
            }
        }
        return (result, labels)
    }

    private static func appendBoundaryRings(
        _ rings: [[[Any]]],
        layer: HTMLRailBoundaryLayer,
        name: String?,
        visibleBounds: CGRect,
        to result: inout [HTMLRailBoundaryPath],
        labels: inout [HTMLRailBoundaryLabel]
    ) {
        let path = CGMutablePath()
        var hasPoint = false
        for ring in rings {
            guard ring.count >= 2 else { continue }
            var firstPoint: CGPoint?
            for pair in ring {
                guard pair.count >= 2,
                      let longitude = pair[0] as? Double,
                      let latitude = pair[1] as? Double else { continue }
                let point = HTMLRailProjection.point(
                    for: CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
                )
                if firstPoint == nil {
                    firstPoint = point
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
                hasPoint = true
            }
            if firstPoint != nil { path.closeSubpath() }
        }
        let bounds = path.boundingBoxOfPath
        guard hasPoint, bounds.intersects(visibleBounds) else { return }
        result.append(HTMLRailBoundaryPath(path: path, layer: layer, bounds: bounds))
        if let name, layer != .province {
            labels.append(
                HTMLRailBoundaryLabel(
                    text: compactBoundaryName(name),
                    point: CGPoint(x: bounds.midX, y: bounds.midY),
                    layer: layer
                )
            )
        }
    }

    private static func boundaryName(from feature: [String: Any]) -> String? {
        guard let properties = feature["properties"] as? [String: Any] else { return nil }
        return properties["name"] as? String
            ?? properties["name_kor"] as? String
            ?? properties["adm_nm"] as? String
    }

    private static func compactBoundaryName(_ name: String) -> String {
        name
            .replacingOccurrences(of: "서울특별시 ", with: "")
            .replacingOccurrences(of: "인천광역시 ", with: "")
            .replacingOccurrences(of: "경기도 ", with: "")
            .replacingOccurrences(of: "특별자치시 ", with: "")
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext(), let model else { return }
        let totalScale = max(0.01, fitScale * zoom)

        let colors = [
            UIColor.white.cgColor,
            UIColor(red: 0.969, green: 0.973, blue: 0.98, alpha: 1).cgColor
        ] as CFArray
        let locations: [CGFloat] = [0, 1]
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locations) {
            context.drawLinearGradient(
                gradient,
                start: CGPoint.zero,
                end: CGPoint(x: bounds.width, y: bounds.height),
                options: []
            )
        }

        context.saveGState()
        context.translateBy(x: baseOrigin.x + translation.x, y: baseOrigin.y + translation.y)
        context.scaleBy(x: totalScale, y: totalScale)

        drawBoundaries(in: context, totalScale: totalScale)
        drawRoutes(in: context, model: model, totalScale: totalScale)
        drawActiveRouteSegments(in: context, model: model, totalScale: totalScale)
        drawStations(in: context, model: model, totalScale: totalScale)
        drawTrains(in: context, model: model, totalScale: totalScale)
        drawCurrentLocation(in: context, model: model, totalScale: totalScale)

        context.restoreGState()
    }

    private func drawBoundaries(in context: CGContext, totalScale: CGFloat) {
        context.setLineJoin(.round)
        let visibleRect = visibleLogicalRect(margin: 140)
        for boundary in boundaryPaths {
            guard boundary.bounds.intersects(visibleRect) else { continue }
            switch boundary.layer {
            case .province:
                context.setStrokeColor(UIColor(red: 0.784, green: 0.808, blue: 0.839, alpha: 0.95).cgColor)
                context.setLineWidth(1.3 / totalScale)
            case .municipality:
                guard zoom >= 0.95 else { continue }
                context.setStrokeColor(UIColor(red: 0.86, green: 0.875, blue: 0.9, alpha: 0.9).cgColor)
                context.setLineWidth(0.85 / totalScale)
            case .neighborhood:
                guard zoom >= 1.8 else { continue }
                context.setStrokeColor(UIColor(red: 0.91, green: 0.92, blue: 0.935, alpha: 0.9).cgColor)
                context.setLineWidth(0.65 / totalScale)
            }
            context.addPath(boundary.path)
            context.strokePath()
        }

        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: max(1, 11 / totalScale)),
            .foregroundColor: UIColor(red: 0.616, green: 0.647, blue: 0.686, alpha: 1),
            .paragraphStyle: centeredParagraphStyle()
        ]
        for (label, point) in boundaryLabels {
            let size = (label as NSString).size(withAttributes: attributes)
            (label as NSString).draw(
                at: CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2),
                withAttributes: attributes
            )
        }

        let detailFontSize: CGFloat = zoom >= 2.2 ? 9 : 10
        let detailAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: max(1, detailFontSize / totalScale), weight: .medium),
            .foregroundColor: UIColor(red: 0.52, green: 0.56, blue: 0.61, alpha: 0.9),
            .strokeColor: UIColor.white,
            .strokeWidth: -2 / totalScale
        ]
        var labelCells = Set<String>()
        for label in boundaryDetailLabels {
            switch label.layer {
            case .province:
                continue
            case .municipality:
                guard zoom >= 1.35 else { continue }
            case .neighborhood:
                guard zoom >= 2.2 else { continue }
            }
            guard visibleRect.contains(label.point) else { continue }
            let screenPoint = screenPoint(forLogicalPoint: label.point)
            let cell = "\(Int(floor(screenPoint.x / 58)))|\(Int(floor(screenPoint.y / 26)))"
            guard labelCells.insert(cell).inserted else { continue }
            (label.text as NSString).draw(
                at: CGPoint(x: label.point.x + 4 / totalScale, y: label.point.y - 5 / totalScale),
                withAttributes: detailAttributes
            )
        }
    }

    private func drawRoutes(in context: CGContext, model: RailFeatureModel, totalScale: CGFloat) {
        let activeLineIDs = model.activeRouteLineIDs
        let hasActiveRoute = model.hasActiveRoute
        let hasSelectedJourney = model.routeResult != nil
        let visibleRect = visibleLogicalRect(margin: 180)
        for route in routePaths {
            guard route.bounds.intersects(visibleRect) else { continue }
            let active = activeLineIDs.contains(route.lineID)
            // Once a journey exists, every full-line shape is context only.
            // The exact origin-to-destination legs are drawn separately below.
            let alpha: CGFloat = hasSelectedJourney ? 0.12 : (active ? 1 : (hasActiveRoute ? 0.12 : 0.2))
            context.saveGState()
            context.setStrokeColor(model.lineColor(route.lineID).withAlphaComponent(alpha).cgColor)
            context.setLineWidth(1.5 / totalScale)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            if active && !hasSelectedJourney {
                context.setShadow(
                    offset: CGSize(width: 0, height: 2 / totalScale),
                    blur: 2 / totalScale,
                    color: UIColor.black.withAlphaComponent(0.16).cgColor
                )
            }
            context.addPath(route.path)
            context.strokePath()
            context.restoreGState()
        }
    }

    private func drawActiveRouteSegments(in context: CGContext, model: RailFeatureModel, totalScale: CGFloat) {
        guard model.routeResult != nil else { return }
        let visibleRect = visibleLogicalRect(margin: 180)
        for segment in activeRouteSegmentPaths {
            guard segment.bounds.intersects(visibleRect) else { continue }
            context.saveGState()
            context.setStrokeColor(model.lineColor(segment.lineID).cgColor)
            context.setLineWidth(3.2 / totalScale)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.setShadow(
                offset: CGSize(width: 0, height: 2 / totalScale),
                blur: 2 / totalScale,
                color: UIColor.black.withAlphaComponent(0.2).cgColor
            )
            context.addPath(segment.path)
            context.strokePath()
            context.restoreGState()
        }
    }

    private func drawStations(in context: CGContext, model: RailFeatureModel, totalScale: CGFloat) {
        let stationLevel: Int
        if zoom < 0.9 {
            stationLevel = 0
        } else if zoom < 1.45 {
            stationLevel = 1
        } else {
            stationLevel = 2
        }
        let visibleRect = visibleLogicalRect(margin: stationLevel == 0 ? 60 : 110)
        var labelCells = Set<String>()

        for entry in stationEntries {
            guard !transferMemberIDs.contains(entry.station.id) else { continue }
            let active = model.isStationActive(entry.station)
            let isProminentAnchor = prominentTransferAnchorIDs.contains(entry.station.id)
            if stationLevel != 0 {
                guard visibleRect.contains(entry.point) || entry.isMajor || isProminentAnchor else { continue }
            }

            let radius: CGFloat = (entry.isMajor ? 4 : stationLevel == 0 ? 1.8 : 2.7) / totalScale
            let inactiveAlpha: CGFloat = model.hasActiveRoute ? 0.18 : 0.28
            let inactiveStrokeAlpha: CGFloat = model.hasActiveRoute ? 0.35 : 0.48
            context.setFillColor(UIColor.white.withAlphaComponent(active ? 1 : inactiveAlpha).cgColor)
            context.setStrokeColor(
                (entry.isMajor ? UIColor(red: 0.125, green: 0.149, blue: 0.192, alpha: 1) : UIColor(red: 0.506, green: 0.545, blue: 0.596, alpha: 1))
                    .withAlphaComponent(active ? 1 : inactiveStrokeAlpha).cgColor
            )
            context.setLineWidth((entry.isMajor ? 2 : 1.2) / totalScale)
            context.addEllipse(in: CGRect(x: entry.point.x - radius, y: entry.point.y - radius, width: radius * 2, height: radius * 2))
            context.drawPath(using: .fillStroke)

            if stationLevel == 2 && (entry.isMajor || model.selectedStation?.id == entry.station.id) {
                drawStationLabelIfAvailable(
                    entry.station.name.replacingOccurrences(of: "역", with: ""),
                    at: entry.point,
                    active: active,
                    totalScale: totalScale,
                    labelCells: &labelCells,
                    in: context
                )
            }
        }

        for group in transferGroups {
            guard let first = group.first else { continue }
            guard visibleRect.contains(first.point) || prominentTransferAnchorIDs.contains(first.station.id) else { continue }
            let lines = Array(Set(group.map { $0.station.line })).sorted()
            let isProminent = prominentTransferAnchorIDs.contains(first.station.id)
            guard stationLevel > 0 || isProminent else { continue }
            drawTransferIcon(
                at: first.point,
                lines: lines,
                model: model,
                activeLineIDs: Set(group.filter { model.isStationActive($0.station) }.map { $0.station.line }),
                hasActiveRoute: model.hasActiveRoute,
                totalScale: totalScale,
                in: context
            )
            if stationLevel == 2 && (first.isMajor || group.contains(where: { $0.isMajor })) {
                drawStationLabelIfAvailable(
                    first.station.name.replacingOccurrences(of: "역", with: ""),
                    at: first.point,
                    active: group.contains(where: { model.isStationActive($0.station) }),
                    totalScale: totalScale,
                    labelCells: &labelCells,
                    in: context
                )
            }
        }

        if zoom >= 2.15 {
            for entry in stationEntries {
                guard !entry.isMajor,
                      !transferMemberIDs.contains(entry.station.id),
                      visibleRect.contains(entry.point) else { continue }
                drawStationLabelIfAvailable(
                    entry.station.name.replacingOccurrences(of: "역", with: ""),
                    at: entry.point,
                    active: model.isStationActive(entry.station),
                    totalScale: totalScale,
                    labelCells: &labelCells,
                    in: context
                )
            }
        }
    }

    private func drawTransferIcon(
        at point: CGPoint,
        lines: [String],
        model: RailFeatureModel,
        activeLineIDs: Set<String>,
        hasActiveRoute: Bool,
        totalScale: CGFloat,
        in context: CGContext
    ) {
        let radius: CGFloat = (lines.count >= 4 ? 8 : lines.count == 3 ? 6.5 : 5.5) / totalScale
        context.saveGState()
        context.setFillColor(UIColor.white.withAlphaComponent(hasActiveRoute ? 0.5 : 0.68).cgColor)
        context.setStrokeColor(UIColor(red: 0.08, green: 0.1, blue: 0.13, alpha: hasActiveRoute ? 0.38 : 0.52).cgColor)
        context.setLineWidth(1.2 / totalScale)
        context.addEllipse(in: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        context.drawPath(using: .fillStroke)

        let ringRadius = max(1 / totalScale, radius - 1.7 / totalScale)
        let segment = (CGFloat.pi * 2) / CGFloat(max(lines.count, 1))
        for (index, line) in lines.enumerated() {
            let start = -CGFloat.pi / 2 + segment * CGFloat(index) + 0.08
            let end = start + max(0.12, segment - 0.16)
            let alpha: CGFloat = activeLineIDs.contains(line) ? 1 : (hasActiveRoute ? 0.14 : 0.2)
            context.setStrokeColor(model.lineColor(line).withAlphaComponent(alpha).cgColor)
            context.setLineWidth(2.4 / totalScale)
            context.addArc(
                center: point,
                radius: ringRadius,
                startAngle: start,
                endAngle: end,
                clockwise: false
            )
            context.strokePath()
        }

        context.setFillColor(UIColor(red: 0.08, green: 0.1, blue: 0.13, alpha: hasActiveRoute ? 0.42 : 0.55).cgColor)
        let coreRadius = max(1.25 / totalScale, radius * 0.22)
        context.addEllipse(in: CGRect(x: point.x - coreRadius, y: point.y - coreRadius, width: coreRadius * 2, height: coreRadius * 2))
        context.fillPath()
        context.restoreGState()
    }

    private func drawStationLabelIfAvailable(
        _ text: String,
        at point: CGPoint,
        active: Bool,
        totalScale: CGFloat,
        labelCells: inout Set<String>,
        in context: CGContext
    ) {
        let screenPoint = screenPoint(forLogicalPoint: point)
        let cell = "\(Int(floor(screenPoint.x / 46)))|\(Int(floor(screenPoint.y / 24)))"
        guard labelCells.insert(cell).inserted else { return }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: max(1, 10 / totalScale)),
            .foregroundColor: UIColor(red: 0.247, green: 0.282, blue: 0.325, alpha: active ? 1 : 0.3),
            .strokeColor: UIColor.white,
            .strokeWidth: -3 / totalScale
        ]
        (text as NSString).draw(
            at: CGPoint(x: point.x + 7 / totalScale, y: point.y - 7 / totalScale),
            withAttributes: attributes
        )
    }

    private func drawTrains(in context: CGContext, model: RailFeatureModel, totalScale: CGFloat) {
        guard let observations = model.realtimeSnapshot?.trains, !observations.isEmpty else { return }
        guard model.hasActiveRoute else { return }
        let activeLineIDs = model.activeRouteLineIDs
        let visibleRect = visibleLogicalRect(margin: 80)
        var points: [(CGPoint, RailTrainObservation)] = []
        for observation in observations {
            guard activeLineIDs.contains(observation.lineID) else { continue }
            guard let coordinate = model.coordinate(for: observation) else { continue }
            let point = HTMLRailProjection.point(for: coordinate)
            guard visibleRect.contains(point) else { continue }
            points.append((point, observation))
        }

        if zoom < 0.9 {
            let cell = 42 / totalScale
            var cells: [String: [(CGPoint, RailTrainObservation)]] = [:]
            for item in points {
                let key = "\(Int(floor(item.0.x / cell)))|\(Int(floor(item.0.y / cell)))"
                cells[key, default: []].append(item)
            }
            for items in cells.values {
                let center = CGPoint(
                    x: items.map { $0.0.x }.reduce(0, +) / CGFloat(items.count),
                    y: items.map { $0.0.y }.reduce(0, +) / CGFloat(items.count)
                )
                drawTrainMarker(at: center, observation: items[0].1, count: items.count, model: model, in: context, totalScale: totalScale)
            }
        } else {
            for (point, observation) in points {
                drawTrainMarker(at: point, observation: observation, count: 1, model: model, in: context, totalScale: totalScale)
            }
        }
    }

    private func drawTrainMarker(
        at point: CGPoint,
        observation: RailTrainObservation,
        count: Int,
        model: RailFeatureModel,
        in context: CGContext,
        totalScale: CGFloat
    ) {
        let radius: CGFloat = (count > 1 ? 8 : 4.4) / totalScale
        let color: UIColor
        switch observation.status {
        case .realTime: color = model.lineColor(observation.lineID)
        case .scheduleEstimate: color = .systemOrange
        case .stale: color = .systemGray
        case .unavailable: color = .systemGray3
        }
        context.setFillColor(color.cgColor)
        context.setStrokeColor(UIColor.white.cgColor)
        context.setLineWidth((count > 1 ? 2.2 : 1.7) / totalScale)
        context.addEllipse(in: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        context.drawPath(using: .fillStroke)
        if count > 1 {
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: max(1, 9 / totalScale), weight: .bold),
                .foregroundColor: UIColor.white,
                .paragraphStyle: centeredParagraphStyle()
            ]
            let label = "\(count)"
            let size = (label as NSString).size(withAttributes: attributes)
            (label as NSString).draw(at: CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2), withAttributes: attributes)
        }
    }

    private func drawCurrentLocation(in context: CGContext, model: RailFeatureModel, totalScale: CGFloat) {
        guard let coordinate = model.currentLocation else { return }
        let point = HTMLRailProjection.point(for: coordinate)
        let radius: CGFloat = 14 / totalScale
        context.setFillColor(UIColor.label.cgColor)
        context.setStrokeColor(UIColor.white.cgColor)
        context.setLineWidth(4 / totalScale)
        context.addEllipse(in: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        context.drawPath(using: .fillStroke)
    }

    private func centeredParagraphStyle() -> NSMutableParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        return style
    }

    private func updateAccessibilityValue() {
        let value = String(format: "확대 %.2f, 이동 %.0f %.0f", zoom, translation.x, translation.y)
        accessibilityValue = value
        model?.setMapViewportDescription(value)
    }

    private func visibleLogicalRect(margin: CGFloat) -> CGRect {
        let topLeft = logicalPoint(forScreenPoint: .zero)
        let bottomRight = logicalPoint(forScreenPoint: CGPoint(x: bounds.width, y: bounds.height))
        let rect = CGRect(
            x: min(topLeft.x, bottomRight.x),
            y: min(topLeft.y, bottomRight.y),
            width: abs(bottomRight.x - topLeft.x),
            height: abs(bottomRight.y - topLeft.y)
        )
        return rect.insetBy(dx: -margin, dy: -margin)
    }

    private func clampedTranslation(_ candidate: CGPoint, forZoom requestedZoom: CGFloat) -> CGPoint {
        guard bounds.width > 0, bounds.height > 0, fitScale > 0 else { return candidate }
        let scale = fitScale * requestedZoom
        let contentWidth = HTMLRailProjection.logicalSize.width * scale
        let contentHeight = HTMLRailProjection.logicalSize.height * scale

        func clampAxis(_ value: CGFloat, contentLength: CGFloat, viewportLength: CGFloat, origin: CGFloat) -> CGFloat {
            if contentLength <= viewportLength {
                return (viewportLength - contentLength) / 2 - origin
            }
            let minimum = viewportLength - origin - contentLength
            let maximum = -origin
            return min(max(value, minimum), maximum)
        }

        return CGPoint(
            x: clampAxis(candidate.x, contentLength: contentWidth, viewportLength: bounds.width, origin: baseOrigin.x),
            y: clampAxis(candidate.y, contentLength: contentHeight, viewportLength: bounds.height, origin: baseOrigin.y)
        )
    }

    private func logicalPoint(forScreenPoint point: CGPoint) -> CGPoint {
        CGPoint(
            x: (point.x - baseOrigin.x - translation.x) / max(0.01, fitScale * zoom),
            y: (point.y - baseOrigin.y - translation.y) / max(0.01, fitScale * zoom)
        )
    }

    private func screenPoint(forLogicalPoint point: CGPoint) -> CGPoint {
        CGPoint(
            x: baseOrigin.x + translation.x + point.x * fitScale * zoom,
            y: baseOrigin.y + translation.y + point.y * fitScale * zoom
        )
    }

    @objc private func handlePan(_ recognizer: UIPanGestureRecognizer) {
        let delta = recognizer.translation(in: self)
        guard recognizer.state == .changed || recognizer.state == .ended else { return }
        translation = clampedTranslation(
            CGPoint(x: translation.x + delta.x, y: translation.y + delta.y),
            forZoom: zoom
        )
        recognizer.setTranslation(.zero, in: self)
        if recognizer.state == .ended { updateAccessibilityValue() }
        setNeedsDisplay()
    }

    @objc private func handlePinch(_ recognizer: UIPinchGestureRecognizer) {
        if recognizer.state == .began {
            pinchStartZoom = zoom
            pinchStartTranslation = translation
            pinchBaseOrigin = baseOrigin
            let anchor = recognizer.location(in: self)
            pinchAnchorLogical = CGPoint(
                x: (anchor.x - pinchBaseOrigin.x - pinchStartTranslation.x) / max(0.01, fitScale * pinchStartZoom),
                y: (anchor.y - pinchBaseOrigin.y - pinchStartTranslation.y) / max(0.01, fitScale * pinchStartZoom)
            )
        }
        guard recognizer.state == .began || recognizer.state == .changed || recognizer.state == .ended else { return }
        zoom = min(maximumZoom, max(minimumZoom, pinchStartZoom * recognizer.scale))
        let anchor = recognizer.location(in: self)
        translation = CGPoint(
            x: anchor.x - pinchBaseOrigin.x - pinchAnchorLogical.x * fitScale * zoom,
            y: anchor.y - pinchBaseOrigin.y - pinchAnchorLogical.y * fitScale * zoom
        )
        translation = clampedTranslation(translation, forZoom: zoom)
        if recognizer.state == .ended { updateAccessibilityValue() }
        setNeedsDisplay()
    }

    @objc private func handleTap(_ recognizer: UITapGestureRecognizer) {
        guard recognizer.state == .ended, let model else { return }
        let tap = recognizer.location(in: self)
        let maxDistance: CGFloat = 26
        var closest: (HTMLRailStationEntry, CGFloat)?
        for entry in stationEntries {
            // Keep the initial dimmed map tappable so the user can choose the
            // first station. Once a route/line is active, limit taps to the
            // stations in that active result.
            if model.hasActiveRoute {
                guard model.isStationActive(entry.station) else { continue }
            }
            let distance = hypot(screenPoint(forLogicalPoint: entry.point).x - tap.x, screenPoint(forLogicalPoint: entry.point).y - tap.y)
            if distance <= maxDistance, (closest == nil || distance < closest!.1) {
                closest = (entry, distance)
            }
        }
        if let station = closest?.0.station {
            model.selectedStation = station
        }
    }

    @objc private func zoomIn() {
        zoom = min(maximumZoom, zoom * 1.35)
        translation = clampedTranslation(translation, forZoom: zoom)
        updateAccessibilityValue()
        setNeedsDisplay()
    }

    @objc private func zoomOut() {
        zoom = max(minimumZoom, zoom / 1.35)
        translation = clampedTranslation(translation, forZoom: zoom)
        updateAccessibilityValue()
        setNeedsDisplay()
    }

    @objc private func resetViewport() {
        zoom = defaultZoom
        translation = .zero
        updateAccessibilityValue()
        setNeedsDisplay()
    }

    @objc private func handleDoubleTap(_ recognizer: UITapGestureRecognizer) {
        guard recognizer.state == .ended else { return }
        let anchor = recognizer.location(in: self)
        let logical = logicalPoint(forScreenPoint: anchor)
        zoom = min(maximumZoom, zoom * 1.55)
        translation = CGPoint(
            x: anchor.x - baseOrigin.x - logical.x * fitScale * zoom,
            y: anchor.y - baseOrigin.y - logical.y * fitScale * zoom
        )
        translation = clampedTranslation(translation, forZoom: zoom)
        updateAccessibilityValue()
        setNeedsDisplay()
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        (gestureRecognizer is UIPanGestureRecognizer && otherGestureRecognizer is UIPinchGestureRecognizer)
            || (gestureRecognizer is UIPinchGestureRecognizer && otherGestureRecognizer is UIPanGestureRecognizer)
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
