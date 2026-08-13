import MapKit
import SwiftUI

struct BoundaryMapView: UIViewRepresentable {
    @ObservedObject var model: RailFeatureModel

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView(frame: .zero)
        mapView.delegate = context.coordinator
        mapView.mapType = .mutedStandard
        mapView.pointOfInterestFilter = .excludingAll
        mapView.showsCompass = true
        mapView.showsScale = true
        mapView.isScrollEnabled = true
        mapView.isZoomEnabled = true
        mapView.isRotateEnabled = false
        mapView.isPitchEnabled = false
        mapView.cameraBoundary = MKMapView.CameraBoundary(coordinateRegion: context.coordinator.metroBoundary)
        mapView.cameraZoomRange = MKMapView.CameraZoomRange(
            minCenterCoordinateDistance: 2_500,
            maxCenterCoordinateDistance: 2_200_000
        )
        mapView.setCamera(
            MKMapCamera(
                lookingAtCenter: model.initialCenter,
                fromDistance: model.initialDistance,
                pitch: 0,
                heading: 0
            ),
            animated: false
        )
        mapView.accessibilityLabel =
            "수도권 철도 지도. 한 손가락으로 이동하고 두 손가락으로 확대하거나 축소할 수 있습니다."
        mapView.accessibilityIdentifier = "home.boundaryMap"
        mapView.isAccessibilityElement = true
        context.coordinator.updateAccessibilityValue(for: mapView)

