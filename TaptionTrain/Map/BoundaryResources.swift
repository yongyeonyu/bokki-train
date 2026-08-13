import Foundation
import MapKit

enum BoundaryLayer: String, CaseIterable {
    case province
    case municipality
    case seoulNeighborhood
}

struct BoundaryResourceDescriptor: Equatable {
    let fileName: String
    let layer: BoundaryLayer

    static let all: [Self] = [
        .init(fileName: "korea-provinces", layer: .province),
        .init(fileName: "korea-municipalities", layer: .municipality),
        .init(fileName: "seoul-neighborhoods", layer: .seoulNeighborhood)
    ]
}

final class BoundaryBundleAnchor: NSObject {}

enum BoundaryResources {
    static var bundle: Bundle {
        Bundle(for: BoundaryBundleAnchor.self)
    }
}

enum BoundaryResourceError: Error {
    case missingResource(String)
}

enum BoundaryResourceLoader {
    static func load(
        _ descriptor: BoundaryResourceDescriptor,
        bundle: Bundle = BoundaryResources.bundle
    ) throws -> [MKOverlay] {
        guard let url = bundle.url(
            forResource: descriptor.fileName,
            withExtension: "geojson"
        ) else {
            throw BoundaryResourceError.missingResource(descriptor.fileName)
        }

        let data = try Data(contentsOf: url)
        let objects = try MKGeoJSONDecoder().decode(data)
        var overlays: [MKOverlay] = []

        for case let feature as MKGeoJSONFeature in objects {
            let regionName = featureName(from: feature)
            for geometry in feature.geometry {
                if let polygon = geometry as? MKPolygon {
                    configure(polygon, descriptor: descriptor, name: regionName)
                    overlays.append(polygon)
                } else if let multiPolygon = geometry as? MKMultiPolygon {
                    for polygon in multiPolygon.polygons {
                        configure(polygon, descriptor: descriptor, name: regionName)
                        overlays.append(polygon)
                    }
                }
            }
        }

        return overlays
    }

    private static func configure(
        _ polygon: MKPolygon,
        descriptor: BoundaryResourceDescriptor,
        name: String?
    ) {
        polygon.title = descriptor.layer.rawValue
        polygon.subtitle = name
    }

    private static func featureName(from feature: MKGeoJSONFeature) -> String? {
        guard let properties = feature.properties,
              let object = try? JSONSerialization.jsonObject(with: properties),
              let dictionary = object as? [String: Any] else {
            return nil
        }
        return dictionary["name"] as? String
            ?? dictionary["name_kor"] as? String
            ?? dictionary["adm_nm"] as? String
    }
}
