import Foundation

// MARK: - Biome & Visual Palette

/// Regional visual biome controlling ground palettes, water tints, and ambient accents.
public enum BiomeKind: String, Codable, CaseIterable, Sendable {
    case metroDowntown
    case harborCoast
    case historicMarket
    case industrialHighway
    case ruralStation

    public var koreanLabel: String {
        switch self {
        case .metroDowntown: return "도심 네온"
        case .harborCoast: return "항구 해안"
        case .historicMarket: return "전통 시장·한옥"
        case .industrialHighway: return "공단·고속도로"
        case .ruralStation: return "지방 간이역"
        }
    }

    /// Primary dark K-Noir ground base hex color.
    public var basePaletteHex: String {
        switch self {
        case .metroDowntown: return "#161B26"
        case .harborCoast: return "#111B24"
        case .historicMarket: return "#1E1A18"
        case .industrialHighway: return "#1A1C20"
        case .ruralStation: return "#17201C"
        }
    }

    /// River, lake, or sea tint hex color.
    public var waterTintHex: String {
        switch self {
        case .metroDowntown: return "#10283E"
        case .harborCoast: return "#0B2E45"
        case .historicMarket: return "#16303D"
        case .industrialHighway: return "#142733"
        case .ruralStation: return "#143038"
        }
    }

    /// Signature emissive accent hex color for lighting and UI highlights.
    public var accentHex: String {
        switch self {
        case .metroDowntown: return "#38D6FF"
        case .harborCoast: return "#FF6B52"
        case .historicMarket: return "#FFB84D"
        case .industrialHighway: return "#FF8A3D"
        case .ruralStation: return "#8FE3A8"
        }
    }
}

// MARK: - Level of Detail

/// Streaming detail tier based on camera zoom level.
public enum LODLevel: Int, Codable, Comparable, CaseIterable, Sendable {
    case lod0Macro = 0
    case lod1Tactical = 1
    case lod2Detail = 2