        context.coordinator.loadBoundaries(into: mapView)
        context.coordinator.reloadRailLayers(in: mapView)
        return mapView
    }

    func updateUIView(_ uiView: MKMapView, context: Context) {
        context.coordinator.model = model
        context.coordinator.reloadRailLayers(in: uiView)
        context.coordinator.recenterIfNeeded(in: uiView)
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var model: RailFeatureModel
        private var didStartLoading = false
        private var loadedRailKey = ""
        private var lastLocationVersion: UUID?

        let metroBoundary = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 37.42, longitude: 126.98),
            span: MKCoordinateSpan(latitudeDelta: 2.3, longitudeDelta: 2.8)
        )

        init(model: RailFeatureModel) {
            self.model = model
        }

        func loadBoundaries(into mapView: MKMapView) {
            guard !didStartLoading else { return }
            didStartLoading = true

            DispatchQueue.global(qos: .userInitiated).async {
                let overlays = BoundaryResourceDescriptor.all.flatMap { descriptor in
                    (try? BoundaryResourceLoader.load(descriptor)) ?? []
                }
                DispatchQueue.main.async { [weak mapView] in
                    mapView?.addOverlays(overlays, level: .aboveLabels)
                }
            }
        }

        func reloadRailLayers(in mapView: MKMapView) {
            let key = [
                model.selectedRouteLine ?? "all",
                model.stage.rawValue,
                String(describing: model.currentLocation?.latitude),
                String(describing: model.currentLocation?.longitude)
            ].joined(separator: "|")
            guard key != loadedRailKey else { return }
            loadedRailKey = key

            let railOverlays = mapView.overlays.filter { (($0.title ?? nil) ?? "").hasPrefix("rail|") }
            mapView.removeOverlays(railOverlays)
            let railAnnotations = mapView.annotations.filter {
                $0 is RailStationAnnotation || $0 is RailCurrentLocationAnnotation
            }
            mapView.removeAnnotations(railAnnotations)

            let activeLine = model.selectedRouteLine
            for line in model.dataset.lines {
                let rows = model.routeStations(for: line.id)
                guard rows.count > 1 else { continue }
                let polyline = MKPolyline(coordinates: rows.map(\.coordinate), count: rows.count)
                let state = activeLine == nil || activeLine == line.id ? "active" : "inactive"
                polyline.title = "rail|\(line.id)|\(state)"
                mapView.addOverlay(polyline, level: .aboveRoads)
            }

            let showsLabel = model.stage == .nearby
            let stationAnnotations = model.dataset.stations.map {
                RailStationAnnotation(
                    station: $0,
                    active: model.isStationActive($0),
                    showsLabel: showsLabel
                )
            }
            mapView.addAnnotations(stationAnnotations)

            if let currentLocation = model.currentLocation {
                mapView.addAnnotation(RailCurrentLocationAnnotation(coordinate: currentLocation))
            }
        }

        func recenterIfNeeded(in mapView: MKMapView) {
            guard lastLocationVersion != model.locationVersion,
                  let currentLocation = model.currentLocation else {
                return
            }
            lastLocationVersion = model.locationVersion
            mapView.setCamera(
                MKMapCamera(
                    lookingAtCenter: currentLocation,
                    fromDistance: mapView.camera.centerCoordinateDistance,
                    pitch: 0,
                    heading: 0
                ),
                animated: true
            )
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polyline = overlay as? MKPolyline,
               let title = polyline.title ?? nil,
               title.hasPrefix("rail|") {
                let parts = title.split(separator: "|").map(String.init)
                let lineID = parts.count > 1 ? parts[1] : ""
                let state = parts.count > 2 ? parts[2] : "active"
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = model.lineColor(lineID)
                    .withAlphaComponent(state == "active" ? 0.92 : 0.14)
                renderer.lineWidth = state == "active" ? 4.8 : 2.4
                renderer.lineJoin = .round
                renderer.lineCap = .round
                return renderer
            }

            guard let polygon = overlay as? MKPolygon else {
                return MKOverlayRenderer(overlay: overlay)
            }

            let renderer = MKPolygonRenderer(polygon: polygon)
            renderer.lineJoin = .round
            renderer.lineCap = .round

            switch BoundaryLayer(rawValue: polygon.title ?? "") {
            case .province:
                renderer.strokeColor = UIColor.systemIndigo.withAlphaComponent(0.88)
                renderer.fillColor = UIColor.systemIndigo.withAlphaComponent(0.018)
                renderer.lineWidth = 1.35
            case .municipality:
                renderer.strokeColor = UIColor.label.withAlphaComponent(0.32)
                renderer.fillColor = UIColor.clear
                renderer.lineWidth = 0.5
            case .seoulNeighborhood:
                renderer.strokeColor = UIColor.systemOrange.withAlphaComponent(0.56)
                renderer.fillColor = UIColor.systemOrange.withAlphaComponent(0.012)
                renderer.lineWidth = 0.72
            case nil:
                renderer.strokeColor = UIColor.clear
                renderer.fillColor = UIColor.clear
            }

            return renderer
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if let annotation = annotation as? RailStationAnnotation {
                let view = mapView.dequeueReusableAnnotationView(
                    withIdentifier: RailStationAnnotationView.reuseIdentifier
                ) as? RailStationAnnotationView
                    ?? RailStationAnnotationView(
                        annotation: annotation,
                        reuseIdentifier: RailStationAnnotationView.reuseIdentifier
                    )
                view.configure(with: annotation, color: model.lineColor(annotation.station.line))
                view.displayPriority = annotation.showsLabel ? .required : .defaultLow
                return view
            }

            if let annotation = annotation as? RailCurrentLocationAnnotation {
                return mapView.dequeueReusableAnnotationView(
                    withIdentifier: RailCurrentLocationAnnotationView.reuseIdentifier
                ) ?? RailCurrentLocationAnnotationView(
                    annotation: annotation,
                    reuseIdentifier: RailCurrentLocationAnnotationView.reuseIdentifier
                )
            }

            return nil
        }

        func mapView(_ mapView: MKMapView, didSelect annotation: MKAnnotation) {
            if let annotation = annotation as? RailStationAnnotation {
                mapView.deselectAnnotation(annotation, animated: true)
                guard annotation.active else { return }
                model.selectedStation = annotation.station
            } else if annotation is RailCurrentLocationAnnotation {
                mapView.deselectAnnotation(annotation, animated: true)
                model.recenterOnCurrentLocation()
            }
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            model.saveZoomDistance(mapView.camera.centerCoordinateDistance)
            updateAccessibilityValue(for: mapView)
        }

        func updateAccessibilityValue(for mapView: MKMapView) {
            let region = mapView.region
            mapView.accessibilityValue = String(
                format: "%.4f,%.4f,%.4f",
                region.center.latitude,
                region.center.longitude,
                region.span.latitudeDelta
            )
        }
    }
}
