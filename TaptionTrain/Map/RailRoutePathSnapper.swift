import CoreLocation
import Foundation

/// The nearest valid point on a bundled rail shape. This deliberately works
/// only with the already bundled route vectors; it does not invent a train
/// position when a provider has not supplied one.
struct RailRoutePathSnap: Sendable {
    let coordinate: CLLocationCoordinate2D
    /// SceneKit heading in the map's x/z plane for a vehicle authored along x.
    let worldHeadingRadians: Float
    let distanceMeters: CLLocationDistance
    /// Identifies the source vector so follow-up movement can remain on it.
    let segmentIndex: Int
    /// The lower vertex index of the snapped vector edge.
    let pointIndex: Int
    /// The normalized position between `pointIndex` and its next vertex.
    let segmentProgress: Double
}

enum RailRoutePathSnapper {
    /// Snaps a provider coordinate (or a provider-derived station progress) to
    /// the nearest bundled vector segment. A distant coordinate is rejected so
    /// a bad provider value cannot silently jump a train onto an unrelated line.
    static func snap(
        _ coordinate: CLLocationCoordinate2D,
        onto segments: [[CLLocationCoordinate2D]],
        maximumDistance: CLLocationDistance = 3_000
    ) -> RailRoutePathSnap? {
        guard isFinite(coordinate), maximumDistance.isFinite, maximumDistance >= 0 else {
            return nil
        }

        let latitudeScale = 111_132.0
        let longitudeScale = max(1, cos(coordinate.latitude * .pi / 180) * 111_320.0)
        func meters(_ value: CLLocationCoordinate2D) -> (x: Double, y: Double) {
            (value.longitude * longitudeScale, value.latitude * latitudeScale)
        }

        let source = meters(coordinate)
        var closest: RailRoutePathSnap?

        for (segmentIndex, segment) in segments.enumerated() where segment.count > 1 {
            for pointIndex in 0..<(segment.count - 1) {
                let first = segment[pointIndex]
                let second = segment[pointIndex + 1]
                guard isFinite(first), isFinite(second) else { continue }
                let a = meters(first)
                let b = meters(second)
                let dx = b.x - a.x
                let dy = b.y - a.y
                let lengthSquared = dx * dx + dy * dy
                guard lengthSquared > 0.000_001 else { continue }

                let progress = min(1, max(0, ((source.x - a.x) * dx + (source.y - a.y) * dy) / lengthSquared))
                let projectedX = a.x + dx * progress
                let projectedY = a.y + dy * progress
                let distance = hypot(source.x - projectedX, source.y - projectedY)
                guard distance <= maximumDistance,
                      closest.map({ distance < $0.distanceMeters }) ?? true else { continue }

                let snapped = CLLocationCoordinate2D(
                    latitude: first.latitude + (second.latitude - first.latitude) * progress,
                    longitude: first.longitude + (second.longitude - first.longitude) * progress
                )
                // `worldPoint` maps latitude to negative z, so the geographic
                // heading is mirrored on that axis for SceneKit.
                let heading = Float(atan2(-dy, dx))
                closest = RailRoutePathSnap(
                    coordinate: snapped,
                    worldHeadingRadians: heading,
                    distanceMeters: distance,
                    segmentIndex: segmentIndex,
                    pointIndex: pointIndex,
                    segmentProgress: progress
                )
            }
        }
        return closest
    }

    /// Returns the vector-bound path between two valid snaps on the same
    /// bundled shape. A transition across independent shapes is intentionally
    /// rejected: callers must render the newer sample atomically instead of
    /// drawing a straight chord through the map.
    static func interpolationPath(
        from start: RailRoutePathSnap,
        to end: RailRoutePathSnap,
        in segments: [[CLLocationCoordinate2D]]
    ) -> [CLLocationCoordinate2D]? {
        guard start.segmentIndex == end.segmentIndex,
              segments.indices.contains(start.segmentIndex) else { return nil }

        let segment = segments[start.segmentIndex]
        guard segment.indices.contains(start.pointIndex),
              segment.indices.contains(end.pointIndex),
              start.pointIndex + 1 < segment.count,
              end.pointIndex + 1 < segment.count,
              start.segmentProgress.isFinite,
              end.segmentProgress.isFinite,
              (0...1).contains(start.segmentProgress),
              (0...1).contains(end.segmentProgress) else { return nil }

        // Do not trust a stale or hand-built coordinate carried by a snap.
        // Reconstruct both endpoints from the referenced source edge so the
        // first and last animation samples are vector-bound as well.
        guard isFinite(segment[start.pointIndex]),
              isFinite(segment[start.pointIndex + 1]),
              isFinite(segment[end.pointIndex]),
              isFinite(segment[end.pointIndex + 1]) else { return nil }

        let startProgress = Double(start.pointIndex) + start.segmentProgress
        let endProgress = Double(end.pointIndex) + end.segmentProgress
        guard startProgress.isFinite, endProgress.isFinite,
              startProgress != endProgress else { return nil }

        var path = [interpolatedCoordinate(
            on: segment,
            pointIndex: start.pointIndex,
            progress: start.segmentProgress
        )]
        if endProgress > startProgress, start.pointIndex < end.pointIndex {
            for vertexIndex in (start.pointIndex + 1)...end.pointIndex {
                guard isFinite(segment[vertexIndex]) else { return nil }
                path.append(segment[vertexIndex])
            }
        } else if endProgress < startProgress, start.pointIndex > end.pointIndex {
            for vertexIndex in stride(from: start.pointIndex, through: end.pointIndex + 1, by: -1) {
                guard isFinite(segment[vertexIndex]) else { return nil }
                path.append(segment[vertexIndex])
            }
        }
        path.append(interpolatedCoordinate(
            on: segment,
            pointIndex: end.pointIndex,
            progress: end.segmentProgress
        ))

        // OSM ways can contain repeated nodes. Removing only exact/near-zero
        // hops prevents a renderer's distance interpolation from dividing by
        // zero while preserving every non-zero source edge in the path.
        var compact = [CLLocationCoordinate2D]()
        compact.reserveCapacity(path.count)
        for coordinate in path {
            if let previous = compact.last,
               CLLocation(latitude: previous.latitude, longitude: previous.longitude)
                .distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)) < 0.001 {
                continue
            }
            compact.append(coordinate)
        }
        return compact.count > 1 ? compact : nil
    }

    private static func isFinite(_ coordinate: CLLocationCoordinate2D) -> Bool {
        coordinate.latitude.isFinite && coordinate.longitude.isFinite
    }

    private static func interpolatedCoordinate(
        on segment: [CLLocationCoordinate2D],
        pointIndex: Int,
        progress: Double
    ) -> CLLocationCoordinate2D {
        let first = segment[pointIndex]
        let second = segment[pointIndex + 1]
        return CLLocationCoordinate2D(
            latitude: first.latitude + (second.latitude - first.latitude) * progress,
            longitude: first.longitude + (second.longitude - first.longitude) * progress
        )
    }
}