    public static func < (lhs: LODLevel, rhs: LODLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// MARK: - Core Geometry & Atlas Coordinates

/// Normalized coordinate in map space (`0.0 ... 1.0`, origin at top-left).
public struct TilePoint: Codable, Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

/// Normalized UV rectangle in `0.0 ... 1.0` atlas coordinates (top-left origin).
public struct TileUVRect: Codable, Equatable, Sendable {
    public let u: Double
    public let v: Double
    public let width: Double
    public let height: Double

    public init(u: Double, v: Double, width: Double, height: Double) {
        self.u = u
        self.v = v
        self.width = width
        self.height = height
    }
}

/// Pixel rectangle inside a sprite atlas PNG using **top-left pixel origin** `(0, 0)`.
///
/// Use `uvRect(atlasWidth:atlasHeight:)` for top-left UV sampling (Metal / SwiftUI)
/// or `spriteKitRect(atlasWidth:atlasHeight:)` for SpriteKit bottom-left `SKTexture(rect:in:)`.
public struct TileRect: Codable, Equatable, Sendable {
    public let x: Int
    public let y: Int
    public let w: Int
    public let h: Int

    public init(x: Int, y: Int, w: Int, h: Int) {
        self.x = x
        self.y = y
        self.w = w
        self.h = h
    }

    /// Returns normalized UV coordinates with origin at the top-left of the atlas.
    public func uvRect(atlasWidth: Int, atlasHeight: Int) -> TileUVRect {
        let aw = Double(max(atlasWidth, 1))
        let ah = Double(max(atlasHeight, 1))
        return TileUVRect(
            u: Double(x) / aw,
            v: Double(y) / ah,
            width: Double(w) / aw,
            height: Double(h) / ah
        )
    }

    /// Returns normalized UV coordinates flipped to bottom-left origin for `SKTexture(rect:in:)`.
    public func spriteKitRect(atlasWidth: Int, atlasHeight: Int) -> TileUVRect {
        let aw = Double(max(atlasWidth, 1))
        let ah = Double(max(atlasHeight, 1))
        let u = Double(x) / aw
        let width = Double(w) / aw
        let height = Double(h) / ah
        let vBottom = 1.0 - Double(y + h) / ah
        return TileUVRect(u: u, v: vBottom, width: width, height: height)
    }
}

// MARK: - Atlas Manifest

public enum TileAssetCategory: String, Codable, Sendable {
    case commercial
    case residential
    case civic
    case industrial
    case harbor
    case historic
    case transit
    case nature
    case prop
    case hero
}

/// Metadata for a single tile cell within the shared 2.5D albedo/emissive atlases.
public struct TileAssetDef: Codable, Equatable, Sendable {
    public let key: String
    public let biome: BiomeKind
    public let category: TileAssetCategory
    public let albedoRect: TileRect
    public let emissiveRect: TileRect
    /// Horizontal anchor point in `0...1` (0.5 = center of footprint).
    public let anchorX: Double
    /// Vertical anchor point in `0...1` from bottom of cell (e.g. 0.12 = ground base).
    public let anchorY: Double
    public let widthMeters: Double
    public let heightMeters: Double
    public let isHero: Bool

    public init(
        key: String,
        biome: BiomeKind,
        category: TileAssetCategory,
        albedoRect: TileRect,
        emissiveRect: TileRect,
        anchorX: Double = 0.5,
        anchorY: Double = 0.14,
        widthMeters: Double,
        heightMeters: Double,
        isHero: Bool = false
    ) {
        self.key = key
        self.biome = biome
        self.category = category
        self.albedoRect = albedoRect
        self.emissiveRect = emissiveRect
        self.anchorX = anchorX
        self.anchorY = anchorY
        self.widthMeters = widthMeters
        self.heightMeters = heightMeters
        self.isHero = isHero
    }
}

/// Shared national tile atlas manifest describing every tile cell and texture file.
public struct TileAtlasManifest: Codable, Equatable, Sendable {
    public let version: Int
    public let atlasWidth: Int
    public let atlasHeight: Int
    public let albedoFile: String
    public let emissiveFile: String
    public let tiles: [TileAssetDef]

    public init(
        version: Int = 1,
        atlasWidth: Int,
        atlasHeight: Int,
        albedoFile: String,
        emissiveFile: String,
        tiles: [TileAssetDef]
    ) {
        self.version = version
        self.atlasWidth = atlasWidth
        self.atlasHeight = atlasHeight
        self.albedoFile = albedoFile
        self.emissiveFile = emissiveFile
        self.tiles = tiles
    }

    /// Returns the tile definition matching `key`, or `nil` if absent.
    public func tile(key: String) -> TileAssetDef? {
        tiles.first { $0.key == key }
    }

    /// Returns a dictionary keyed by `TileAssetDef.key` for O(1) lookup during streaming.
    public func tileLookup() -> [String: TileAssetDef] {
        Dictionary(uniqueKeysWithValues: tiles.map { ($0.key, $0) })
    }
}

// MARK: - Region Pack Elements

/// A single placed 2.5D tile instance inside a chunk.
public struct TileInstance: Codable, Equatable, Sendable {
    public let tileKey: String
    public let x: Double
    public let y: Double
    public let scale: Double
    /// Painter's-order depth key (ascending top-to-bottom in normalized map Y).
    public let sortY: Double
    public let minLOD: LODLevel

    public init(
        tileKey: String,
        x: Double,
        y: Double,
        scale: Double,
        sortY: Double? = nil,
        minLOD: LODLevel
    ) {
        self.tileKey = tileKey
        self.x = x
        self.y = y
        self.scale = scale
        self.sortY = sortY ?? y
        self.minLOD = minLOD
    }
}

/// Spatial chunk container enabling fast viewport frustum culling.
public struct TileChunk: Codable, Equatable, Sendable {
    public let chunkX: Int
    public let chunkY: Int
    public let boundsMinX: Double
    public let boundsMinY: Double
    public let boundsMaxX: Double
    public let boundsMaxY: Double
    public let instances: [TileInstance]

    public init(
        chunkX: Int,
        chunkY: Int,
        boundsMinX: Double,
        boundsMinY: Double,
        boundsMaxX: Double,
        boundsMaxY: Double,
        instances: [TileInstance]
    ) {
        self.chunkX = chunkX
        self.chunkY = chunkY
        self.boundsMinX = boundsMinX
        self.boundsMinY = boundsMinY
        self.boundsMaxX = boundsMaxX
        self.boundsMaxY = boundsMaxY
        self.instances = instances
    }
}

public enum HeroAnimationKind: String, Codable, Sendable {
    case beaconPulse
    case fountainShimmer
    case bridgeBascule
    case lanternGlow
    case lighthouseSweep
    case none
}

/// Signature 256×256 landmark instance with optional ambient animation cue.
public struct HeroLandmarkInstance: Codable, Equatable, Sendable {
    public let id: String
    public let tileKey: String
    public let name: String
    public let x: Double
    public let y: Double
    public let scale: Double
    public let animationKind: HeroAnimationKind

    public init(
        id: String,
        tileKey: String,
        name: String,
        x: Double,
        y: Double,
        scale: Double = 1.0,
        animationKind: HeroAnimationKind = .none
    ) {
        self.id = id
        self.tileKey = tileKey
        self.name = name
        self.x = x
        self.y = y
        self.scale = scale
        self.animationKind = animationKind
    }
}

public enum GeoPolygonKind: String, Codable, Sendable {
    case water
    case sea
    case park
    case plaza
    case tumuli
}

public struct GeoPolygon: Codable, Equatable, Sendable {
    public let points: [TilePoint]
    public let kind: GeoPolygonKind

    public init(points: [TilePoint], kind: GeoPolygonKind) {
        self.points = points
        self.kind = kind
    }
}

public enum RoadKind: String, Codable, Sendable {
    case highway
    case arterial
    case road
    case alley
    case rail
}

public struct RoadVector: Codable, Equatable, Sendable {
    public let points: [TilePoint]
    public let kind: RoadKind

    public init(points: [TilePoint], kind: RoadKind) {
        self.points = points
        self.kind = kind
    }
}

/// Self-contained lightweight district/chapter map pack (< 200 KB JSON).
public struct RegionPack: Codable, Equatable, Sendable {
    public let version: Int
    public let id: String
    public let province: String
    public let district: String
    public let displayName: String
    public let biome: BiomeKind
    public let timeOfDay: String
    public let boundsMeters: Double
    public let chunkGridCols: Int
    public let chunkGridRows: Int
    public let odrTag: String
    public let credit: String
    public let polygons: [GeoPolygon]
    public let roads: [RoadVector]
    public let chunks: [TileChunk]
    public let heroLandmarks: [HeroLandmarkInstance]
    public let ambientTrafficPaths: [[TilePoint]]

    public init(
        version: Int = RegionPackLoader.supportedVersion,
        id: String,
        province: String,
        district: String,
        displayName: String,
        biome: BiomeKind,
        timeOfDay: String,
        boundsMeters: Double,
        chunkGridCols: Int,
        chunkGridRows: Int,
        odrTag: String,
        credit: String,
        polygons: [GeoPolygon],
        roads: [RoadVector],
        chunks: [TileChunk],
        heroLandmarks: [HeroLandmarkInstance],
        ambientTrafficPaths: [[TilePoint]]
    ) {
        self.version = version
        self.id = id
        self.province = province
        self.district = district
        self.displayName = displayName
        self.biome = biome
        self.timeOfDay = timeOfDay
        self.boundsMeters = boundsMeters
        self.chunkGridCols = chunkGridCols
        self.chunkGridRows = chunkGridRows
        self.odrTag = odrTag
        self.credit = credit
        self.polygons = polygons
        self.roads = roads
        self.chunks = chunks
        self.heroLandmarks = heroLandmarks
        self.ambientTrafficPaths = ambientTrafficPaths
    }

    /// Total tile instances across all chunks in this region pack.
    public var totalInstanceCount: Int {
        chunks.reduce(0) { $0 + $1.instances.count }
    }
}

// MARK: - Viewport & Chunk Streamer

/// Visible normalized map rectangle plus camera zoom factor.
public struct TileViewport: Equatable, Sendable {
    public let minX: Double
    public let minY: Double
    public let maxX: Double
    public let maxY: Double
    public let zoom: Double

    public init(minX: Double, minY: Double, maxX: Double, maxY: Double, zoom: Double) {
        self.minX = minX
        self.minY = minY
        self.maxX = maxX
        self.maxY = maxY
        self.zoom = zoom
    }
}

/// Performs viewport frustum culling, zoom-driven LOD selection, and 2.5D painter's sorting.
public struct TileChunkStreamer: Sendable {
    public let pack: RegionPack
    /// Small normalized margin added around the viewport to prevent pop-in at screen edges.
    public let cullMargin: Double

    public init(pack: RegionPack, cullMargin: Double = 0.05) {
        self.pack = pack
        self.cullMargin = cullMargin
    }

    /// Resolves active detail level from camera zoom.
    public static func lodLevel(forZoom zoom: Double) -> LODLevel {
        if zoom < 0.9 {
            return .lod0Macro
        } else if zoom < 1.55 {
            return .lod1Tactical
        } else {
            return .lod2Detail
        }
    }

    /// Returns chunks overlapping `viewport` expanded by `cullMargin`.
    public func visibleChunks(in viewport: TileViewport) -> [TileChunk] {
        let vMinX = viewport.minX - cullMargin
        let vMaxX = viewport.maxX + cullMargin
        let vMinY = viewport.minY - cullMargin
        let vMaxY = viewport.maxY + cullMargin

        return pack.chunks.filter { chunk in
            chunk.boundsMaxX >= vMinX &&
            chunk.boundsMinX <= vMaxX &&
            chunk.boundsMaxY >= vMinY &&
            chunk.boundsMinY <= vMaxY
        }
    }

    /// Returns visible instances filtered by active LOD and sorted ascending by `sortY`.
    public func sortedInstances(in viewport: TileViewport) -> [TileInstance] {
        let currentLOD = Self.lodLevel(forZoom: viewport.zoom)
        let chunks = visibleChunks(in: viewport)
        let vMinX = viewport.minX - cullMargin
        let vMaxX = viewport.maxX + cullMargin
        let vMinY = viewport.minY - cullMargin
        let vMaxY = viewport.maxY + cullMargin

        var result: [TileInstance] = []
        result.reserveCapacity(chunks.reduce(0) { $0 + $1.instances.count })

        for chunk in chunks {
            for instance in chunk.instances {
                guard instance.minLOD <= currentLOD else { continue }
                guard instance.x >= vMinX && instance.x <= vMaxX &&
                      instance.y >= vMinY && instance.y <= vMaxY else { continue }
                result.append(instance)
            }
        }

        result.sort { lhs, rhs in
            if lhs.sortY != rhs.sortY {
                return lhs.sortY < rhs.sortY
            }
            if lhs.x != rhs.x {
                return lhs.x < rhs.x
            }
            return lhs.tileKey < rhs.tileKey
        }
        return result
    }

    /// Estimates draw calls for the viewport (tile instances + hero landmarks).
    public func estimatedDrawCount(in viewport: TileViewport) -> Int {
        let instancesCount = sortedInstances(in: viewport).count
        let vMinX = viewport.minX - cullMargin
        let vMaxX = viewport.maxX + cullMargin
        let vMinY = viewport.minY - cullMargin
        let vMaxY = viewport.maxY + cullMargin
        let heroCount = pack.heroLandmarks.filter {
            $0.x >= vMinX && $0.x <= vMaxX && $0.y >= vMinY && $0.y <= vMaxY
        }.count
        return instancesCount + heroCount
    }
}

// MARK: - Loader & GeoJSON Adapter

public enum RegionPackError: Error, LocalizedError, Equatable {
    case exceedsSizeBudget(actualBytes: Int, limitBytes: Int)
    case unsupportedVersion(found: Int, expected: Int)
    case coordinateOutOfBounds(context: String, x: Double, y: Double)
    case invalidGridDimensions(cols: Int, rows: Int)
    case invalidGeoJSON(reason: String)

    public var errorDescription: String? {
        switch self {
        case .exceedsSizeBudget(let actual, let limit):
            return "RegionPack size \(actual) bytes exceeds limit \(limit) bytes."
        case .unsupportedVersion(let found, let expected):
            return "Unsupported RegionPack version \(found) (expected \(expected))."
        case .coordinateOutOfBounds(let context, let x, let y):
            return "Coordinate (\(x), \(y)) out of normalized 0...1 bounds in \(context)."
        case .invalidGridDimensions(let cols, let rows):
            return "Invalid chunk grid dimensions \(cols)x\(rows)."
        case .invalidGeoJSON(let reason):
            return "Invalid GeoJSON: \(reason)"
        }
    }
}

/// Validates and loads `RegionPack` and `TileAtlasManifest` JSON assets, plus GeoJSON conversion.
public enum RegionPackLoader {
    /// Strict per-pack size budget (200 KB).
    public static let maxPackBytes: Int = 200 * 1024
    /// Supported schema version.
    public static let supportedVersion: Int = 1

    /// Loads and validates a `.regionpack.json` file from disk.
    public static func loadPack(from url: URL) throws -> RegionPack {
        let data = try Data(contentsOf: url)
        return try loadPack(from: data)
    }

    /// Decodes and validates a `.regionpack.json` payload.
    public static func loadPack(from data: Data) throws -> RegionPack {
        if data.count >= maxPackBytes {
            throw RegionPackError.exceedsSizeBudget(actualBytes: data.count, limitBytes: maxPackBytes)
        }
        let pack = try JSONDecoder().decode(RegionPack.self, from: data)
        try validate(pack)
        return pack
    }

    /// Loads a `TileAtlasManifest` JSON file from disk.
    public static func loadManifest(from url: URL) throws -> TileAtlasManifest {
        let data = try Data(contentsOf: url)
        let manifest = try JSONDecoder().decode(TileAtlasManifest.self, from: data)
        guard manifest.version == supportedVersion else {
            throw RegionPackError.unsupportedVersion(found: manifest.version, expected: supportedVersion)
        }
        return manifest
    }

    /// Validates version, grid size, and normalized `0...1` coordinate bounds.
    public static func validate(_ pack: RegionPack) throws {
        guard pack.version == supportedVersion else {
            throw RegionPackError.unsupportedVersion(found: pack.version, expected: supportedVersion)
        }
        guard pack.chunkGridCols > 0 && pack.chunkGridRows > 0 else {
            throw RegionPackError.invalidGridDimensions(cols: pack.chunkGridCols, rows: pack.chunkGridRows)
        }
        func check(_ x: Double, _ y: Double, context: String) throws {
            guard (0.0...1.0).contains(x) && (0.0...1.0).contains(y) else {
                throw RegionPackError.coordinateOutOfBounds(context: context, x: x, y: y)
            }
        }
        for (i, poly) in pack.polygons.enumerated() {
            for p in poly.points {
                try check(p.x, p.y, context: "polygon[\(i)]")
            }
        }
        for (i, road) in pack.roads.enumerated() {
            for p in road.points {
                try check(p.x, p.y, context: "road[\(i)]")
            }
        }
        for chunk in pack.chunks {
            try check(chunk.boundsMinX, chunk.boundsMinY, context: "chunk(\(chunk.chunkX),\(chunk.chunkY)).min")
            try check(chunk.boundsMaxX, chunk.boundsMaxY, context: "chunk(\(chunk.chunkX),\(chunk.chunkY)).max")
            for inst in chunk.instances {
                try check(inst.x, inst.y, context: "instance(\(inst.tileKey))")
            }
        }
        for hero in pack.heroLandmarks {
            try check(hero.x, hero.y, context: "hero(\(hero.id))")
        }
        for (i, path) in pack.ambientTrafficPaths.enumerated() {
            for p in path {
                try check(p.x, p.y, context: "trafficPath[\(i)]")
            }
        }
    }

    /// Lightweight Foundation-only adapter converting an OSM-style GeoJSON `FeatureCollection`
    /// into a normalized, chunked `RegionPack`.
    public static func adaptGeoJSON(
        _ data: Data,
        id: String,
        province: String,
        district: String,
        biome: BiomeKind,
        timeOfDay: String = "night",
        chunkGridCols: Int = 4,
        chunkGridRows: Int = 4
    ) throws -> RegionPack {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let features = root["features"] as? [[String: Any]] else {
            throw RegionPackError.invalidGeoJSON(reason: "Expected FeatureCollection with 'features' array.")
        }

        // First pass: collect raw coordinates to compute bounding box.
        var minLon = Double.greatestFiniteMagnitude
        var maxLon = -Double.greatestFiniteMagnitude
        var minLat = Double.greatestFiniteMagnitude
        var maxLat = -Double.greatestFiniteMagnitude

        func trackCoord(_ coord: [Double]) {
            guard coord.count >= 2 else { return }
            minLon = min(minLon, coord[0])
            maxLon = max(maxLon, coord[0])
            minLat = min(minLat, coord[1])
            maxLat = max(maxLat, coord[1])
        }

        for feature in features {
            guard let geom = feature["geometry"] as? [String: Any],
                  let type = geom["type"] as? String else { continue }
            switch type {
            case "Point":
                if let c = parseCoord(geom["coordinates"]) { trackCoord(c) }
            case "LineString":
                for c in parseCoordList(geom["coordinates"]) { trackCoord(c) }
            case "Polygon":
                for ring in parseRings(geom["coordinates"]) {
                    for c in ring { trackCoord(c) }
                }
            default:
                break
            }
        }

        guard minLon.isFinite && minLat.isFinite else {
            throw RegionPackError.invalidGeoJSON(reason: "No valid Point, LineString, or Polygon coordinates found.")
        }

        let spanLon = max(maxLon - minLon, 1e-6)
        let spanLat = max(maxLat - minLat, 1e-6)
        let pad = 0.06
        let usable = 1.0 - pad * 2.0

        func normalize(_ coord: [Double]) -> TilePoint {
            let nx = pad + ((coord[0] - minLon) / spanLon) * usable
            // Invert latitude so north maps toward y = 0 (top-left origin).
            let ny = pad + (1.0 - (coord[1] - minLat) / spanLat) * usable
            return TilePoint(
                x: min(max(nx, 0.0), 1.0),
                y: min(max(ny, 0.0), 1.0)
            )
        }

        var polygons: [GeoPolygon] = []
        var roads: [RoadVector] = []
        var rawInstances: [TileInstance] = []
        var heroLandmarks: [HeroLandmarkInstance] = []

        for (idx, feature) in features.enumerated() {
            guard let geom = feature["geometry"] as? [String: Any],
                  let type = geom["type"] as? String else { continue }
            let props = (feature["properties"] as? [String: Any]) ?? [:]

            switch type {
            case "Polygon":
                let rings = parseRings(geom["coordinates"])
                guard let outer = rings.first, outer.count >= 3 else { continue }
                let pts = outer.map(normalize)
                let natural = (props["natural"] as? String)?.lowercased() ?? ""
                let leisure = (props["leisure"] as? String)?.lowercased() ?? ""
                let place = (props["place"] as? String)?.lowercased() ?? ""
                if natural == "water" || props["water"] != nil || props["waterway"] != nil {
                    polygons.append(GeoPolygon(points: pts, kind: .water))
                } else if natural == "sea" || natural == "bay" {
                    polygons.append(GeoPolygon(points: pts, kind: .sea))
                } else if leisure == "park" || props["landuse"] as? String == "forest" {
                    polygons.append(GeoPolygon(points: pts, kind: .park))
                } else if place == "square" || leisure == "plaza" {
                    polygons.append(GeoPolygon(points: pts, kind: .plaza))
                } else if props["building"] != nil {
                    let cx = pts.reduce(0.0) { $0 + $1.x } / Double(pts.count)
                    let cy = pts.reduce(0.0) { $0 + $1.y } / Double(pts.count)
                    let tileKey = mapFeatureToTileKey(props: props, biome: biome)
                    rawInstances.append(TileInstance(tileKey: tileKey, x: cx, y: cy, scale: 0.9, sortY: cy, minLOD: .lod1Tactical))
                }

            case "LineString":
                let coords = parseCoordList(geom["coordinates"])
                guard coords.count >= 2 else { continue }
                let pts = coords.map(normalize)
                if props["railway"] != nil {
                    roads.append(RoadVector(points: pts, kind: .rail))
                } else {
                    let hw = (props["highway"] as? String)?.lowercased() ?? "residential"
                    let kind: RoadKind
                    switch hw {
                    case "motorway", "trunk", "motorway_link": kind = .highway
                    case "primary", "secondary": kind = .arterial
                    case "service", "footway", "path": kind = .alley
                    default: kind = .road
                    }
                    roads.append(RoadVector(points: pts, kind: kind))
                }

            case "Point":
                guard let c = parseCoord(geom["coordinates"]) else { continue }
                let pt = normalize(c)
                if let heroKey = props["heroKey"] as? String {
                    let name = (props["name"] as? String) ?? heroKey
                    heroLandmarks.append(HeroLandmarkInstance(
                        id: "geojson_hero_\(idx)",
                        tileKey: heroKey,
                        name: name,
                        x: pt.x,
                        y: pt.y,
                        scale: 1.0,
                        animationKind: .beaconPulse
                    ))
                } else {
                    let tileKey = mapFeatureToTileKey(props: props, biome: biome)
                    rawInstances.append(TileInstance(tileKey: tileKey, x: pt.x, y: pt.y, scale: 0.85, sortY: pt.y, minLOD: .lod1Tactical))
                }

            default:
                break
            }
        }

        let chunks = partitionIntoChunks(instances: rawInstances, cols: chunkGridCols, rows: chunkGridRows)
        let trafficPaths = roads.filter { $0.kind == .highway || $0.kind == .arterial }.map(\.points)

        // Approximate scale from degrees to meters using mid-latitude cosine correction.
        let midLatRad = ((minLat + maxLat) * 0.5) * .pi / 180.0
        let widthMeters = spanLon * 111_320.0 * max(cos(midLatRad), 0.1)
        let heightMeters = spanLat * 110_574.0
        let boundsMeters = max(max(widthMeters, heightMeters), 400.0)

        let pack = RegionPack(
            version: supportedVersion,
            id: id,
            province: province,
            district: district,
            displayName: "\(province) \(district)",
            biome: biome,
            timeOfDay: timeOfDay,
            boundsMeters: (boundsMeters * 10.0).rounded() / 10.0,
            chunkGridCols: chunkGridCols,
            chunkGridRows: chunkGridRows,
            odrTag: "region_\(id)",
            credit: "OpenStreetMap contributors / NationalTileKit GeoJSON Adapter",
            polygons: polygons,
            roads: roads,
            chunks: chunks,
            heroLandmarks: heroLandmarks,
            ambientTrafficPaths: trafficPaths
        )
        try validate(pack)
        return pack
    }

    /// Groups tile instances into a uniform `cols × rows` spatial grid.
    public static func partitionIntoChunks(
        instances: [TileInstance],
        cols: Int,
        rows: Int
    ) -> [TileChunk] {
        let cellW = 1.0 / Double(cols)
        let cellH = 1.0 / Double(rows)
        var buckets: [String: [TileInstance]] = [:]

        for inst in instances {
            let cx = min(max(Int(inst.x * Double(cols)), 0), cols - 1)
            let cy = min(max(Int(inst.y * Double(rows)), 0), rows - 1)
            buckets["\(cx),\(cy)", default: []].append(inst)
        }

        var chunks: [TileChunk] = []
        chunks.reserveCapacity(cols * rows)
        for cy in 0..<rows {
            for cx in 0..<cols {
                let list = (buckets["\(cx),\(cy)"] ?? []).sorted { $0.sortY < $1.sortY }
                chunks.append(TileChunk(
                    chunkX: cx,
                    chunkY: cy,
                    boundsMinX: Double(cx) * cellW,
                    boundsMinY: Double(cy) * cellH,
                    boundsMaxX: Double(cx + 1) * cellW,
                    boundsMaxY: Double(cy + 1) * cellH,
                    instances: list
                ))
            }
        }
        return chunks
    }

    private static func mapFeatureToTileKey(props: [String: Any], biome: BiomeKind) -> String {
        let amenity = (props["amenity"] as? String)?.lowercased() ?? ""
        let shop = (props["shop"] as? String)?.lowercased() ?? ""
        let building = (props["building"] as? String)?.lowercased() ?? ""
        let historic = (props["historic"] as? String)?.lowercased() ?? ""
        let railway = (props["railway"] as? String)?.lowercased() ?? ""
        let natural = (props["natural"] as? String)?.lowercased() ?? ""

        if amenity == "police" { return "police_hq" }
        if amenity == "bank" { return "bank" }
        if amenity == "fuel" { return "gas" }
        if amenity == "restaurant" || amenity == "fast_food" { return "gukbap" }
        if shop == "convenience" { return "conv24" }
        if railway == "subway_entrance" { return "subway" }
        if railway == "station" { return "old_station" }
        if historic == "monument" || historic == "memorial" { return "stone_pagoda" }
        if natural == "tree" {
            return biome == .historicMarket ? "tree_ginkgo" : "tree_pine"
        }
        if building == "apartments" { return "apt_high" }
        if building == "office" || building == "commercial" { return "office_tower" }
        if building == "industrial" || building == "warehouse" { return "warehouse_port" }
        if building == "house" { return biome == .historicMarket ? "hanok_small" : "villa" }
        switch biome {
        case .harborCoast: return "warehouse_port"
        case .historicMarket: return "hanok_small"
        case .industrialHighway: return "factory_smokestack"
        case .ruralStation: return "old_station"
        case .metroDowntown: return "apt_mid"
        }
    }

    private static func parseCoord(_ value: Any?) -> [Double]? {
        guard let arr = value as? [Any], arr.count >= 2 else { return nil }
        guard let x = (arr[0] as? NSNumber)?.doubleValue,
              let y = (arr[1] as? NSNumber)?.doubleValue else { return nil }
        return [x, y]
    }

    private static func parseCoordList(_ value: Any?) -> [[Double]] {
        guard let arr = value as? [Any] else { return [] }
        return arr.compactMap(parseCoord)
    }

    private static func parseRings(_ value: Any?) -> [[[Double]]] {
        guard let arr = value as? [Any] else { return [] }
        return arr.map(parseCoordList)
    }
}
