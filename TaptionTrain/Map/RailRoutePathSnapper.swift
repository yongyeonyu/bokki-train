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
        guard coordinate.latitude.isFinite, coordinate.longitude.isFinite else { return nil }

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
              end.pointIndex + 1 < segment.count else { return nil }

        let startProgress = Double(start.pointIndex) + start.segmentProgress
        let endProgress = Double(end.pointIndex) + end.segmentProgress
        guard startProgress.isFinite, endProgress.isFinite,
              startProgress != endProgress else { return nil }

        var path = [start.coordinate]
        if endProgress > startProgress, start.pointIndex < end.pointIndex {
            for vertexIndex in (start.pointIndex + 1)...end.pointIndex {
                path.append(segment[vertexIndex])
            }
        } else if endProgress < startProgress, start.pointIndex > end.pointIndex {
            for vertexIndex in stride(from: start.pointIndex, through: end.pointIndex + 1, by: -1) {
                path.append(segment[vertexIndex])
            }
        }
        path.append(end.coordinate)
        return path
    }
}
